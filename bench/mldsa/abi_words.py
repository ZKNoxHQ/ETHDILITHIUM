#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Check exact success and revert bytes on both ML-DSA verify overloads.

Run from the project root after replay_all.sh --v20 has populated out/inputs.
    python3 bench/mldsa/abi_words.py
The V19 ABI archive and the SHAKE fixtures are part of the source ZIP.
"""
import json
from pathlib import Path
from subprocess import run

from eth_abi import decode, encode
from eth_utils import keccak
import pyrevm

from warm65 import PROXY_CODE, SLOT, address, packed_image, payloads, unhex


LEVELS = {44: "ZKNOX_dilithium", 65: "ZKNOX_dilithium65", 87: "ZKNOX_dilithium87"}
ARCHIVE = Path("verity/resultsV19")
CALLER, WRAPPER, HELPER = map(address, (12347, 12348, 12345))


def selector(signature):
    return keccak(text=signature)[:4]


WALLET = selector("verify(bytes,bytes32,bytes)")
FIPS = selector("verify(bytes,bytes,bytes,bytes)")
REJECTED = b"\xff" * 4 + bytes(28)


def compile_verifiers():
    paths = [f"src/{name}.sol" for name in LEVELS.values()]
    request = {
        "language": "Solidity",
        "sources": {path: {"urls": [path]} for path in paths},
        "settings": {
            "viaIR": True,
            "optimizer": {"enabled": True, "runs": 1_000_000},
            "evmVersion": "osaka",
            "remappings": [
                "InterfaceVerifier/=lib/InterfaceVerifier/src/",
                "forge-std/=lib/forge-std/src/",
                "sstore2/=lib/sstore2/contracts/",
            ],
            "outputSelection": {"*": {"*": ["abi", "evm.bytecode.object", "storageLayout"]}},
        },
    }
    result = run(["solc", "--standard-json", "--base-path", "."],
                 input=json.dumps(request), text=True, capture_output=True, check=True)
    output = json.loads(result.stdout)
    errors = [e["formattedMessage"] for e in output.get("errors", []) if e["severity"] == "error"]
    if errors:
        raise RuntimeError("\n".join(errors))
    return output["contracts"]


def check(level, name, spec):
    assert spec["abi"] == json.loads((ARCHIVE / f"{name}.abi").read_text()), name
    # Standard JSON can include a null types field for empty storage.
    storage = json.loads((ARCHIVE / f"{name}_storage.json").read_text())
    assert spec["storageLayout"]["storage"] == storage["storage"] == [], name

    vm = pyrevm.EVM(spec_id="CANCUN")
    vm.insert_account_info(HELPER, pyrevm.AccountInfo(code=packed_image("1")))
    image = unhex(spec["evm"]["bytecode"]["object"])
    target = vm.deploy(CALLER, image + encode(["address"], [HELPER]), gas=16_000_000)
    # Copy calldata, STATICCALL the target and return its exact byte string
    # after two words holding the success bit and RETURNDATASIZE.
    wrapper = (bytes.fromhex("365f5f375f5f365f73") + unhex(target)
               + bytes.fromhex("5afa5f523d6020523d5f60403e60403d015ff3"))
    vm.insert_account_info(WRAPPER, pyrevm.AccountInfo(code=wrapper))
    count = 0

    def expect(data, ok, expected):
        nonlocal count
        answer = vm.message_call(CALLER, WRAPPER, data, gas=7_000_000)
        want = encode(["uint256", "uint256"], [int(ok), len(expected)]) + expected
        assert answer == want, (level, count, data[:4].hex(), answer.hex(), want.hex())
        count += 1

    _, payload, _ = next(payloads(level))
    assert payload[:4] == WALLET
    key, digest, sig = decode(["bytes", "bytes32", "bytes"], payload[4:])

    def wallet(pk=key, signature=sig, message=digest):
        return WALLET + encode(["bytes", "bytes32", "bytes"], [pk, message, signature])

    def fips(pk=key, signature=sig, ctx=b""):
        return FIPS + encode(["bytes"] * 4, [pk, digest, signature, ctx])

    # setKey is a length check and a byte-for-byte identity, including
    # keys with incorrect internal headers. Check proxy returndata too.
    proxy = address(12349)
    vm.insert_account_info(proxy, pyrevm.AccountInfo(code=PROXY_CODE))
    vm.insert_account_storage(proxy, SLOT, int(target, 16))
    for recipient in (proxy, target):
        proxy_wrapper = wrapper.replace(unhex(target), unhex(recipient))
        vm.insert_account_info(WRAPPER, pyrevm.AccountInfo(code=proxy_wrapper))
        for pk in (key, bytes(len(key)), b"", key[:-1], key + b"!"):
            request = selector("setKey(bytes)") + encode(["bytes"], [pk])
            valid = len(pk) == len(key)
            expect(request, valid, encode(["bytes"], [pk]) if valid else selector("BadKeyLength()"))

        # Move the dynamic payloads together, including an unaligned
        # offset and a wallet key landing at the usual FIPS position.
        for data, indices, head, result in (
                (wallet(), (0, 2), 100, WALLET + bytes(28)),
                (fips(), (0, 1, 2, 3), 132, (1).to_bytes(32, "big"))):
            for shift in (1, 32, 64):
                moved = bytearray(data[:head] + b"!"*shift + data[head:])
                for index in indices:
                    pos = 4 + 32*index
                    offset = int.from_bytes(moved[pos:pos+32], "big")
                    moved[pos:pos+32] = (offset + shift).to_bytes(32, "big")
                expect(bytes(moved), True, result)
                moved[head + shift + 32] ^= 0x80
                expect(bytes(moved), False, selector("BadPubKeyBlob()"))

    expect(wallet(), True, WALLET + bytes(28))
    expect(fips(), True, (1).to_bytes(32, "big"))
    expect(wallet(message=bytes(32)), True, REJECTED)
    expect(fips(ctx=bytes(255)), True, bytes(32))
    expect(fips(ctx=bytes(256)), False, selector("ContextTooLong()"))

    # Each polynomial has a length word. The final header belongs to tr.
    # Change the high and low bytes separately. Key errors precede context errors.
    for index in range((level // 10) * (level % 10 + 1) + 1):
        for offset in (0, 31):
            altered = bytearray(key)
            altered[index * 1056 + offset] ^= 0x80
            expect(wallet(bytes(altered)), False, selector("BadPubKeyBlob()"))
            expect(fips(bytes(altered), ctx=bytes(256)), False, selector("BadPubKeyBlob()"))
    for pk in (b"", key[:-1], key + b"!"):
        expect(wallet(pk), False, selector("BadPubKeyBlob()"))
        expect(fips(pk, ctx=bytes(256)), False, selector("BadPubKeyBlob()"))

    # The implementation pins its constructor's helper. Replacing it with
    # another supported image must preserve the signature-length error priority.
    for mode in ("1", "v19", "v18", "v17", "v16", "v15", "v12", "v11"):
        vm.insert_account_info(HELPER, pyrevm.AccountInfo(code=packed_image(mode)))
        for short_or_long in (b"", sig[:-1], sig + b"!"):
            expect(wallet(b"", short_or_long), True, REJECTED)
            expect(fips(b"", short_or_long, bytes(256)), False, selector("InvalidSignatureLength()"))
    expect(wallet(b""), False, selector("BadHelper()"))
    expect(fips(b"", ctx=bytes(256)), False, selector("BadHelper()"))
    print(f"ML-DSA-{level} passed {count} exact ABI checks")
    return count


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    if not Path("out/inputs").is_dir():
        raise SystemExit("Run bench/mldsa/replay_all.sh --v20 from the project root first")
    contracts = compile_verifiers()
    counts = [check(level, name, contracts[f"src/{name}.sol"][name]) for level, name in LEVELS.items()]
    assert counts == [179, 243, 355], counts
    print(f"Passed {sum(counts)} exact ABI checks")
