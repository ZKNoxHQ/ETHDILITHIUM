# SPDX-License-Identifier: MIT
"""Tables of sring/README.md from the logs of sring/run.sh.

python3 sring/results.py                              the layouts side by side
python3 sring/results.py profile NAME PROFILE         one verification by component (ksbench profile)
"""
import csv, json, re, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
# Layout: (suite log, installation log). All three run the suite of slab/scen.mjs.
LAYOUTS = {
    'DFQ44G3': ('q44g-bogota', 'slabs44g-bogota'),
    'DFS44G3': ('s44-bogota', 'slabs44s-bogota'),
    'DFS44G3C': ('s44c-bogota', 'slabs44sc-bogota'),
}
OK = {'direct', 'direct-sized', 'pk', 'setKey'}
STATS = {'badmsg', 'badsig', 'boundaries', 'boundaries_tail', 'fips', 'fips-ctx', 'otherkey', 'otherroot', 'shortsig', 'valid'}
SHAKE = {130, 64, 864}      # input bytes of the three SHAKE256 calls: mu, challenge, final hash
KERNELS = {116: 'Hint parser', 582: 'Responses (calls)', 160: 'Challenge (call)', 10240: 'Terminal (call)'}
ORDER = ['Proxy', 'Host frame', 'Decode (4)', 'Forward transforms (5)', 'Inverse, hints, w1 (4)', 'Hint parser',
         'Responses (calls)', 'Challenge (call)', 'Terminal (call)', 'Key contracts', 'SHAKE256']


def parse(path):
    text = (HERE / 'logs' / path).read_text()
    assert 'MISMATCH' not in text, path
    deploy = [int(x) for x in re.search(r'^deploy \[([0-9, ]*)\]', text, re.M)[1].split(',') if x.strip()]
    stats, ok = {}, set()
    for line in text.splitlines():
        m = re.match(r'^(\S+)\s+n=\s*(\d+) mean ([\d.]+) min (\d+) max (\d+) receipt ([\d.]+)$', line)
        if m:
            stats[m[1]] = dict(n=int(m[2]), mean=float(m[3]), min=int(m[4]), max=int(m[5]), receipt=float(m[6]))
        elif re.match(r'^(\S+)\s+ok$', line):
            ok.add(line.split()[0])
    return deploy, stats, ok


def profile(name, path):
    """Gas of verification 0 by component. The kernels of DFS44G3 run in the
    host frame: their share is the static gas of sring/generated/tail.json
    (straight-line code, run once per response, polynomial or row)."""
    calls = json.loads(Path(path).read_text())['calls']
    assert calls[0][0] == 1 and calls[1][0] == 2 and all(c[0] == 3 for c in calls[2:])
    host = calls[1][1]
    out = dict.fromkeys(ORDER, 0)
    out['Proxy'] = calls[0][3] - calls[1][3]
    out['Host frame'] = calls[1][3]
    for depth, to, n, used in calls[2:]:
        assert to != host or n in KERNELS or n in SHAKE, n
        kind = 'Key contracts' if to != host else KERNELS.get(n, 'SHAKE256')
        out[kind] += used
        out['Host frame'] -= used
    if name.startswith('DFS'):
        gas = json.loads((HERE / f'generated/tail{name[7:].lower()}.json').read_text())['gas']
        for kind, n, key in (('Decode (4)', 4, 'decode'), ('Forward transforms (5)', 5, 'forward'), ('Inverse, hints, w1 (4)', 4, 'inverse')):
            out[kind] = n * gas[key]
            out['Host frame'] -= out[kind]
    assert sum(out.values()) == calls[0][3]
    return '\n'.join(f'{k}: {out[k]}' for k in ORDER) + f'\nTotal: {calls[0][3]}'


def install(path):
    d, _, _ = parse(path)
    assert len(d) % 100 == 0
    return len(d) // 100, sum(d) / 100, max(d)


def generic():
    """Committed receipt of the generic ML-DSA-44 verifier in the Bogota profile."""
    for r in csv.DictReader(open(ROOT / 'levels/logs/summary.csv')):
        if (r['level'], r['fork']) == ('44', 'Bogota'):
            return float(r['generic_tx'])
    raise KeyError('44')


def table():
    f = lambda x: f'{x:,.2f}'
    g = generic()
    runs = {}
    for name, (suite, inst) in LAYOUTS.items():
        deploy, stats, ok = parse(suite + '.txt')
        assert ok == OK and set(stats) == STATS, (name, sorted(ok), sorted(stats))
        assert stats['valid']['n'] == stats['badmsg']['n'] == 100 and stats['boundaries_tail']['n'] == 64
        runs[name] = dict(deploy=deploy[0], valid=stats['valid'], install=install(inst + '.txt'),
                          calls=sum(x['n'] for x in stats.values()))
    print('| Layout | Execution | min | max | Receipt | Implementation creation | Key contracts | Per key | Break-even |')
    print('|---|---:|---:|---:|---:|---:|---:|---:|---:|')
    for name, r in runs.items():
        v, (n, per, largest) = r['valid'], r['install']
        print(f'| {name} | {f(v["mean"])} | {v["min"]:,} | {v["max"]:,} | {f(v["receipt"])} | {r["deploy"]:,} | {n} | {f(per)} | '
              f'{-(-per // (g - v["receipt"])):,.0f} tx |')
    old = runs['DFQ44G3']
    for name in ('DFS44G3', 'DFS44G3C'):
        new = runs[name]
        saved = old['valid']['mean'] - new['valid']['mean']
        extra = new['install'][1] - old['install'][1]
        print(f'{name} against DFQ44G3: {f(saved)} gas less per verification, {100 * saved / old["valid"]["mean"]:.2f} %; '
              f'{f(abs(extra))} gas {"more" if extra > 0 else "less"} per key')
    a, b = runs['DFS44G3'], runs['DFS44G3C']
    more, less = b['valid']['mean'] - a['valid']['mean'], a['install'][1] - b['install'][1]
    print(f'DFS44G3C against DFS44G3: {f(more)} gas more per verification, {f(less)} gas less per key: '
          f'the inline form pays back after {-(-less // more):,.0f} verifications of one key')
    print('largest creation of a key contract:', ', '.join(f'{name} {r["install"][2]:,}' for name, r in runs.items()))
    print('calls with gas per layout:', ', '.join(f'{name} {r["calls"]}' for name, r in runs.items()))
    print()
    comp = {name: dict(line.split(': ') for line in (HERE / 'logs' / f'{suite}-profile.txt').read_text().splitlines())
            for name, (suite, _) in LAYOUTS.items()}
    print('| Component (key 0) | ' + ' | '.join(LAYOUTS) + ' |')
    print('|---|' + '---:|' * len(LAYOUTS))
    for k in ORDER + ['Total']:
        print(f'| {k} | ' + ' | '.join(f'{int(comp[name][k]):,}' for name in LAYOUTS) + ' |')


if __name__ == '__main__':
    if sys.argv[1:2] == ['profile']:
        print(profile(*sys.argv[2:4]))
    else:
        table()
