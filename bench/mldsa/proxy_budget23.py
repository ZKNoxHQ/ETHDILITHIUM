#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Reconcile memory, copy, access and EIP-150 costs of the measured proxy."""
import csv
from pathlib import Path
import sys


def rows(folder, name):
    with (folder / name).open() as stream:
        return list(csv.DictReader(stream))


def analyze(folder, cap, writer):
    calls = rows(folder, "execution.csv")
    limits = {(r["input"], r["route"]): int(r["forwarded"]) for r in rows(folder, "limit.csv")}
    assert len(calls) == 335 and len(limits) == 400
    groups = {}
    for r in calls:
        key = r["input"]
        size = int(r["bytes"])
        n = (size + 31) // 32
        memory = 3*n + n*n//512
        copy = 3 + 3*n
        # The forwarding stub in upgrade65.py pays for a cold slot and a
        # cold implementation account. The caller has warmed the recipient.
        access = 2100 + 2600
        # CALLDATASIZE PUSH0 PUSH0, then PUSH0 PUSH0 CALLDATASIZE PUSH0
        # PUSH32 SLOAD GAS DELEGATECALL. The access costs are counted above.
        pre = memory + copy + access + 6 + 8 + 3 + 2
        # Returning bytes from setKey uses n-1 output words. Other measured
        # replies fit a single word, including the four-byte revert payloads.
        output = n-1 if key == "setKey" else 1
        post = 6 + (3 + 3*output) + 3 + 10 + 1 + 2 + 2
        for rev in ("previous", "current"):
            assert int(r[rev+"_proxy"]) == int(r[rev+"_direct"]) + pre + post, (key, rev)
        if (key, "direct") not in limits:
            continue
        direct = limits[key, "direct"]
        proxy = limits[key, "proxy"]
        # Exact inverse of the EIP-150 cap f(x) = x - floor(x / 64).
        assert proxy == pre + direct + (direct-1)//63
        assert proxy-pre - (proxy-pre)//64 == direct
        assert proxy-pre-1 - (proxy-pre-1)//64 < direct
        available = cap-pre - (cap-pre)//64
        assert (proxy <= cap) == (direct <= available)
        group = (folder.name, key.split()[0], size, memory, copy, access, pre+post, cap, available)
        groups.setdefault(group, []).append((direct, proxy))
    assert len(groups) == 2
    for group, samples in sorted(groups.items()):
        assert len(samples) == 100
        direct, proxy = max(samples)
        writer.writerow([*group, direct, proxy, max(0, direct-group[-1]), sum(p <= cap for _,p in samples)])


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    root = Path(sys.argv[1]) if len(sys.argv)>1 else Path("verity/resultsV23")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["level", "entry", "bytes", "memory_expansion", "calldatacopy", "cold_access",
                     "proxy_overhead", "proxy_cap", "max_forwarded_to_implementation",
                     "max_direct_requirement", "max_proxy_requirement", "direct_shortfall", "successes"])
    analyze(root/"44", 499999, writer)
    analyze(root/"87", 799999, writer)
