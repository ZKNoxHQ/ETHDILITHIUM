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
Z_OFFSET = 3080
HINT = 11272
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


def front():
    """Stage input validation and forward butterflies, keeping four lanes per W."""
    from gen_fused65 import build, link

    prefix = bytes.fromhex((ROOT / "verity/generated/packed.hex").read_text())
    body = bytes.fromhex(build(3, lifted=True, defer_roots=True))
    return link(prefix, body)


def _terminal(width):
    """Emit the final transform and its constructor template together.

    The same quartet schedule is repeated 64 times. Each input W contains
    four 64-bit lanes, one W per response and one for the challenge. Each
    of the four terminal multipliers is used for all six evaluations.
    """
    from gen_forward65 import opposite, scaled_key, M

    e = EVM()
    low = 0 if width == 16 else 11
    shifts = [low + 49 * (4 - i) for i in range(5)]
    records = bytearray()
    for n in reversed(range(64)):
        start = len(e.code)
        base = e.h
        for j in range(5):
            e.push(j * 2048 + n * 32, 2)
            e.op(0x35)
        # q and Wc survive the first three projections. The fourth consumes
        # them directly. Leave dead W operands below the next quartet. The
        # EVM never observes the unused stack suffix once RETURN executes.
        e.reg("q", Q)
        e.push(5 * 2048 + n * 32, 2)
        e.op(0x35)
        b, c = TW[16 + n] & M, (TW[16 + n] >> 32) & M
        offsets = []
        for index, key, delta in (
            (1, opposite(b), 32),
            (3, opposite(c), 24),
            (0, b, 8),
            (2, c, 0),
        ):
            last = index == 2
            if not last:
                e.dup("q")
            root = e.h
            offsets.append(len(e.code) + 1 - start)
            scaled = scaled_key(key, n)
            e.push(scaled, 27)
            # Four residues in 64-bit lanes use only 23 bits each. Encode
            # 14 bytes as in the original V20 constructor for expansion.
            k = scaled.to_bytes(27, "big")
            rec = k[:3] + k[16:19] + bytes(2) + k[8:11] + k[24:27]
            assert (
                (int.from_bytes(rec, "big") * (((1 << 104) + 1) << 40)) & (M23 << 40)
            ) == scaled << 40
            records.extend(rec)
            for j in range(5):
                e.dup("q")
                e.dup(e.h - (base + j))
                e.dup(e.h - root)
                e.op(2, 6)
                if shifts[j]:
                    e.push(shifts[j])
                    e.op(0x1B)
                if j:
                    e.op(0x17)
            e.store(3088 + 32 * (4 * n + index))
            if not last:
                e.dup(e.h - (base + 6))
            e.op(2, 6)
            e.push(48 * n + delta, 2)
            e.op(0x52)
            assert e.h == base + (5 if last else 7)
        assert e.h == 5 * (64 - n) and e.h + 14 < 1024
        if n == 63:
            chunk = len(e.code) - start
            first = offsets[0]
            step = offsets[1] - first
        assert len(e.code) - start == chunk
        assert offsets == [first, first + step, first + 2 * step, first + 3 * step - 1]
    e.push(11272)
    e.push(8)
    e.op(0xF3)
    # First 28 bytes are the input loads and modulus. Offsets in later
    # quartets advance by 32 per input, 128 per Z and 48 per challenge.
    template = e.code[start:]
    for off in offsets:
        template[off : off + 27] = bytes(27)
    inc = sum(32 << (8 * (32 - i - 3)) for i in (0, 4, 8, 12, 16, 24))
    reg_inc = (128 << 64) + (48 << 8)
    last_inc = (128 << 56) + (48 << 8)
    for n in range(64):
        block = template[:chunk]

        def add_word(pos, delta):
            word = int.from_bytes(block[pos : pos + 32], "big")
            block[pos : pos + 32] = (word + delta).to_bytes(32, "big")

        add_word(0, inc * n)
        for i, off in enumerate(offsets):
            r = 14 * (4 * (63 - n) + i)
            restored = (
                int.from_bytes(records[r : r + 14], "big") * (((1 << 104) + 1) << 40)
            ) & (M23 << 40)
            add_word(off, restored)
            end = (offsets[i] + step - 2) if i < 3 else chunk
            add_word(end - 32, n * (reg_inc if i < 3 else last_inc))
        assert block == e.code[(63 - n) * chunk : (64 - n) * chunk]
    params = dict(
        JOIN_CHUNK=chunk,
        JOIN_STEP=step,
        JOIN_FIRST=first,
        JOIN_HEADER_INC=inc,
        JOIN_REG_INC=reg_inc,
        JOIN_LAST_INC=last_inc,
    )
    return bytes(e.code), bytes(template + records + bytes(18)), params


M23 = sum(((1 << 24) - 1) << (64 * i) for i in range(4))


def join(width):
    return _terminal(width)[0]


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
            e.load(n * 48 + 24 * odd)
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
    # Relocate the sole CALLDATALOAD of the row hint in the pinned tail.
    tail = V20[inverse:]
    old = bytes.fromhex("61483035")
    assert tail.count(old) == 1
    return bytes(e.code) + tail.replace(
        old, b"\x61" + HINT.to_bytes(2, "big") + b"\x35"
    )


t = (ROOT / "src/ZKNOX_NTT_dilithium_dot.sol").read_text()
s = re.search(r'_TW_DOT =\s*hex"([0-9a-f]+)"', t)[1]
TW = [int(s[i : i + 64], 16) for i in range(0, len(s), 64)]
assert len(TW) == 144


def main(output="src/ZKNOX_kronecker65.sol"):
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
    terminal, template, params = _terminal(width)
    for key, value in params.items():
        out.append(f"uint256 constant {key} = {value};")
    for name, code in [
        ("K_MATRIX", matrix(width)),
        ("K_JOIN", terminal),
        ("K_FRONT", front()),
    ]:
        assert len(code) <= 24576
        packed = template if name == "K_JOIN" else pack_creation(code)
        out += [
            f"uint256 constant {name}_SIZE = {len(code)};",
            f"bytes32 constant {name}_HASH = 0x{keccak(code).hex()};",
            f'bytes constant {name}_PACKED =\n    hex"{packed.hex()}";',
        ]
        print(name, len(code), "bytes, compressed", len(packed), keccak(code).hex())
    (ROOT / output).write_text("\n".join(out) + "\n")


if __name__ == "__main__":
    main()
