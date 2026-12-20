#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Probe the V15 proxy with 4,096 extra ML-DSA-65 signatures."""
import json
from pathlib import Path
import sys

from eth_abi import encode
from eth_utils import keccak

from limit65 import call, checked_limit
from warm65 import PROXY, contracts, helper_mode, pair, unhex


def main(compiled):
    assert helper_mode() == "1"
    wallet = keccak(text="verify(bytes,bytes32,bytes)")[:4]
    fips = keccak(text="verify(bytes,bytes,bytes,bytes)")[:4]
    code = contracts(compiled, 65)
    expected = {"wallet": wallet + bytes(28), "fips": (1).to_bytes(32, "big")}
    peaks, successes = {}, {"wallet": 0, "fips": 0}
    total = 0
    for line in sys.stdin:
        data = json.loads(line)
        assert data["key"] == 32 + total // 32 and len(data["samples"]) == 32
        key = unhex(data["blob"])
        assert len(key) == 38112
        for index, (digest, signature) in enumerate(data["samples"]):
            message, sig = unhex(digest), unhex(signature)
            assert len(message) == 32 and len(sig) == 3309
            requests = {
                "wallet": wallet + encode(["bytes", "bytes32", "bytes"], [key, message, sig]),
                "fips": fips + encode(["bytes"] * 4, [key, message, sig, b""]),
            }
            for route, payload in requests.items():
                # Test exactly 599,999 on a fresh VM independently of the gas meter.
                successes[route] += int(call(code, payload, expected[route], 599999, PROXY))
                spent = pair(code, payload, expected[route], PROXY)[0]
                if route not in peaks or spent > peaks[route][0]:
                    peaks[route] = (spent, data["key"], index, payload)
            total += 1
    assert total == 4096
    for route, (peak, key_index, index, request) in peaks.items():
        limit, _ = checked_limit(peak, lambda g: call(code, request, expected[route], g, PROXY), None, 65)
        print("ML-DSA-65", route, "proxy, keys 32 to 159")
        print("Success at 599999 gas", successes[route], "/", total)
        print("Highest cold execution", peak, "key", key_index, "sample", index)
        print("Minimum gas to forward for this input", limit)
    assert successes["wallet"] == total


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    main(Path(sys.argv[1]))
