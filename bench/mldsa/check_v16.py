#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Reproduce the V15 reference and check both sets of stage totals."""
from decimal import Decimal
from pathlib import Path
import sys

from check_v8 import read, verity
from check_v9 import check_baseline
from eth_utils import keccak
from warm65 import packed_image


def check_savings(root):
    """Check release claims against individual samples in both SHAKE profiles."""
    rows = read(root / "deployment.csv", 6, ["level", "version"])
    for level in ("44", "65", "87"):
        current = next(r for r in rows if r["level"] == level and r["version"] == "current")
        assert int(current["init_with_argument"]) <= 49152
        assert max(int(current[k]) for k in ("runtime", "forward", "matrix")) <= 24576
        primary = read(root / level / "execution.csv", 335, ["input"])
        for prefix in ("Wallet32 ", "Digest32 ", "PQCsignKAT_"):
            cases = [r for r in primary if r["input"].startswith(prefix)]
            assert len(cases) == 100
            for r in cases:
                for route in ("direct", "proxy"):
                    assert int(r["current_" + route]) <= int(r["previous_" + route]), (level, route, r)
        for r in read(root / level / "digests.csv", 1024, ["key", "sample"]):
            for route in ("wallet", "fips", "wallet_proxy", "fips_proxy"):
                assert int(r["current_" + route]) <= int(r["previous_" + route]), (level, route, r)


def check_wallet_budget(root, level, target):
    """Check spent gas and the measured forwarding limit against a regression budget."""
    folder = root / level
    first = [r for r in read(folder / "limit.csv", 400, ["input", "route"])
             if r["route"] == "proxy" and r["input"].startswith("Wallet32 ")]
    assert len(first) == 100
    for r in first:
        assert int(r["cold_execution"]) <= int(r["forwarded"]) < target, r
        assert r[f"success_{target-1}"] == "1", r
    for r in read(folder / "digests.csv", 1024, ["key", "sample"]):
        assert int(r["current_wallet_proxy"]) <= int(r["wallet_forwarded"]) < target, r
        assert r[f"wallet_success_{target-1}"] == "1", r


def check_profile(root, baseline):
    keys = ["level", "stage"]
    old = read(baseline / "profile.csv", 30, keys)
    new = read(root / "profile.csv", 30, keys)
    for a, b in zip(old, new, strict=True):
        assert all(a[k] == b[k] for k in keys)
        assert a["v15_mean"] == b["v15_mean"], b
        assert Decimal(b["v15_mean"]) - Decimal(b["v16_mean"]) == Decimal(b["saved"]), b
    for level in ("44", "65", "87"):
        stages = {r["stage"]: r for r in new if r["level"] == level}
        total = stages.pop("total")
        proxy = stages.pop("proxy")
        calls = read(root / level / "execution.csv", 335, ["input"])
        boundary = [r for r in calls if "absorb=800 " in r["input"]]
        assert len(boundary) == 6
        for route in ("direct", "proxy"):
            for row in calls:
                saved = int(row["previous_" + route]) - int(row["current_" + route])
                assert saved == int(row["saved_" + route]) and saved >= 0, (level, route, row)
                if level == "87" and row in boundary:
                    assert saved > 0, (level, route, row)
        wallets = [r for r in calls if r["input"].startswith("Wallet32 ")]
        assert len(wallets) == 100
        if level == "87":
            assert all(int(r["saved_proxy"]) > 0 for r in wallets)
        for revision, version in (("v15_mean", "previous"), ("v16_mean", "current")):
            direct = sum(Decimal(r[version + "_direct"]) for r in wallets) / len(wallets)
            delegated = sum(Decimal(r[version + "_proxy"]) for r in wallets) / len(wallets)
            assert direct == sum(Decimal(r[revision]) for r in stages.values()), (level, version)
            assert delegated == Decimal(total[revision]) == direct + Decimal(proxy[revision]), (level, version)


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else verity / "resultsV16"
    reference = verity / "resultsV15"
    if "Previous implementation uses V12 SHAKE" in (target / "44/upgrade.log").read_text():
        reference = reference / "reuse"
    modes = set()
    for level in ("44", "65", "87"):
        lines = (target / level / "upgrade.log").read_text().splitlines()
        archived = (reference / level / "upgrade.log").read_text().splitlines()
        assert lines[1].split()[-1] == archived[2].split()[-1], (level, lines[1])
        mode = {"V15": "v15", "V12": "v12", "V16": "1"}[lines[2].split()[3]]
        assert lines[2].split()[-1] == keccak(packed_image(mode)).hex(), lines[2]
        modes.add(mode)
    assert len(modes) == 1
    if modes in ({"1"}, {"v15"}):
        check_wallet_budget(target, "44", 500000)
        check_wallet_budget(target, "65", 600000)
        # Regression budget only. The 799,999 gas target remains a separate probe.
        check_wallet_budget(target, "87", 840000)
    check_profile(target, reference)
    check_savings(target)
    check_baseline(target, reference)
