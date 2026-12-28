#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Cross-check the V7 baseline and summarize measured proxy budgets."""
import csv
from pathlib import Path
from statistics import mean
import sys

if not __debug__:
    raise RuntimeError("Run without -O so assertions are enabled")

verity = Path(__file__).resolve().parents[2] / "verity"


def read(path, size, keys):
    with path.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    assert len(rows) == len({tuple(r[k] for k in keys) for r in rows}) == size, path
    return rows


def compare(new, archived, keys, fields):
    for row, baseline in zip(new, archived, strict=True):
        assert all(row[k] == baseline[k] for k in keys), row
        for field in fields:
            assert row["previous_" + field] == baseline["current_" + field], (row, field)


def check_level(root, level, paired, digest_file, writer):
    folder = root / str(level)
    for name in ("execution.csv", "receipts.csv"):
        new = read(folder / name, 335, ["input"])
        old = read(paired / name, 335, ["input"])
        fields = ["input"] if name == "receipts.csv" else ["input", "expected", "bytes", "intrinsic"]
        compare(new, old, fields, ["direct", "proxy"])
        if name == "execution.csv":
            execution = {r["input"]: r for r in new}

    keys = ["key", "sample"]
    extra = read(folder / "digests.csv", 1024, keys)
    archived = read(digest_file, 1024, keys)
    compare(extra, archived, keys, ["wallet", "wallet_proxy", "fips", "fips_proxy"])

    limits = read(folder / "limit.csv", 400, ["input", "route"])
    warms = {r["input"]: r for r in read(folder / "warm.csv", 200, ["input"])}
    for row in limits:
        name, route = row["input"], row["route"]
        assert row["cold_execution"] == execution[name]["current_" + route] == warms[name]["cold_" + route]
        assert int(row["forwarded"]) - int(row["cold_execution"]) == int(row["margin"]) >= 0

    probes = {44: (499999,), 65: (599999,), 87: (799999, 839999)}[level]
    log = (folder / "upgrade.log").read_text()
    for entry, family in (("wallet", "Wallet32"), ("fips", "Digest32")):
        primary = [r for r in limits if r["route"] == "proxy" and r["input"].startswith(family + " ")]
        assert len(primary) == 100
        gas = [int(r["cold_execution"]) for r in primary]
        gas += [int(r[f"current_{entry}_proxy"]) for r in extra]
        caps = [int(r["forwarded"]) for r in primary] + [int(r[entry + "_forwarded"]) for r in extra]
        assert all(cap >= cost for cap, cost in zip(caps, gas))
        for probe in probes:
            passed = [int(r[f"success_{probe}"]) for r in primary]
            # The independent Anvil run uses the actual CREATE addresses.
            assert (f"Osaka fresh proxy {family} max forwarded {max(caps[:100])} "
                    f"success at {probe} {sum(passed)} / 100") in log
            passed += [int(r[f"{entry}_success_{probe}"]) for r in extra]
            assert passed == [int(x <= probe) for x in caps]
            writer.writerow([level, entry, len(gas), f"{mean(gas[:100]):.2f}", f"{mean(gas[100:]):.2f}",
                             min(gas), max(gas), max(caps), probe, sum(passed)])


def check_deployments(root):
    deployments = read(root / "deployment.csv", 6, ["level", "version"])
    shared = read(root / "shared.csv", 2, ["version"])
    assert [r["version"] for r in shared] == ["previous", "current"]
    assert shared[0]["helper_address"] == shared[1]["helper_address"]
    for row in shared:
        # The preinstalled addresses have exactly two nonzero bytes.
        helper = bytes.fromhex(row["helper_address"][2:])
        address_cost = 12 * (len(helper) - helper.count(0) - 2)
        total = 0
        for deployment in deployments:
            if deployment["version"] == row["version"]:
                assert row["helper"] == deployment["fresh_helper_gas"]
                paid = int(row["verifier" + deployment["level"]])
                assert paid == int(deployment["osaka_creation_gas"]) + address_cost
                total += paid
        assert total == int(row["all_verifiers"])
        assert total + int(row["helper"]) == int(row["including_helper_once"])

    return deployments, shared


def budget_writer():
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["level", "entry", "n", "proxy_mean100", "proxy_mean1024",
                     "proxy_min", "proxy_max", "max_required_forwarded", "probe", "successes"])
    return writer


if __name__ == "__main__":
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else verity / "resultsV8"
    check_deployments(root)
    writer = budget_writer()
    for level in (44, 65, 87):
        v7 = verity / ("results" if level == 65 else "results4487")
        paired = v7 if level == 65 else v7 / "paired" / str(level)
        digest_file = v7 / ("digests.csv" if level == 65 else f"digests{level}.csv")
        check_level(root, level, paired, digest_file, writer)
