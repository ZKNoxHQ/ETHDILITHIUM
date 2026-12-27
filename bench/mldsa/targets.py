#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Summarize measured cold execution and the separate proxy forwarding test."""
import csv
from pathlib import Path
from statistics import mean
import sys

from check_v8 import read, verity


def check(root, out, levels=(("44", 500000), ("65", 600000), ("87", 800000))):
    out.writerow(["level", "entry", "n", "ceiling", "direct_mean", "direct_max", "proxy_mean",
                  "proxy_max", "proxy_below_ceiling", "forwarded_max", "forwarded_below_ceiling"])
    for level, limit in levels:
        folder = root / level
        primary = read(folder / "limit.csv", 400, ["input", "route"])
        extra = read(folder / "digests.csv", 1024, ["key", "sample"])
        probe = "success_" + str(limit - 1)
        for entry, name in (("wallet", "Wallet32 "), ("fips", "Digest32 ")):
            first = {route: [r for r in primary if r["route"] == route and r["input"].startswith(name)]
                     for route in ("proxy", "direct")}
            assert [r["input"] for r in first["proxy"]] == [name + str(i) for i in range(100)]
            assert [r["input"] for r in first["direct"]] == [r["input"] for r in first["proxy"]]
            direct = [int(r["cold_execution"]) for r in first["direct"]] + [
                int(r["current_" + entry]) for r in extra]
            proxy = [int(r["cold_execution"]) for r in first["proxy"]] + [
                int(r["current_" + entry + "_proxy"]) for r in extra]
            caps = [int(r["forwarded"]) for r in first["proxy"]] + [
                int(r[entry + "_forwarded"]) for r in extra]
            passed = [int(r[probe]) for r in first["proxy"]] + [int(r[entry + "_" + probe]) for r in extra]
            assert passed == [int(x < limit) for x in caps]
            assert all(d < p <= f for d, p, f in zip(direct, proxy, caps, strict=True))
            out.writerow([level, entry, len(caps), limit, f"{mean(direct):.2f}", max(direct),
                          f"{mean(proxy):.2f}", max(proxy), sum(p < limit for p in proxy),
                          max(caps), sum(passed)])


if __name__ == "__main__":
    check(Path(sys.argv[1]) if len(sys.argv) > 1 else verity / "resultsV20",
          csv.writer(sys.stdout, lineterminator="\n"))
