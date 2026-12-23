#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""ML-DSA-44 and ML-DSA-87 key-specific slabs (DFQ44X2, DFQ44G2, DFQ87X2, DFQ87G2).

The arithmetic of slab/gen.py (ML-DSA-65) for the two other levels. A key
contract evaluates consecutive quartets of the matrix for all the rows: the
Z words of a quartet are loaded once and shared by the rows, and so are the
three multipliers of the two inverse layers.

Differences with 65:

  * the challenge is a lane of a Z word (the key lane holds -t1), so a
    quartet has no pair word and a row has no pair product;
  * 44: one Z word of five lanes per coefficient (four responses and the
    challenge). 87: two Z words of four lanes (responses 0-3, then responses
    4-6 and the challenge), two products per coefficient, added;
  * a key contract holds as many quartets as its code limit allows, not a
    fixed 16.

Run from bench/key-specific:  python3 slab/gen4487.py
Writes slab/slab44.json and slab/slab87.json (templates and constants for
key.mjs and tail/layout.py), slab/generated/terminal{44,87}.hex and
slab/DFQConstants{44,87}.sol (constructor constants of the Osaka terminals).
"""
import json
import sys
from pathlib import Path

from eth_utils import keccak

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import gen  # noqa: E402
from gen import Asm, Q, ORDER, KEYS, PHI, fusion, kron, windows  # noqa: E402
from gen_forward65 import opposite, scale_bounds, scaled_key, ALL, M  # noqa: E402

H = 192                       # an output is a MULMOD by q*2^H
MODULUS = Q << H
FIXED = 1 << H                # multiplier of output 1, for every quartet
K_BYTES = (H + 23 + 7) // 8   # 27
OUT_BASE = 32                 # a row is a free word, then one word per quartet
Z_AT = tuple(32 * ORDER.index(i) for i in range(4))   # Z words of a quartet, in the order the terminal writes them
BASE = 0
LIMIT = {"X": 24576, "G": 65536}

# width: lanes of a Z word. groups: Z words per coefficient. const: bytes of a
# matrix constant. late: a slab loads a Z word this many bytes late, which
# shifts it left. k_low, k_high: shift of the constant of a low or of a high
# coefficient of a pair. Terminal, lane of element j (j = 0 is the top lane):
# MULMOD(word << 8*load[j], K << nu, q << h[j]), shifted right by shr[j],
# stored delta[j] bytes after the Z word. contracts: quartets per key contract.
# stride: distance between two rows in the output of a contract when it is
# the same for every contract of the fork (87 on Osaka, where the tail copies
# the rows with one subroutine); otherwise 32*nq + 32.
LEVELS = {
    44: dict(K=4, L=4, width=5, groups=1, const=29, late=0, k_low=11, k_high=5,
             load=(0, 2, 2, 2, 2), nu=4, h=(196, 211, 210, 209, 208), shr=(0, 0, 0, 0, 0), record=136,
             inputs=5, contracts={"X": (22, 21, 21), "G": (64,)}, stride={}),
    87: dict(K=8, L=7, width=4, groups=2, const=22, late=7, k_low=4, k_high=0,
             load=(0, 2, 2, 2), nu=2, h=(194, 210, 209, 208), shr=(47, 0, 0, 0), record=128,
             inputs=4, contracts={"X": (11, 11, 11, 11, 10, 10), "G": (22, 21, 21)}, stride={"X": 384}),
}


def derive(level):
    c = dict(LEVELS[level], level=level)
    W = c["width"]
    lane = [49 * (W - 1 - j) for j in range(W)]                      # bit of element j in a Z word
    c["delta"] = tuple((c["h"][j] - c["shr"][j] - lane[j]) // 8 for j in range(W))
    c["gain"] = tuple(192 + 8 * c["load"][j] + c["nu"] - c["h"][j] for j in range(W))
    c["top"] = lane[0] + 8 * c["late"] + c["k_high"]                  # high dot product of a pair
    c["dot"] = (1 << 49) - 1 << c["top"]
    c["terms"] = W * c["groups"]
    c["bias"] = (Q << 26) * (1 + (1 << c["top"]))
    for j in range(W):
        assert c["h"][j] - c["shr"][j] - 8 * c["delta"][j] == lane[j] and c["gain"][j] >= 0
        if j:
            # The store of lane j stops under the residue of lane j-1 and covers
            # what that store left, down to the byte boundary under its residue.
            top = 255 - 8 * c["delta"][j]
            assert lane[j - 1] - lane[j - 1] % 8 - 1 <= top < lane[j - 1], (level, j)
        else:
            assert c["delta"][0] == 0, "the first store writes the top of the Z word"
    # Low coefficient: dot product in bits 207..255. High coefficient: at top, masked.
    assert lane[0] + 8 * c["late"] + c["k_low"] == 207 and 192 <= c["top"] and c["top"] + 50 <= 256
    assert lane[0] + 23 + max(c["k_low"], c["k_high"]) <= 8 * c["const"]
    assert 8 * c["late"] <= 256 - (lane[0] + 23), "a late load must take zero bytes from the next Z word"
    # Lanes of a pair word: a dot product has `terms` products of residues.
    dot = c["terms"] * (Q - 1) ** 2
    c["lane"] = max(2 * dot, (Q << 26) + dot)
    assert dot < Q << 26 and c["lane"] < 1 << 50
    # Per lane of a product: at most `width` products, and both groups together stay under 2^49.
    assert c["terms"] * (Q - 1) ** 2 < 1 << 49
    # Output: lo*ka stays under 2^H, every other product is a multiple of 2^H.
    assert c["lane"] * (Q - 1) < 1 << H and MODULUS < 1 << 256
    return c


def old_weights(n):
    """Weights (a, d) of the four outputs of quartet n on the unscaled pair (lo, hi)."""
    B0 = 1 << 128
    k = [0x44E62F00000000000000000000000000011F13] + [
        (kron.TW[96 + 3 * (n // 4) + i] >> (32 * (n % 4))) & (0xffffffff * (1 + B0)) for i in range(3)]

    def weights(x, high):
        u, v = x % B0, x // B0
        return (v, u) if high else ((u + B0 * v) % Q, B0 * u % Q)

    old = [weights(x, i % 2) for i, x in enumerate(k)]
    assert old[0] == (1, 1)
    return old


def factors(c, n):
    """Pair scales and multipliers of quartet n.

    An output is MULMOD(X, k, q*2^H) for X = S or D, with X = lo + hi*2^top
    and k = ka + kc*2^H. lo*ka stays below 2^H; lo*kc*2^H and both products
    of hi are multiples of 2^H. The result is
        lo*ka + 2^H * ((kc*lo + (ka*2^(top-H) + kc*2^top)*hi) mod q):
    five zero bytes and the residue when stored at the first byte of an
    8-byte lane. Scaling lo by a1 and hi by d1/2^top gives output 1 the
    multiplier 2^H for every quartet.
    """
    top = c["top"]
    inv = lambda x: pow(x, -1, Q)
    old = old_weights(n)
    scale = (old[1][0], old[1][1] * inv(pow(2, top, Q)) % Q)
    out = []
    for a, d in old:
        wl, wh = a * inv(scale[0]) % Q, d * inv(scale[1]) % Q
        kc = wl
        ka = (wh - wl * pow(2, top, Q)) * inv(pow(2, top - H, Q)) % Q
        assert (ka * pow(2, top - H, Q) + kc * pow(2, top, Q)) % Q == wh
        out.append(ka + (kc << H))
    assert out[1] == FIXED
    return scale, out


def check_keys(c):
    """The multipliers of gen.KEYS against the lanes of this level."""
    for n in range(64):
        bound = scale_bounds(n)[1]
        b, cc = fusion.TW[16 + n] & M, (fusion.TW[16 + n] >> 32) & M
        assert bound <= 1 << (64 - 8 * max(c["load"])), "a shifted lane leaves the word"
        for (index, K, phi), key in zip(KEYS[n], (opposite(b), opposite(cc), b, cc)):
            old = scaled_key(key, n)
            k, phi2, low = gen.multiplier([((old << (64 * i)) & ALL) % Q for i in range(4)], bound)
            assert (sum(x << (64 * m) for m, x in enumerate(k)), phi2) == (K, phi)
            for j in range(c["width"]):
                edge = 192 + 8 * c["load"][j] + c["nu"]
                assert c["h"][j] <= edge, "a counted product is not a multiple of the modulus"
                need = (49 * (c["width"] - 1 - j)) % 8
                assert (low << (8 * c["load"][j] + c["nu"])) < 1 << (c["h"][j] - need), (n, index, j)


def terminal(level):
    """Terminal of a level: `inputs` forward outputs of 2,048 bytes in, 256 Z words out.

    44: four responses and the challenge in, one call. 87: four forward
    outputs per call, two calls (responses 4-6 and the challenge, then
    responses 0-3), each returns the 256 Z words of its group.

    A lane is MULMOD(word, K, q*2^h) and one MSTORE, as in gen.terminal: the
    residue comes out at bit h, the store puts it on its lane, the next
    store overwrites what the products below left. The four-lane words of 87
    have their top lane at bit 147, which no modulus reaches: that lane is
    shifted right by 47 bits before its store, which writes the whole word.
    The last lane of a Z word leaves 26 bytes behind the word, where the
    next Z word is written (after the last one: memory that is not returned).

    Stack: the moduli at the bottom. A quartet adds the last K and the
    input words (element 0 on top). The last lane of each of the first three
    outputs consumes their K, and the last output consumes the rest.

    Returns the code, the constructor seed of the Osaka layout and its
    constants (see gen.terminal).
    """
    c = derive(level)
    check_keys(c)
    W, NU, RECORD = c["width"], c["nu"], c["record"]
    assert W == c["inputs"]
    e = Asm()
    for j in reversed(range(W)):
        e.reg(f"m{j}", Q << c["h"][j])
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

    def put(n, index, j, start, first):
        if c["shr"][j]:
            e.push(c["shr"][j]); e.op(0x1C)
        offset(BASE + RECORD * n + Z_AT[index] + c["delta"][j], RECORD, start, first)
        e.op(0x52)

    for n in range(64):
        start, base, first = len(e.code), e.h, n == 0
        keys = KEYS[n]
        assert [index for index, _, _ in keys] == list(ORDER)
        key(keys[3][1], start, first)
        e.slot("last")
        for j in reversed(range(W)):
            offset(j * 2048 + 32 * n + c["load"][j], 32, start, first)
            e.op(0x35)
            e.slot(f"w{j}")
        for index, K, _ in keys[:3]:
            key(K, start, first)
            e.slot("k")
            for j in range(W):
                e.dup(f"m{j}")
                if j == W - 1:
                    e.swap(1)             # [k m] -> [m k]: the last lane consumes k
                    e.dup(f"w{j}")
                else:
                    e.dup(f"w{j}"); e.dup("k")
                e.mulmod()
                put(n, index, j, start, first)
        index = keys[3][0]
        for j in range(W):
            assert e.regs[f"w{j}"] == e.h - 1
            e.dup(f"m{j}")
            if j == W - 1:
                assert e.regs["last"] == e.h - 3
                e.swap(2)                 # [last w m] -> [m w last]
            else:
                e.swap(1); e.dup("last")
            e.mulmod()
            put(n, index, j, start, first)
        assert e.h == base == W
        if first:
            chunk = len(e.code) - start
        assert len(e.code) - start == chunk
    e.push(64 * RECORD, 2)
    e.push(BASE, 1)
    e.op(0xF3)
    assert len(e.code) == prefix + 64 * chunk + 6
    assert roots[0] == 1 and roots[2] - roots[1] == roots[3] - roots[2]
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
            assert word & (restored >> (8 - NU)) == 0
            block[off:off + 32] = (word | (restored >> (8 - NU))).to_bytes(32, "big")
        assert block == e.code[prefix + n * chunk:prefix + (n + 1) * chunk], n
    seed = (bytes(e.code[:prefix]) + bytes(template) + bytes(e.code[-6:])
            + b"".join(at.to_bytes(2, "big") + inc.to_bytes(32, "big") for at, inc in table)
            + bytes(records) + bytes(18))
    params = dict(JOIN_PREFIX=prefix, JOIN_CHUNK=chunk, JOIN_FIRST=roots[1], JOIN_STEP=roots[2] - roots[1],
                  JOIN_WINDOWS=len(table), JOIN_SHIFT=8 - NU)
    return bytes(e.code), seed, params


def z_offset(c, m, i, g):
    """Calldata offset of the Z word of coefficient 4m+i, group g, in a key contract.

    44: the contract receives its own records. 87: it receives the Z words of
    group 0 from its first quartet on, up to the end of its own words of
    group 1, 8,192 bytes further."""
    return (c["record"] * m + Z_AT[i]) + (8192 * g if c["groups"] > 1 else 0) + c["late"]


def strides(c, fork):
    """(quartets, distance between rows) of every key contract of a fork."""
    return [(nq, c["stride"].get(fork, 32 * nq + 32)) for nq in c["contracts"][fork]]


def slab(level, nq, stride=None):
    """Template of a key contract of nq quartets.

    Stack per quartet, bottom to top:
        modulus k0 dot k2 k1 bias k3, then the Z words.
    The values are not popped. The next quartet copies modulus, dot, k1 (the
    fixed multiplier) and bias from the quartet below with one DUP each; the
    first quartet pushes them. Every value stays within 16 slots of the
    instruction that reads it.

    A row and quartet: for each pair, the high coefficient (its dot product
    masked where the product leaves it), then the low one (shifted right by
    207 bits and added). S = P1 + P0 and D = P0 - P1 + bias; two outputs of
    D, then two of S, each one MULMOD and one MSTORE (see factors). Rows are
    `stride` bytes apart, 32*nq + 32 unless told otherwise: a free word, then
    one word per quartet. The free word takes what the last store of the row
    above writes after its lane.
    """
    c = derive(level)
    K, G = c["K"], c["groups"]
    e = Asm()
    chained = dict(modulus=MODULUS, dot=c["dot"], bias=c["bias"], k1=FIXED)
    frame = 7 + 4 * G
    stride = stride or 32 * nq + 32
    assert stride >= 32 * nq + 32
    for m in range(nq):
        base = e.h

        def constant(name):
            if base:
                assert e.h - e.regs[name] == frame
                e.dup(name)
            else:
                e.push(chained[name])
            e.slot(name)

        constant("modulus")
        e.hole(K_BYTES, "k", m, 0); e.slot("k0")
        constant("dot")
        e.hole(K_BYTES, "k", m, 2); e.slot("k2")
        constant("k1")
        constant("bias")
        e.hole(K_BYTES, "k", m, 3); e.slot("k3")
        for i in (3, 2, 1, 0):
            for g in reversed(range(G)):
                e.push(z_offset(c, m, i, g), 2); e.op(0x35); e.slot(f"Z{i}{g}")
        live = e.h
        assert live == base + frame
        for r in range(K):
            word = OUT_BASE + stride * r + 32 * m

            def dot(i):
                for g in range(G):
                    e.hole(c["const"], "a", r, m, i, g)
                    e.dup(f"Z{i}{g}")
                    e.op(2)
                    if g:
                        e.op(1)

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
                dot(odd + 2)
                e.dup("dot"); e.op(0x16)
                dot(odd)
                e.push(207); e.op(0x1C, 1)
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
    e.push(stride * (K - 1) + 32 * nq, 2); e.push(OUT_BASE); e.op(0xF3)
    return bytes(e.code), e.patches


def ktable(c):
    """Multipliers by quartet: k0, k2, k3."""
    return [[format(factors(c, n)[1][i], "0%dx" % (2 * K_BYTES)) for i in (0, 2, 3)] for n in range(64)]


def scales(c):
    """Factor of every key constant of coefficient k: the pair scale of its
    quartet and the inverse of the factor phi that the terminal leaves in the
    lanes of that coefficient. Lane j of a constant also loses 2^gain[j]."""
    pair = [x for n in range(64) for x in factors(c, n)[0] for _ in range(2)]
    return [pair[k] * pow(PHI[k], -1, Q) % Q for k in range(256)]


def lanes(c):
    return [pow(2, -g, Q) for g in c["gain"]]


def constant(c, table, row, i, g):
    """Matrix constant of (row, coefficient i, group g), without its shift.

    table[poly][i]: residue of coefficient i of polynomial poly, in the order
    of the key blobs: A[row][col] at L*row + col, t1[row] at K*L + row. Lane j
    of the constant is column g*width + j; column L is -t1."""
    K, L, W = c["K"], c["L"], c["width"]
    f, lane = scales(c)[i], lanes(c)
    out = 0
    for j in range(W):
        col = g * W + j
        x = table[K * L + row][i] if col == L else table[L * row + col][i]
        assert 0 <= x < Q
        out |= ((Q - x if col == L else x) * f * lane[j] % Q) << (49 * j)
    return out


def fill(level, nq, first, table, shape):
    """Reference filler, mirrored by slab/key4487.mjs: the contract whose first quartet is `first`."""
    c = derive(level)
    tpl, patches = shape
    kt = ktable(c)
    code = bytearray(tpl)
    for dst, size, kind, *arg in patches:
        if kind == "k":
            m, which = arg
            data = bytes.fromhex(kt[first + m][{0: 0, 2: 1, 3: 2}[which]])
        else:
            r, m, i, g = arg
            x = constant(c, table, r, 4 * (first + m) + i, g)
            data = (x << (c["k_high"] if i >= 2 else c["k_low"])).to_bytes(size, "big")
        assert len(data) == size
        code[dst:dst + size] = data
    return bytes(code)


def main():
    out = ROOT / "slab/generated"
    out.mkdir(exist_ok=True)
    for level in (44, 87):
        c = derive(level)
        code, seed, params = terminal(level)
        (out / f"terminal{level}.hex").write_text(code.hex() + "\n")
        shapes, forks = {}, {}
        for fork, counts in c["contracts"].items():
            assert sum(counts) == 64
            forks[fork] = [[nq, stride, f"{nq}@{stride}"] for nq, stride in strides(c, fork)]
            for nq, stride, name in forks[fork]:
                if name not in shapes:
                    tpl, patches = slab(level, nq, stride)
                    shapes[name] = dict(template=tpl.hex(), patches=patches, size=len(tpl), quartets=nq, stride=stride)
            # The root carries the other addresses and tr after its code.
            assert shapes[forks[fork][0][2]]["size"] + 32 * (len(counts) - 1) + 64 <= LIMIT[fork], (level, fork)
            assert all(shapes[name]["size"] <= LIMIT[fork] for _, _, name in forks[fork])
        (ROOT / f"slab/slab{level}.json").write_text(json.dumps(dict(
            level=level, rows=c["K"], columns=c["L"], width=c["width"], groups=c["groups"], const=c["const"],
            late=c["late"], kshift=c["k_low"], khigh=c["k_high"], record=c["record"], out=OUT_BASE, z_at=Z_AT,
            scales=scales(c), lanes=lanes(c), ktable=ktable(c), contracts=forks, shapes=shapes)) + "\n")
        lines = [
            "// SPDX-License-Identifier: MIT",
            "// Generated by slab/gen4487.py.",
            "pragma solidity ^0.8.25;",
        ]
        for key, value in params.items():
            lines.append(f"uint256 constant Q{level}_{key} = {value};")
        lines += [
            f"uint256 constant Q{level}_JOIN_SIZE = {len(code)};",
            f"bytes32 constant Q{level}_JOIN_HASH = 0x{keccak(code).hex()};",
            f'bytes constant Q{level}_JOIN_PACKED =\n    hex"{seed.hex()}";',
        ]
        (ROOT / f"slab/DFQConstants{level}.sol").write_text("\n".join(lines) + "\n")
        print(level, "terminal", len(code), keccak(code).hex(), "seed", len(seed), params)
        print(level, "slabs", {k: s["size"] for k, s in shapes.items()}, "holes", {k: len(s["patches"]) for k, s in shapes.items()})


if __name__ == "__main__":
    main()
