#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Reproduce the V13 reference and check both sets of stage totals."""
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
        assert a["v13_mean"] == b["v13_mean"], b
        assert Decimal(b["v13_mean"]) - Decimal(b["v14_mean"]) == Decimal(b["saved"]), b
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
                if row in boundary:
                    assert saved > 0, (level, route, row)
        wallets = [r for r in calls if r["input"].startswith("Wallet32 ")]
        assert len(wallets) == 100
        for revision, version in (("v13_mean", "previous"), ("v14_mean", "current")):
            direct = sum(Decimal(r[version + "_direct"]) for r in wallets) / len(wallets)
            delegated = sum(Decimal(r[version + "_proxy"]) for r in wallets) / len(wallets)
            assert direct == sum(Decimal(r[revision]) for r in stages.values()), (level, version)
            assert delegated == Decimal(total[revision]) == direct + Decimal(proxy[revision]), (level, version)


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else verity / "resultsV14"
    reference = verity / "resultsV13"
    if "Previous implementation uses V11 SHAKE" in (target / "44/upgrade.log").read_text():
        reference = reference / "reuse"
    for level in ("44", "65", "87"):
        lines = (target / level / "upgrade.log").read_text().splitlines()
        archived = (reference / level / "upgrade.log").read_text().splitlines()
        assert lines[1:3] == archived[1:3], (level, lines[1:3])
        assert lines[1].split()[-1] == lines[2].split()[-1], (level, lines[1:3])
    check_profile(target, reference)
    check_savings(target)
    check_baseline(target, reference)
