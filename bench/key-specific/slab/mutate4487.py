#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Mutation test of the 44 and 87 terminals and slab templates. Run from bench/key-specific.

The mutants and the two passes are those of mutate.py: one instruction or one
constant of the generated code changes (a DUP depth, a SWAP, an opcode, a
load or store offset, a shift, one bit of a constant), and the mutant must
return other bytes than the reference, on three inputs or else on 24 more. A
mutant that still returns the reference bytes is accepted only when its DUP
reads a copy of the same pushed value; it is listed.

Every template of both forks is tried, filled for the first contract that has
it. The key constants are data and are not mutated; the multipliers of a
quartet, which do not depend on the key, are.
"""
import sys
from pathlib import Path
from random import Random

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import check  # noqa: E402
import gen  # noqa: E402
import gen4487 as g  # noqa: E402
from check4487 import slab_input, table, zword  # noqa: E402
from gen_forward65 import scale_bounds  # noqa: E402
from mutate import survey  # noqa: E402

Q = gen.Q


def main():
    if not __debug__:
        raise SystemExit("Run without -O so assertions are enabled")
    ok = True
    on = lambda data: lambda c: [check.runner(c)(d)[0] for d in data]
    for level in (44, 87):
        rng = Random(0x4487D1 + level)
        c = g.derive(level)
        W, G = c["width"], c["groups"]

        # Terminal: lanes at their bound, then random lanes.
        inputs = []
        for case in range(1, 28):
            lanes = [sum((rng.randrange(scale_bounds(n)[1]) if case > 1 else scale_bounds(n)[1] - 1) << (64 * i) for i in range(4))
                     for _ in range(W) for n in range(64)]
            inputs.append(check.words(lanes))
        ok &= survey(f"{level} terminal", g.terminal(level)[0], on(inputs[:3]), on(inputs[3:]), rng)

        # Slab templates: a random key, lanes at q-1 and random.
        tab = table(c, rng, "random")
        seen = set()
        for fork in "XG":
            first = 0
            for nq, stride in g.strides(c, fork):
                if (nq, stride) not in seen:
                    seen.add((nq, stride))
                    shape = g.slab(level, nq, stride)
                    code = g.fill(level, nq, first, tab, shape)
                    cases = []
                    for case in range(27):
                        z = [[zword(c, [rng.randrange(Q) if case else Q - 1 for _ in range(W)]) for _ in range(256)] for _ in range(G)]
                        cases.append(slab_input(c, z, first, nq))
                    holes = [(dst, size) for dst, size, kind, *_ in shape[1] if kind != "k"]
                    ok &= survey(f"{level} slab, {nq} quartets, rows {stride} bytes apart", code, on(cases[:3]), on(cases[3:]), rng,
                                 holes=holes, counts=(40, 40, 60, 24))
                first += nq
    if not ok:
        raise SystemExit("a mutant returns the reference bytes")


if __name__ == "__main__":
    main()
