#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Replay variable-length KATs with 799,999 gas forwarded to the ERC-1967 proxy."""
import csv
import json
from pathlib import Path
import sys
from eth_abi import encode
from eth_utils import keccak
from limit65 import call, forwarding_limit
from warm65 import PROXY, contracts, pair, unhex


def main(compiled, results, level=65):
    assert level in (44, 65, 87)
    code = contracts(compiled, level)
    vectors = json.loads(Path(f"out/inputs/{level}/mldsa{level}_vectors.json").read_text())["vectors"]
    with (results / "execution.csv").open() as f:
        costs = {r["input"]: int(r["current_proxy"]) for r in csv.DictReader(f)}
    assert len(vectors) == 100
    selector = keccak(text="verify(bytes,bytes,bytes,bytes)")[:4]
    expected = (1).to_bytes(32, "big")
    rows = []
    margin = None
    for i, vector in enumerate(vectors):
        key, message, signature = (unhex(vector[k]) for k in ("blob", "msg", "sig"))
        request = selector + encode(["bytes"]*4, [key, message, signature, b""])
        gas = pair(code, request, expected, PROXY)[0]
        assert gas == costs[vector["name"]] and int(vector["tcId"]) == i

        def succeeds(limit):
            return call(code, request, expected, limit, PROXY)

        cap, ok = forwarding_limit(gas, succeeds, margin, probe=799999)
        margin = cap - gas - gas // 63
        assert ok == (cap < 800000) and cap >= gas
        rows.append((i, len(message), gas, cap, int(ok)))
    with (results / "kat_limits.csv").open("w") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(["kat", "message_bytes", "cold_proxy_execution", "minimum_forwarded", "success_799999"])
        writer.writerows(rows)
    print("KATs with cold execution below 800000", sum(row[2] < 800000 for row in rows))
    print("KATs verified with 799999 forwarded", sum(row[4] for row in rows))


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    main(Path(sys.argv[1]), Path(sys.argv[2]), int(sys.argv[3]) if len(sys.argv) > 3 else 65)
