# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Tables of slab/README.md from the logs of slab/run.sh, tail/run.sh and glam/run.sh.

65 first, as before; then 44 and 87, whose references are X on Osaka and G in
the Bogota profile."""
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


def suite(path, level=65, contracts=2):
    """44 and 87 have no boundary set of glam; a key in one contract has no swapped or dangling case."""
    deploy, stats, ok = parse(path)
    skip = (set() if level == 65 else {'boundaries_glam'}) | (set() if contracts > 1 else {'swapped', 'dangling'})
    assert set(SUITE) - skip == set(stats) | ok, (path, (set(SUITE) - skip) ^ (set(stats) | ok))
    assert OK - skip == ok and stats['valid']['n'] == 100 and stats['otherkey']['n'] == 99, path
    assert stats['boundaries']['n'] == 30 and stats['boundaries_tail']['n'] == 64 and stats['otherroot']['n'] == 1, path
    return deploy, stats


for level in (65, 44, 87):
    for name in (f'random-q{level}-osaka', f'random-q{level}g-bogota'):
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



# 44 and 87: the reference of the fork (X on Osaka, G in the Bogota profile,
# from glam), the tail rows and the slabs. Key code of the rows: programs of
# tail/key.mjs with the directory of the root.
ROWS = {(44, 'Osaka'): 58532, (44, 'Bogota'): 58489, (87, 'Osaka'): 162151, (87, 'Bogota'): 161975}


def levels_generic(level, fork):
    for r in csv.DictReader(open(KS / 'levels/logs/summary.csv')):
        if (r['level'], r['fork']) == (str(level), fork):
            return float(r['generic_exec']), float(r['generic_tx'])
    raise KeyError((level, fork))


def slab_bytes(level, fork):
    c = json.loads((HERE / f'slab{level}.json').read_text())
    shapes = [c['shapes'][name]['size'] for _, _, name in c['contracts']['X' if fork == 'Osaka' else 'G']]
    return sum(shapes) + 32 * (len(shapes) - 1) + 64


others = []
for level in (44, 87):
    for fork, x, g in (('Osaka', 'x', ''), ('Bogota', 'g', 'g')):
        ref = 'X' if fork == 'Osaka' else 'G'
        f = fork.lower()
        runs = [(ref, f'glam/logs/{x}{level}-{f}.txt', f'glam/logs/rows{level}{g}-{f}.txt', None),
                (f'DFX{level}{ref}2', f'tail/logs/{x}{level}-{f}.txt', f'tail/logs/rows{level}{g}-{f}.txt', ROWS[level, fork]),
                (f'DFQ{level}{ref}2', f'slab/logs/q{level}{g}-{f}.txt', f'slab/logs/slabs{level}{g}-{f}.txt', slab_bytes(level, fork))]
        for name, run, keys, size in runs:
            creations = parse(keys)[0]
            assert len(creations) % 100 == 0
            deploy, stats = suite(run, level, len(creations) // 100) if run.startswith('slab/') else parse(run)[:2]
            assert stats['valid']['n'] == 100
            others.append(dict(level=level, fork=fork, name=name, ref=ref, valid=stats['valid'], shared=sum(deploy), key=sum(creations) / 100,
                               contracts=len(creations) // 100, largest=max(creations), bytes=size))
by = {(r['level'], r['fork'], r['name']): r for r in others}

print()
print('44 and 87')
print()
print('| Level | Fork | Layout | Execution | Saved | Against the rows | Receipt | Key contracts | Key code, bytes |')
print('|---|---|---|---:|---:|---:|---:|---:|---:|')
for r in others:
    base, rows = by[r['level'], r['fork'], r['ref']], by[r['level'], r['fork'], f"DFX{r['level']}{r['ref']}2"]
    saved = '' if r is base else fmt(base['valid']['mean'] - r['valid']['mean'])
    against = fmt(rows['valid']['mean'] - r['valid']['mean']) if r['name'].startswith('DFQ') else ''
    assert r is base or base['valid']['mean'] - r['valid']['mean'] == base['valid']['receipt'] - r['valid']['receipt']
    size = '' if r['bytes'] is None else f"{r['bytes']:,}"
    name = f"**{fmt(r['valid']['mean'])}**" if r['name'].startswith('DFQ') else fmt(r['valid']['mean'])
    print(f"| {r['level']} | {r['fork']} | {r['name']} | {name} | {saved} | {against} | {fmt(r['valid']['receipt'])} | {r['contracts']} | {size} |")

print()
print('| Level | Fork | Layout | Shared contracts | Per key | Against the rows | Largest key creation | Generic tx | Key-specific tx | Break-even |')
print('|---|---|---|---:|---:|---:|---:|---:|---:|---:|')
for r in others:
    rows = by[r['level'], r['fork'], f"DFX{r['level']}{r['ref']}2"]
    rel = f'{100 * (r["key"] / rows["key"] - 1):+.1f} %' if r['name'].startswith('DFQ') else ''
    g_tx = levels_generic(r['level'], r['fork'])[1]
    r['generic_tx'] = g_tx
    r['break_even'] = ceil(r['key'] / (g_tx - r['valid']['receipt']))
    print(f"| {r['level']} | {r['fork']} | {r['name']} | {r['shared']:,} | {fmt(r['key'])} | {rel} | {r['largest']:,} | {g_tx:,.0f} | "
          f"{r['valid']['receipt']:,.0f} | {r['break_even']} tx |")

print()
print('Slab key against the tail rows')
print()
print('| Level | Fork | Tail rows | Execution | Slab key | Execution | Saved | | Per key |')
print('|---|---|---|---:|---|---:|---:|---:|---:|')
for fork, x in (('Osaka', 'X'), ('Bogota', 'G')):
    for level in (44, 65, 87):
        if level == 65:
            rows, new = data[fork, f'DFX65{x}2'], data[fork, f'DFQ65{x}2']
        else:
            rows, new = by[level, fork, f'DFX{level}{x}2'], by[level, fork, f'DFQ{level}{x}2']
        saved = rows['valid']['mean'] - new['valid']['mean']
        print(f"| {level} | {fork} | DFX{level}{x}2 | {fmt(rows['valid']['mean'])} | DFQ{level}{x}2 | **{fmt(new['valid']['mean'])}** | {fmt(saved)} | "
              f"{-100 * saved / rows['valid']['mean']:.2f} % | {100 * (new['key'] / rows['key'] - 1):+.1f} % |")

with open(HERE / 'logs/summary.csv', 'w', newline='') as fh:
    w = csv.writer(fh)
    w.writerow(['level', 'fork', 'layout', 'execution_mean', 'receipt_mean', 'shared_deploy', 'key_mean', 'contracts_per_key', 'key_bytes'])
    for fork, name, _, _ in RUNS:
        d = data[fork, name]
        w.writerow([65, fork.lower(), name, d['valid']['mean'], d['valid']['receipt'], d['shared'], d['key'], d['contracts'], BYTES[name]])
    for r in others:
        w.writerow([r['level'], r['fork'].lower(), r['name'], r['valid']['mean'], r['valid']['receipt'], r['shared'], r['key'], r['contracts'],
                    '' if r['bytes'] is None else r['bytes']])
