# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Tables of README.md from hinted/logs: python3 hinted/results.py"""
import re
from pathlib import Path as P

LOG = P(__file__).resolve().parent / 'logs'
ROWS = [('44', 'Osaka', 'DFQ44X2'), ('65', 'Osaka', 'DFQ65X2'), ('87', 'Osaka', 'DFQ87X2'),
        ('44', 'Bogota', 'DFS44G3'), ('65', 'Bogota', 'DFQ65G3'), ('87', 'Bogota', 'DFQ87G3')]


def line(name, label):
    m = re.search(rf'^{label} +n= *(\d+) mean ([\d.]+) min (\d+) max (\d+) receipt ([\d.]+)', (LOG / f'{name}.txt').read_text(), re.M)
    return int(m[1]), float(m[2]), float(m[5])


def deploy(name):
    return [int(x) for x in re.search(r'^deploy \[([\d, ]*)\]', (LOG / f'{name}.txt').read_text(), re.M)[1].split(',')]


def table(prefix, label):
    print('| Level | Fork | Layout | Execution | With hint | Saved | | Receipt | With hint | Saved | |')
    print('|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|')
    for level, fork, name in ROWS:
        (n, e0, r0), (m, e1, r1) = line(prefix + name, label), line(prefix + name + 'H', label)
        assert n == m
        print(f'| {level} | {fork} | {name}H | {e0:,.2f} | **{e1:,.2f}** | {e0 - e1:,.2f} | {100 * (e1 / e0 - 1):.1f} % '
              f'| {r0:,.2f} | **{r1:,.2f}** | {r0 - r1:,.2f} | {100 * (r1 / r0 - 1):.1f} % |')
    print()


print('Signed 32-byte digest, no context, 100 keys\n')
table('', 'valid')
print('Messages of 0 to 300 bytes, contexts of 0 to 255 bytes, 24 keys, 960 signatures\n')
table('random-', 'random-valid')
print('Shared contracts, creation gas\n')
print('| Level | Fork | Helper | Implementation | With hint: helper | Implementation |\n|---|---|---:|---:|---:|---:|')
for level, fork, name in ROWS:
    a, b = deploy(name), deploy(name + 'H')
    print(f'| {level} | {fork} | {a[0]:,} | {a[1]:,} | {b[0]:,} | {b[1]:,} |' if len(a) == 2 else f'| {level} | {fork} | none | {a[0]:,} | {b[0]:,} | {b[1]:,} |')
print()
total = 0
for level, fork, name in ROWS:
    text = ''.join((LOG / f'{p}{name}H.txt').read_text() for p in ('', 'random-', 'refill-'))
    total += sum(int(n) for n in re.findall(r' n= *(\d+) ', text))
print(f'{total:,} calls to the hinted verifiers besides the reverts, all with the expected reply')
