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
import itertools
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
from gen_forward65 import opposite, scale_bounds, scaled_key, ALL, M  # noqa: E402
from pack_kernel import pack_creation  # noqa: E402

Q = 8380417
B = 1 << 128
ROWS, QUARTETS, SLABS = 6, 16, 4
WIDE = 2                     # slabs per key contract under the 65,536-byte limit
RECORD = 207                 # bytes per quartet in the terminal output
REGION = QUARTETS * RECORD   # 3312 bytes of terminal output per slab
STRIDE = 544                 # row pitch of a slab's output
OUT_BASE = 32                # a row is a free word, then its 16 words
OUT_SIZE = STRIDE * (ROWS - 1) + 32 * QUARTETS  # return(32, 3232)
# Offsets of a quartet's six inputs inside its record. The four Z words come
# first, in the order the terminal writes them (outputs 1, 3, 0, 2), then the
# two pairs. A pair word holds c[4n+odd] at bit 0 and c[4n+odd+2] at bit CHI,
# and nothing else.
PAIR_AT = (143, 175)
Z_AT = (64, 0, 96, 32)       # packed Z word of coefficient 4n+i
CHI = 120                    # bit of the second challenge lane in a pair word
THI = 81                     # bit of the second lane in a pair constant of t1
TOP = CHI + THI              # bit of the second lane of a pair product
# Terminal stores of the four challenge lanes, by output index. The low lane
# of a pair is stored first. The high lane then lands CHI/8 bytes lower: it
# clears the 15 bytes in front of its pair word, which hold nothing (odd
# pair) or what the last Z word left behind its window (even pair).
C_STORE = {1: PAIR_AT[1], 3: PAIR_AT[1] - CHI // 8, 0: PAIR_AT[0], 2: PAIR_AT[0] - CHI // 8}
BASE = 0                     # terminal memory offset of record 0
# The packed Z word keeps response j at bit 49*(4-j). The slab constants carry
# the factor 2^11 that DF kept in Z.
Z_LOW = 0
K_SHIFT = 11 - Z_LOW
# Terminal: a lane of a Z word is MULMOD(word, K << NU, q << Z_H[j]), stored
# Z_DELTA[j] bytes after the Z word (see terminal). The response word of lane
# j is loaded Z_LOAD[j] bytes late, which shifts it left by as many bytes.
NU = 4
Z_LOAD = (0, 2, 2, 2, 2)
Z_H = tuple(192 + 8 * s + (4 - j) for j, s in enumerate(Z_LOAD))     # 196, 211, 210, 209, 208
Z_DELTA = tuple((h - 49 * (4 - j)) // 8 for j, h in enumerate(Z_H))  # 0, 8, 14, 20, 26
Z_GAIN = tuple(192 + 8 * s + NU - h for s, h in zip(Z_LOAD, Z_H))    # lane j holds 2^j times the residue
assert Z_H == (196, 211, 210, 209, 208) and Z_DELTA == (0, 8, 14, 20, 26) and Z_GAIN == (0, 1, 2, 3, 4)
# A matrix constant times a Z word has its dot product in the top lane, bits
# 207..255. The low lane of a pair is that product shifted right by 207. The
# high lane stays where the product leaves it: its constant is shifted by
# K_HIGH instead, which puts the dot product at TOP, and one mask clears the
# lanes under it and the bits of the next lane above it.
K_HIGH = TOP - 196
DOT = (1 << 49) - 1 << TOP
assert K_HIGH >= 0 and TOP + 50 <= 256
EVM = kron.EVM
# A slab overwrites its own records. The free word in front of each row takes
# the 24 bytes that the last store of the row above writes after its lane.
assert REGION >= OUT_BASE + OUT_SIZE and STRIDE == OUT_BASE + 32 * QUARTETS
assert max(PAIR_AT) + 32 <= RECORD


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

    def mulmod(self):
        self.code.append(0x09)
        self.h -= 2

    def swap(self, d):
        """SWAPd. Registers name stack slots: the two slots trade names."""
        assert 1 <= d <= min(self.h - 1, 16)
        self.code.append(0x8F + d)
        top, low = self.h - 1, self.h - 1 - d
        for name, at in list(self.regs.items()):
            if at == top:
                self.regs[name] = low
            elif at == low:
                self.regs[name] = top



ORDER = (1, 3, 0, 2)          # outputs of a quartet, in the order the terminal computes them


def _reduced(basis):
    """Pairwise reduction of three integer vectors (enough to enumerate short ones)."""
    dot = lambda a, b: sum(x * y for x, y in zip(a, b))
    basis = [list(v) for v in basis]
    while True:
        basis.sort(key=lambda v: dot(v, v))
        changed = False
        for i in range(1, 3):
            for j in range(i):
                m = (2 * dot(basis[i], basis[j]) + dot(basis[j], basis[j])) // (2 * dot(basis[j], basis[j]))
                cand = [x - m * y for x, y in zip(basis[i], basis[j])]
                if m and dot(cand, cand) < dot(basis[i], basis[i]):
                    basis[i], changed = cand, True
        if not changed:
            return basis


def multiplier(weights, bound):
    """Limbs k0..k3 below q, a factor phi, and the bound of the products under the residue.

    With lanes l0..l3 below `bound` at 64-bit pitch and limbs at the same
    pitch, the products l_i*k_m with i+m >= 3 are multiples of 2^192 and the
    others lie below it. Modulo q*2^192 the first group gives
    sum(l_i * u_i) with u_i = sum(k_m * 2^(64*(i+m-3)) for m >= 3-i): a
    triangular system, solved for u_i = phi*weights[i]. The second group is
    what a store leaves behind the residue. phi is chosen so that k0, k1 and
    k2 are small: the vector (k0, k1, k2) runs over a lattice of determinant
    q^2, and a short vector with nonnegative coordinates keeps the second
    group below 2^(192-NU).
    """
    b64 = pow(2, 64, Q)
    k3 = weights[0]
    k2 = (weights[1] - k3 * b64) % Q
    k1 = (weights[2] - k2 * b64 - k3 * b64 ** 2) % Q
    k0 = (weights[3] - k1 * b64 - k2 * b64 ** 2 - k3 * b64 ** 3) % Q
    inv2 = pow(k2, -1, Q)
    basis = _reduced([(k0 * inv2 % Q, k1 * inv2 % Q, 1), (Q, 0, 0), (0, Q, 0)])
    best = None
    for x in itertools.product(range(-6, 7), repeat=3):
        v = [sum(c * b[i] for c, b in zip(x, basis)) for i in range(3)]
        if min(v) < 0 or not 0 < v[2] < Q or max(v) >= Q:
            continue
        low = (bound - 1) * (v[0] + ((v[0] + v[1]) << 64) + (sum(v) << 128))
        if best is None or (low, v) < best:
            best = (low, v)
    low, v = best
    phi = v[2] * inv2 % Q
    k = [phi * x % Q for x in (k0, k1, k2, k3)]
    assert k[:3] == v
    for i in range(4):
        assert sum(k[m] * pow(b64, i + m - 3, Q) for m in range(3 - i, 4)) % Q == phi * weights[i] % Q
    return k, phi, low


def terminal_keys():
    """Per quartet, in ORDER: output index, K = sum(k_m << 64m) and phi.

    The weights are those of the DF terminal: it reduces (word * key mod
    2^256) modulo q, which gives lane i the weight (key << 64i mod 2^256)
    mod q for key = scaled_key(...).
    """
    out = []
    for n in range(64):
        bound = scale_bounds(n)[1]
        b, c = fusion.TW[16 + n] & M, (fusion.TW[16 + n] >> 32) & M
        row = []
        for index, key in zip(ORDER, (opposite(b), opposite(c), b, c)):
            old = scaled_key(key, n)
            k, phi, low = multiplier([((old << (64 * i)) & ALL) % Q for i in range(4)], bound)
            # A response word is shifted by 8*Z_LOAD bits and the multiplier by NU.
            assert bound <= 1 << (64 - 8 * max(Z_LOAD)), "a shifted lane leaves the word"
            for j in range(5):
                edge = 192 + 8 * Z_LOAD[j] + NU          # first bit of the products that count
                assert Z_H[j] <= edge, "a counted product is not a multiple of the modulus"
                # Bits between the last product below and the residue: at least the
                # offset of the lane inside its byte, so that the next store covers the rest.
                assert (low << (8 * Z_LOAD[j] + NU)) < 1 << (Z_H[j] - (49 * (4 - j)) % 8), (n, index, j)
            row.append((index, sum(x << (64 * m) for m, x in enumerate(k)), phi))
        out.append(row)
    return out


KEYS = terminal_keys()
PHI = [dict((index, phi) for index, _, phi in KEYS[k // 4])[k % 4] for k in range(256)]


def windows(fields, chunk):
    """Group the two-byte offsets of a quartet into 32-byte words: (position, increment)."""
    out, rest = [], sorted(fields)
    while rest:
        at = min(rest[0][0], chunk - 32)
        inside = [f for f in rest if at <= f[0] and f[0] + 2 <= at + 32]
        assert inside and inside[0] == rest[0]
        out.append((at, sum(inc << (8 * (at + 30 - pos)) for pos, inc in inside)))
        rest = [f for f in rest if f not in inside]
    return out


def terminal():
    """Terminal of the slab layouts: 12,288 bytes of forward outputs in, 64 records out.

    A quartet has four outputs. Output `index` multiplies the five response
    words and the challenge word of the quartet by one constant K (see
    multiplier and terminal_keys).

    Z lanes. Lane j of a Z word is MULMOD(word << 8*Z_LOAD[j], K << NU,
    q << Z_H[j]): zeros, the residue in bits Z_H[j]..Z_H[j]+22, then what the
    products below left. MSTORE puts it Z_DELTA[j] bytes after the Z word,
    which places the residue at bit 49*(4-j) of that word. Lanes are stored
    from the top one down, so each store overwrites what the one before left
    under its residue, down to the last byte boundary above its own residue.
    The bits between that boundary and the residue (4-j of them) are zero by
    the bound of multiplier(). The last store leaves 26 bytes behind the Z
    word: the next Z word of the record, or the high lane of the even pair,
    is written over them. A Z word takes five MULMODs and five stores, no
    shift and no OR. Its lane j holds 2^Z_GAIN[j] * phi times the residue of
    the DF terminal; the key constants of the slabs carry the inverse.

    Challenge lanes. Same MULMOD with the first modulus, then a shift right
    by Z_H[0]: phi times the residue of the DF terminal, stored as a clean
    word where C_STORE says.

    Stack: the five moduli at the bottom. A quartet adds the first modulus,
    the last K, the challenge word and the five response words (response 0
    on top). The first three outputs copy what they use. The last output
    consumes the eight values, so the stack is back to the moduli.

    Returns the code, the constructor seed of the Osaka layout and its
    constants. The seed holds the moduli, the code of quartet 0 with empty
    multipliers, the six bytes of the RETURN, a table of 32-byte words to add
    n times to quartet n (load and store offsets), and four 14-byte records
    per quartet for the multipliers.
    """
    e = Asm()
    for j in reversed(range(5)):
        e.reg(f"m{j}", Q << Z_H[j])
    prefix = len(e.code)
    records = bytearray()
    fields, roots = [], []

    def offset(value, step, start, first):
        if first:
            fields.append((len(e.code) + 1 - start, step))
        e.push(value, 2)

    def key(K, start, first):
        if first:
            roots.append(len(e.code) + 1 - start)
        e.push(K << NU, 28)
        k = K.to_bytes(27, "big")
        rec = k[:3] + k[16:19] + bytes(2) + k[8:11] + k[24:27]
        assert ((int.from_bytes(rec, "big") * (((1 << 104) + 1) << 40)) & (fusion.M23 << 40)) == K << 40
        records.extend(rec)

    for n in range(64):
        start, base, first = len(e.code), e.h, n == 0
        keys = KEYS[n]
        assert [index for index, _, _ in keys] == list(ORDER)
        e.dup("m0")
        key(keys[3][1], start, first)
        e.slot("last")
        offset(5 * 2048 + 32 * n, 32, start, first)
        e.op(0x35)
        e.slot("c")
        for j in reversed(range(5)):
            offset(j * 2048 + 32 * n + Z_LOAD[j], 32, start, first)
            e.op(0x35)
            e.slot(f"w{j}")
        for index, K, _ in keys[:3]:
            e.dup("m0")
            key(K, start, first)
            e.slot("k")
            for j in range(5):
                e.dup(f"m{j}"); e.dup(f"w{j}"); e.dup("k")
                e.mulmod()
                offset(BASE + RECORD * n + Z_AT[index] + Z_DELTA[j], RECORD, start, first)
                e.op(0x52)
            e.dup("c")
            e.mulmod()
            e.push(Z_H[0]); e.op(0x1C)
            offset(BASE + RECORD * n + C_STORE[index], RECORD, start, first)
            e.op(0x52)
        index = keys[3][0]
        for j in range(5):
            # [.. last c w4 .. wj] -> MULMOD(last, wj, mj)
            assert e.regs[f"w{j}"] == e.h - 1
            e.dup(f"m{j}"); e.swap(1); e.dup("last")
            e.mulmod()
            offset(BASE + RECORD * n + Z_AT[index] + Z_DELTA[j], RECORD, start, first)
            e.op(0x52)
        assert e.regs["c"] == e.h - 1 and e.regs["last"] == e.h - 2
        e.mulmod()
        e.push(Z_H[0]); e.op(0x1C)
        offset(BASE + RECORD * n + C_STORE[index], RECORD, start, first)
        e.op(0x52)
        assert e.h == base == 5
        if first:
            chunk = len(e.code) - start
        assert len(e.code) - start == chunk
    e.push(64 * RECORD, 2)
    e.push(BASE, 1)
    e.op(0xF3)
    assert len(e.code) == prefix + 64 * chunk + 6
    assert roots[0] == 2 and roots[2] - roots[1] == roots[3] - roots[2]
    step = roots[2] - roots[1]
    table = windows(fields, chunk)
    template = bytearray(e.code[prefix:prefix + chunk])
    for off in roots:
        template[off:off + 28] = bytes(28)
    # The constructor, byte for byte: n times the table, then the four multipliers.
    for n in range(64):
        block = bytearray(template)
        for at, inc in table:
            word = (int.from_bytes(block[at:at + 32], "big") + n * inc) % (1 << 256)
            block[at:at + 32] = word.to_bytes(32, "big")
        for i, off in enumerate(roots):
            assert off + 32 <= chunk
            r = 14 * (4 * n + i)
            restored = (int.from_bytes(records[r:r + 14], "big") * (((1 << 104) + 1) << 40)) & (fusion.M23 << 40)
            word = int.from_bytes(block[off:off + 32], "big")
            assert word & (restored >> NU) == 0
            block[off:off + 32] = (word | (restored >> NU)).to_bytes(32, "big")
        assert block == e.code[prefix + n * chunk:prefix + (n + 1) * chunk], n
    seed = (bytes(e.code[:prefix]) + bytes(template) + bytes(e.code[-6:])
            + b"".join(at.to_bytes(2, "big") + inc.to_bytes(32, "big") for at, inc in table)
            + bytes(records) + bytes(18))
    params = dict(JOIN_PREFIX=prefix, JOIN_CHUNK=chunk, JOIN_FIRST=roots[1], JOIN_STEP=step, JOIN_WINDOWS=len(table))
    return bytes(e.code), seed, params


def key_field(n, i):
    """Byte range of the 28-byte Kronecker word of coefficient 4n+i in a row."""
    end = 31 * (4 * n + i + 1)
    return end - 28


def pair_field(n, odd):
    """Start of the 11-byte window holding -t1[4n+odd] and -t1[4n+odd+2]."""
    return 7936 + 32 * (n // 2 + 1) - 16 * (n % 2) - 4 * odd - 11


H = 192                      # an output is a MULMOD by q*2^H
EB = 112                     # middle limb of a multiplier
MODULUS = Q << H
FIXED = 1 + ((-(1 << (H - EB)) % Q) << EB) + (1 << H)  # multiplier of output 1, for every quartet


def factors(n):
    """Pair scales and multipliers of quartet n.

    precompose.factors gives the weights (a, d) of the four outputs on the
    unscaled pair (lo, hi). An output is MULMOD(X, k, q*2^H) for X = S or D,
    with X = lo + J + hi*2^TOP (J: the cross terms of both challenge
    products, a multiple of 2^THI below 2^168) and k = ka + kb*2^EB + kc*2^H:

        lo*ka, J*ka and lo*kb*2^EB stay below 2^H, and so does their sum;
        J*kb*2^EB, lo*kc*2^H and every product of hi are multiples of 2^H.

    The result is (X*k mod 2^H) + 2^H * ((kc*lo + 2^(TOP-H)*ka*hi) mod q)
    once kb*2^EB + kc*2^H = 0 modulo q, which gives J the weight zero. The
    residue sits in bits H..H+22: stored at the first byte of its 8-byte
    lane, the word puts five zero bytes and the residue in the lane, and 24
    bytes of X*k mod 2^H behind it.

    Scaling lo by a1 and hi by d1/2^(TOP-H) gives output 1 the multiplier
    FIXED for every quartet.
    """
    B0 = 1 << 128
    k = [0x44E62F00000000000000000000000000011F13] + [
        (kron.TW[96 + 3 * (n // 4) + i] >> (32 * (n % 4))) & (0xffffffff * (1 + B0)) for i in range(3)]

    def weights(x, high):
        u, v = x % B0, x // B0
        return (v, u) if high else ((u + B0 * v) % Q, B0 * u % Q)

    old = [weights(x, i % 2) for i, x in enumerate(k)]
    assert old[0] == (1, 1)
    inv = lambda x: pow(x, -1, Q)
    up = pow(2, TOP - H, Q)
    scale = (old[1][0], old[1][1] * inv(up) % Q)
    out = []
    for a, d in old:
        wl, wh = a * inv(scale[0]) % Q, d * inv(scale[1]) % Q
        ka, kc = wh * inv(up) % Q, wl
        kb = -kc * pow(2, H - EB, Q) % Q
        assert (kb << EB) % Q == -(kc << H) % Q and (kc % Q, ka * up % Q) == (wl, wh)
        out.append(ka + (kb << EB) + (kc << H))
    assert out[1] == FIXED
    return scale, out


# Bounds behind the multipliers. A lane of S is the sum of two pair lanes,
# each five matrix products plus one challenge product. A lane of D is their
# difference plus q*2^26. The cross terms of a pair are below 2^167, which D
# adds as their bias.
LANE = max(12 * (Q - 1) ** 2, (Q << 26) + 6 * (Q - 1) ** 2)
CROSS = (Q - 1) ** 2 * ((1 << THI) + (1 << CHI))
assert LANE < 1 << 50 and 6 * (Q - 1) ** 2 < Q << 26 and 50 <= THI
assert CROSS < 1 << 167 and (1 << 167) + CROSS < 1 << 168 and 2 * CROSS < 1 << 168 and 168 <= TOP
assert (LANE + (1 << 168) + (LANE << EB)) * (Q - 1) < 1 << H, "the products below 2^H carry into the residue"
assert THI + EB >= H and TOP >= H and 50 + 23 + EB <= H and MODULUS < 1 << 256
BIAS = (Q << 26) * (1 + (1 << TOP)) + (1 << 167)
# Factor of every key constant of coefficient k: the pair scale of its
# quartet, and the inverse of the factor phi that the terminal leaves in the
# Z lanes and in the challenge lane of that coefficient. Lane j of a matrix
# constant also loses the 2^Z_GAIN[j] of its Z lane.
scales = [x * pow(PHI[4 * n + i], -1, Q) % Q for n in range(64) for i, x in enumerate(y for y in factors(n)[0] for _ in range(2))]
LANES = [pow(2, -g, Q) for g in Z_GAIN]


def slab(units=1):
    """Template of a key contract holding `units` consecutive slabs.

    Holes are filled per key and per contract. Hole tags carry the quartet
    index inside the contract. Slab u reads records 16u..16u+15 of the input
    and writes its rows at REGION*u. Quartets go upwards inside a slab and
    the four lanes of a word from the top one down: every store puts 24
    bytes of a product behind its lane, over lanes that are stored later.

    Stack per quartet, bottom to top:
        modulus C1 C0 dot k2 k0 bias k1 k3 Z3 Z2 Z1 Z0.
    The thirteen values are not popped. The next quartet makes its own: it
    copies modulus, dot, bias and k1 (FIXED) from the quartet below with
    DUP13. Only the first quartet of a contract pushes them. This order
    keeps every value within 16 slots of the instruction that reads it.

    A row leaves S = P1 + P0 and D = P0 - P1 + bias as in slab 1.x. Its four
    outputs are MULMODs (see factors): two of D, then two of S.
    """
    e = Asm()
    chained = dict(modulus=MODULUS, dot=DOT, bias=BIAS, k1=FIXED)
    for u, m in ((u, m) for u in range(units) for m in range(QUARTETS)):
        n = QUARTETS * u + m
        base = e.h

        def constant(name):
            if base:
                assert e.h - e.regs[name] == 13
                e.dup(name)
            else:
                e.push(chained[name])
            e.slot(name)

        def load(name, at):
            e.push(RECORD * n + at, 2); e.op(0x35); e.slot(name)

        constant("modulus")
        load("C1", PAIR_AT[1])
        load("C0", PAIR_AT[0])
        constant("dot")
        e.hole(K_BYTES, "k", n, 2); e.slot("k2")
        e.hole(K_BYTES, "k", n, 0); e.slot("k0")
        constant("bias")
        constant("k1")
        e.hole(K_BYTES, "k", n, 3); e.slot("k3")
        for i in (3, 2, 1, 0):
            load(f"Z{i}", Z_AT[i])
        live = e.h
        assert live == base + 13
        for r in range(ROWS):
            word = REGION * u + STRIDE * r + 32 * m + OUT_BASE

            def out(i, last):
                # MULMOD(X, k, modulus) on [modulus X]; the first output of a pair keeps both.
                if not last:
                    e.dup(2); e.dup(2)
                e.dup(f"k{i}")
                e.mulmod()
                e.push(word + 8 * (3 - (2 * (i % 2) + i // 2)), 2)
                e.op(0x52)

            e.dup("modulus")
            for odd in (1, 0):
                e.hole(T_BYTES, "t", r, n, odd)
                e.dup(f"C{odd}")
                e.op(2)
                e.hole(29, "a", r, n, odd + 2)
                e.dup(f"Z{odd + 2}")
                e.op(2)
                e.dup("dot"); e.op(0x16, 1)
                e.hole(29, "a", r, n, odd)
                e.dup(f"Z{odd}")
                e.op(2); e.push(207); e.op(0x1C, 1)
            # modulus P1 P0 -> modulus P1 P0 modulus D
            e.dup(3); e.dup(3); e.dup(3)
            e.dup("bias"); e.op(1, 3)
            out(3, False)
            out(1, True)
            e.op(1)
            out(2, False)
            out(0, True)
            assert e.h == live
    assert e.h <= 1000
    e.push(REGION * (units - 1) + OUT_SIZE, 2); e.push(OUT_BASE); e.op(0xF3)
    return bytes(e.code), e.patches


K_BYTES = (H + 23 + 7) // 8
T_BYTES = (THI + 23 + 7) // 8


def ktable():
    """Multipliers by quartet: k0, k2, k3."""
    out = []
    for n in range(64):
        _, k = factors(n)
        out.append([format(k[i], "0%dx" % (2 * K_BYTES)) for i in (0, 2, 3)])
    return out


def transform(row):
    """Apply the scales to one 8960-byte row of js/kronecker65.js and negate t1."""
    out = bytearray(8960)
    for i, f in enumerate(scales):
        x = int.from_bytes(row[31 * i:31 * i + 31], "big")
        y = sum((((x >> (49 * j)) & 0x7fffff) * f * LANES[j] % Q) << (49 * j) for j in range(5))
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
            data = (int.from_bytes(key[p:p + 28], "big") << (K_HIGH if i >= 2 else K_SHIFT)).to_bytes(size, "big")
        else:
            r, m, odd = arg
            p = 8960 * r + pair_field(first + m, odd)
            lo, hi = int.from_bytes(key[p + 8:p + 11], "big"), int.from_bytes(key[p:p + 3], "big")
            data = (lo + (hi << THI)).to_bytes(size, "big")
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
        template=tpl.hex(), patches=patches, ktable=kt, scales=scales, lanes=LANES, hi=THI,
        rows=ROWS, quartets=QUARTETS, slabs=SLABS, record=RECORD, region=REGION, kshift=K_SHIFT, khigh=K_HIGH,
        stride=STRIDE, size=len(tpl), out=OUT_BASE, out_size=OUT_SIZE,
        wide=dict(template=wide.hex(), patches=wide_patches, size=len(wide), units=WIDE))) + "\n")
    lines = [
        "// SPDX-License-Identifier: MIT",
        "// Generated by slab/gen.py.",
        "pragma solidity ^0.8.25;",
    ]
    for key, value in params.items():
        lines.append(f"uint256 constant Q_{key} = {value};")
    lines += [
        f"uint256 constant Q_JOIN_SIZE = {len(code)};",
        f"bytes32 constant Q_JOIN_HASH = 0x{keccak(code).hex()};",
        f'bytes constant Q_JOIN_PACKED =\n    hex"{template.hex()}";',
    ]
    (ROOT / "slab/DFQConstants.sol").write_text("\n".join(lines) + "\n")
    print("terminal", len(code), keccak(code).hex(), "seed", len(template), params)
    print("slab", len(tpl), "bytes,", len(patches), "holes; wide", len(wide), "bytes,", len(wide_patches), "holes")


if __name__ == "__main__":
    main()
