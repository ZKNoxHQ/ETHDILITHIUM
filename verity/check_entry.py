#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare the inlined public checks and result encoding with ABI words."""
import re
from random import Random

from eth_utils import keccak
from check_v10_words import GEN, compile_yul, install


def word(value):
    return value.to_bytes(32, "big")


def snippet(level, key):
    suffix = "" if level == 44 else str(level)
    source = (GEN.parents[1] / "src" / f"ZKNOX_dilithium{suffix}.sol").read_text()
    block = source.split("// BEGIN VERITY " + key.upper())[1].split("// END VERITY " + key.upper())[0]
    name = f"{key}{level}" if key == "requireKey" else key
    tokens = re.compile(r"\w+|[^\s\w]").findall
    assert tokens(block) == tokens((GEN / (name + ".yul")).read_text())
    return block


def test(level, count):
    rng = Random(level)
    selector = keccak(text="verify(bytes,bytes32,bytes)")[:4]
    dirty = "mstore(0,not(0)) mstore(32,not(0)) let accepted := calldataload(0) "
    wallet = install(compile_yul(dirty + "let selector := calldataload(32) " + snippet(level, "walletReply")))
    fips = install(compile_yul(dirty + snippet(level, "fipsReply")))
    for flag in [0, 1, 2, 1 << 255, (1 << 256)-1] + [rng.getrandbits(256) for _ in range(128)]:
        data = word(flag) + rng.randbytes(28) + selector
        assert wallet(data) == (selector if flag else b"\xff"*4) + bytes(28)
        assert fips(data) == word(int(bool(flag)))

    error = keccak(text="BadPubKeyBlob()")[:4].hex()
    body = snippet(level, "requireKey").replace("pk.offset", "calldataload(0)")
    check = install(compile_yul(f"let errBadPubKeyBlob := 0x{error}\n" + body + "\nreturn(0,0)"))

    def reject(data):
        try:
            check(bytes(data))
        except RuntimeError as err:
            assert error in str(err).lower(), err
        else:
            raise AssertionError("corrupt header passed")

    for start in (100, 132, 164):
        data = bytearray(rng.randbytes(start + count*1056 + 96))
        data[:32] = word(start)
        for j in range(count+1):
            p = start + 1056*j
            data[p:p+32] = word(32 if j < count else 64)
        assert check(bytes(data)) == b""
        for j in range(count+1):
            for bit in range(256):
                pos = start + 1056*j + bit//8
                data[pos] ^= 1 << (bit%8)
                reject(data)
                data[pos] ^= 1 << (bit%8)
        data[start] ^= 1
        data[start + 1056*(count//2)] ^= 1
        reject(data)
    print(f"ML-DSA-{level} passed 266 ABI words, three key layouts and {3*((count+1)*256+1)} malformed headers")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    for args in [(44, 20), (65, 36), (87, 64)]:
        test(*args)
