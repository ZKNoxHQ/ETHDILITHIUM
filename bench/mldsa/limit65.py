# SPDX-License-Identifier: MIT
"""Check execution gas and the gas that a caller must forward separately.

Run after upgrade65.py with the same compiled directory and execution CSV.
Each trial starts cold, with only the transaction recipient warmed. This
tests direct and ERC-1967 calls, excluding the measuring wrapper itself.
"""
import csv
from pathlib import Path
import sys
from collections import Counter

from eth_utils import keccak
import pyrevm

from warm65 import CALLER, IMPL, METER, PROBES, PROXY, SLOT, address, contracts, payloads


def call(code, data, expected, limit, target):
    # Warm the recipient. Copy the full input at 0x60, then STATICCALL
    # with a literal PUSH3 gas amount. Return success, size and output.
    dst = target.to_bytes(2, "big")
    wrapper = (b"\x61" + dst + bytes.fromhex("3b50365f6060376020604036606061")
               + dst + b"\x62" + limit.to_bytes(3, "big")
               + bytes.fromhex("fa5f523d60205260605ff3"))
    vm = pyrevm.EVM(spec_id="CANCUN")
    for n, runtime in {**code, METER: wrapper}.items():
        vm.insert_account_info(address(n), pyrevm.AccountInfo(code=runtime))
    vm.insert_account_storage(address(PROXY), SLOT, IMPL)
    result = vm.message_call(address(CALLER), address(METER), data, gas=7000000)
    assert len(result) == 96
    ok, size = (int.from_bytes(result[i:i+32], "big") for i in (0, 32))
    if ok:
        assert size == 32 and result[64:] == expected
        return True
    assert size == 0 or (size == 4 and result[64:68] == keccak(text="HelperCallFailed()")[:4]), result.hex()
    return False


def forwarding_limit(used, succeeds, hint=None, proxy=True, probe=PROBES[65][0]):
    """Measure the first passing amount and its lower neighbour on fresh VMs."""
    at_target = succeeds(probe)
    # Estimate the next proxy margin from the last measurement. EIP-150
    # rounds to whole gas. The estimate only avoids redundant bisections.
    if hint is not None:
        cap = used + (used//63 if proxy else 0) + hint
        for guess in (cap, cap + 1, cap - 1):
            if succeeds(guess) and not succeeds(guess-1):
                assert at_target == (guess <= probe)
                return guess, at_target
    lo, hi = used - 1, used + 25000
    assert succeeds(hi)
    while hi-lo > 1:
        mid = (hi + lo) // 2
        if succeeds(mid):
            hi = mid
        else:
            lo = mid
    assert succeeds(hi) and not succeeds(hi-1)
    assert at_target == (hi <= probe)
    return hi, at_target


def checked_limit(used, succeeds, hint, level, proxy=True):
    """Test every fixed probe in addition to the measured forwarding boundary."""
    primary, *others = PROBES[level]
    cap, passed = forwarding_limit(used, succeeds, hint, proxy, primary)
    results = {primary: int(passed)}
    for probe in others:
        passed = succeeds(probe)
        assert passed == (cap <= probe)
        results[probe] = int(passed)
    return cap, results


def main(compiled, execution, output, level=65):
    code = contracts(compiled, level)
    with execution.open() as f:
        costs = {r["input"]: r for r in csv.DictReader(f)}
    rows = []
    margin = {}
    for name, data, expected in payloads(level):
        for route, target in (("direct", IMPL), ("proxy", PROXY)):
            kind = (name.split()[0], route)
            used = int(costs[name]["current_" + route])
            if level == 65:
                assert used < 600000, (name, route, used)

            def succeeds(limit):
                return call(code, data, expected, limit, target)

            cap, probes = checked_limit(used, succeeds, margin.get(kind), level, route == "proxy")
            margin[kind] = cap - used - (used//63 if route == "proxy" else 0)
            rows.append(dict(input=name, route=route, cold_execution=used, forwarded=cap,
                             margin=cap-used, **{f"success_{p}": ok for p, ok in probes.items()}))
    with output.open("w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=rows[0].keys(), lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    for kind in ("Wallet32", "Digest32"):
        for route in ("direct", "proxy"):
            group = [r for r in rows if r["input"].startswith(kind) and r["route"] == route]
            assert len(group) == 100
            print(kind, route, "max cold execution", max(r["cold_execution"] for r in group),
                  "max forwarded", max(r["forwarded"] for r in group),
                  "margin counts", dict(Counter(r["margin"] for r in group)))
            for p in PROBES[level]:
                print(kind, route, f"success at {p}", sum(r[f"success_{p}"] for r in group), "/", len(group))


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    main(*map(Path, sys.argv[1:4]), level=int(sys.argv[4]) if len(sys.argv) > 4 else 65)
