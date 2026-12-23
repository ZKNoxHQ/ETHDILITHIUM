#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""ML-DSA-65 key-specific slabs (DFQ65X2, DFQ65G2).

A slab evaluates 16 consecutive quartets of the matrix for all six rows.
The six inputs of a quartet (four packed Z words, two challenge pairs) are
loaded once and shared by the six rows. DFQ65X2 (Osaka) has one slab per key
contract, four contracts. DFQ65G2 (Bogota profile) has two slabs per
contract, two contracts. The hosts, the tail and the linker are those of
tail/: tail/build.py builds both from the files written here.

Run from bench/key-specific:  python3 slab/gen.py
Writes slab/slab.json (templates and constants for key.mjs and for
tail/layout.py), slab/generated/terminal.hex and slab/DFQConstants.sol (the
constructor constants of the Osaka terminal).
"""
import importlib.util
import json
import sys
from pathlib import Path

from eth_utils import keccak

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "pythonref/ntt_mont"))


def _load(name, path):
    spec = importlib.util.spec_from_file_location(name, ROOT / path)
    mod = importlib.util.module_from_spec(spec)
    sys.modules[name] = mod
    spec.loader.exec_module(mod)
    return mod


# kronecker/ and fusion/ both ship a module called generate. precompose
# imports the former by that name. Load the latter under its own name.
kron = _load("generate", "kronecker/generate.py")
sys.path.insert(0, str(ROOT / "kronecker"))
import precompose as pre  # noqa: E402

fusion = _load("fusion_generate", "fusion/generate.py")
from gen_forward65 import opposite, scaled_key, M  # noqa: E402
from pack_kernel import pack_creation  # noqa: E402

Q = 8380417
B = 1 << 128
ROWS, QUARTETS, SLABS = 6, 16, 4
WIDE = 2                     # slabs per key contract under the 65,536-byte limit
RECORD = 204                 # bytes per quartet in the terminal output
REGION = QUARTETS * RECORD   # 3264 bytes of terminal output per slab
STRIDE = 544                 # row pitch of a slab's output
OUT_BASE = 32                # a row is a free word, then its 16 words
OUT_SIZE = STRIDE * (ROWS - 1) + 32 * QUARTETS  # return(32, 3232)
# Offsets of a quartet's six inputs inside its record. A pair word holds
# c[4n+odd] at bit 0 and c[4n+odd+2] at bit HI, and nothing else.
PAIR_AT = (0, 128)
Z_AT = (96, 32, 160, 64)     # packed Z word of coefficient 4n+i
HI = 80                      # bit of the second challenge lane and of the cross terms
TOP = 2 * HI                 # bit of the second lane of a pair product
# Terminal stores of the four challenge lanes, by output index. The low lane
# is stored first. The high lane then lands HI/8 bytes lower and only clears
# bytes that are rewritten later (Z0, or the record below).
C_STORE = {1: PAIR_AT[1], 3: PAIR_AT[1] - HI // 8, 0: PAIR_AT[0], 2: PAIR_AT[0] - HI // 8}
BASE = 32                    # terminal memory offset of record 0
# The packed Z word keeps response j at bit 49*(4-j). The slab constants carry
# the factor 2^11 that DF kept in Z, so the last lane needs no shift.
Z_LOW = 0
K_SHIFT = 11 - Z_LOW
EVM = kron.EVM
# A slab overwrites its own records. Its last lane ends before the next slab's
# records. The free word in front of each row takes the zero bytes of the
# first lane stores of that row.
assert REGION == OUT_BASE + OUT_SIZE and STRIDE == OUT_BASE + 32 * QUARTETS
assert max(PAIR_AT) + 32 <= RECORD


def terminal():
    """fusion/generate.py::_terminal with a quartet-major output.

    Same instructions and the same constructor template. Only the store
    offsets change: record n holds its four Z words, then both challenge
    pairs, so that a slab reads one contiguous slice of 16 records.
    """
    e = EVM()
    shifts = [Z_LOW + 49 * (4 - i) for i in range(5)]
    records = bytearray()
    TW = fusion.TW
    for n in reversed(range(64)):
        start = len(e.code)
        base = e.h
        for j in range(5):
            e.push(j * 2048 + n * 32, 2)
            e.op(0x35)
        e.reg("q", Q)
        e.push(5 * 2048 + n * 32, 2)
        e.op(0x35)
        b, c = TW[16 + n] & M, (TW[16 + n] >> 32) & M
        offsets = []
        for index, key in ((1, opposite(b)), (3, opposite(c)), (0, b), (2, c)):
            last = index == 2
            if not last:
                e.dup("q")
            root = e.h
            offsets.append(len(e.code) + 1 - start)
            scaled = scaled_key(key, n)
            e.push(scaled, 27)
            k = scaled.to_bytes(27, "big")
            rec = k[:3] + k[16:19] + bytes(2) + k[8:11] + k[24:27]
            assert ((int.from_bytes(rec, "big") * (((1 << 104) + 1) << 40)) & (fusion.M23 << 40)) == scaled << 40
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
            e.push(BASE + RECORD * n + Z_AT[index], 2)
            e.op(0x52)
            if not last:
                e.dup(e.h - (base + 6))
            e.op(2, 6)
            e.push(BASE + RECORD * n + C_STORE[index], 2)
            e.op(0x52)
            assert e.h == base + (5 if last else 7)
        assert e.h == 5 * (64 - n) and e.h + 14 < 1024
        if n == 63:
            chunk = len(e.code) - start
            first = offsets[0]
            step = offsets[1] - first
        assert len(e.code) - start == chunk
        assert offsets == [first, first + step, first + 2 * step, first + 3 * step - 1]
    e.push(64 * RECORD, 2)
    e.push(BASE, 1)  # six-byte tail, as in the DF constructor template
    e.op(0xF3)
    tail = len(e.code) - (start + chunk)
    assert tail == 6
    template = e.code[start:]
    for off in offsets:
        template[off:off + 27] = bytes(27)
    inc = sum(32 << (8 * (32 - i - 3)) for i in (0, 4, 8, 12, 16, 24))
    reg_inc = (RECORD << 64) + (RECORD << 8)
    last_inc = (RECORD << 56) + (RECORD << 8)
    for n in range(64):
        block = template[:chunk]

        def add_word(pos, delta):
            word = int.from_bytes(block[pos:pos + 32], "big")
            block[pos:pos + 32] = (word + delta).to_bytes(32, "big")

        add_word(0, inc * n)
        for i, off in enumerate(offsets):
            r = 14 * (4 * (63 - n) + i)
            restored = (int.from_bytes(records[r:r + 14], "big") * (((1 << 104) + 1) << 40)) & (fusion.M23 << 40)
            add_word(off, restored)
            end = (offsets[i] + step - 2) if i < 3 else chunk
            add_word(end - 32, n * (reg_inc if i < 3 else last_inc))
        assert block == e.code[(63 - n) * chunk:(64 - n) * chunk]
    params = dict(JOIN_CHUNK=chunk, JOIN_STEP=step, JOIN_FIRST=first, JOIN_HEADER_INC=inc,
                  JOIN_REG_INC=reg_inc, JOIN_LAST_INC=last_inc, JOIN_TAIL=tail)
    return bytes(e.code), bytes(template + records + bytes(18)), params


class Asm(EVM):
    """EVM emitter with named stack slots and patch records."""

    def __init__(self):
        super().__init__()
        self.patches = []

    def hole(self, size, *tag):
        self.patches.append([len(self.code) + 1, size, *tag])
        self.push(0, size)

    def slot(self, name):
        self.regs[name] = self.h - 1


def key_field(n, i):
    """Byte range of the 28-byte Kronecker word of coefficient 4n+i in a row."""
    end = 31 * (4 * n + i + 1)
    return end - 28


def pair_field(n, odd):
    """Start of the 11-byte window holding -t1[4n+odd] and -t1[4n+odd+2]."""
    return 7936 + 32 * (n // 2 + 1) - 16 * (n % 2) - 4 * odd - 11


E1, E2 = 96, 176             # limbs of the three-limb multipliers


def factors(n):
    """Pair scales and twist multipliers of quartet n for the HI/TOP layout.

    precompose.factors gives the weights (a, d) of the four outputs on the
    unscaled pair (lo, hi). Scaling lo by c and hi by b/2^TOP makes output 1
    the plain residue of D. Outputs 0 and 2 read S, which still carries the
    cross terms of both challenge products in bits HI..HI+47. Their
    multipliers k0 + k1*2^E1 + k2*2^E2 give that limb the weight zero:
        lo*k0, lo*k1*2^E1, lo*k2*2^E2, J*2^HI*k0, J*2^(HI+E1)*k1 and
        hi*2^TOP*k0 stay below 2^256, every other product is a multiple of
        2^256, and k0 + k1*2^E1 = 0 modulo q.
    Output 3 reads the masked D with u + v*2^E1.
    """
    B0 = 1 << 128
    k = [0x44E62F00000000000000000000000000011F13] + [
        (kron.TW[96 + 3 * (n // 4) + i] >> (32 * (n % 4))) & (0xffffffff * (1 + B0)) for i in range(3)]

    def weights(x, high):
        u, v = x % B0, x // B0
        return (v, u) if high else ((u + B0 * v) % Q, B0 * u % Q)

    old = [weights(x, i % 2) for i, x in enumerate(k)]
    assert old[0] == (1, 1)
    c, b = old[1]
    inv = lambda x: pow(x, -1, Q)
    scale = (c, b * inv(1 << TOP) % Q)
    out = []
    for i, (a, d) in enumerate(old):
        wl, wh = a * inv(scale[0]) % Q, d * inv(scale[1]) % Q
        k0 = wh * inv(1 << TOP) % Q
        if i % 2:
            v = (wl - k0) * inv(1 << E1) % Q
            assert ((k0 + (v << E1)) % Q, (k0 << TOP) % Q) == (wl, wh)
            out.append(k0 + (v << E1))
        else:
            k1 = -k0 * inv(1 << E1) % Q
            k2 = wl * inv(1 << E2) % Q
            assert (k0 + (k1 << E1)) % Q == 0 and (k2 << E2) % Q == wl and (k0 << TOP) % Q == wh
            out.append(k0 + (k1 << E1) + (k2 << E2))
    assert out[1] == 1
    return scale, out


# Bounds behind the three-limb products. lo and hi of S are sums of two pair
# lanes, each five matrix products plus one challenge product.
LANE = 12 * (Q - 1) ** 2          # S lanes
CROSS = 4 * (Q - 1) ** 2          # cross terms of both challenge products
assert HI >= LANE.bit_length() and TOP >= HI + CROSS.bit_length() + 1
assert (LANE * (Q - 1) << E2) + (CROSS * (Q - 1) << (HI + E1)) + (LANE * (Q - 1) << TOP) + (LANE * (Q - 1) << (E1 + 1)) < 1 << 256
assert HI + E2 >= 256 and TOP + E1 >= 256 and TOP + LANE.bit_length() <= 256
assert 6 * (Q - 1) ** 2 < Q << 26 and (Q << 27) < 1 << HI
BIAS = (Q << 26) * (1 + (1 << TOP)) + (1 << (HI + 48))
KEEP = ((1 << 64) - 1) * (1 + (1 << TOP))
scales = [x for n in range(64) for x in factors(n)[0] for _ in range(2)]


def slab(units=1):
    """Template of a key contract holding `units` consecutive slabs.

    Holes are filled per key and per contract. Hole tags carry the quartet
    index inside the contract. Slab u reads records 16u..16u+15 of the input
    and writes its rows at REGION*u. Quartets go downwards inside a slab:
    the store of lane 3 clears 24 bytes of the quartet below.

    Stack per quartet, bottom to top: bias keep q k0 k2 k3 C1 C0 Z3 Z2 Z1 Z0.
    The twelve values are not popped. The next quartet makes its own, which
    costs 9 gas less than nine POPs: it copies bias, keep and q from the
    quartet below with three DUP12, the gas of three pushes for 3 bytes in
    place of 61. Only the first quartet of a contract pushes them.
    """
    e = Asm()
    for u, m in ((u, m) for u in range(units) for m in reversed(range(QUARTETS))):
        n = QUARTETS * u + m
        base = e.h
        for name, value in (("bias", BIAS), ("keep", KEEP), ("q", Q)):
            if base:
                assert e.h - e.regs[name] == 12
                e.dup(name)
            else:
                e.push(value)
            e.slot(name)
        for name, which in (("k0", 0), ("k2", 2), ("k3", 3)):
            e.hole(K_BYTES[which], "k", n, which); e.slot(name)
        for odd in (1, 0):
            e.push(RECORD * n + PAIR_AT[odd], 2); e.op(0x35); e.slot(f"C{odd}")
        for i in (3, 2, 1, 0):
            e.push(RECORD * n + Z_AT[i], 2); e.op(0x35); e.slot(f"Z{i}")
        live = e.h
        for r in range(ROWS):
            def dot(i):
                e.hole(29 if K_SHIFT else 28, "a", r, n, i)
                e.dup(f"Z{i}")
                e.op(2); e.push(207); e.op(0x1C)
            e.dup("q")
            for odd in (1, 0):
                # No mask: the cross terms stay in bits HI..HI+46 of the pair.
                e.hole(T_BYTES, "t", r, n, odd)
                e.dup(f"C{odd}")
                e.op(2)
                dot(odd + 2)
                e.push(TOP); e.op(0x1B, 1)
                dot(odd); e.op(1)
            e.dup("q"); e.dup(3); e.dup(3); e.op(1)
            for i in (0, 2, 1, 3):
                if i == 1:
                    # One mask clears the cross terms of the difference.
                    e.dup("bias"); e.op(1, 3)
                    e.dup("keep"); e.op(0x16)
                if i < 2:
                    e.dup("q"); e.dup(2)
                if i != 1:
                    e.dup(f"k{i}"); e.op(2)
                e.op(6)
                e.push(REGION * u + STRIDE * r + 32 * m + OUT_BASE - 8 * (2 * (i % 2) + i // 2), 2)
                e.op(0x52)
            assert e.h == live
        assert e.h == base + 12
    assert e.h <= 1000
    e.push(REGION * (units - 1) + OUT_SIZE, 2); e.push(OUT_BASE); e.op(0xF3)
    return bytes(e.code), e.patches


K_BYTES = {0: (E2 + 23 + 7) // 8, 2: (E2 + 23 + 7) // 8, 3: (E1 + 23 + 7) // 8}
T_BYTES = (HI + 23 + 7) // 8


def ktable():
    """Twist multipliers by quartet: k0, k2, k3."""
    out = []
    for n in range(64):
        _, k = factors(n)
        out.append([format(k[i], "0%dx" % (2 * K_BYTES[i])) for i in (0, 2, 3)])
    return out


def transform(row):
    """Apply the pair scales to one 8960-byte row of js/kronecker65.js and negate t1."""
    out = bytearray(8960)
    for i, f in enumerate(scales):
        x = int.from_bytes(row[31 * i:31 * i + 31], "big")
        y = sum((((x >> (49 * j)) & 0x7fffff) * f % Q) << (49 * j) for j in range(5))
        out[31 * i:31 * i + 31] = y.to_bytes(31, "big")
        p = 7936 + 32 * (i // 8) + 4 * (7 - i % 8)
        out[p:p + 4] = (-int.from_bytes(row[p:p + 4], "big") * f % Q).to_bytes(4, "big")
    return bytes(out)


def fill(template, patches, key, c, kt, units=1):
    """Reference filler, mirrored by slab/key.mjs. c is the contract index."""
    code = bytearray(template)
    first = QUARTETS * units * c
    for dst, size, kind, *arg in patches:
        if kind == "k":
            m, which = arg
            data = bytes.fromhex(kt[first + m][{0: 0, 2: 1, 3: 2}[which]])
        elif kind == "a":
            r, m, i = arg
            p = 8960 * r + key_field(first + m, i)
            data = (int.from_bytes(key[p:p + 28], "big") << K_SHIFT).to_bytes(size, "big")
        else:
            r, m, odd = arg
            p = 8960 * r + pair_field(first + m, odd)
            lo, hi = int.from_bytes(key[p + 8:p + 11], "big"), int.from_bytes(key[p:p + 3], "big")
            data = (lo + (hi << HI)).to_bytes(size, "big")
        assert len(data) == size
        code[dst:dst + size] = data
    return bytes(code)


def main():
    code, template, params = terminal()
    tpl, patches = slab()
    wide, wide_patches = slab(WIDE)
    kt = ktable()
    assert len(tpl) + 32 * (SLABS - 1) + 64 <= 24576, len(tpl)
    assert len(wide) + 32 * (SLABS // WIDE - 1) + 64 <= 65536, len(wide)
    out = ROOT / "slab/generated"
    out.mkdir(exist_ok=True)
    (out / "terminal.hex").write_text(code.hex() + "\n")
    (ROOT / "slab/slab.json").write_text(json.dumps(dict(
        template=tpl.hex(), patches=patches, ktable=kt, scales=scales, hi=HI,
        rows=ROWS, quartets=QUARTETS, slabs=SLABS, record=RECORD, region=REGION, kshift=K_SHIFT,
        stride=STRIDE, size=len(tpl), out=OUT_BASE, out_size=OUT_SIZE,
        wide=dict(template=wide.hex(), patches=wide_patches, size=len(wide), units=WIDE))) + "\n")
    lines = [
        "// SPDX-License-Identifier: MIT",
        "// Generated by slab/gen.py.",
        "pragma solidity ^0.8.25;",
    ]
    for key, value in params.items():
        if key != "JOIN_TAIL":
            lines.append(f"uint256 constant Q_{key} = {value};")
    lines += [
        f"uint256 constant Q_JOIN_SIZE = {len(code)};",
        f"bytes32 constant Q_JOIN_HASH = 0x{keccak(code).hex()};",
        f'bytes constant Q_JOIN_PACKED =\n    hex"{template.hex()}";',
    ]
    (ROOT / "slab/DFQConstants.sol").write_text("\n".join(lines) + "\n")
    print("terminal", len(code), keccak(code).hex(), "template", len(template), params)
    print("slab", len(tpl), "bytes,", len(patches), "holes; wide", len(wide), "bytes,", len(wide_patches), "holes")


if __name__ == "__main__":
    main()
