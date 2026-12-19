# SPDX-License-Identifier: MIT
"""Check execution gas and the gas that a caller must forward separately.

Run after upgrade65.py with the same compiled directory and execution CSV.
Each trial starts cold, with only the transaction recipient warmed. This
tests a direct call to the verifier, excluding the wrapper's own charges.
"""
import csv
from pathlib import Path
import sys
from collections import Counter

from eth_utils import keccak
import pyrevm

from warm65 import CALLER, IMPL, METER, address, contracts, payloads


def call(code, data, expected, limit):
    # Warm the recipient. Copy the full input at 0x60, then STATICCALL
    # with a literal PUSH3 gas amount. Return success, size and output.
    dst = IMPL.to_bytes(2, "big")
    wrapper = (b"\x61" + dst + bytes.fromhex("3b50365f6060376020604036606061")
               + dst + b"\x62" + limit.to_bytes(3, "big")
               + bytes.fromhex("fa5f523d60205260605ff3"))
    vm = pyrevm.EVM(spec_id="CANCUN")
    for n, runtime in {**code, METER: wrapper}.items():
        vm.insert_account_info(address(n), pyrevm.AccountInfo(code=runtime))
    result = vm.message_call(address(CALLER), address(METER), data, gas=7000000)
    assert len(result) == 96
    ok, size = (int.from_bytes(result[i:i+32], "big") for i in (0, 32))
    if ok:
        assert size == 32 and result[64:] == expected
        return True
    assert size == 4 and result[64:68] == keccak(text="HelperCallFailed()")[:4], result.hex()
    return False


def main(compiled, execution, output, level=65):
    code = contracts(compiled, level)
    target = {44:500000,65:600000,87:840000}[level]
    safe = target + 3000
    key = f"success_{target-1}"
    with execution.open() as f:
        costs = {r["input"]: int(r["current_direct"]) for r in csv.DictReader(f)}
    rows = []
    # Search for a working cap on one input per overload, then check the
    # inferred boundary on every input. Fall back to a search if it moves.
    margin = {}
    for name, data, expected in payloads(level):
        kind = name.split()[0]
        used = costs[name]
        assert used < target, (name, used)

        def succeeds(limit):
            return call(code, data, expected, limit)

        assert succeeds(safe), name
        at_target = succeeds(target-1)
        cap = used + margin.get(kind, 0)
        if kind not in margin or not succeeds(cap) or succeeds(cap-1):
            lo, hi = used - 1, used + 10000
            assert succeeds(hi)
            while hi-lo > 1:
                mid = (hi + lo) // 2
                if succeeds(mid):
                    hi = mid
                else:
                    lo = mid
            cap = hi
            margin[kind] = cap-used
            assert succeeds(cap) and not succeeds(cap-1)
        assert at_target == (cap < target)
        rows.append(dict(input=name, cold_direct=used, forwarded=cap, margin=cap-used,
                         **{key:int(at_target)}))
    with output.open("w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=rows[0].keys(), lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    for kind in ("Wallet32", "Digest32"):
        group = [r for r in rows if r["input"].startswith(kind)]
        assert len(group) == 100
        print(kind, f"100/100 passed at {safe}, max cold execution", max(r["cold_direct"] for r in group),
              f"success at {target-1}", sum(r[key] for r in group),
              "max forwarded", max(r["forwarded"] for r in group),
              "margin counts", dict(Counter(r["margin"] for r in group)))


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    main(*map(Path, sys.argv[1:4]), level=int(sys.argv[4]) if len(sys.argv)>4 else 65)
