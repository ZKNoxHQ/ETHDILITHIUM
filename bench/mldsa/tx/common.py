# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""Shared pieces of the whole-transaction bench: addresses, artifacts, inputs."""
import json
from pathlib import Path

from eth_abi import encode
from eth_utils import keccak

ROOT = Path(__file__).resolve().parents[3]
SENDER = "0x" + "5e" * 20
PROXY = "0x" + format(0x1967, "040x")
SLOT = int.from_bytes(keccak(text="eip1967.proxy.implementation"), "big") - 1
# Minimal ERC-1967 forwarding fixture of bench/mldsa/warm65.py.
PROXY_CODE = (bytes.fromhex("365f5f375f5f365f7f") + SLOT.to_bytes(32, "big")
              + bytes.fromhex("545af43d5f5f3e6036573d5ffd5b3d5ff3"))

LEVELS = {
    44: dict(k=4, l=4, sig=2420, pk=1312, key=21216, contract="ZKNOX_dilithium"),
    65: dict(k=6, l=5, sig=3309, pk=1952, key=38112, contract="ZKNOX_dilithium65"),
    87: dict(k=8, l=7, sig=4627, pk=2592, key=67680, contract="ZKNOX_dilithium87"),
}
WALLET_SELECTOR = keccak(text="verify(bytes,bytes32,bytes)")[:4]
ACCEPT = WALLET_SELECTOR + bytes(28)
REJECT = b"\xff" * 4 + bytes(28)


def unhex(x):
    return bytes.fromhex(x.removeprefix("0x"))


def create_address(sender, nonce):
    """Address of the contract created by `sender` at `nonce` (RLP of [address, nonce])."""
    s = unhex(sender)
    if nonce == 0:
        n = b"\x80"
    elif nonce < 0x80:
        n = bytes([nonce])
    else:
        body = nonce.to_bytes((nonce.bit_length() + 7) // 8, "big")
        n = bytes([0x80 + len(body)]) + body
    payload = b"\x94" + s + n
    return "0x" + keccak(bytes([0xC0 + len(payload)]) + payload)[-20:].hex()


def artifact(name, source=None):
    path = ROOT / "out" / f"{source or name}.sol" / f"{name}.json"
    j = json.loads(path.read_text())
    return unhex(j["bytecode"]["object"]), unhex(j["deployedBytecode"]["object"])


def helper_init():
    """Creation code of the latest Keccak-f[1600] helper (test/f1600_65.hex)."""
    return unhex((ROOT / "test" / "f1600_65_init.hex").read_text().strip())


def inputs(level):
    """The 100 KAT keys with their signed 32-byte digests (node bench/mldsa/wallet_all.mjs)."""
    folder = ROOT / "out" / "inputs" / str(level)
    vectors = json.loads((folder / f"mldsa{level}_vectors.json").read_text())["vectors"]
    wallet = json.loads((folder / f"wallet{level}.json").read_text())
    assert len(vectors) == len(wallet) == 100
    rows = []
    for v, w in zip(vectors, wallet):
        assert v["tcId"] == w["count"]
        rows.append(dict(pk=unhex(v["pk"]), blob=unhex(v["blob"]), digest=unhex(w["hash"]), sig=unhex(w["sig"])))
    return rows


def wallet_call(blob, digest, sig):
    return WALLET_SELECTOR + encode(["bytes", "bytes32", "bytes"], [blob, digest, sig])
