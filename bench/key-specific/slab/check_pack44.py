#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Differential checks of the UseHint and packing stage of slab/pack44.py.
Run from bench/key-specific.

1. Stage: the generated stage and the stage of the committed ML-DSA-44
   inverse run alone on the same 64 words and hint mask. Both must return
   the bytes of UseHint and of the w1 packing of FIPS 204, computed on the
   quotients, and the integer model of pack44.py must agree:
     - every quotient 0..87 on the 256 coefficients, hints all clear and
       all set, the fraction at the low end, at the high end and inside
       the interval of the quotient, the low half of the lanes random;
     - one coefficient at a time, for the 256 positions: quotients 0, 1,
       42, 43, 85, 86, 87, with and without its hint, the other 255
       coefficients at 0 or at 87;
     - random words and masks.
2. Inverse: the committed inverse with the generated stage against the
   committed inverse, on canonical rows (all zero, all q - 1, random) with
   random masks: in calldata form, and inline with its 64 loads where the
   slabs return row 0, for both forks, behind random bytes in the work area.
3. Memory: the stage reads the 64 words and the mask, writes [0, 218) as the
   committed stage does, and leaves pack44.LEFT words on the stack.
4. Mutants: every single change of the stage. A DUP depth, a SWAP, an
   opcode, a one-byte operand, an address or a cleared bit of a constant
   must return other bytes on 40 inputs, except 89 in place of 88 in a fold
   (the field is left at 1 and its low bit is not read). A bit set in a
   constant may return the same bytes only where a rule says so (benign): a
   mask bit over a bit that is always zero or that nothing reads, a copy
   that the rule of the generator accepts.

Needs pyrevm, which the .venv of the replay installs.
"""
import argparse
import sys
from pathlib import Path
from random import Random

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path[:0] = [str(HERE), str(ROOT / "tail")]
import pack44  # noqa: E402
from check import runner, words  # noqa: E402
from asm import ops, trace  # noqa: E402
from kernels import committed_inverse, inverse_inline, return_in_memory, left, W1, RETURN_SLOT  # noqa: E402

Q = 8380417
# CALLDATACOPY(24, 0, 2048), then the three words that the transform leaves.
HEAD = bytes.fromhex("6108005f601837") + b"\x5f" * 3


def stage_input(ws, mask):
    """64 words, 24 bytes, the mask word at calldata 2072."""
    return words(ws) + bytes(24) + mask.to_bytes(32, "big")


def fraction(v, rng, where=None):
    """A lane whose quotient floor(88 f / 2^32) is v."""
    lo, hi = -(-v * 2**32 // 88), -(-(v + 1) * 2**32 // 88) - 1
    f = (lo, hi, rng.randint(lo, hi))[rng.randrange(3) if where is None else where]
    assert 88 * f >> 32 == v
    return f << 32 | rng.getrandbits(32)


def check_stage(rng, count):
    code = committed_inverse(44)
    old, new = runner(HEAD + code[pack44.split(code):]), runner(HEAD + pack44.stage())
    gas, n = [0, 0], 0

    def both(ws, mask):
        nonlocal n
        data = stage_input(ws, mask)
        (a, ga), (b, gb) = old(data), new(data)
        want = pack44.reference(ws, mask)
        assert len(b) == 192 and a == want and b == want and pack44.model(ws, mask) == want, ("stage", n)
        gas[0] += ga
        gas[1] += gb
        n += 1

    for v in range(88):
        for mask in (0, (1 << 256) - 1):
            for where in range(3):
                both([sum(fraction(v, rng, where) << (64 * l) for l in range(4)) for _ in range(64)], mask)
    uniform = n
    for c in range(256):
        w, j = divmod(c, 4)
        lane = 64 * pack44.LANE[j]
        for v in (0, 1, 42, 43, 85, 86, 87):
            for h in (0, 1):
                for fill in (0, 87):
                    ws = [sum(fraction(fill, rng) << (64 * l) for l in range(4)) for _ in range(64)]
                    ws[w] = ws[w] & ~(0xFFFFFFFFFFFFFFFF << lane) | fraction(v, rng) << lane
                    both(ws, h << c)
    single = n - uniform
    for case in range(count):
        if case % 2:
            ws = [rng.getrandbits(256) for _ in range(64)]
        else:
            ws = [sum(fraction(rng.choice((0, 43, 85, 86, 87, rng.randrange(88))), rng) << (64 * l) for l in range(4)) for _ in range(64)]
        both(ws, rng.getrandbits(256) if case % 4 < 2 else rng.getrandbits(256) & rng.getrandbits(256))
    print(f"stage: {uniform} rows with one quotient everywhere, {single} with one coefficient apart, {count} random: "
          f"the committed stage, the generated stage and its integer model return the bytes of FIPS 204")
    print(f"stage gas, same harness: committed {gas[0] // n}, generated {gas[1] // n}, {(gas[0] - gas[1]) // n} less per row")
    assert gas[0] % n == 0 and gas[1] % n == 0, "straight-line code"


def row(rng, kind):
    lanes = [0] * 256 if kind == 0 else [Q - 1] * 256 if kind == 1 else [rng.randrange(Q) for _ in range(256)]
    return [sum(lanes[4 * w + i] << (64 * i) for i in range(4)) for w in range(64)]


def subroutine(inv, memory):
    """CALLDATACOPY(0, 0, CALLDATASIZE); return address; kernel; JUMPDEST; RETURN(0, 192)."""
    head = bytes.fromhex("365f5f37")
    store = b"\x61" + RETURN_SLOT.to_bytes(2, "big") + b"\x52" if memory else b""
    ret = len(head) + 3 + len(store) + len(inv)
    return head + b"\x61" + ret.to_bytes(2, "big") + store + inv + bytes([0x5B, 0x60, 192, 0x5F, 0xF3])


def check_inverse(rng, count):
    from layout import layout
    ref, new = runner(committed_inverse(44)), runner(pack44.kernel())
    assert W1[44] == 192 and not return_in_memory(44, True)
    inline = runner(subroutine(inverse_inline(44, pack=True), False))
    moved = []
    for fork in "XG":
        l = layout(44, fork, "slabs")
        assert l["pack"]
        rows = [l["ZS"] + at for at in l["slabs"]["row0"]]
        assert len(set(rows)) == 64 and min(rows) >= 2104 + 32
        moved.append((rows, runner(subroutine(inverse_inline(44, lambda n: rows[n], True), False))))
    for case in range(count):
        lanes = row(rng, min(case, 2))
        mask = 0 if case % 5 == 0 else rng.getrandbits(256) if case % 5 < 3 else rng.getrandbits(256) & rng.getrandbits(256)
        x = bytes(24) + words(lanes) + mask.to_bytes(32, "big")
        want = ref(x)[0]
        assert len(want) == 192 and new(x)[0] == want and inline(x)[0] == want, ("inverse", case)
        for rows, run in moved:
            y = bytearray(rng.randbytes(max(rows) + 32))
            y[2072:2104] = mask.to_bytes(32, "big")
            for n, w in enumerate(lanes):
                y[rows[n]:rows[n] + 32] = w.to_bytes(32, "big")
            assert run(bytes(y))[0] == want, ("inverse, moved loads", case)
    print(f"inverse: {count} rows, the committed transform with the generated stage returns the w1 bytes of the committed "
          f"inverse, in calldata form, inline, and inline with its 64 loads where the slabs of both forks return row 0")


def check_memory():
    code = committed_inverse(44)
    cut = pack44.split(code)
    spans = []
    for stage in (code[cut:], pack44.stage()):
        events, height, low, high = trace(stage[:-4], 3)
        loads = sorted(a[0] for pc, op, a in events if op in (0x35, 0x51))
        stores = sorted(a[0] for pc, op, a in events if op == 0x52)
        assert loads == sorted([20 + 32 * w for w in range(64)] + [2072]) and low == 3
        spans.append((stores[0], stores[-1] + 32, height, high))
    assert spans[1][:2] == spans[0][:2] == (0, 218) and spans[1][2] == pack44.LEFT == left(44, True)
    print(f"memory: both stages read the 64 words four bytes early and the mask, and write [0, 218); stack left {spans[0][2]} and "
          f"{spans[1][2]} words, highest {spans[0][3]} and {spans[1][3]} above the caller")


def benign(name, bit):
    """A bit set in a constant of the stage that cannot change the w1 bytes."""
    lane = bit % 64
    if name == "m16":
        # The last pair. The mask is applied to V >> 48, which is zero from
        # bit 208 and at bit 7 of every byte. Elsewhere, the rule of the
        # generator with the mask bit added.
        return bit >= 208 or bit % 8 == 7 or pack44.spread_clean(pack44.CONST["m16"] | 1 << bit, 1 << pack44.SPREAD | 1)
    if name == "spread":
        return pack44.spread_clean(pack44.CONST["m16"], 1 << pack44.SPREAD | 1 << bit | 1)
    if name in ("p0", "p8", "p16", "p24"):
        # The product 88 * 2^e * f, f < 2^32, is zero below bit e + 3 and from bit e + 39.
        e = int(name[1:])
        return lane < e + 3 or lane >= e + 39
    if name == "m32":
        # A bit b of the upper half adds 88 * 2^(b + e) to the product: above
        # the quotient of its lane from b = 36, and what reaches the next lane
        # is below 8 * 2^e up to b = 60, when the fraction part of that lane,
        # a multiple of 8 * 2^e, is at most 2^(32 + e) - 8 * 2^e.
        return 36 <= lane <= 60
    for r, (mask, multiplier, wanted) in zip("ab", pack44.ROUNDS):
        # The rule of the generator, with the mask bit or the multiplier bit added.
        if name == "m" + r:
            return pack44.clean(mask | 1 << bit, multiplier, wanted)
        if name == "K" + r:
            return pack44.clean(mask, multiplier | 1 << bit, wanted)
    return False


def check_mutants(rng):
    """Every single change of the stage: a DUP depth, a SWAP, an opcode, a
    one-byte operand, an address, every bit of every constant."""
    stage = pack44.stage()
    names = {v: k for k, v in pack44.CONST.items()}
    names[1 << pack44.SPREAD | 1] = "spread"

    def inputs(k):
        out = []
        for case in range(k):
            ws = [sum(fraction(rng.choice((0, 1, 43, 85, 86, 87, rng.randrange(88))), rng) << (64 * l) for l in range(4))
                  for _ in range(64)]
            out.append(stage_input(ws, rng.getrandbits(256)))
        return out

    few, many = inputs(3), inputs(37)

    def run(code, data):
        f = runner(HEAD + code)
        try:
            return [f(d)[0] for d in data]
        except Exception:
            return None

    ref = run(stage, few), run(stage, many)

    def same(code):
        return run(code, few) == ref[0] and run(code, many) == ref[1]

    other = {0x01: 0x03, 0x02: 0x01, 0x16: 0x17, 0x18: 0x16, 0x1C: 0x1B, 0x35: 0x51, 0x51: 0x35, 0x52: 0x53}
    listing = [(pc, op, n, int.from_bytes(stage[pc + 1:pc + 1 + n], "big")) for pc, op, _, n in ops(stage)]
    count = dict(instruction=0, cleared=0, set=0)
    spared = {}
    # The fold XORs 88 into a field that holds 88. With 89 the field is left
    # at 1, and no pack round reads the low bit of a field.
    fold = {pc for k, (pc, op, n, v) in enumerate(listing)
            if (op, v) == (0x60, 88) and [x[1] for x in listing[k - 1:k + 3:2]] == [0x16, 0x02] and listing[k + 2][1] == 0x18}
    assert len(fold) == 8 and not (pack44.CONST["ma"] | pack44.CONST["mb"]) & pack44.ONES
    for pc, op, n, v in listing:
        changes = []
        if 0x80 <= op <= 0x8F:
            changes = [bytes([op + d]) for d in (-1, 1) if 0x80 <= op + d <= 0x8F]
        elif op == 0x90:
            changes = [b"\x91", b"\x80"]
        elif op in other:
            changes = [bytes([other[op]])]
        elif n == 1 or (n == 2 and v in [20 + 32 * w for w in range(64)] + [pack44.MASK_AT]):
            changes = [bytes([op]) + (v + d).to_bytes(n, "big") for d in ((-1, 1) if n == 1 else (-1, 1, -32, 32)) if 0 <= v + d < 256 ** n]
        for change in changes:
            m = bytearray(stage)
            m[pc:pc + len(change)] = change
            count["instruction"] += 1
            if pc in fold and change[1] == 89:
                assert same(bytes(m))
                spared["fold"] = spared.get("fold", 0) + 1
                continue
            assert not same(bytes(m)), ("instruction mutant returns the reference bytes", pc, hex(op), change.hex())
        if n >= 2 and not changes:
            name = names.get(v)
            for bit in range(8 * n):
                m = bytearray(stage)
                m[pc + 1 + (8 * n - 1 - bit) // 8] ^= 1 << (bit % 8)
                if v >> bit & 1:
                    count["cleared"] += 1
                    assert not same(bytes(m)), ("cleared bit", pc, bit)
                else:
                    count["set"] += 1
                    if same(bytes(m)):
                        assert name and benign(name, bit), ("set bit", pc, name, bit)
                        spared[name] = spared.get(name, 0) + 1
    assert all(op != 0xF3 or pc == len(stage) - 1 for pc, op, n, v in listing)
    folds = spared.pop("fold")
    print(f"mutants: {count['instruction']} changes of an instruction (DUP depth, SWAP, opcode, one-byte operand, address): "
          f"{count['instruction'] - folds} return other bytes on 40 inputs, {folds} put 89 in place of 88 in a fold, "
          f"which leaves a low bit that is not read")
    print(f"mutants: {count['cleared']} cleared bits of the constants all return other bytes")
    print(f"mutants: {count['set']} bits set in the constants, {sum(spared.values())} return the same bytes, each of them by the rule "
          f"of its constant: " + ", ".join(f"{k} {v}" for k, v in sorted(spared.items())))


def main():
    if not __debug__:
        raise SystemExit("Run without -O so assertions are enabled")
    ap = argparse.ArgumentParser()
    ap.add_argument("count", nargs="?", type=int, default=2000)
    args = ap.parse_args()
    rng = Random(0x4401)
    check_stage(rng, args.count)
    check_inverse(rng, max(64, args.count // 8))
    check_memory()
    check_mutants(rng)


if __name__ == "__main__":
    main()
