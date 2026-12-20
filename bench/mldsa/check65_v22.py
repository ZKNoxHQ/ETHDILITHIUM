#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Verify the paired ML-DSA-65 replay. Without options only read archived results."""
import argparse
import csv
from decimal import Decimal
from io import StringIO
from pathlib import Path
import tempfile

from eth_utils import keccak
from check_v8 import check_level, read, verity
from check_v20 import check_wallet_budget
from osaka import anvil
from profile_v9 import profile
from summary_all import deployments, report
from targets import check as targets
from warm65 import packed_image


baseline = verity / "resultsV20"


def csv_writer(stream):
    return csv.writer(stream, lineterminator="\n")


def trace(root, before, after):
    rows = {r["input"]: r for r in read(root/"65/execution.csv", 335, ["input"])}
    stages = []
    for path, version in ((before, "previous"), (after, "current")):
        with anvil() as (rpc, deploy):
            stages.append(profile(rpc, deploy, path, 65, "v20", rows, version))
    old, new = stages
    assert old.keys() == new.keys()
    with (root/"profile.csv").open("w") as stream:
        out = csv_writer(stream)
        out.writerow(["level", "stage", "v20_mean", "v22_mean", "saved", "v22_percent"])
        for name, value in new.items():
            previous = old[name]
            out.writerow([65, name, f"{previous:.2f}", f"{value:.2f}", f"{previous-value:.2f}",
                          f"{value*100/new['total']:.2f}"])
    print("Validated 100 cold ERC-1967 calls per version using Osaka call traces")


def verify(root, summarize):
    for init in (False, True):
        assert packed_image("1", init=init) == packed_image("v20", init=init)
    for name in ("ZKNOX_dilithium65.abi", "ZKNOX_dilithium65_storage.json"):
        assert (root/name).read_bytes() == (baseline/name).read_bytes()
    folder = root/"65"
    lines = (folder/"upgrade.log").read_text().splitlines()
    for i, label in enumerate(("Previous", "Current"), 1):
        assert lines[i] == f"{label} implementation uses V20 SHAKE {keccak(packed_image('v20')).hex()}"
    def publish(name, content):
        path = root/name
        if summarize:
            path.write_text(content)
        else:
            assert path.read_text() == content, path

    with tempfile.TemporaryDirectory() as work:
        tmp = Path(work)
        (tmp/"65").symlink_to(folder.resolve(), target_is_directory=True)
        deployments(tmp, (65,))
        publish("deployment.csv", (tmp/"deployment.csv").read_text())
    old, current = read(root/"deployment.csv", 2, ["version"])
    original = next(row for row in read(baseline/"deployment.csv", 6, ["level","version"])
                    if row["level"] == "65" and row["version"] == "current")
    assert dict(old, version="current") == original and old["version"] == "previous"
    assert current["version"] == "current" and old["fresh_helper_gas"] == current["fresh_helper_gas"]
    assert int(current["osaka_creation_gas"]) < int(old["osaka_creation_gas"])
    assert int(current["init_with_argument"]) <= 49152
    assert max(int(current[k]) for k in ("runtime","matrix","forward")) <= 24576

    buf = StringIO()
    out = csv_writer(buf)
    out.writerow((baseline/"summary.csv").read_text().splitlines()[0].split(","))
    out.writerows(report(root, (65,)))
    publish("summary.csv", buf.getvalue())
    buf = StringIO()
    out = csv_writer(buf)
    out.writerow((baseline/"budgets.csv").read_text().splitlines()[0].split(","))
    check_level(root, 65, baseline/"65", baseline/"65/digests.csv", out)
    publish("budgets.csv", buf.getvalue())
    buf = StringIO()
    targets(root, csv_writer(buf), (("65", 600000),))
    publish("targets.csv", buf.getvalue())
    check_wallet_budget(root, "65", 600000)

    rows = read(folder/"execution.csv", 335, ["input"])
    # Report the 800k goal separately for short digests and unbounded
    # messages. A mean over one class cannot establish a limit for another.
    buf = StringIO()
    out = csv_writer(buf)
    out.writerow(["corpus", "n", "cold_proxy_mean", "min", "max", "below_800000"])
    for name in ("Wallet32", "Digest32", "PQCsignKAT_Dilithium3.rsp"):
        cases = [r for r in rows if r["input"].startswith(name + " ")]
        assert len(cases) == 100 and all(r["expected"] == "1" for r in cases)
        gas = [int(r["current_proxy"]) for r in cases]
        out.writerow([name, len(gas), f"{sum(gas)/len(gas):.2f}", min(gas), max(gas),
                      sum(x < 800000 for x in gas)])
        if name in ("Wallet32", "Digest32"):
            assert max(gas) < 600000
    publish("scope.csv", buf.getvalue())

    # Verify forwarded gas on the same variable-length inputs as the
    # execution report. Nested calls can require a higher initial budget.
    kats = read(folder/"kat_limits.csv", 100, ["kat"])
    execution = {r["input"]: int(r["current_proxy"]) for r in rows}
    for i, kat in enumerate(kats):
        assert int(kat["kat"]) == i and int(kat["message_bytes"]) == 33*(i+1)
        used = execution[f"PQCsignKAT_Dilithium3.rsp count {i}"]
        assert used == int(kat["cold_proxy_execution"]) <= int(kat["minimum_forwarded"])
        assert int(kat["success_799999"]) == int(int(kat["minimum_forwarded"]) <= 799999)

    # Full verifications use either the wide or short hint path, including
    # all independent digest pairs. Early returns may save less.
    extra = read(folder/"digests.csv", 1024, ["key","sample"])
    for cases, routes in [(rows, ("direct", "proxy")),
                          (extra, ("wallet", "wallet_proxy", "fips", "fips_proxy"))]:
        for row in cases:
            for route in routes:
                saved = int(row["previous_"+route]) - int(row["current_"+route])
                assert saved >= 0, (route, row)
                if row.get("expected", "1") == "1":
                    assert saved in (1440, 1519), (route, row)
    wallets = [row for row in rows if row["input"].startswith("Wallet32 ")]
    assert len(wallets) == 100
    archive = [r for r in read(baseline/"profile.csv", 30, ["level","stage"]) if r["level"] == "65"]
    fresh = read(root/"profile.csv", 10, ["level","stage"])
    for a, b in zip(archive, fresh, strict=True):
        assert a["stage"] == b["stage"] and b["level"] == "65" and a["v20_mean"] == b["v20_mean"]
        assert Decimal(b["v20_mean"]) - Decimal(b["v22_mean"]) == Decimal(b["saved"])
    for col, version in (("v20_mean", "previous"), ("v22_mean", "current")):
        stages = {r["stage"]: Decimal(r[col]) for r in fresh}
        total = stages.pop("total")
        direct = total - stages.pop("proxy")
        assert direct == sum(stages.values())
        for route, expected in (("proxy", total), ("direct", direct)):
            assert sum(int(row[version+"_"+route]) for row in wallets) == expected*len(wallets)
    extended = (root/"extras/forwarding65.log").read_text()
    assert extended.count("Success at 599999 gas 4096 / 4096") == 2, extended
    print("Verified V20 reference, 335 paired calls, 1024 paired digests and 4096 extra signatures")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", nargs="?", type=Path, default=verity/"resultsV22")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--profile", nargs=2, type=Path, metavar=("PREVIOUS","CURRENT"))
    mode.add_argument("--summarize", action="store_true")
    args = parser.parse_args()
    if args.profile:
        trace(args.root, *args.profile)
    else:
        verify(args.root, args.summarize)
