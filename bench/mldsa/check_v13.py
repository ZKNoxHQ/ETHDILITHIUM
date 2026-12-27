#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Reproduce the V12 reference and check both sets of stage totals."""
from decimal import Decimal
from pathlib import Path
import sys

from check_v8 import read, verity
from check_v9 import check_baseline
from check_v12 import check_savings


def check_profile(root, baseline):
    keys = ["level", "stage"]
    old = read(baseline / "profile.csv", 30, keys)
    new = read(root / "profile.csv", 30, keys)
    for a, b in zip(old, new, strict=True):
        assert all(a[k] == b[k] for k in keys)
        assert a["v12_mean"] == b["v12_mean"], b
        assert Decimal(b["v12_mean"]) - Decimal(b["v13_mean"]) == Decimal(b["saved"]), b
    for level in ("44", "65", "87"):
        stages = {r["stage"]: r for r in new if r["level"] == level}
        total = stages.pop("total")
        proxy = stages.pop("proxy")
        calls = read(root / level / "execution.csv", 335, ["input"])
        wallets = [r for r in calls if r["input"].startswith("Wallet32 ")]
        assert len(wallets) == 100
        for revision, version in (("v12_mean", "previous"), ("v13_mean", "current")):
            direct = sum(Decimal(r[version + "_direct"]) for r in wallets) / len(wallets)
            delegated = sum(Decimal(r[version + "_proxy"]) for r in wallets) / len(wallets)
            assert direct == sum(Decimal(r[revision]) for r in stages.values()), (level, version)
            assert delegated == Decimal(total[revision]) == direct + Decimal(proxy[revision]), (level, version)


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else verity / "resultsV13"
    reference = verity / "resultsV12"
    if "Previous implementation uses V11 SHAKE" in (target / "44/upgrade.log").read_text():
        reference = reference / "reuse"
    check_profile(target, reference)
    check_savings(target)
    check_baseline(target, reference)
