#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Generate the ML-DSA-65 Kronecker kernels from the V20 matrix image."""

from pathlib import Path
import argparse
import re
import sys
from eth_utils import keccak

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "pythonref/ntt_mont"))
from pack_kernel import pack_creation

Q = 8380417
Z_OFFSET = 15400 - 8192
HINT = 18480
ROW = HINT + 32
MASK = (1 << 23) - 1
V20 = bytes.fromhex((ROOT / "verity/generated/matrix65.hex").read_text())
assert (
    keccak(V20).hex()
    == "e487e2ea8b10851c559f7f4db68cd806ea56b299ef1a3275c5745e3551660bc3"
)
assert 5 * (Q - 1) ** 2 < 2**49
assert 4 * 49 + 11 + 49 == 256


class EVM:
    def __init__(self):
        self.code = bytearray()
        self.regs = {}
        self.h = 0

    def push(self, n, minbytes=0):
        size = max(minbytes, (n.bit_length() + 7) // 8)
        self.code.append(95 + size)
        self.code.extend(n.to_bytes(size, "big"))
        self.h += 1

    def op(self, *ops):
        for op in ops:
            self.code.append(op)
            self.h -= {0x35: 0, 0x52: 2, 0xF3: 2}.get(op, 1)
            assert self.h >= 0

    def reg(self, name, x):
        self.regs[name] = self.h
        self.push(x)

    def dup(self, d):
        if isinstance(d, str):
            d = self.h - self.regs[d]
        assert 1 <= d <= min(self.h, 16), d
        self.code.append(0x7F + d)
        self.h += 1

    def load(self, at):
        self.push(at)
        self.op(0x35)

    def store(self, at):
        self.push(at)
        self.op(0x52)


def transpose(width):
    # The five V20 splits are contiguous. Each pair at offset o is
    # (coef[4*n+odd] + 2^64 * coef[4*n+odd+2]) modulo 2^128.
    # An 8-byte prefix makes offset -8 readable for the very first pair.
    e = EVM()
    low = 0 if width == 16 else 11
    shifts = [low + 49 * (4 - j) for j in range(5)]
    for j in range(5):
        if shifts[j]:
            e.reg(str(j), shifts[j])
    for j in (1, 2):
        e.reg("mask" + str(j), (MASK | (MASK << 98)) << shifts[j + 2])
    start = len(e.code)
    for k in range(256):
        n, i = divmod(k, 4)

        def shifted(j):
            e.push(8 + j * 3080 + n * 48 + 24 * (i % 2) - 8 * (i // 2), 2)
            e.op(0x35)
            if shifts[j]:
                e.dup(str(j))
                e.op(0x1B)

        # Top column: the next residue can start no earlier than bit 64,
        # so even the smaller shift of 196 discards it in a 256-bit word.
        shifted(0)
        # Each pair of columns is separated by 98 bits. The V20 split
        # has zeroes in bits 98..120 for either orientation of the load.
        # This lets OR precede the mask, saving one AND per column pair.
        for j in (1, 2):
            shifted(j)
            shifted(j + 2)
            e.op(0x17)
            e.dup("mask" + str(j))
            e.op(0x16, 0x17)
        e.push(32 * k, 2)
        e.op(0x52)
        assert e.h == len(e.regs)
    step = (len(e.code) - start) // 256
    e.push(8192)
    e.push(0)
    e.op(0xF3)
    return bytes(e.code), start, step


def matrix(width):
    # Reuse the V20 quartet reduction and all its suffix (including
    # registers and inverse roots). Control flow is entirely straight line.
    e = EVM()

    def const(name):
        s = (ROOT / "src/ZKNOX_dilithium_core_dot.sol").read_text()
        return int(re.search(r"constant _" + name + r"\s*=\s*(0x[0-9a-f]+)", s)[1], 16)

    e.reg("shift", 128)
    e.reg("bias", const("DBIAS"))
    e.reg("k0", 0x44E62F00000000000000000000000000011F13)
    e.reg("q", Q)
    e.reg("keep", const("DLN02"))
    e.reg("off", const("DOFFE"))
    e.reg("pair", const("DME"))
    assert e.code == V20[:111]
    e.reg("dot", 207)
    if width == 28:
        e.reg("key", (1 << 224) - 1)
    if width == 16:
        e.reg("key", (1 << 128) - 1)
        e.reg("decomp", ((1 << 123) + 1) << 11)
        e.reg("clean", sum(MASK << (49 * j + 11) for j in range(5)))

    def dot(i):
        # The top 8 bits of a 31-byte window are shifted out by the
        # factor 2^11 in Z. A 28-byte window needs an explicit mask.
        e.load(ROW + width * (i + 1) - 32)
        if width in (16, 28):
            e.dup("key")
            e.op(0x16)
        if width == 16:
            # Expand at 0,49,98,147,196 and fuse the extra left shift by 11.
            e.dup("decomp")
            e.op(2)
            e.dup("clean")
            e.op(0x16)
        e.load(Z_OFFSET + 32 * i)
        e.op(2)
        e.dup("dot")
        e.op(0x1C)

    for n in reversed(range(64)):
        e.dup("q")
        for odd in (1, 0):
            # Preserve the challenge contribution and bias exactly.
            e.load(ROW + width * 256 + 32 * (n // 2) - 16 * (n % 2) - 4 * odd)
            e.dup("pair")
            e.op(0x16)
            e.load(15400 + n * 48 + 24 * odd)
            e.op(2)
            e.dup("off")
            e.op(3)
            e.dup("keep")
            e.op(0x16)
            dot(4 * n + odd + 2)
            e.dup("shift")
            e.op(0x1B, 1)
            dot(4 * n + odd)
            e.op(1)
        # Re-emit V20's four scalar reductions with adjusted DUP depths.
        e.dup("q")
        e.dup(3)
        e.dup(3)
        e.op(1)
        for i in [0, 2, 1, 3]:
            if i == 1:
                e.dup("bias")
                e.op(1, 3)
            if i < 2:
                e.dup("q")
                e.dup(2)
            if i == 0:
                e.dup("k0")
            else:
                value = TW[96 + 3 * (n // 4) + i - 1] >> (32 * (n % 4))
                e.push(value & (0xFFFFFFFF * (1 + (1 << 128))))
            e.op(2)
            if i % 2:
                if width == 16:
                    e.push(128)
                else:
                    e.dup("shift")
                e.op(0x1C)
            e.op(6)
            e.store(32 * n + 24 - 8 * (2 * (i % 2) + i // 2))
        assert e.h == len(e.regs)
    # Locate the start of the packed-inverse register initialization
    # before the first block mapped by matrix65.map.
    inverse = V20.index(
        b"\x7b" + (8 * Q * sum(1 << (64 * i) for i in range(4))).to_bytes(28, "big"),
        15900,
    )
    assert 16000 < inverse < 16399
    return bytes(e.code) + V20[inverse:]


t = (ROOT / "src/ZKNOX_NTT_dilithium_dot.sol").read_text()
s = re.search(r'_TW_DOT =\s*hex"([0-9a-f]+)"', t)[1]
TW = [int(s[i : i + 64], 16) for i in range(0, len(s), 64)]
assert len(TW) == 144


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--width", type=int, choices=(16, 28, 31), default=31)
    width = parser.parse_args().width
    out = [
        "// SPDX-License-Identifier: MIT",
        "// Generated by kronecker/generate.py.",
        "pragma solidity ^0.8.25;",
        f"uint256 constant KRON_WIDTH = {width};",
    ]
    out.extend(
        [
            f"uint256 constant ROW_BYTES_K = {256*width+1024};",
            f"uint256 constant KEY_BYTES_K = {6*(256*width+1024)+64};",
        ]
    )
    trans, start, step = transpose(width)
    for name, code in [("K_MATRIX", matrix(width)), ("K_TRANSPOSE", trans)]:
        assert len(code) <= 24576
        if name == "K_TRANSPOSE":
            # Encode the register header, first quartet and return.
            assert len(code) == start + 256 * step + 5
            first = start + 4 * step
            packed = code[:first] + code[-5:]
            stride = bytearray(step)
            for i in [0, 6, 12, 22, 28, step - 4]:
                assert code[start + i] == 0x61, (i, code[start : start + step].hex())
                stride[i + 2] = 128 if i == step - 4 else 48
            overlap = step - 32
            assert stride[32] == 0
            for i in range(252):
                index = start + i * step
                for off in (0, overlap):

                    def word(delta):
                        pos = index + off + delta
                        return int.from_bytes(code[pos : pos + 32], "big")

                    assert (
                        word(0) + int.from_bytes(stride[off : off + 32], "big")
                    ) % 2**256 == word(step * 4)
            out += [
                f"uint256 constant INC_A = 0x{stride[:32].hex()};",
                f"uint256 constant INC_B = 0x{stride[-32:].hex()};",
                f"uint256 constant TRANS_SEED = {first};",
                f"uint256 constant TRANS_STEP = {step};",
            ]
        else:
            packed = pack_creation(code)
        out += [
            f"uint256 constant {name}_SIZE = {len(code)};",
            f"bytes32 constant {name}_HASH = 0x{keccak(code).hex()};",
            f'bytes constant {name}_PACKED =\n    hex"{packed.hex()}";',
        ]
        print(name, len(code), "bytes, compressed", len(packed), keccak(code).hex())
    (ROOT / "src/ZKNOX_kronecker65.sol").write_text("\n".join(out) + "\n")


if __name__ == "__main__":
    main()
