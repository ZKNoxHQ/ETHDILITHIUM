#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Cross-check both helper configurations and aggregate observed proxy budgets."""
import csv
from pathlib import Path
from statistics import mean
import sys

root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent / "results4487"
if not __debug__:
    raise RuntimeError("Run without -O so assertions are enabled")


def read(path):
    with (root / path).open(newline="") as stream:
        return list(csv.DictReader(stream))


def index(rows, size):
    keyed = {r["input"]: r for r in rows}
    assert len(keyed) == len(rows) == size
    return keyed


def report(level, name, tag, primary, reuse, limits, extra):
    selected = [k for k in primary if k.startswith(tag + " ")]
    assert len(selected) == 100
    probes = (499999,) if level == 44 else (799999, 839999)
    gas, forwarded = [], []
    for key in selected:
        a, b, limit = primary[key], reuse[key], limits[key]
        for route in ("proxy", "direct"):
            assert int(a["current_" + route]) < int(b["current_" + route]) < int(a["previous_" + route])
        assert int(a["current_proxy"]) == int(limit["cold_execution"])
        gas.append(int(a["current_proxy"]))
        forwarded.append(int(limit["forwarded"]))
        for cap in probes:
            assert int(limit[f"success_{cap}"]) == (forwarded[-1] <= cap)
    for row in extra:
        for route in ("", "_proxy"):
            key = name + route
            assert int(row["current_" + key]) < int(row["previous_" + key])
        gas.append(int(row["current_" + name + "_proxy"]))
        forwarded.append(int(row[name + "_forwarded"]))
        for cap in probes:
            assert int(row[f"{name}_success_{cap}"]) == (forwarded[-1] <= cap)
    assert len(gas) == 1124 and all(x <= y for x, y in zip(gas, forwarded))
    if level == 44:
        assert max(forwarded) < 500000
    writer.writerow([level, name, len(gas), f"{mean(gas[:100]):.2f}", f"{mean(gas[100:]):.2f}",
                     min(gas), max(gas), max(forwarded), probes[0], sum(x <= probes[0] for x in forwarded)])


writer = csv.writer(sys.stdout, lineterminator="\n")
writer.writerow(["level", "entry", "n", "proxy_mean100", "proxy_mean1024",
                 "proxy_min", "proxy_max", "max_required_forwarded", "probe", "successes"])
for level in (44, 87):
    primary = index(read(f"paired/{level}/execution.csv"), 335)
    reuse = index(read(f"legacy/{level}/execution.csv"), 335)
    assert primary.keys() == reuse.keys()
    for key, row in primary.items():
        for field in ("expected", "bytes", "intrinsic", "previous_direct", "previous_proxy"):
            assert row[field] == reuse[key][field]
    limits = index([r for r in read(f"limit{level}.csv") if r["route"] == "proxy"], 200)
    extra = read(f"digests{level}.csv")
    assert len(extra) == len({(r["key"], r["sample"]) for r in extra}) == 1024
    for name, tag in (("wallet", "Wallet32"), ("fips", "Digest32")):
        report(level, name, tag, primary, reuse, limits, extra)
