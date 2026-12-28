#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Runs the scenarios of deep/diff.mjs and compares the two kernels.

python3 deep/diff.py DIR [KSBENCH]   (from bench/key-specific, after
node deep/diff.mjs DIR)

For each level the G2 and the G3 implementation answer the same calls. The
outputs must be the same bytes, every call must succeed, and an edge response
must be transformed (2048 bytes) exactly when FIPS 204 accepts it.
"""
import json
import subprocess
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def main():
    work = Path(sys.argv[1])
    ks = sys.argv[2] if len(sys.argv) > 2 else 'glam/ksbench/target/release/ksbench'
    for level in (44, 65, 87):
        out = {}
        for tag in ('base', 'deep'):
            run = subprocess.run([ks, 'bench', str(work / f'diff{level}-{tag}.json')], capture_output=True, text=True, cwd=ROOT)
            assert run.returncode == 0, run.stderr[-300:]
            out[tag] = [line.split() for line in run.stdout.splitlines()]
        want = json.loads((work / f'diff-{level}.json').read_text())
        assert len(out['deep']) == want['calls'] and out['base'] == out['deep'], f'{level}: the kernels differ'
        kinds = Counter()
        for label, status, data in out['deep']:
            assert status == 'ok', (level, label)
            done = len(data) == 2 + 2 * 2048
            if label in want['accept']:
                assert done == want['accept'][label], (level, label, 'range check')
            kinds[label.rstrip('0123456789'), done] += 1
        assert kinds['raw', True] == 4 and kinds['edge', True] and kinds['edge', False] and kinds['resp', True]
        print(f"forward{level}: {want['calls']} calls, same bytes from G2 and G3; edge responses "
              f"{kinds['edge', True]} transformed and {kinds['edge', False]} refused as FIPS 204 says; "
              f"random responses {kinds['resp', True]} transformed, {kinds['resp', False]} refused")


if __name__ == '__main__':
    main()
