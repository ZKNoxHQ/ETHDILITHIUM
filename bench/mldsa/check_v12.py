#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Reproduce the V11 reference and check both sets of stage totals."""
from decimal import Decimal
from pathlib import Path
import sys

from check_v8 import read, verity
from check_v9 import check_baseline


def check_profile(root, baseline):
    keys = ["level", "stage"]
    old = read(baseline / "profile.csv", 30, keys)
    new = read(root / "profile.csv", 30, keys)
    for a, b in zip(old, new, strict=True):
        assert all(a[k] == b[k] for k in keys)
        assert a["v11_mean"] == b["v11_mean"], b
        assert Decimal(b["v11_mean"]) - Decimal(b["v12_mean"]) == Decimal(b["saved"]), b
    for level in ("44", "65", "87"):
        stages = {r["stage"]: r for r in new if r["level"] == level}
        total = stages.pop("total")
        proxy = stages.pop("proxy")
        calls = read(root / level / "execution.csv", 335, ["input"])
        wallets = [r for r in calls if r["input"].startswith("Wallet32 ")]
        assert len(wallets) == 100
        for revision, version in (("v11_mean", "previous"), ("v12_mean", "current")):
            direct = sum(Decimal(r[version + "_direct"]) for r in wallets) / len(wallets)
            delegated = sum(Decimal(r[version + "_proxy"]) for r in wallets) / len(wallets)
            assert direct == sum(Decimal(r[revision]) for r in stages.values()), (level, version)
            assert delegated == Decimal(total[revision]) == direct + Decimal(proxy[revision]), (level, version)


def check_savings(root):
    """Check release claims against individual samples in both SHAKE profiles."""
    rows = read(root / "deployment.csv", 6, ["level", "version"])
    for level in ("44", "65", "87"):
        costs = {r["version"]: int(r["osaka_creation_gas"]) for r in rows if r["level"] == level}
        assert costs["current"] < costs["previous"], (level, costs)
        primary = read(root / level / "execution.csv", 335, ["input"])
        for prefix in ("Wallet32 ", "Digest32 ", "PQCsignKAT_"):
            cases = [r for r in primary if r["input"].startswith(prefix)]
            assert len(cases) == 100
            for r in cases:
                for route in ("direct", "proxy"):
                    assert int(r["current_" + route]) < int(r["previous_" + route]), (level, route, r)
        for r in read(root / level / "digests.csv", 1024, ["key", "sample"]):
            for route in ("wallet", "fips", "wallet_proxy", "fips_proxy"):
                assert int(r["current_" + route]) < int(r["previous_" + route]), (level, route, r)


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else verity / "resultsV12"
    reference = verity / "resultsV11"
    check_profile(target, reference)
    check_savings(target)
    check_baseline(target, reference)
