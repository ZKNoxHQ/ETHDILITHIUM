# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Tables of slab/README.md from the logs of slab/run.sh, tail/run.sh and glam/run.sh."""
import csv, json, re
from math import ceil
from pathlib import Path

HERE = Path(__file__).resolve().parent
KS = HERE.parent
SUITE = ['badmsg', 'badsig', 'boundaries', 'boundaries_glam', 'boundaries_tail', 'dangling', 'direct', 'direct-sized', 'fips', 'fips-ctx',
         'otherkey', 'otherroot', 'pk', 'setKey', 'shortsig', 'swapped', 'valid']
OK = {'dangling', 'direct', 'direct-sized', 'pk', 'setKey'}


def parse(path):
    text = (KS / path).read_text()
    deploy = [int(x) for x in re.search(r'^deploy \[([0-9, ]*)\]', text, re.M)[1].split(',') if x.strip()]
    stats, ok = {}, set()
    for line in text.splitlines():
        assert 'MISMATCH' not in line, (path, line)
        m = re.match(r'^(\S+)\s+n=\s*(\d+) mean ([\d.]+) min (\d+) max (\d+) receipt ([\d.]+)$', line)
        if m:
            stats[m[1]] = dict(n=int(m[2]), mean=float(m[3]), min=int(m[4]), max=int(m[5]), receipt=float(m[6]))
        elif re.match(r'^(\S+)\s+ok$', line):
            ok.add(line.split()[0])
    return deploy, stats, ok


def suite(path):
    deploy, stats, ok = parse(path)
    assert set(SUITE) == set(stats) | ok, (path, set(SUITE) ^ (set(stats) | ok))
    assert OK == ok and stats['valid']['n'] == 100 and stats['otherkey']['n'] == 99, path
    return deploy, stats


for name in ('random-q65-osaka', 'random-q65g-bogota'):
    _, stats, _ = parse(f'slab/logs/{name}.txt')
    assert set(stats) == {'random-valid', 'random-flip'} and stats['random-valid']['n'] == stats['random-flip']['n'] == 192, name

fmt = lambda x: f'{x:,.2f}'
layout = json.loads((HERE / 'slab.json').read_text())
# Key code per key: the row or slab contracts with the directory of the root.
# DFX and G from glam, the tail rows from tail/key.mjs (five and two contracts).
BYTES = {'DFX': 6 * 18269 + 224, 'G': 54920 + 54824, 'DFX65X2': 100400, 'DFX65G2': 100208,
         'DFQ65X2': 4 * layout['size'] + 160, 'DFQ65G2': 2 * layout['wide']['size'] + 96}
RUNS = [('Osaka', 'DFX', 'glam/logs/dfx65-osaka.txt', 'glam/logs/rows65-osaka.txt'),
        ('Osaka', 'DFX65X2', 'tail/logs/x65-osaka.txt', 'tail/logs/rows65-osaka.txt'),
        ('Osaka', 'DFQ65X2', 'slab/logs/q65-osaka.txt', 'slab/logs/slabs65-osaka.txt'),
        ('Bogota', 'DFX', 'glam/logs/dfx65-bogota.txt', 'glam/logs/rows65-bogota.txt'),
        ('Bogota', 'G', 'glam/logs/g65-bogota.txt', 'glam/logs/rows65g-bogota.txt'),
        ('Bogota', 'DFX65G2', 'tail/logs/g65-bogota.txt', 'tail/logs/rows65g-bogota.txt'),
        ('Bogota', 'DFQ65G2', 'slab/logs/q65g-bogota.txt', 'slab/logs/slabs65g-bogota.txt')]
data = {}
for fork, name, run, rows in RUNS:
    deploy, stats = suite(run) if run.startswith('slab/') else parse(run)[:2]
    creations = parse(rows)[0]
    assert len(creations) % 100 == 0 and stats['valid']['n'] == 100
    data[fork, name] = dict(valid=stats['valid'], shared=sum(deploy), key=sum(creations) / 100,
                            contracts=len(creations) // 100, largest=max(creations))

print('| Fork | Layout | Execution | Saved | Receipt | Key contracts | Key code, bytes |')
print('|---|---|---:|---:|---:|---:|---:|')
for fork, name, _, _ in RUNS:
    d, base = data[fork, name], data[fork, 'DFX']
    saved = '' if name == 'DFX' else fmt(base['valid']['mean'] - d['valid']['mean'])
    assert name == 'DFX' or base['valid']['mean'] - d['valid']['mean'] == base['valid']['receipt'] - d['valid']['receipt']
    print(f'| {fork} | {name} | {fmt(d["valid"]["mean"])} | {saved} | {fmt(d["valid"]["receipt"])} | {d["contracts"]} | {BYTES[name]:,} |')

print()
print('| Fork | Layout | Shared contracts | Per key | Against DFX | Largest key creation |')
print('|---|---|---:|---:|---:|---:|')
for fork, name, _, _ in RUNS:
    d, base = data[fork, name], data[fork, 'DFX']
    rel = '' if name == 'DFX' else f'{100 * (d["key"] / base["key"] - 1):+.1f} %'
    print(f'| {fork} | {name} | {d["shared"]:,} | {fmt(d["key"])} | {rel} | {d["largest"]:,} |')


def generic(fork):
    s = json.loads((KS / f'fast/logs/{fork}-generic.json').read_text())['samples']
    assert len(s) == 100
    return sum(x['exec'] for x in s) / 100, sum(x['receipt'] for x in s) / 100


print()
print('Against the generic verifier (root README)')
print()
print('| Level | Fork | Layout | Generic execution | Key-specific execution | Generic tx | Key-specific tx | Gas saved per tx |')
print('|:---|:---|:---|---:|---:|---:|---:|---:|')
second = []
for fork, name, _, _ in RUNS:
    d = data[fork, name]
    g_exec, g_tx = generic(fork)
    saved = g_tx - d['valid']['receipt']
    print(f'| 65 | {fork} | {name} | {g_exec:,.0f} | **{d["valid"]["mean"]:,.0f}** | {g_tx:,.0f} | {d["valid"]["receipt"]:,.0f} | {saved:,.0f} |')
    second.append(f'| 65 | {fork} | {name} | {d["contracts"]} | {d["key"]:,.0f} | {d["key"] + d["shared"]:,.0f} | **{ceil(d["key"] / saved)} tx** |')
print()
print('| Level | Fork | Layout | Contracts per key | Gas per key | Gas including shared deployment | Break-even with shared contracts in place |')
print('|:---|:---|:---|---:|---:|---:|---:|')
print('\n'.join(second))

with open(HERE / 'logs/summary.csv', 'w', newline='') as fh:
    w = csv.writer(fh)
    w.writerow(['level', 'fork', 'layout', 'execution_mean', 'receipt_mean', 'shared_deploy', 'key_mean', 'contracts_per_key', 'key_bytes'])
    for fork, name, _, _ in RUNS:
        d = data[fork, name]
        w.writerow([65, fork.lower(), name, d['valid']['mean'], d['valid']['receipt'], d['shared'], d['key'], d['contracts'], BYTES[name]])
