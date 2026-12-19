# SPDX-License-Identifier: MIT
"""Paired cold execution over 1,024 additional deterministic Noble signatures."""
import csv
import json
from pathlib import Path
from statistics import mean
import sys

from eth_abi import encode
from eth_utils import keccak

from warm65 import IMPL, contracts, pair, unhex


def main(old, new, output, level=65):
    pk_bytes, sig_bytes = {44:(21216,2420),65:(38112,3309),87:(67680,4627)}[level]
    print(f"ML-DSA-{level}")
    codes = [contracts(old, level), contracts(new, level)]
    rows = []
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
            rows.append(row)
    assert len(rows) == 1024
    with output.open('w', newline='') as f:
        writer = csv.DictWriter(f, fieldnames=rows[0].keys(), lineterminator='\n')
        writer.writeheader()
        writer.writerows(rows)
    for route in ('wallet', 'fips'):
        old, new = ([r[t + '_' + route] for r in rows] for t in ('previous', 'current'))
        print(route, '1024 direct cold calls, previous mean', round(mean(old), 2),
              'current mean', round(mean(new), 2), 'range', min(new), max(new),
              'below 500000', sum(g < 500000 for g in new),
              'below 600000', sum(g < 600000 for g in new),
              'improved', sum(b < a for a, b in zip(old, new)))


if __name__ == '__main__':
    if not __debug__:
        raise RuntimeError('Run without -O so assertions are enabled')
    main(*map(Path, sys.argv[1:4]), level=int(sys.argv[4]) if len(sys.argv)>4 else 65)
