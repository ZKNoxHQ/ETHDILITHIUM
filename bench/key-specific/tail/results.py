# SPDX-License-Identifier: MIT
"""Tables of tail/README.md from the harness logs written by tail/run.sh.

python3 tail/results.py   (from bench/key-specific)

The reference of each line is the layout of this branch for that fork
(glam/logs/summary.csv): DFX for Osaka 65, X for Osaka 44 and 87, G in the
Bogota profile. Generic receipts are the committed ones (fast/logs,
levels/logs). Writes tail/logs/summary.csv.
"""
import csv, json, re
from math import ceil
from pathlib import Path

HERE = Path(__file__).resolve().parent
KS = HERE.parent
LOGS = HERE / 'logs'
SUITE = ['badmsg', 'badsig', 'boundaries', 'boundaries_tail', 'direct', 'direct-sized', 'fips', 'fips-ctx',
         'otherkey', 'pk', 'setKey', 'shortsig', 'valid']


def parse(name):
    text = (LOGS / (name + '.txt')).read_text()
    deploy = [int(x) for x in re.search(r'^deploy \[([0-9, ]*)\]', text, re.M)[1].split(',') if x.strip()]
    stats, ok = {}, set()
    for line in text.splitlines():
        m = re.match(r'^(\S+)\s+n=\s*(\d+) mean ([\d.]+) min (\d+) max (\d+) receipt ([\d.]+)$', line)
        if m:
            stats[m[1]] = dict(n=int(m[2]), mean=float(m[3]), min=int(m[4]), max=int(m[5]), receipt=float(m[6]))
        elif re.match(r'^(\S+)\s+ok$', line):
            ok.add(line.split()[0])
        assert 'MISMATCH' not in line, (name, line)
    return deploy, stats, ok


def suite(name, level):
    deploy, stats, ok = parse(name)
    need = SUITE + (['boundaries_glam'] if level == 65 else [])
    assert set(need) <= set(stats) | ok, (name, set(need) - set(stats) - ok)
    assert {'direct', 'direct-sized', 'pk', 'setKey'} <= ok, name
    assert stats['valid']['n'] == 100 and stats['badmsg']['n'] == 100 and stats['boundaries_tail']['n'] == 64
    return deploy, stats


def generic(level, fork):
    """Committed execution and receipt of the generic verifier."""
    if level == 65:
        s = json.loads((KS / f'fast/logs/{fork}-generic.json').read_text())['samples']
        assert len(s) == 100
        return sum(x['exec'] for x in s) / 100, sum(x['receipt'] for x in s) / 100
    for r in csv.DictReader(open(KS / 'levels/logs/summary.csv')):
        if (r['level'], r['fork']) == (str(level), fork):
            return float(r['generic_exec']), float(r['generic_tx'])
    raise KeyError((level, fork))


base = {(int(r['level']), r['fork'], r['layout']): r for r in csv.DictReader(open(KS / 'glam/logs/summary.csv'))}
fmt = lambda x: f'{x:,.2f}'
pct = lambda new, old: f'{100 * (new - old) / old:+.2f} %'
rows = []
for fork, variant in (('Osaka', 'x'), ('Bogota', 'g')):
    for level in (44, 65, 87):
        ref_layout = 'G' if fork == 'Bogota' else ('DFX' if level == 65 else 'X')
        ref = base[level, fork.lower(), ref_layout]
        deploy, stats = suite(f'{variant}{level}-{fork.lower()}', level)
        v = stats['valid']
        creations = parse(f'rows{level}{"g" if variant == "g" else ""}-{fork.lower()}')[0]
        assert len(creations) % 100 == 0
        g_exec, g_tx = generic(level, fork)
        rows.append(dict(level=level, fork=fork, ref=ref_layout, name=f'DFX{level}{variant.upper()}2',
                         ref_exec=float(ref['execution_mean']), exec=v['mean'], min=v['min'], max=v['max'],
                         ref_receipt=float(ref['receipt_mean']), receipt=v['receipt'],
                         ref_shared=int(ref['shared_deploy']), shared=sum(deploy),
                         ref_key=float(ref['rows_per_key']), key=sum(creations) / 100,
                         ref_contracts=int(ref['contracts_per_key']), contracts=len(creations) // 100,
                         largest=max(creations), generic_exec=g_exec, generic_tx=g_tx))

print('| Level | Fork | Reference | Execution | Tail layout | Execution | Saved | |')
print('|---|---|---|---:|---|---:|---:|---:|')
for r in rows:
    assert r['ref_exec'] - r['exec'] == r['ref_receipt'] - r['receipt'] or abs((r['ref_exec'] - r['exec']) - (r['ref_receipt'] - r['receipt'])) < 0.005
    print(f"| {r['level']} | {r['fork']} | {r['ref']} | {fmt(r['ref_exec'])} | {r['name']} | **{fmt(r['exec'])}** "
          f"| {fmt(r['ref_exec'] - r['exec'])} | {pct(r['exec'], r['ref_exec'])} |")

print()
print('| Level | Fork | Reference | Rows per key | Contracts | Tail layout | Rows per key | Contracts | Saved | |')
print('|---|---|---|---:|---:|---|---:|---:|---:|---:|')
for r in rows:
    print(f"| {r['level']} | {r['fork']} | {r['ref']} | {fmt(r['ref_key'])} | {r['ref_contracts']} | {r['name']} | **{fmt(r['key'])}** "
          f"| {r['contracts']} | {fmt(r['ref_key'] - r['key'])} | {pct(r['key'], r['ref_key'])} |")

print()
print('| Level | Fork | Reference | Shared contracts | Tail layout | Shared contracts | Difference | Largest row creation |')
print('|---|---|---|---:|---|---:|---:|---:|')
for r in rows:
    print(f"| {r['level']} | {r['fork']} | {r['ref']} | {r['ref_shared']:,} | {r['name']} | {r['shared']:,} "
          f"| {r['shared'] - r['ref_shared']:+,} | {r['largest']:,} |")

print()
print('| Level | Fork | Generic tx | Reference tx | Break-even | Tail tx | Break-even |')
print('|---|---|---:|---:|---:|---:|---:|')
for r in rows:
    before = ceil(r['ref_key'] / (r['generic_tx'] - r['ref_receipt']))
    after = ceil(r['key'] / (r['generic_tx'] - r['receipt']))
    r['break_ref'], r['break'] = before, after
    print(f"| {r['level']} | {r['fork']} | {r['generic_tx']:,.0f} | {r['ref_receipt']:,.0f} | {before} tx | {r['receipt']:,.0f} | **{after} tx** |")

with open(LOGS / 'summary.csv', 'w', newline='') as fh:
    w = csv.writer(fh)
    keys = ['level', 'fork', 'ref', 'ref_exec', 'name', 'exec', 'min', 'max', 'ref_receipt', 'receipt', 'ref_shared', 'shared',
            'ref_key', 'key', 'ref_contracts', 'contracts', 'largest', 'break_ref', 'break']
    w.writerow(['level', 'fork', 'reference', 'reference_execution', 'layout', 'execution_mean', 'execution_min', 'execution_max',
                'reference_receipt', 'receipt_mean', 'reference_shared_deploy', 'shared_deploy', 'reference_rows_per_key',
                'rows_per_key', 'reference_contracts_per_key', 'contracts_per_key', 'largest_row_creation',
                'reference_break_even_tx', 'break_even_tx'])
    for r in rows:
        w.writerow([r[k] for k in keys])
