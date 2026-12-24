#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Differential checks of the 44 and 87 slabs against DFX44/DFX87. Run from bench/key-specific.

1. Terminal: every lane of every Z word is the lane of the committed
   terminal (levels/generated/pack*.hex) times the factor that the key
   constants remove, and every other bit of the 32-byte words is zero.
2. Slabs: for every shape of both forks, the key contracts return, for every
   row and quartet, the word of the committed row program
   (levels/generated/row*.json) compiled from the same key table. The slabs
   read the lanes with the factors of the terminal, the rows read them
   without. All-zero and all-maximal constants and inputs come first.
3. Slabs at the bounds: every lane of every constant at q-1 and the lanes of
   each coefficient of a quartet at 0 or q-1, against an integer model of
   the two inverse layers. Its intermediate values stay below 2^256 and its
   outputs are the residues that the weights of the committed rows give.
4. Inverse: the inline inverse of tail/ with its 64 loads at the addresses
   where the tail leaves row 0 returns the bytes of the committed inverse.
5. Host: the slab phase of the tail replayed on a memory image, for both
   forks. The key contracts are called in the order and on the windows of
   tail/layout.py, their outputs are written where it puts them, the rows
   are copied as the tail copies them, and the 64 words that the inverse
   reads must be those of the committed row, for every row. The memory
   behind the Z words starts with random bytes. For 87 this covers the
   placement of the outputs over Z words that have been read. The
   assertions of the layout must also reject three wrong placements.

Needs pyrevm, which the .venv of the replay installs.
"""
import argparse
import json
import sys
from pathlib import Path
from random import Random

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import gen  # noqa: E402
import gen4487 as g  # noqa: E402
from check import runner, words  # noqa: E402
from gen_forward65 import scale_bounds  # noqa: E402

Q = gen.Q
PHI = gen.PHI


def read(path):
    return bytes.fromhex((ROOT / path).read_text())


def zword(c, values, shift=0):
    """Z word with element j at bit 49*(width-1-j) + shift."""
    W = c["width"]
    return sum(v << (49 * (W - 1 - j) + shift) for j, v in enumerate(values))


def scaled(c, k, values):
    """The lanes of coefficient k as the terminal of this level returns them."""
    return [v * PHI[k] * 2 ** c["gain"][j] % Q for j, v in enumerate(values)]


def check_terminal(level, rng, count):
    c = g.derive(level)
    W, RECORD = c["width"], c["record"]
    old, new = runner(read(f"levels/generated/pack{level}.hex")), runner(g.terminal(level)[0])
    low = 60 if W == 4 else 0
    gas = [0, 0]
    for case in range(count):
        lanes = []
        for j in range(W):
            for n in range(64):
                bound = scale_bounds(n)[1]
                lanes.append(sum((rng.randrange(bound) if case > 1 else (bound - 1) * case) << (64 * i) for i in range(4)))
        data = words(lanes)
        a, ga = old(data)
        b, gb = new(data)
        gas[0] += ga
        gas[1] += gb
        assert len(a) == 8192 and len(b) == 64 * RECORD, (len(a), len(b))
        for k in range(256):
            x = int.from_bytes(a[32 * k:32 * k + 32], "big")
            assert x % (1 << low) == 0 and x >> (low + 49 * W) == 0
            values = [(x >> (low + 49 * (W - 1 - j))) % (1 << 49) for j in range(W)]
            assert max(values) < Q
            at = RECORD * (k // 4) + g.Z_AT[k % 4]
            # The whole 32-byte word: lanes, and zeros everywhere else.
            assert b[at:at + 32] == zword(c, scaled(c, k, values)).to_bytes(32, "big"), (level, "terminal", case, k)
        # 44: the eight bytes between two records hold what the last store of a
        # record left there. No slab reads them.
        assert RECORD in (128, 136)
    print(f"{level} terminal: {count} inputs, {256 * W} lanes each. Gas {gas[0] // count} -> {gas[1] // count}")


def table(c, rng, kind):
    """Residues of the K*(L+1) polynomials of a key, in blob order."""
    return [[0 if kind == "zero" else Q - 1 if kind == "max" else rng.randrange(Q) for _ in range(256)]
            for _ in range(c["K"] * (c["L"] + 1))]


def old_row(c, tpl, tab, row):
    """The committed row program of tail/key.mjs: key4487, compiled for row `row`."""
    K, L, W = c["K"], c["L"], c["width"]
    code = bytearray.fromhex(tpl["code"])
    size = 29 if W == 5 else 22
    for at, i, grp in tpl["patches"]:
        packed = 0
        for j in reversed(range(W)):
            col = grp * W + j
            x = tab[K * L + row][i] if col == L else tab[L * row + col][i]
            packed = (packed << 49) | ((Q - x if col == L else x) * tpl["scales"][i] % Q)
        if W == 5:
            packed <<= 11
        assert code[at - 1] == 95 + size
        code[at:at + size] = packed.to_bytes(size, "big")
    return bytes(code)


NOISE = Random(0x4487A)


def slab_input(c, z, first, nq):
    """Calldata of the contract of quartets first..first+nq-1. z[g][k]: Z word of coefficient k, group g.

    Random bytes wherever the contract has no Z word of its own: the padding
    of the 44 records, and for 87 everything between its words of the first
    block and its words of the second, where the host has the words of other
    contracts or their outputs. Only the bytes that a late load takes behind
    the last word of the first block are zero, as tail/layout.py guarantees."""
    G, RECORD = c["groups"], c["record"]
    data = bytearray(NOISE.randbytes(8192 * (G - 1) + RECORD * nq))
    for grp in range(G):
        for m in range(nq):
            for i in range(4):
                at = 8192 * grp + RECORD * m + g.Z_AT[i]
                data[at:at + 32] = z[grp][4 * (first + m) + i].to_bytes(32, "big")
    if G > 1:
        data[RECORD * nq:RECORD * nq + c["late"]] = bytes(c["late"])
    return bytes(data)


def fork_shapes(level):
    """Templates of every key contract of both forks: shapes[fork] = [(quartets, distance between rows, template)]."""
    c = g.derive(level)
    return {fork: [(nq, stride, g.slab(level, nq, stride)) for nq, stride in g.strides(c, fork)] for fork in "XG"}


def run_contracts(level, shapes, z, tab=None, const=None):
    """Row words of every contract of a fork: out[row][quartet], and the gas.

    The contracts are compiled from the key table `tab` by gen4487.fill, or
    hold the constant const(row, coefficient, group) in every hole."""
    c = g.derive(level)
    K = c["K"]
    out = [[None] * 64 for _ in range(K)]
    first, gas = 0, 0
    for nq, stride, shape in shapes:
        if const is None:
            code = g.fill(level, nq, first, tab, shape)
        else:
            code = bytearray(shape[0])
            kt = g.ktable(c)
            for dst, size, kind, *arg in shape[1]:
                if kind == "k":
                    m, which = arg
                    data = bytes.fromhex(kt[first + m][{0: 0, 2: 1, 3: 2}[which]])
                else:
                    r, m, i, grp = arg
                    data = (const(r, 4 * (first + m) + i, grp) << (c["k_high"] if i >= 2 else c["k_low"])).to_bytes(size, "big")
                code[dst:dst + size] = data
            code = bytes(code)
        o, used = runner(code)(slab_input(c, z, first, nq))
        gas += used
        assert len(o) == stride * (K - 1) + 32 * nq, len(o)
        for r in range(K):
            for m in range(nq):
                out[r][first + m] = o[stride * r + 32 * m:stride * r + 32 * m + 32]
            # Between two rows: the 24 bytes that the last store of a row
            # writes after its lane (the low part of a product, which no one
            # reads), then untouched memory.
            assert r == K - 1 or o[stride * r + 32 * nq + 24:stride * (r + 1)] == bytes(stride - 32 * nq - 24), (level, r)
        first += nq
    assert first == 64
    return out, gas


def check_slabs(level, rng, count):
    c = g.derive(level)
    K, L, W, G = c["K"], c["L"], c["width"], c["groups"]
    tpl = json.loads((ROOT / f"levels/generated/row{level}.json").read_text())
    shapes = fork_shapes(level)
    low = 60 if W == 4 else 0
    gas = {"old": 0, "X": 0, "G": 0}
    for case in range(count):
        kind = ("zero", "max", "max", "random")[min(case, 3)]
        hot = case in (1, 2)
        tab = table(c, rng, kind)
        if case == 2:
            # Constants of the new contracts at q-1 in the lanes that carry no power of two: undo their scales on a table of q-1.
            sc = g.scales(c)
            tab = [[(Q - 1) * pow(sc[i], -1, Q) % Q for i in range(256)] for _ in tab]
        # zs: the lanes the slabs read. z: the same lanes without the factors of the terminal.
        zs = [[[Q - 1 if hot else 0 if kind == "zero" else rng.randrange(Q) for _ in range(W)] for _ in range(256)] for _ in range(G)]
        z = [[[v * pow(PHI[k] * 2 ** c["gain"][j], -1, Q) % Q for j, v in enumerate(zs[grp][k])] for k in range(256)] for grp in range(G)]
        data = bytearray(rng.randbytes(8192 * G))
        for grp in range(G):
            for k in range(256):
                data[8192 * grp + 32 * k:8192 * grp + 32 * k + 32] = zword(c, z[grp][k], low).to_bytes(32, "big")
        want = []
        for r in range(K):
            o, used = runner(old_row(c, tpl, tab, r))(bytes(data))
            gas["old"] += used
            assert len(o) == 2072
            want.append([o[24 + 32 * n:56 + 32 * n] for n in range(64)])
        zw = [[zword(c, zs[grp][k]) for k in range(256)] for grp in range(G)]
        for fork in "XG":
            got, used = run_contracts(level, shapes[fork], zw, tab=tab)
            gas[fork] += used
            assert got == want, (level, fork, case)
    print(f"{level} slabs: {count} keys x {K} rows x 64 quartets equal to the committed rows, both forks. "
          f"Gas {gas['old'] // count} -> {gas['X'] // count} ({len(c['contracts']['X'])} contracts), "
          f"{gas['G'] // count} ({len(c['contracts']['G'])})")


def check_bounds(level):
    """The two inverse layers of the slabs on integers, at the bounds.

    Every lane of every constant at q-1, which no key table gives (the lanes
    of a constant carry different powers of two), with the lanes of each of
    the four coefficients of a quartet at 0 or at q-1 (16 patterns: the two
    pair words at their extremes in turn), then with random lanes; then a
    random table. Every intermediate value of the model is below 2^256, and
    each output is the residue that the weights of the committed rows give
    for the four dot products."""
    c = g.derive(level)
    K, W, G = c["K"], c["width"], c["groups"]
    shapes = fork_shapes(level)
    rng = Random(level)
    tab = table(c, rng, "random")
    full = sum((Q - 1) << (49 * j) for j in range(W))
    top = c["top"]
    inv = lambda x: pow(x, -1, Q)
    cases = 0
    runs = [("max", lambda r, k, grp: full, pattern) for pattern in range(16)]
    runs += [("max", lambda r, k, grp: full, None), ("table", None, 15), ("table", None, None)]
    for label, const, pattern in runs:
        zs = [[[rng.randrange(Q) if pattern is None else (Q - 1) * (pattern >> (k % 4) & 1) for _ in range(W)] for k in range(256)] for _ in range(G)]
        zw = [[zword(c, zs[grp][k]) for k in range(256)] for grp in range(G)]
        value = const or (lambda r, k, grp: g.constant(c, tab, r, k, grp))
        for fork in "XG":
            got, _ = run_contracts(level, shapes[fork], zw, tab=tab, const=const)
            for r in range(K):
                for n in range(64):
                    scale, k = g.factors(c, n)
                    x = []
                    for i in range(4):
                        d = 0
                        for grp in range(G):
                            a = value(r, 4 * n + i, grp)
                            d += sum(((a >> (49 * j)) % (1 << 49)) * zs[grp][4 * n + i][j] for j in range(W))
                        x.append(d)
                    X = [x[odd] + (x[odd + 2] << top) for odd in (0, 1)]
                    S, D = X[1] + X[0], X[0] + c["bias"] - X[1]
                    assert 0 <= min(X) and max(X) < 1 << 256 and S < 1 << 256 and 0 < D < 1 << 256
                    word = 0
                    for i, (wa, wd) in enumerate(g.old_weights(n)):
                        v = (D if i % 2 else S) * k[i] % g.MODULUS >> g.H
                        # Weights of the committed row on the pair (lo, hi), with the scales of the pair removed.
                        lo, hi = (x[0] - x[1], x[2] - x[3]) if i % 2 else (x[0] + x[1], x[2] + x[3])
                        assert v == (wa * inv(scale[0]) * lo + wd * inv(scale[1]) * hi) % Q, (level, label, pattern, r, n, i)
                        word |= v << (64 * (2 * (i % 2) + i // 2))
                    assert int.from_bytes(got[r][n], "big") == word, (level, fork, label, pattern, r, n)
                    cases += 1
    print(f"{level} slabs: {cases} words match the integer model of the two inverse layers and its residues, constants and lanes at q-1 included, both forks")


def check_inverse(level, rng, count):
    """The inline inverse of tail/ with its 64 loads at the addresses of row 0
    in the slab area, against the committed inverse of the level. The work
    area holds random bytes where the committed kernel has the row. For 44
    the inline inverse ends with the stage of slab/pack44.py."""
    sys.path.insert(0, str(ROOT / "tail"))
    from kernels import inverse_inline, committed_inverse, return_in_memory, W1, RETURN_SLOT  # noqa: E402
    from layout import layout  # noqa: E402
    ref = runner(committed_inverse(level))
    size = W1[level]
    for fork in "XG":
        l = layout(level, fork, "slabs")
        rows = [l["ZS"] + at for at in l["slabs"]["row0"]]
        assert len(set(rows)) == 64 and min(rows) >= 2104 + 32
        pack = l.get("pack", False)
        inv = inverse_inline(level, lambda n: rows[n], pack)
        # CALLDATACOPY(0, 0, CALLDATASIZE); return address on the stack or in
        # its memory word; kernel; JUMPDEST; RETURN(0, size)
        head = bytes.fromhex("365f5f37")
        store = b"\x61" + RETURN_SLOT.to_bytes(2, "big") + b"\x52" if return_in_memory(level, pack) else b""
        ret = len(head) + 3 + len(store) + len(inv)
        new = runner(head + b"\x61" + ret.to_bytes(2, "big") + store + inv + bytes([0x5B, 0x60, size, 0x5F, 0xF3]))
        top = max(rows) + 32
        for case in range(count):
            lanes = [sum((rng.randrange(Q) if case > 1 else (Q - 1) * case) << (64 * i) for i in range(4)) for _ in range(64)]
            hint = rng.getrandbits(256) if case % 2 else 0
            x = bytearray(2104)
            x[24:2072] = words(lanes)
            x[2072:] = hint.to_bytes(32, "big")
            y = bytearray(rng.randbytes(top))
            y[2072:2104] = hint.to_bytes(32, "big")
            for n, w in enumerate(lanes):
                y[rows[n]:rows[n] + 32] = w.to_bytes(32, "big")
            (p, _), (q, _) = ref(bytes(x)), new(bytes(y))
            assert len(p) == size and p == q, ("inverse", level, fork, case)
    print(f"{level} inverse: {count} rows per fork, same w1 bytes when the inline inverse reads row 0 where the slabs return it")


def check_host(level, rng, count):
    """The slab phase of tail/tailgen.py on a memory image relative to ZS."""
    sys.path.insert(0, str(ROOT / "tail"))
    import layout as L  # noqa: E402
    c = g.derive(level)
    K, W, G, RECORD = c["K"], c["width"], c["groups"], c["record"]
    tpl = json.loads((ROOT / f"levels/generated/row{level}.json").read_text())
    low = 60 if W == 4 else 0
    rejected = 0
    for fork in "XG":
        s = L.layout(level, fork, "slabs")["slabs"]
        shapes = fork_shapes(level)[fork]
        firsts = [sum(nq for nq, _, _ in shapes[:k]) for k in range(len(shapes))]
        top = max(ret + size for _, _, _, ret, size in s["calls"])
        for _ in range(count):
            tab = table(c, rng, "random")
            zs = [[[rng.randrange(Q) for _ in range(W)] for _ in range(256)] for _ in range(G)]
            z = [[[v * pow(PHI[k] * 2 ** c["gain"][j], -1, Q) % Q for j, v in enumerate(zs[grp][k])] for k in range(256)] for grp in range(G)]
            old = bytearray(8192 * G)
            for grp in range(G):
                for k in range(256):
                    old[8192 * grp + 32 * k:8192 * grp + 32 * k + 32] = zword(c, z[grp][k], low).to_bytes(32, "big")
            want = [runner(old_row(c, tpl, tab, r))(bytes(old))[0] for r in range(K)]
            # What the terminal calls leave: the Z words, random bytes in the
            # padding of the 44 records and everywhere behind.
            mem = bytearray(rng.randbytes(max(top, RECORD * 64 * G) + 64))
            for grp in range(G):
                for k in range(256):
                    at = RECORD * 64 * grp + RECORD * (k // 4) + g.Z_AT[k % 4]
                    mem[at:at + 32] = zword(c, zs[grp][k]).to_bytes(32, "big")
            for k, arg, arg_size, ret, ret_size in s["calls"]:
                nq, _, shape = shapes[k]
                o, _ = runner(g.fill(level, nq, firsts[k], tab, shape))(bytes(mem[arg:arg + arg_size]))
                assert len(o) == ret_size, (level, fork, k)
                mem[ret:ret + ret_size] = o
            for r in range(K):
                for at, stride, size in (s["copies"] if r else ()):
                    mem[at:at + size] = mem[at + stride * r:at + stride * r + size]
                got = b"".join(bytes(mem[at:at + 32]) for at in s["row0"])
                assert got == want[r][24:2072], (level, fork, r)
        if G > 1:
            # The rules of slab_shape, each broken alone: the last output over
            # the last unread word of the contract below, the last output
            # over the end of the one before, and, where an output lies in
            # the first block, that output on the first word of its own contract.
            size = [stride * (K - 1) + 32 * nq for nq, stride, _ in shapes]
            good = L.place([128 * q for q in firsts], size)
            wrong = {"unread word": good[:-1] + [8192 + 128 * firsts[-1] - 32],
                     "other output": good[:-1] + [good[-2] + size[-2] - 32]}
            inside = [k for k in range(1, len(good)) if good[k] < 8192]
            if inside:
                wrong["zeros behind a last word"] = [128 * firsts[k] if k == inside[0] else at for k, at in enumerate(good)]
            for rule, at in wrong.items():
                keep, L.place = L.place, lambda release, size, at=at: at
                try:
                    L.slab_shape(level, fork)
                except AssertionError as e:
                    assert e.args[0][3] == rule, (level, fork, rule, e.args)
                else:
                    raise SystemExit(f"{level} {fork}: a placement that breaks the rule '{rule}' passed the assertions of the layout")
                finally:
                    L.place = keep
            rejected += len(wrong)
    print(f"{level} host: {count} keys per fork, every row read by the inverse after the calls and the copies of the tail is the committed row"
          + (f"; {rejected} wrong placements of the outputs are rejected by the layout, each for its rule" if G > 1 else ""))


def main():
    if not __debug__:
        raise SystemExit("Run without -O so assertions are enabled")
    ap = argparse.ArgumentParser()
    ap.add_argument("count", nargs="?", type=int, default=16)
    ap.add_argument("--skip-inverse", action="store_true")
    args = ap.parse_args()
    for level in (44, 87):
        rng = Random(0x4487 + level)
        check_terminal(level, rng, 4 * args.count)
        check_slabs(level, rng, args.count)
        check_bounds(level)
        if not args.skip_inverse:
            check_inverse(level, rng, 4 * args.count)
        check_host(level, rng, max(2, args.count // 4))


if __name__ == "__main__":
    main()
