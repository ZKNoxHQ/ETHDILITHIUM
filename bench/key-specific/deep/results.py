# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Tables of deep/README.md from the logs of deep/run.sh, slab/run.sh and tail/run.sh."""
import csv, json, re
from math import ceil
from pathlib import Path

HERE = Path(__file__).resolve().parent
KS = HERE.parent
OK = {'direct', 'direct-sized', 'pk', 'setKey'}
SUITE = {'badmsg', 'badsig', 'boundaries', 'boundaries_tail', 'fips', 'fips-ctx', 'otherkey', 'shortsig', 'valid'}
# 65 adds the boundary set of glam. A slab layout adds the cases of
# slab/scen.mjs: otherroot, and with several key contracts swapped and dangling.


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


def suite(path, level, slabs, contracts):
    deploy, stats, ok = parse(path)
    several = slabs and contracts > 1
    assert ok == OK | ({'dangling'} if several else set()), (path, sorted(ok))
    want = SUITE | ({'boundaries_glam'} if level == 65 else set()) | ({'otherroot'} if slabs else set()) | ({'swapped'} if several else set())
    assert set(stats) == want, (path, sorted(stats))
    assert stats['valid']['n'] == stats['badmsg']['n'] == 100 and stats['boundaries_tail']['n'] == 64, path
    return deploy, stats


def generic(level):
    """Committed execution and receipt of the generic verifier in the Bogota profile."""
    if level == 65:
        s = json.loads((KS / 'fast/logs/Bogota-generic.json').read_text())['samples']
        assert len(s) == 100
        return sum(x['exec'] for x in s) / 100, sum(x['receipt'] for x in s) / 100
    for r in csv.DictReader(open(KS / 'levels/logs/summary.csv')):
        if (r['level'], r['fork']) == (str(level), 'Bogota'):
            return float(r['generic_exec']), float(r['generic_tx'])
    raise KeyError(level)


for level in (65, 44, 87):
    _, stats, _ = parse(f'deep/logs/random-q{level}g-bogota.txt')
    assert set(stats) == {'random-valid', 'random-flip'} and stats['random-valid']['n'] == stats['random-flip']['n'] == 192, level
for name in ('diff', 'mutants'):
    text = (HERE / f'logs/{name}.txt').read_text()
    assert all(f'forward{level}:' in text for level in (44, 65, 87)) and 'survivor' not in text, name
assert all(' 0 alive' in line for line in (HERE / 'logs/mutants.txt').read_text().splitlines() if line.startswith('forward'))

fmt = lambda x: f'{x:,.2f}'
# (level, G2 layout, its log, its key creations, G3 layout, its log, its key creations)
RUNS = [(44, 'DFQ44G2', 'slab/logs/q44g-bogota.txt', 'slab/logs/slabs44g-bogota.txt', 'DFQ44G3', 'deep/logs/q44g-bogota.txt', 'slab/logs/slabs44g-bogota.txt'),
        (65, 'DFQ65G2', 'slab/logs/q65g-bogota.txt', 'slab/logs/slabs65g-bogota.txt', 'DFQ65G3', 'deep/logs/q65g-bogota.txt', 'slab/logs/slabs65g-bogota.txt'),
        (87, 'DFQ87G2', 'slab/logs/q87g-bogota.txt', 'slab/logs/slabs87g-bogota.txt', 'DFQ87G3', 'deep/logs/q87g-bogota.txt', 'slab/logs/slabs87g-bogota.txt'),
        (44, 'DFX44G2', 'tail/logs/g44-bogota.txt', 'tail/logs/rows44g-bogota.txt', 'DFX44G3', 'deep/logs/g44-bogota.txt', 'tail/logs/rows44g-bogota.txt'),
        (87, 'DFX87G2', 'tail/logs/g87-bogota.txt', 'tail/logs/rows87g-bogota.txt', 'DFX87G3', 'deep/logs/g87-bogota.txt', 'tail/logs/rows87g-bogota.txt')]
rows = []
for level, old, old_log, old_keys, new, new_log, new_keys in RUNS:
    r = dict(level=level, old=old, new=new)
    for tag, log, keys in (('old', old_log, old_keys), ('new', new_log, new_keys)):
        creations = parse(keys)[0]
        deploy, stats = suite(log, level, new.startswith('DFQ'), len(creations) // 100) if tag == 'new' else parse(log)[:2]
        assert len(creations) % 100 == 0 and stats['valid']['n'] == 100
        r[tag + '_valid'], r[tag + '_shared'] = stats['valid'], sum(deploy)
        r[tag + '_key'], r[tag + '_contracts'] = sum(creations) / 100, len(creations) // 100
    r['saved'] = r['old_valid']['mean'] - r['new_valid']['mean']
    assert r['saved'] == r['old_valid']['receipt'] - r['new_valid']['receipt']
    r['generic_exec'], r['generic_tx'] = generic(level)
    for tag in ('old', 'new'):
        r[tag + '_break'] = ceil(r[tag + '_key'] / (r['generic_tx'] - r[tag + '_valid']['receipt']))
    rows.append(r)

print('| Level | G2 layout | Execution | G3 layout | Execution | Saved | | Receipt |')
print('|---|---|---:|---|---:|---:|---:|---:|')
for r in rows:
    print(f"| {r['level']} | {r['old']} | {fmt(r['old_valid']['mean'])} | {r['new']} | **{fmt(r['new_valid']['mean'])}** | {fmt(r['saved'])} | "
          f"{-100 * r['saved'] / r['old_valid']['mean']:.2f} % | {fmt(r['new_valid']['receipt'])} |")
print()
print('| Level | Layout | Implementation creation | Against G2 | Per key, as G2 | Generic tx | Break-even, G2 | Break-even |')
print('|---|---|---:|---:|---:|---:|---:|---:|')
for r in rows:
    assert r['new_key'] == r['old_key'] and r['new_contracts'] == r['old_contracts']
    print(f"| {r['level']} | {r['new']} | {r['new_shared']:,} | {r['new_shared'] - r['old_shared']:+,} | {fmt(r['new_key'])} | "
          f"{r['generic_tx']:,.0f} | {r['old_break']} tx | {r['new_break']} tx |")

with open(HERE / 'logs/summary.csv', 'w', newline='') as fh:
    w = csv.writer(fh)
    w.writerow(['level', 'fork', 'reference', 'reference_execution', 'layout', 'execution_mean', 'execution_min', 'execution_max',
                'reference_receipt', 'receipt_mean', 'reference_shared_deploy', 'shared_deploy', 'reference_key_mean', 'key_mean',
                'contracts_per_key', 'generic_tx', 'reference_break_even_tx', 'break_even_tx'])
    for r in rows:
        w.writerow([r['level'], 'bogota', r['old'], r['old_valid']['mean'], r['new'], r['new_valid']['mean'], r['new_valid']['min'],
                    r['new_valid']['max'], r['old_valid']['receipt'], r['new_valid']['receipt'], r['old_shared'], r['new_shared'],
                    r['old_key'], r['new_key'], r['new_contracts'], r['generic_tx'], r['old_break'], r['new_break']])
