# SPDX-License-Identifier: MIT
"""Paired cold execution over 1,024 additional deterministic Noble signatures."""
import csv
import json
import os
from pathlib import Path
from statistics import mean
import sys

from eth_abi import encode
from eth_utils import keccak

from limit65 import call, forwarding_limit
from warm65 import IMPL, PROXY, contracts, pair, unhex


def main(old, new, output):
    codes = [contracts(old, previous=True), contracts(new)]
    packed = os.getenv('MLDSA65_PACKED') == '1'
    rows = []
    margins = {}
    for line in sys.stdin:
        record = json.loads(line)
        key = unhex(record['blob'])
        assert record['key'] == len(rows) // 32 and len(key) == 38112
        assert len(record['samples']) == 32
        for i, (msg, signature) in enumerate(record['samples']):
            digest, sig = unhex(msg), unhex(signature)
            assert len(digest) == 32 and len(sig) == 3309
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
                    assert max(row['current_' + route], row['current_' + route + '_proxy']) < 600000
                    used = row['current_' + route + '_proxy']
                    cap, below = forwarding_limit(
                        used, lambda gas: call(codes[1], data, expected, gas, PROXY), margins.get(route))
                    margins[route] = cap - used - used//63
                    row[route + '_forwarded'] = cap
                    row[route + '_success_599999'] = int(below)
                    assert call(codes[1], data, expected, 607000, PROXY)
            rows.append(row)
    assert len(rows) == 1024
    if packed:
        print('OK: 1024 wallet and 1024 FIPS calls succeeded with 607000 gas forwarded to the proxy')
        for kind in ('wallet', 'fips'):
            print(kind, 'proxy, max minimum forwarded', max(r[kind + '_forwarded'] for r in rows),
                  'success at 599999', sum(r[kind + '_success_599999'] for r in rows))
    with output.open('w', newline='') as f:
        writer = csv.DictWriter(f, fieldnames=rows[0].keys(), lineterminator='\n')
        writer.writeheader()
        writer.writerows(rows)
    for route in ('wallet', 'fips', 'wallet_proxy', 'fips_proxy'):
        old, new = ([r[t + '_' + route] for r in rows] for t in ('previous', 'current'))
        print(route, '1024 cold calls, previous mean', round(mean(old), 2),
              'current mean', round(mean(new), 2), 'range', min(new), max(new),
              'below 600000', sum(g < 600000 for g in new),
              'improved', sum(b < a for a, b in zip(old, new)))


if __name__ == '__main__':
    if not __debug__:
        raise RuntimeError('Run without -O so assertions are enabled')
    main(*map(Path, sys.argv[1:]))
