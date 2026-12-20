#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Probe the proxy with 4,096 extra ML-DSA-65 or ML-DSA-87 signatures."""
import csv
import json
from pathlib import Path
import sys

from eth_abi import encode
from eth_utils import keccak

from limit65 import call, checked_limit
from warm65 import PROBES, PROXY, contracts, helper_mode, pair, unhex


def main(compiled, level=65, output=None):
    pk_len, sig_len = {65: (38112, 3309), 87: (67680, 4627)}[level]
    assert helper_mode() == "1"
    wallet = keccak(text="verify(bytes,bytes32,bytes)")[:4]
    fips = keccak(text="verify(bytes,bytes,bytes,bytes)")[:4]
    code = contracts(compiled, level)
    expected = {"wallet": wallet + bytes(28), "fips": (1).to_bytes(32, "big")}
    peaks, successes = {}, {r: dict.fromkeys(PROBES[level], 0) for r in expected}
    rows = []
    total = 0
    for line in sys.stdin:
        data = json.loads(line)
        assert data["key"] == 32 + total // 32 and len(data["samples"]) == 32
        key = unhex(data["blob"])
        assert len(key) == pk_len
        for index, (digest, signature) in enumerate(data["samples"]):
            message, sig = unhex(digest), unhex(signature)
            assert len(message) == 32 and len(sig) == sig_len
            requests = {
                "wallet": wallet + encode(["bytes", "bytes32", "bytes"], [key, message, sig]),
                "fips": fips + encode(["bytes"] * 4, [key, message, sig, b""]),
            }
            row = dict(key=data["key"], sample=index)
            for route, payload in requests.items():
                # Each probe runs in its own fresh VM independently of the gas meter.
                for cap in PROBES[level]:
                    passed = int(call(code, payload, expected[route], cap, PROXY))
                    row[f"{route}_success_{cap}"] = passed
                    successes[route][cap] += passed
                spent = pair(code, payload, expected[route], PROXY)[0]
                row[route + "_proxy"] = spent
                if route not in peaks or spent > peaks[route][0]:
                    peaks[route] = (spent, data["key"], index, payload)
            rows.append(row)
            total += 1
    assert total == 4096
    for route, (peak, key_index, index, request) in peaks.items():
        limit, _ = checked_limit(peak, lambda g: call(code, request, expected[route], g, PROXY), None, level)
        print(f"ML-DSA-{level}", route, "proxy, keys 32 to 159")
        for cap, count in successes[route].items():
            print("Success at", cap, "gas", count, "/", total)
        print("Highest cold execution", peak, "key", key_index, "sample", index)
        print("Minimum gas to forward for this input", limit)
    if level == 65:
        assert successes["wallet"][599999] == total
    if output is not None:
        with output.open("w", newline="") as stream:
            writer = csv.DictWriter(stream, fieldnames=rows[0].keys(), lineterminator="\n")
            writer.writeheader()
            writer.writerows(rows)


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    main(Path(sys.argv[1]), int(sys.argv[2]) if len(sys.argv) > 2 else 65,
         Path(sys.argv[3]) if len(sys.argv) > 3 else None)
