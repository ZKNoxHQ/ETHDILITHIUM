#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Reproduce the V9 reference and check both sets of stage totals."""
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
        assert a["v9_mean"] == b["v9_mean"], b
        assert Decimal(b["v9_mean"]) - Decimal(b["v10_mean"]) == Decimal(b["saved"]), b
    for level in ("44", "65", "87"):
        stages = {r["stage"]: r for r in new if r["level"] == level}
        total = stages.pop("total")
        calls = read(root / level / "execution.csv", 335, ["input"])
        wallets = [r for r in calls if r["input"].startswith("Wallet32 ")]
        assert len(wallets) == 100
        for revision, version in (("v9_mean", "previous"), ("v10_mean", "current")):
            measured = sum(Decimal(r[version + "_proxy"]) for r in wallets) / len(wallets)
            assert measured == Decimal(total[revision]) == sum(Decimal(r[revision]) for r in stages.values())


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else verity / "resultsV10"
    reference = verity / "resultsV9"
    check_profile(target, reference)
    check_baseline(target, reference)
