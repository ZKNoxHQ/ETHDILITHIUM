#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Differential checks of the DFQ and DFQG kernels against DF/DFX. Run from bench/key-specific.

1. Terminal: every Z lane and challenge lane is the lane of the DF terminal
   times the factor that the key constants remove (gen.PHI, gen.Z_GAIN), the
   Z and pair words are clean and nothing else is written.
2. Slabs: the key contracts return, for every row and quartet, the bytes of
   the six DF row programs built from the same public matrix. Both shapes:
   four contracts of one slab (DFQ) and two contracts of two slabs (DFQG).
3. Slabs at the bounds: all inputs at q-1 against an integer model of the two
   precomposed inverse layers (no lane may overflow, no cross term may leak).
4. Inverse: the inline inverse of tail/ with its 64 loads at the addresses of
   row 0 in the slab arena returns the bytes of the committed inverse.

Needs pyrevm, which the .venv of the replay installs.
"""
import argparse
import json
import sys
from pathlib import Path
from random import Random

import pyrevm

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import gen  # noqa: E402

Q = gen.Q
A, B = "0x" + "11" * 20, "0x" + "22" * 20


def runner(code):
    vm = pyrevm.EVM(spec_id="CANCUN")
    vm.insert_account_info(A, pyrevm.AccountInfo(code=code))

    def call(data):
        out = vm.message_call(B, A, data, gas=5_000_000, is_static=True)
        # Straight-line arithmetic, calldata and memory only: the execution
        # cost is the same in Cancun and Osaka.
        return out, vm.result.gas_used - 21_000 - 16 * len(data) + 12 * data.count(0)

    return call


def words(values):
    return b"".join(v.to_bytes(32, "big") for v in values)


def old_challenge(c):
    buf = bytearray(3080)
    for k, x in enumerate(c):
        n, i = divmod(k, 4)
        o = 48 * n + 24 * (i % 2) + 24 - 8 * (i // 2)
        buf[o:o + 8] = x.to_bytes(8, "big")
    return bytes(buf)


def records(z, c):
    """Quartet records as the terminal returns them."""
    out = bytearray(64 * gen.RECORD)
    for n in range(64):
        base = gen.RECORD * n
        for i in range(4):
            out[base + gen.Z_AT[i]:base + gen.Z_AT[i] + 32] = z[4 * n + i].to_bytes(32, "big")
        for odd in (0, 1):
            w = c[4 * n + odd] + (c[4 * n + odd + 2] << gen.CHI)
            out[base + gen.PAIR_AT[odd]:base + gen.PAIR_AT[odd] + 32] = w.to_bytes(32, "big")
    return bytes(out)


def scaled(z, c):
    """What the terminal returns for the lanes z and c of the DF terminal."""
    zs = [sum(((x >> (49 * (4 - j))) % (1 << 49)) * gen.PHI[k] * 2 ** gen.Z_GAIN[j] % Q << (49 * (4 - j)) for j in range(5))
          for k, x in enumerate(z)]
    return zs, [x * gen.PHI[k] % Q for k, x in enumerate(c)]


def plain(z, c):
    """Inverse of scaled()."""
    inv = lambda x: pow(x, -1, Q)
    zs = [sum(((x >> (49 * (4 - j))) % (1 << 49)) * inv(gen.PHI[k] * 2 ** gen.Z_GAIN[j]) % Q << (49 * (4 - j)) for j in range(5))
          for k, x in enumerate(z)]
    return zs, [x * inv(gen.PHI[k]) % Q for k, x in enumerate(c)]


def check_terminal(rng, count):
    from gen_forward65 import scale_bounds
    old, new = runner(gen.fusion.join(31)), runner(gen.terminal()[0])
    for case in range(count):
        lanes = []
        for j in range(6):
            for n in range(64):
                bound = scale_bounds(n)[1]
                lanes.append(sum((rng.randrange(bound) if case > 1 else (bound - 1) * case) << (64 * i) for i in range(4)))
        data = words(lanes)
        (a, ga), (b, gb) = old(data), new(data)
        assert len(a) == 11272 and len(b) == 64 * gen.RECORD
        z = [int.from_bytes(a[3080 + 32 * k:3112 + 32 * k], "big") for k in range(256)]
        c = [int.from_bytes(a[48 * (k // 4) + 24 * (k % 4 % 2) + 24 - 8 * (k % 4 // 2):][:8], "big") for k in range(256)]
        assert all(x % (1 << gen.K_SHIFT) == 0 for x in z)
        z = [x >> gen.K_SHIFT for x in z]
        assert all((x >> (49 * j)) % (1 << 49) < Q for x in z for j in range(5)) and max(c) < Q
        assert b == records(*scaled(z, c)), ("terminal", case)
    print(f"terminal: {count} inputs, 1280 Z lanes and 256 challenge lanes each. Gas {ga} -> {gb}")


def raw_row(rng, edge=None):
    row = bytearray(8960)
    for i in range(256):
        x = sum((rng.randrange(Q) if edge is None else edge) << (49 * j) for j in range(5))
        row[31 * i:31 * i + 31] = x.to_bytes(31, "big")
        row[7936 + 4 * i:7940 + 4 * i] = (rng.randrange(Q) if edge is None else edge).to_bytes(4, "big")
    return bytes(row)


def df_row(pre, key):
    code = bytearray.fromhex(pre["prefix"])
    for dst, src, n in pre["patches"]:
        d = key[src:src + n]
        if n == 11:
            d = d[:3] + bytes(5) + d[8:]
        code[dst:dst + n] = d
    return bytes(code)


def run_slabs(layout, key, z, c, shape=None):
    """Outputs [row][quartet] = four lanes, as the inverse reads them."""
    shape = shape or layout
    units = shape.get("units", 1)
    tpl = bytes.fromhex(shape["template"])
    span = gen.REGION * units
    data = records(z, c)
    out = [[None] * 64 for _ in range(6)]
    gas = 0
    for s in range(gen.SLABS // units):
        o, g = runner(gen.fill(tpl, shape["patches"], key, s, layout["ktable"], units))(data[span * s:span * (s + 1)])
        gas += g
        assert len(o) == span - gen.REGION + gen.OUT_SIZE
        o = bytearray(o)
        for u in range(units):
            for r in range(6):
                for m in range(16):
                    at = gen.REGION * u + gen.STRIDE * r + 32 * m
                    out[r][16 * (units * s + u) + m] = bytes(o[at:at + 32])
                    o[at:at + 32] = bytes(32)
                # The last store of a row leaves 24 bytes of a product behind its lane, in the free word.
                spill = gen.REGION * u + gen.STRIDE * r + 32 * 16
                o[spill:spill + 24] = bytes(len(o[spill:spill + 24]))
        assert not any(o), "slab wrote outside its lanes"
    return out, gas


def check_slabs(rng, count):
    layout = json.loads((HERE / "slab.json").read_text())
    pre = json.loads((ROOT / "pre.json").read_text())
    total = [0, 0, 0]
    for case in range(count):
        edge = None if case >= 2 else (Q - 1) * case
        raw = [raw_row(rng, edge) for _ in range(6)]
        hot = case in (0, 2)
        # zs, cs: what the slabs read. z, c: the same lanes without the factors of the terminal, for the DF rows.
        zs = [sum((Q - 1 if hot else rng.randrange(Q)) << (49 * (4 - j)) for j in range(5)) for _ in range(256)]
        cs = [Q - 1 if hot else rng.randrange(Q) for _ in range(256)]
        z, c = plain(zs, cs)
        assert scaled(z, c) == (zs, cs)
        data = bytearray(18480)
        data[:7208] = rng.randbytes(7208)
        data[7208:15400] = words([x << 11 for x in z])
        data[15400:] = old_challenge(c)
        key = b"".join(gen.transform(x) for x in raw)
        got, gas = run_slabs(layout, key, zs, cs)
        total[1] += gas
        wide, gas = run_slabs(layout, key, zs, cs, layout["wide"])
        total[2] += gas
        assert wide == got, ("wide", case)
        for r in range(6):
            ref, g = runner(df_row(pre, gen.pre.transform(raw[r])))(bytes(data))
            total[0] += g
            assert len(ref) == 2072
            for n in range(64):
                assert ref[32 * n + 24:32 * n + 56] == got[r][n], ("slab", case, r, n)
    print(f"slabs: {count} keys x 6 rows x 64 quartets equal to the DF rows, both shapes. "
          f"Gas {total[0]//count} -> {total[1]//count} (four contracts), {total[2]//count} (two contracts)")


def check_bounds():
    """Every transformed constant at q-1 and the inputs at 0 or q-1.

    The patterns put the largest sums in S, the largest and the most negative
    differences in D, and the largest cross terms in either pair product.
    """
    layout = json.loads((HERE / "slab.json").read_text())
    row = bytearray(8960)
    for i in range(256):
        row[31 * i:31 * i + 31] = sum((Q - 1) << (49 * j) for j in range(5)).to_bytes(31, "big")
        row[7936 + 4 * i:7940 + 4 * i] = (Q - 1).to_bytes(4, "big")
    B0 = 1 << 128

    def weights(v, high):
        u, w = v % B0, v // B0
        return (w, u) if high else ((u + B0 * w) % Q, B0 * u % Q)

    cases = 0
    for zmask in range(16):
        for cmask in (0, 5, 10, 15, zmask, zmask ^ 15):
            zv = [(Q - 1) * (zmask >> i & 1) for i in range(4)]
            cv = [(Q - 1) * (cmask >> i & 1) for i in range(4)]
            z = [sum(zv[k % 4] << (49 * (4 - j)) for j in range(5)) for k in range(256)]
            got, _ = run_slabs(layout, bytes(row) * 6, z, [cv[k % 4] for k in range(256)])
            assert run_slabs(layout, bytes(row) * 6, z, [cv[k % 4] for k in range(256)], layout["wide"])[0] == got
            # One coefficient before the inverse layers, unreduced.
            x = [5 * (Q - 1) * zv[i] + (Q - 1) * cv[i] for i in range(4)]
            for n in range(64):
                scale, _ = gen.factors(n)
                k = [0x44E62F00000000000000000000000000011F13] + [
                    (gen.kron.TW[96 + 3 * (n // 4) + i] >> (32 * (n % 4))) & (0xffffffff * (1 + B0)) for i in range(3)]
                for i in range(4):
                    a, d = weights(k[i], i % 2)
                    sign = -1 if i % 2 else 1
                    lo = (x[0] + sign * x[1]) * pow(scale[0], -1, Q)
                    hi = (x[2] + sign * x[3]) * pow(scale[1], -1, Q)
                    lane = int.from_bytes(got[0][n][8 * (3 - (2 * (i % 2) + i // 2)):][:8], "big")
                    assert lane == (a * lo + d * hi) % Q, ("bounds", zmask, cmask, n, i)
            cases += 1
    print(f"slabs: {cases} extreme inputs match the integer model on 64 quartets x 4 outputs, both shapes")


def check_inverse(rng, count):
    """The inline inverse of tail/ with its 64 loads at the addresses of row 0
    in the slab arena, against the committed inverse. The work area holds
    random bytes where the committed kernel has the row."""
    sys.path.insert(0, str(ROOT / "tail"))
    from kernels import committed_inverse, inverse_inline
    from layout import layout
    ref = runner(committed_inverse(65))
    for fork in "XG":
        l = layout(65, fork, "slabs")
        s = l["slabs"]

        def at(n):
            return l["ZS"] + s["region"] * (n // 16) + s["out"] + 32 * (n % 16)
        inv = inverse_inline(65, at)
        lo, hi = at(0), at(63) + 32
        # CALLDATACOPY(0, 0, 2104); CALLDATACOPY(lo, 2104, hi - lo); PUSH2 ret; kernel; JUMPDEST; RETURN(0, 128)
        head = (bytes.fromhex("6108385f5f37") + b"\x61" + (hi - lo).to_bytes(2, "big") + bytes.fromhex("610838")
                + b"\x61" + lo.to_bytes(2, "big") + b"\x37")
        ret = len(head) + 3 + len(inv)
        new = runner(head + b"\x61" + ret.to_bytes(2, "big") + inv + bytes([0x5B, 0x60, 128, 0x5F, 0xF3]))
        for case in range(count):
            lanes = [sum((rng.randrange(Q) if case > 1 else (Q - 1) * case) << (64 * i) for i in range(4)) for _ in range(64)]
            hint = rng.getrandbits(256) if case % 2 else 0
            x = bytearray(2104)
            x[24:2072] = words(lanes)
            x[2072:] = hint.to_bytes(32, "big")
            y = bytearray(rng.randbytes(2104 + hi - lo))
            y[2072:2104] = hint.to_bytes(32, "big")
            for n, w in enumerate(lanes):
                y[2104 + at(n) - lo:2104 + at(n) - lo + 32] = w.to_bytes(32, "big")
            (p, _), (q, _) = ref(bytes(x)), new(bytes(y))
            assert len(p) == 128 and p == q, ("inverse", fork, case)
    print(f"inverse: {count} rows per layout, same w1 bytes when the inline inverse reads row 0 in the arena")


def main():
    if not __debug__:
        raise SystemExit("Run without -O so assertions are enabled")
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("--count", type=int, default=64)
    n = args.parse_args().count
    rng = Random(0x65D0)
    check_terminal(rng, n)
    check_slabs(rng, max(4, n // 4))
    check_bounds()
    check_inverse(rng, n)


if __name__ == "__main__":
    main()
