#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Mutants of the forward kernels of deep/, against the inputs of deep/diff.mjs.

python3 deep/mutate.py DIR [KSBENCH]   (from bench/key-specific, after
node deep/diff.mjs DIR)

A mutant changes one EIP-8024 immediate of deep/generated/forwardLEVEL.hex to
a neighbouring stack item, or exchanges two loads of the challenge adapter.
Every mutant runs alone, as the code of an account, on a sample of the calls
of diff.mjs, and the survivors on all of them (a mutant of the range check
needs its own coefficient at a bound). It is killed when one output differs
from the kernel's, or when the call halts. A survivor passes only if its
response path is the same
expression DAG as the kernel's: the neighbouring stack item then holds the
same value, and the mutant is the same function. Any other survivor is an
error.
"""
import json
import subprocess
import sys
from pathlib import Path
from random import Random

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
from resident import ops, encode_single, decode_single, encode_pair, decode_pair, DUPN, SWAPN, EXCHANGE  # noqa: E402
from resident import run, Dag  # noqa: E402
from forward import HEADER  # noqa: E402

PER_LEVEL = 60
SAMPLE = ('resp0', 'resp1', 'resp2', 'resp3', 'edge1', 'edge2', 'edge4', 'edge5', 'edge300', 'edge301', 'edge302',
          'draw0', 'draw1', 'raw0', 'raw2')


def outputs(ks, work, sender, codes, calls):
    """{account index: {label: (status, output)}} for each code on the calls."""
    addr = lambda i: '0x%040x' % (0x4000000000000000000000000000000000000000 + i)
    scen = dict(sender=sender, spec='AMSTERDAM', deploy=[], calls=[
        dict(to=addr(i), data=c['data'], expect='print', label=f"{i}:{c['label']}") for i in range(len(codes)) for c in calls],
        accounts=[dict(addr=addr(i), code='0x' + code.hex()) for i, code in enumerate(codes)])
    path = work / 'mutants.json'
    path.write_text(json.dumps(scen))
    out = subprocess.run([ks, 'bench', str(path)], capture_output=True, text=True, cwd=ROOT)
    path.unlink()
    got = {}
    for line in out.stdout.splitlines():
        label, status, data = line.split()
        i, name = label.split(':')
        got.setdefault(int(i), {})[name] = (status, data)
    assert len(got[0]) == len(calls) and all(s == 'ok' for s, _ in got[0].values()), out.stderr[-300:]
    return got


def mutants(code, rng):
    """(description, code) for PER_LEVEL single-immediate or adapter mutants."""
    sites = [(pc, op, v) for pc, op, v, n in ops(code) if op in (DUPN, SWAPN, EXCHANGE)]
    loads = [pc for pc, op, v, n in ops(code) if op == 0x61 and code[pc + 3] == 0x51 and code[pc + 4:pc + 5] == b'\x61'
             and code[pc + 7:pc + 8] == b'\x51' and v % 32 == 0 and 32 <= v < 2080]
    out = []
    while len(out) < PER_LEVEL:
        b = bytearray(code)
        if len(out) % 6 == 5 and loads:
            pc = rng.choice(loads)
            b[pc + 1:pc + 3], b[pc + 5:pc + 7] = b[pc + 5:pc + 7], b[pc + 1:pc + 3]
            what = f'adapter loads at {pc} exchanged'
        else:
            pc, op, v = rng.choice(sites)
            if op == EXCHANGE:
                n, m = decode_pair(v)
                near = [(a, c) for a, c in ((n + 1, m), (n - 1, m), (n, m + 1), (n, m - 1)) if 1 <= a < c and a + c <= 30]
                a, c = rng.choice(near)
                b[pc + 1] = encode_pair(a, c)
                what = f'EXCHANGE {n},{m} -> {a},{c} at {pc}'
            else:
                n = decode_single(v)
                near = [x for x in (n - 1, n + 1) if 17 <= x <= 235]
                x = rng.choice(near)
                b[pc + 1] = encode_single(x)
                what = f"{'DUPN' if op == DUPN else 'SWAPN'} {n} -> {x} at {pc}"
        if bytes(b) != code and all(bytes(b) != m for _, m in out):
            out.append((what, bytes(b)))
    return out


def same_response_path(code, mutant, entry):
    """Both response paths (header to the RETURN of the transform) as one DAG."""
    end = next(pc for pc, op, v, n in ops(code) if pc > entry and op == 0xF3 and code[pc + 1] == 0x5B) + 1
    if code[:HEADER] != mutant[:HEADER] or code[end:] != mutant[end:]:
        return False
    dag = Dag()
    return run(code[HEADER:end], dag, []).log == run(mutant[HEADER:end], dag, []).log


def main():
    work = Path(sys.argv[1])
    ks = sys.argv[2] if len(sys.argv) > 2 else 'glam/ksbench/target/release/ksbench'
    rng = Random(0xDEE9)
    failed = False
    for level in (44, 65, 87):
        code = bytes.fromhex((HERE / f'generated/forward{level}.hex').read_text())
        base = json.loads((work / f'diff{level}-base.json').read_text())
        calls = [c for c in base['calls'] if c['label'] in SAMPLE]
        ms = mutants(code, rng)
        got = outputs(ks, work, base['sender'], [code] + [m for _, m in ms], calls)
        alive = [(what, m) for i, (what, m) in enumerate(ms) if got.get(i + 1) == got[0]]
        first = len(ms) - len(alive)
        late = []
        if alive:
            got = outputs(ks, work, base['sender'], [code] + [m for _, m in alive], base['calls'])
            late = [what for i, (what, m) in enumerate(alive) if got.get(i + 1) != got[0]]
            alive = [(what, m) for i, (what, m) in enumerate(alive) if got.get(i + 1) == got[0]]
        entry = json.loads((HERE / 'generated/forward.json').read_text())[str(level)]['entry']
        equal = [what for what, m in alive if same_response_path(code, m, entry)]
        print(f"forward{level}: {len(ms)} mutants, {first} killed on {len(calls)} calls, {len(ms) - first - len(alive)} more on "
              f"all {len(base['calls'])}, {len(equal)} read an equal value (same DAG), {len(alive) - len(equal)} alive")
        for what in late:
            print('  killed by the full set only:', what)
        for what, m in alive:
            if what not in equal:
                print('  survivor:', what)
                failed = True
    if failed:
        raise SystemExit('a mutant that is another function survived')


if __name__ == '__main__':
    main()
