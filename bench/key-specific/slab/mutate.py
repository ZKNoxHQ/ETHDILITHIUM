#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Mutation test of the terminal and of the slab template. Run from bench/key-specific.

A mutant changes one instruction or one constant of the generated code: a DUP
depth, a SWAP, an opcode, a load or store offset, a shift, one bit of a
multiplier, the shift of a modulus. Every mutant must change the bytes that
check.py compares. A mutant is run on three inputs first, then on 24 more if
it returned the reference bytes: a wrong modulus of a lane changes that lane
for about half of the inputs only. A mutant that still returns the same bytes
is accepted only when its DUP reads a copy of the same pushed value (the
terminal keeps the first modulus twice on the stack); it is listed.

The key constants of a slab are data, not code: they are not mutated.
"""
import sys
from pathlib import Path
from random import Random

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import check  # noqa: E402
import gen  # noqa: E402
from gen_forward65 import scale_bounds  # noqa: E402

Q = gen.Q
SWAPS = {0x09: 0x08, 0x02: 0x09, 0x1C: 0x1B, 0x35: 0x51, 0x52: 0x53, 0x01: 0x03, 0x03: 0x01, 0x16: 0x17}


def instructions(code):
    out, i = [], 0
    while i < len(code):
        n = code[i] - 0x5F if 0x60 <= code[i] <= 0x7F else 0
        out.append((i, code[i], n))
        i += 1 + n
    return out


def same_origin(code, at):
    """Does DUPd at `at` read the value that DUP(d-1) or DUP(d+1) reads? Origins: the pushes."""
    stack, uid, found = [], 0, set()
    for i, o, n in instructions(code):
        if n:
            stack.append(("push", int.from_bytes(code[i + 1:i + 1 + n], "big")))
        elif 0x80 <= o <= 0x8F:
            d = o - 0x7F
            if i == at:
                found = {x for x in (d - 1, d + 1) if 1 <= x <= len(stack) and stack[-x] == stack[-d]}
            stack.append(stack[-d])
        elif 0x90 <= o <= 0x9F:
            d = o - 0x8F
            stack[-1], stack[-1 - d] = stack[-1 - d], stack[-1]
        elif o == 0xF3:
            break
        else:
            pops = {0x09: 3, 0x08: 3, 0x35: 1, 0x51: 1, 0x52: 2, 0x53: 2}.get(o, 2)
            del stack[len(stack) - pops:]
            if o not in (0x52, 0x53):
                uid += 1
                stack.append(("value", uid))
    return found


def mutants(code, rng, holes=(), counts=(60, 40, 80, 60)):
    """(description, code) for a sample of single changes outside the holes."""
    data = set()
    for dst, size in holes:
        data.update(range(dst - 1, dst + size))
    ins = [x for x in instructions(code) if x[0] not in data]
    pick = lambda xs, k: rng.sample(xs, min(k, len(xs)))
    dups = [x for x in ins if 0x80 <= x[1] <= 0x8F]
    for at, o, _ in pick(dups, counts[0]):
        for d in (-1, 1):
            if 0x80 <= o + d <= 0x8F:
                m = bytearray(code); m[at] = o + d
                yield ("DUP%d -> DUP%d at %d" % (o - 0x7F, o + d - 0x7F, at), at, o + d - 0x7F), bytes(m)
    for at, o, _ in pick([x for x in ins if x[1] == 0x90], 12):
        for alt in (0x91, 0x80):
            m = bytearray(code); m[at] = alt
            yield ("SWAP1 -> %#x at %d" % (alt, at), None, None), bytes(m)
    for at, o, _ in pick([x for x in ins if x[1] in SWAPS], counts[1]):
        m = bytearray(code); m[at] = SWAPS[o]
        yield ("opcode %#x -> %#x at %d" % (o, SWAPS[o], at), None, None), bytes(m)
    for at, o, _ in pick([x for x in ins if x[2] == 2], counts[2]):
        v = int.from_bytes(code[at + 1:at + 3], "big")
        for d in (-1, 1, -8, 8, 32):
            if 0 <= v + d < 65536:
                m = bytearray(code); m[at + 1:at + 3] = (v + d).to_bytes(2, "big")
                yield ("offset %d%+d at %d" % (v, d, at), None, None), bytes(m)
    for at, o, _ in pick([x for x in ins if x[2] == 1], 20):
        for d in (-1, 1):
            m = bytearray(code); m[at + 1] = (code[at + 1] + d) % 256
            yield ("byte %d%+d at %d" % (code[at + 1], d, at), None, None), bytes(m)
    for at, o, n in pick([x for x in ins if x[2] >= 8], counts[3]):
        bit = rng.randrange(8 * n)
        m = bytearray(code); m[at + 1 + (8 * n - 1 - bit) // 8] ^= 1 << (bit % 8)
        yield ("bit %d of the %d-byte constant at %d" % (bit, n, at), None, None), bytes(m)


def survey(name, code, run, more, rng, **kw):
    def same(m, f, ref):
        try:
            return f(m) == ref
        except Exception:
            return False

    ref, wide = run(code), more(code)
    killed, late, equal, alive = 0, [], [], []
    for (what, at, depth), m in mutants(code, rng, **kw):
        if not same(m, run, ref):
            killed += 1
        elif at is not None and depth in same_origin(code, at):
            assert same(m, more, wide)
            equal.append(what)
        elif not same(m, more, wide):
            late.append(what)
        else:
            alive.append(what)
    print(f"{name}: {killed + len(late) + len(equal) + len(alive)} mutants, {killed} killed on three inputs, "
          f"{len(late)} more on 24 others, {len(equal)} read an equal value, {len(alive)} alive")
    for what in late:
        print("  killed by the other inputs only:", what)
    for what in equal:
        print("  reads a copy of the same push:", what)
    for what in alive:
        print("  ALIVE:", what)
    return not alive


def main():
    if not __debug__:
        raise SystemExit("Run without -O so assertions are enabled")
    rng = Random(0x65D1)
    ok = True

    # Terminal: lanes at their bound, then random lanes.
    inputs = []
    for case in range(1, 28):
        lanes = [sum((rng.randrange(scale_bounds(n)[1]) if case > 1 else scale_bounds(n)[1] - 1) << (64 * i) for i in range(4))
                 for _ in range(6) for n in range(64)]
        inputs.append(check.words(lanes))
    code = gen.terminal()[0]
    on = lambda data: lambda c: [check.runner(c)(d)[0] for d in data]
    ok &= survey("terminal", code, on(inputs[:3]), on(inputs[3:]), rng)

    # Slab template: one contract of one slab and one of two, a random key, inputs at q-1 and random.
    import json
    layout = json.loads((HERE / "slab.json").read_text())
    key = b"".join(gen.transform(check.raw_row(rng)) for _ in range(6))
    for name, shape in (("slab, one per contract", layout), ("slab, two per contract", layout["wide"])):
        units = shape.get("units", 1)
        tpl = gen.fill(bytes.fromhex(shape["template"]), shape["patches"], key, 1 if units == 1 else 0, layout["ktable"], units)
        first = gen.QUARTETS * (1 if units == 1 else 0)
        cases = []
        for case in range(27):
            z = [sum((rng.randrange(Q) if case else Q - 1) << (49 * (4 - j)) for j in range(5)) for _ in range(256)]
            c = [rng.randrange(Q) if case else Q - 1 for _ in range(256)]
            cases.append(check.records(z, c)[gen.RECORD * first:gen.RECORD * (first + gen.QUARTETS * units)])
        holes = [(dst, size) for dst, size, *_ in shape["patches"]]
        on = lambda data: lambda c: [check.runner(c)(d)[0] for d in data]
        ok &= survey(name, tpl, on(cases[:3]), on(cases[3:]), rng, holes=holes, counts=(40, 40, 60, 8))
    if not ok:
        raise SystemExit("a mutant returns the reference bytes")


if __name__ == "__main__":
    main()
