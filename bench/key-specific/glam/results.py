# SPDX-License-Identifier: MIT
"""Tables of glam/README.md from the harness logs written by glam/run.sh."""
import csv, re
from pathlib import Path

LOGS = Path(__file__).resolve().parent / 'logs'
SUITE = ['badmsg', 'badsig', 'boundaries', 'direct', 'direct-sized', 'fips', 'fips-ctx',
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
    labels = set(stats) | ok
    need = SUITE + (['boundaries_glam'] if level == 65 and name.startswith('g') else [])
    assert set(need) <= labels, (name, set(need) - labels)
    assert {'direct', 'direct-sized', 'pk', 'setKey'} <= ok, name
    assert stats['valid']['n'] == 100
    return deploy, stats


rows, csv_rows = [], []
fmt = lambda x: f'{x:,.2f}'
print('| Level | Fork | Layout | Execution | Saved | Receipt | Saved per tx |')
print('|---|---|---|---:|---:|---:|---:|')
for level in (65, 44, 87):
    for fork, variant in (('osaka', 'x'), ('bogota', 'g')):
        d_deploy, d = parse(f'dfx{level}-{fork}')[:2]
        dv = d['valid']
        assert dv['n'] == 100 and d['badmsg']['n'] == 100
        print(f'| {level} | {fork.capitalize()} | DFX | {fmt(dv["mean"])} | | {fmt(dv["receipt"])} | |')
        csv_rows.append([level, fork, 'DFX', dv['mean'], dv['receipt'], sum(d_deploy)])
        if level == 65 and variant == 'x':
            continue
        v_deploy, v = suite(f'{variant}{level}-{fork}', level)
        vv = v['valid']
        print(f'| {level} | {fork.capitalize()} | {variant.upper()} | {fmt(vv["mean"])} | {fmt(dv["mean"] - vv["mean"])} '
              f'| {fmt(vv["receipt"])} | {fmt(dv["receipt"] - vv["receipt"])} |')
        csv_rows.append([level, fork, variant.upper(), vv['mean'], vv['receipt'], sum(v_deploy)])

print()
print('| Level | Fork | Layout | Shared contracts | Rows per key | Contracts per key |')
print('|---|---|---|---:|---:|---:|')
for level in (65, 44, 87):
    for fork, variant in (('osaka', 'x'), ('bogota', 'g')):
        for layout in ('DFX', variant.upper()):
            if level == 65 and layout == 'X':
                continue
            run = f'{"dfx" if layout == "DFX" else variant}{level}-{fork}'
            shared = sum(parse(run)[0])
            inst = f'rows{level}{"g" if layout == "G" else ""}-{fork}'
            creations = parse(inst)[0]
            keys = 100
            assert len(creations) % keys == 0
            per_key = sum(creations) / keys
            print(f'| {level} | {fork.capitalize()} | {layout} | {shared:,} | {fmt(per_key)} | {len(creations) // keys} |')
            for r in csv_rows:
                if r[:3] == [level, fork, layout]:
                    r += [per_key, len(creations) // keys]

with open(LOGS / 'summary.csv', 'w', newline='') as fh:
    w = csv.writer(fh)
    w.writerow(['level', 'fork', 'layout', 'execution_mean', 'receipt_mean', 'shared_deploy', 'rows_per_key', 'contracts_per_key'])
    w.writerows(csv_rows)

# Three levels on one chain. DFX and X share one SHAKE256 helper between the
# levels, every G implementation embeds its own.
deploys = lambda run: parse(run)[0]
totals = {}
for fork in ('osaka', 'bogota'):
    dfx = [deploys(f'dfx{level}-{fork}') for level in (65, 44, 87)]
    helper = dfx[0][0]
    assert all(len(d) == 2 and d[0] == helper for d in dfx)
    base = helper + sum(d[1] for d in dfx)
    if fork == 'osaka':
        alt = [dfx[0]] + [deploys(f'x{level}-osaka') for level in (44, 87)]
        assert all(len(d) == 2 and d[0] == helper for d in alt)
        totals[fork] = (base, helper + sum(d[1] for d in alt), 'DFX65, X44, X87')
    else:
        alt = [deploys(f'g{level}-bogota') for level in (65, 44, 87)]
        assert all(len(d) == 1 for d in alt)
        totals[fork] = (base, sum(d[0] for d in alt), 'G65, G44, G87')
print()
print('| Fork | DFX, three levels | New layouts | Three levels | Difference |')
print('|---|---:|---|---:|---:|')
for fork, (base, new, names) in totals.items():
    print(f'| {fork.capitalize()} | {base:,} | {names} | {new:,} | {new - base:+,} |')

base, new, _ = totals['bogota']
extra = new - base
mean = lambda run, label='valid': parse(run)[1][label]['mean']
per_key = lambda run: sum(deploys(run)) / 100
print()
print(f'Bogota, three levels: {extra:,} more for G, repaid after')
for level in (65, 44, 87):
    key = per_key(f'rows{level}-bogota') - per_key(f'rows{level}g-bogota')
    ver = mean(f'dfx{level}-bogota') - mean(f'g{level}-bogota')
    assert key > 0 and ver > 0
    print(f'  {level}: {-(-extra // key):.0f} keys ({key:,.2f} each) or {-(-extra // ver):.0f} verifications ({ver:,.2f} each)')

print()
print('| Fork | Layout | Largest shared creation | Largest per-key creation |')
print('|---|---|---:|---:|')
for layout, shared_runs, row_runs in (
        ('DFX', [f'dfx{l}-bogota' for l in (65, 44, 87)], [f'rows{l}-bogota' for l in (65, 44, 87)]),
        ('G', [f'g{l}-bogota' for l in (65, 44, 87)], [f'rows{l}g-bogota' for l in (65, 44, 87)])):
    shared = max(max(deploys(r)) for r in shared_runs)
    row = max(max(deploys(r)) for r in row_runs)
    print(f'| Bogota | {layout} | {shared:,} | {row:,} |')

# Key-specific tables of the root README: the layout of this branch for each
# fork (Osaka: DFX65, X44, X87; Bogota: G) against the generic verifier, with
# the committed generic receipts and the committed DFX per-key costs (X keeps
# the DFX rows). G per-key costs are the harness means above.
import json
from math import ceil
KS = Path(__file__).resolve().parents[1]
levels = {(r['level'], r['fork']): r for r in csv.DictReader(open(KS / 'levels/logs/summary.csv'))}


def generic(level, fork):
    if level == 65:
        s = json.loads((KS / f'fast/logs/{fork}-generic.json').read_text())['samples']
        assert len(s) == 100
        return sum(x['exec'] for x in s) / 100, sum(x['receipt'] for x in s) / 100
    r = levels[(str(level), fork)]
    return float(r['generic_exec']), float(r['generic_tx'])


def dfx_key(level, fork):
    if level == 65:
        rows = list(csv.DictReader(open(KS / f'fast/logs/{fork}.csv')))
        assert len(rows) == 100
        return sum(float(r['Dinstall']) for r in rows) / 100
    return float(levels[(str(level), fork)]['key'])


table1, table2 = [], []
for fork in ('Osaka', 'Bogota'):
    for level in (44, 65, 87):
        layout = 'G' if fork == 'Bogota' else ('DFX' if level == 65 else 'X')
        run = {'G': f'g{level}-bogota', 'X': f'x{level}-osaka', 'DFX': f'dfx{level}-osaka'}[layout]
        v = parse(run)[1]['valid']
        g_exec, g_tx = generic(level, fork)
        if layout == 'G':
            creations = deploys(f'rows{level}g-bogota')
            key, contracts = sum(creations) / 100, len(creations) // 100
        else:
            key, contracts = dfx_key(level, fork), {44: 4, 65: 6, 87: 8}[level]
        shared = sum(deploys(run))
        saved = g_tx - v['receipt']
        table1.append(f'| {level} | {fork} | {layout} | {g_exec:,.0f} | **{v["mean"]:,.0f}** | {g_tx:,.0f} | {v["receipt"]:,.0f} | {saved:,.0f} |')
        table2.append(f'| {level} | {fork} | {layout} | {contracts} | {key:,.0f} | {key + shared:,.0f} | **{ceil(key / saved)} tx** |')
print()
print('Root README')
print()
print('| Level | Fork | Layout | Generic execution | Key-specific execution | Generic tx | Key-specific tx | Gas saved per tx |')
print('|:---|:---|:---|---:|---:|---:|---:|---:|')
print('\n'.join(table1))
print()
print('| Level | Fork | Layout | Contracts per key | Gas per key | Gas including shared deployment | Break-even with shared contracts in place |')
print('|:---|:---|:---|---:|---:|---:|---:|')
print('\n'.join(table2))
