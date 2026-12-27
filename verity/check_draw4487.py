#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Compare the three fused SampleInBall blocks to a scalar SHAKE-256 oracle."""
from hashlib import sha256, shake_256
from pathlib import Path
from random import Random
from subprocess import run
from tempfile import TemporaryDirectory
import json
import re

from eth_abi import encode
from eth_utils import keccak
import pyrevm

ROOT = Path(__file__).resolve().parents[1]
HARNESS = """// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;
import {_prepareChallenge44, _prepareChallenge87} from "./src/ZKNOX_draw4487.sol";

import {_prepareChallenge65} from "./src/ZKNOX_dilithium65.sol";

contract Check {
    function draws(bytes memory m) external view {
        require(m.length == 32 || m.length == 48 || m.length == 64);
        uint256 slot;
        assembly ("memory-safe") {
            slot := mload(0x40)
            // Dirty all scratch space as well as a guard word, then
            // place the challenge at the start of the caller's slot.
            for { let j := slot } lt(j, add(slot,4128)) { j := add(j,32) } { mstore(j,not(0)) }
            mstore(0x40,add(slot,4128))
            mcopy(slot,m,add(32,mload(m)))
            m := slot
        }
        bytes32 h = keccak256(m);
        uint256 n = m.length == 32 ? _prepareChallenge44(slot,m,address(12345))
                                   : m.length == 48 ? _prepareChallenge65(slot,m,address(12345))
                                   : _prepareChallenge87(slot,m,address(12345));
        assert(h == keccak256(m));
        assembly ("memory-safe") {
            if not(mload(add(slot,4096))) { revert(0,0) }
            return(add(slot,2048),n)
        }
    }
}
"""


def address(n):
    return "0x" + format(n, "040x")


def sample(stream, weight):
    signs = int.from_bytes(stream[:8], "little")
    coefficients = [0] * 256
    pos = 8
    for i in range(256-weight, 256):
        while stream[pos] > i:
            pos += 1
        j = stream[pos]
        pos += 1
        coefficients[i] = coefficients[j]
        coefficients[j] = 8380416 if signs & 1 else 1
        signs >>= 1
    return coefficients, pos


def harness(root=ROOT):
    with TemporaryDirectory() as work:
        (Path(work) / "src").symlink_to(root / "src", target_is_directory=True)
        (Path(work) / "Check.sol").write_text(HARNESS)
        run(["solc", "--via-ir", "--optimize", "--optimize-runs", "1000000",
             "--evm-version", "osaka", "--bin-runtime", "-o", "out", "--allow-paths",
             str(root / "src") + "," + str(ROOT / "lib"),
             "InterfaceVerifier/=" + str(ROOT / "lib/InterfaceVerifier/src") + "/",
             "forge-std/=" + str(ROOT / "lib/forge-std/src") + "/", "Check.sol"], cwd=work, check=True)
        return bytes.fromhex((Path(work) / "out/Check.bin-runtime").read_text())


def test(level, weight, challenge, host):
    evm = pyrevm.EVM(spec_id="CANCUN")
    helper = bytes.fromhex((ROOT / "test/f1600_65.hex").read_text())
    draw = bytes.fromhex((ROOT / f"verity/generated/draw{level if level != 65 else ''}.hex").read_text())
    fused = (ROOT / f"src/ZKNOX_fused{level}.sol").read_text()
    assert draw in bytes.fromhex(re.search(rf'FUSED{level}_CODE\s*=\s*hex"([0-9a-f]+)"', fused)[1])
    evm.insert_account_info(address(12345), pyrevm.AccountInfo(code=helper))
    evm.insert_account_info(address(12346), pyrevm.AccountInfo(code=host))
    # Return the 256 lanes at address 32 before the bias and NTT.
    evm.insert_account_info(address(12348), pyrevm.AccountInfo(code=draw + bytes.fromhex("6108006020f3")))
    rng = Random(448700+level)

    def verify(message, stream, refill):
        expected, pos = sample(stream, weight)
        assert (pos > 136) == refill
        payload = keccak(text="draws(bytes)")[:4] + encode(["bytes"], [message])
        record = evm.message_call(address(12347), address(12346), payload, gas=5_000_000)
        assert len(record) == (2048 if refill else 128)
        raw = record if refill else evm.message_call(address(12347), address(12348), record, gas=5_000_000)
        assert len(raw) == 2048
        actual = [int.from_bytes(raw[i:i+8], "big") for i in range(0, 2048, 8)]
        assert all(actual[i ^ 3] == value for i, value in enumerate(expected)), (message, stream)

        return sha256(raw).digest()[:8]

    for _ in range(4096):
        message = rng.randbytes(challenge)
        verify(message, shake_256(message).digest(272), False)

    oracle_dir = ROOT / "test/KAT/oracle"
    fixtures = json.loads((oracle_dir / f"sib{level}.json").read_text())
    cts = bytes.fromhex(fixtures["ct"][2:])
    digests = bytes.fromhex(fixtures["digest"][2:])
    cases = fixtures["cases"]
    assert len(cts) == challenge*cases and len(digests) == 8*cases
    for i in range(cases):
        ct = cts[i*challenge:(i+1)*challenge]
        stream = shake_256(ct).digest(272)
        assert verify(ct, stream, sample(stream, weight)[1] > 136) == digests[8*i:8*i+8]

    # A fixture returns a programmed first SHAKE rate block, followed
    # by zero state on all raw permutation calls (800-byte inputs).
    prefix = bytes.fromhex("6103203614601257608860185f3960885ff35b6103205ff3")

    def programmable(stream, refill=False):
        assert len(stream) == 136
        evm.insert_account_info(address(12345), pyrevm.AccountInfo(code=prefix + stream))
        verify(bytes(challenge), stream + bytes(136), refill)

    bound = 128-weight
    for index in range(weight-1):
        chosen = bytes(rng.randrange(i+1) for i in range(256-weight, 256))
        for count in (1, 8, 9, 24, 32, 55, bound, bound+1):
            rejects = bytes([257-weight+index]) * count
            stream = rng.randbytes(8) + chosen[:index] + rejects + chosen[index:]
            programmable(stream[:136].ljust(136, b"\xff"), count > bound)
    for j in range(256):
        samples = bytes(min(j,i) for i in range(256-weight, 256))
        programmable(rng.randbytes(8) + samples + bytes(bound))
    for count in range(bound+1, 129):
        programmable(rng.randbytes(8) + bytes([255])*count + rng.randbytes(128-count), True)
    # Exercise every input sign byte on noncolliding draws.
    for lane in range(8):
        for byte in range(256):
            programmable((byte << (lane*8)).to_bytes(8, "little") + bytes(range(128)))
    # As in OracleStreamHelper, return an 800-byte state filled with
    # 0x01 after consuming the crafted first block. The independent
    # fixtures bind every result via the first eight SHA-256 bytes.
    code = bytes.fromhex("61032036146012576088601f5f3960885ff35b61032060a75f396103205ff3")
    assert len(code) == 31
    fixtures = json.loads((oracle_dir / f"sib_stream{level}.json").read_text())
    blocks = bytes.fromhex(fixtures["block"][2:])
    digests = bytes.fromhex(fixtures["digest"][2:])
    crafted = fixtures["cases"]
    assert len(blocks) == 136*crafted and len(digests) == 8*crafted
    refills = 0
    for i in range(crafted):
        stream = blocks[136*i:136*i+136] + bytes([1])*800
        evm.insert_account_info(address(12345), pyrevm.AccountInfo(code=code + stream))
        refill = sample(stream, weight)[1] > 136
        refills += refill
        assert verify(bytes(challenge), stream, refill) == digests[8*i:8*i+8]
    # Force two exhausted rate blocks and read a nonuniform
    # third block. State lane 24 is a counter. The absorb and second
    # permutations return all ones with a counter in the unused tail.
    # The third permutation supplies 17 little-endian lanes. This also
    # checks that a second refill preserves the displaced coefficients.
    prefix = bytes.fromhex("610320361460135760886100005f3960885ff35b")
    assert prefix[19] == 0x5b
    body = bytes.fromhex("6103003560010180600390031561000057")
    repeat = bytes.fromhex("610300526102206100005f396103205ff3")
    finish = bytes.fromhex("5b506102206100005f396103205ff3")
    jump = len(prefix) + len(body) + len(repeat)
    start = jump + len(finish)
    ptr = lambda v: v.to_bytes(2, "big")
    code = (prefix[:11] + ptr(start) + prefix[13:] + body[:-3] + ptr(jump) + body[-1:]
            + repeat[:8] + ptr(start + 136) + repeat[10:]
            + finish[:6] + ptr(start + 136 + 544) + finish[8:])
    assert len(code) == start and code[jump] == 0x5b
    for accepted in (0, 1, weight//2, weight-2):
        draws = bytes(rng.randrange(256-weight) for _ in range(accepted))
        first = rng.randbytes(8) + draws + b"\xff"*(128-accepted)
        third = bytes(rng.randrange(256-weight) for _ in range(136))
        lanes = b"".join(bytes(24) + third[k:k+8][::-1] for k in range(0,136,8))
        image = code + first + bytes([255])*544 + lanes
        evm.insert_account_info(address(12345), pyrevm.AccountInfo(code=image))
        verify(bytes(challenge), first + bytes([255])*136 + third, True)
    print(f"ML-DSA-{level}: 4 multi-block refills matched")
    print(f"ML-DSA-{level}: {cases} SHAKE and {crafted} crafted stream fixtures ({refills} refills)")
    print(f"ML-DSA-{level}: 4096 SHAKE256 cases, {(weight-1)*8} rejection runs "
          f"(including {weight-1} refills), 256 collisions, {weight} additional refills, "
          "2048 sign projections, dirty scratch and guard checked")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    host = harness()
    test(44, 39, 32, host)
    test(65, 49, 48, host)
    test(87, 60, 64, host)
