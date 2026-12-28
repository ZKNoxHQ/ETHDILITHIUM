#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Nearest-rank quantiles of comparable ML-DSA-87 wallet calls on both revisions."""
import csv
from pathlib import Path
from statistics import mean
import sys

from check_v8 import read, verity


def samples(root):
    first = read(root / "87/limit.csv", 400, ["input", "route"])
    extra = read(root / "87/digests.csv", 1024, ["key", "sample"])
    assert [(int(r["key"]), int(r["sample"])) for r in extra] == [divmod(i, 32) for i in range(1024)]
    for name, route, field, key in (
            ("direct", "direct", "cold_execution", "current_wallet"),
            ("proxy", "proxy", "cold_execution", "current_wallet_proxy"),
            ("forwarded", "proxy", "forwarded", "wallet_forwarded")):
        selected = [r for r in first if r["route"] == route and r["input"].startswith("Wallet32 ")]
        assert [r["input"] for r in selected] == [f"Wallet32 {i}" for i in range(100)]
        yield name, [int(r[field]) for r in selected] + [int(r[key]) for r in extra]


def compare(current, previous, baseline="V17", latest="V18"):
    out = csv.writer(sys.stdout, lineterminator="\n")
    out.writerow(["revision", "metric", "n", "mean", "min", "p50", "p95", "p99", "max", "below_800k"])
    for revision, root in ((baseline, previous), (latest, current)):
        data = dict(samples(root))
        for d, p, f in zip(*data.values(), strict=True):
            assert p - d == 28376 and p <= f
        for metric, series in data.items():
            ordered = sorted(series)
            n = len(ordered)
            quantiles = [ordered[(n * percentile + 99) // 100 - 1] for percentile in (50, 95, 99)]
            out.writerow([revision, metric, n, f"{mean(ordered):.2f}", ordered[0], *quantiles, ordered[-1],
                          sum(v < 800000 for v in ordered)])


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    current = Path(sys.argv[1]) if len(sys.argv) > 1 else verity / "resultsV20"
    with (current / "profile.csv").open() as stream:
        columns = next(csv.reader(stream))
    if columns[2:4] == ["v16_mean", "v17_mean"]:
        compare(current, verity / "resultsV16", "V16", "V17")
    elif columns[2:4] == ["v18_mean", "v19_mean"]:
        compare(current, verity / "resultsV18", "V18", "V19")
    elif columns[2:4] == ["v19_mean", "v20_mean"]:
        compare(current, verity / "resultsV19", "V19", "V20")
    else:
        assert columns[2:4] == ["v17_mean", "v18_mean"]
        compare(current, verity / "resultsV17")
