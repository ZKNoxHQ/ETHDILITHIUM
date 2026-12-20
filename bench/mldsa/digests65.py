# SPDX-License-Identifier: MIT
"""Paired cold execution over 1,024 additional deterministic Noble signatures."""
import csv
import json
from pathlib import Path
from statistics import mean
import sys

from eth_abi import encode
from eth_utils import keccak

from limit65 import call, checked_limit
from warm65 import ARCHIVED, helper_mode, IMPL, PROBES, PROXY, contracts, pair, unhex


def main(old, new, output, level=65):
    pk_bytes, sig_bytes = {44: (21216, 2420), 65: (38112, 3309), 87: (67680, 4627)}[level]
    print(f"ML-DSA-{level}")
    codes = [contracts(old, level, previous=True), contracts(new, level)]
    packed = helper_mode() == '1' or helper_mode() in ARCHIVED
    rows = []
    margins = {}
    for line in sys.stdin:
        record = json.loads(line)
        key = unhex(record['blob'])
        assert record['key'] == len(rows) // 32 and len(key) == pk_bytes
        assert len(record['samples']) == 32
        for i, (msg, signature) in enumerate(record['samples']):
            digest, sig = unhex(msg), unhex(signature)
            assert len(digest) == 32 and len(sig) == sig_bytes
            row = dict(key=record['key'], sample=i)
            for route, types, args in (
                    ('wallet', ['bytes', 'bytes32', 'bytes'], [key, digest, sig]),
                    ('fips', ['bytes'] * 4, [key, digest, sig, b''])):
                selector = keccak(text='verify(' + ','.join(types) + ')')[:4]
                expected = selector + bytes(28) if route == 'wallet' else (1).to_bytes(32, 'big')
                data = selector + encode(types, args)
                for tag, code in zip(('previous', 'current'), codes):
                    row[tag + '_' + route] = pair(code, data, expected, IMPL)[0]
                    row[tag + '_' + route + '_proxy'] = pair(code, data, expected, PROXY)[0]
                if packed:
                    if level == 65:
                        assert max(row['current_' + route], row['current_' + route + '_proxy']) < 600000
                    used = row['current_' + route + '_proxy']
                    cap, probes = checked_limit(
                        used, lambda gas: call(codes[1], data, expected, gas, PROXY), margins.get(route), level)
                    margins[route] = cap - used - used//63
                    row[route + '_forwarded'] = cap
                    for p, ok in probes.items():
                        row[route + f'_success_{p}'] = ok
                    if level == 65:
                        assert call(codes[1], data, expected, 607000, PROXY)
            rows.append(row)
    assert len(rows) == 1024
    if packed:
        if level == 65:
            print('OK: 1024 wallet and 1024 FIPS calls succeeded with 607000 gas forwarded to the proxy')
        for kind in ('wallet', 'fips'):
            peak = max(r[kind + '_forwarded'] for r in rows)
            for p in PROBES[level]:
                print(kind, 'proxy, max minimum forwarded', peak,
                      f'success at {p}', sum(r[kind + f'_success_{p}'] for r in rows))
    with output.open('w', newline='') as f:
        writer = csv.DictWriter(f, fieldnames=rows[0].keys(), lineterminator='\n')
        writer.writeheader()
        writer.writerows(rows)
    for route in ('wallet', 'fips', 'wallet_proxy', 'fips_proxy'):
        old, new = ([r[t + '_' + route] for r in rows] for t in ('previous', 'current'))
        print(route, '1024 cold calls, previous mean', round(mean(old), 2),
              'current mean', round(mean(new), 2), 'range', min(new), max(new),
              *(f'below {p+1} {sum(g <= p for g in new)}' for p in PROBES[level]),
              'improved', sum(b < a for a, b in zip(old, new)))


if __name__ == '__main__':
    if not __debug__:
        raise RuntimeError('Run without -O so assertions are enabled')
    main(*map(Path, sys.argv[1:4]), level=int(sys.argv[4]) if len(sys.argv) > 4 else 65)
