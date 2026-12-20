#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Trace V22 and V23 on Osaka or verify the archived 44/87 replay offline."""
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


# V22 changed the 65 implementation. Check the freshly compiled V22
# measurements of 44 and 87 against those same contracts in V20.
archive = verity / "resultsV20"
levels = (44, 87)
profile_keys = ["level", "stage", "v22_mean", "v23_mean", "saved", "v23_percent"]


def writer(stream):
    return csv.writer(stream, lineterminator="\n")


def trace(folder, before, after):
    level = int(folder.name)
    assert level in levels
    rows = {r["input"]: r for r in read(folder/"execution.csv", 335, ["input"])}
    stages = []
    for path, version in ((before, "previous"), (after, "current")):
        with anvil() as (rpc, deploy):
            stages.append(profile(rpc, deploy, path, level, "v20", rows, version))
    old, new = stages
    assert old.keys() == new.keys()
    with (folder/"profile.csv").open("w") as stream:
        out = writer(stream)
        out.writerow(profile_keys)
        for key, value in new.items():
            previous = old[key]
            out.writerow([level, key, f"{previous:.2f}", f"{value:.2f}", f"{previous-value:.2f}",
                          f"{value*100/new['total']:.2f}"])
    print("Validated 200 cold ERC-1967 call traces on Osaka at level", level)


def check_traces(folder, wallets, out):
    stages = read(folder/"profile.csv", 10, ["level", "stage"])
    baseline = [r for r in read(archive/"profile.csv", 30, ["level", "stage"]) if r["level"] == folder.name]
    for old, new in zip(baseline, stages, strict=True):
        assert old["stage"] == new["stage"] and new["level"] == folder.name
        assert old["v20_mean"] == new["v22_mean"]
        assert Decimal(new["v22_mean"]) - Decimal(new["v23_mean"]) == Decimal(new["saved"])
        out.writerow([new[key] for key in profile_keys])
    for col, version in (("v22_mean", "previous"), ("v23_mean", "current")):
        values = {r["stage"]: Decimal(r[col]) for r in stages}
        total = values.pop("total")
        direct = total - values.pop("proxy")
        assert direct == sum(values.values())
        for route, expected in (("proxy", total), ("direct", direct)):
            assert sum(int(row[version+"_"+route]) for row in wallets) == expected*len(wallets)


def check_scope(folder, profile_out, scope_out):
    calls = read(folder/"execution.csv", 335, ["input"])
    kat_name = {"44": "PQCsignKAT_Dilithium2.rsp", "87": "PQCsignKAT_Dilithium5.rsp"}[folder.name]
    kats = read(folder/"kat_limits.csv", 100, ["kat"])
    limits = read(folder/"limit.csv", 400, ["input", "route"])
    caps = {r["input"]: int(r["forwarded"]) for r in limits if r["route"] == "proxy"}
    for i, kat in enumerate(kats):
        assert int(kat["kat"]) == i and int(kat["message_bytes"]) == 33*(i+1)
        name = f"{kat_name} count {i}"
        caps[name] = int(kat["minimum_forwarded"])
        assert int(kat["success_799999"]) == int(caps[name] < 800000)
    for prefix in ("Wallet32", "Digest32", kat_name):
        cases = [r for r in calls if r["input"].startswith(prefix + " ")]
        assert len(cases) == 100 and all(r["expected"] == "1" for r in cases)
        gas = [int(r["current_proxy"]) for r in cases]
        forwarded = [caps[r["input"]] for r in cases]
        assert all(g <= f for g, f in zip(gas, forwarded))
        if prefix == kat_name:
            assert gas == [int(kat["cold_proxy_execution"]) for kat in kats]
        if prefix == "Wallet32":
            check_traces(folder, cases, profile_out)
        scope_out.writerow([folder.name, prefix, len(cases), f"{sum(gas)/len(gas):.2f}", min(gas), max(gas),
                            sum(x < 800000 for x in gas), max(forwarded), sum(x < 800000 for x in forwarded)])
    receipts = read(folder/"receipts.csv", 335, ["input"])
    for row, receipt in zip(calls, receipts, strict=True):
        assert row["input"] == receipt["input"]
        intrinsic = int(row["intrinsic"])
        tokens, remainder = divmod(intrinsic - 21000, 4)
        assert remainder == 0 and int(row["bytes"]) <= tokens <= 4 * int(row["bytes"])
        floor = 21000 + 10 * tokens
        for route in ("proxy", "direct"):
            for version in ("previous_", "current_"):
                field = version + route
                assert int(receipt[field]) == max(floor, intrinsic + int(row[field]))
            saved = int(row["previous_"+route]) - int(row["current_"+route])
            assert saved == int(row["saved_"+route]) and saved >= 0, (folder.name, row)
    for row in read(folder/"digests.csv", 1024, ["key","sample"]):
        for route in ("wallet", "fips", "wallet_proxy", "fips_proxy"):
            assert int(row["previous_"+route]) >= int(row["current_"+route]), (folder.name, row)


def check_extra(root):
    rows = read(root/"87/forwarding.csv", 4096, ["key", "sample"])
    for i, row in enumerate(rows):
        assert (int(row["key"]), int(row["sample"])) == (32+i//32, i%32)
    log = (root/"extras/forwarding87.log").read_text().splitlines()
    for i, entry in enumerate(("wallet", "fips")):
        lines = log[5*i:5*i+5]
        assert lines[0] == f"ML-DSA-87 {entry} proxy, keys 32 to 159"
        for j, probe in enumerate((799999, 839999), 1):
            flags = [int(r[f"{entry}_success_{probe}"]) for r in rows]
            assert all(x in (0, 1) for x in flags)
            assert lines[j] == f"Success at {probe} gas {sum(flags)} / 4096"
            for record, ok in zip(rows, flags, strict=True):
                if ok:
                    assert int(record[entry+"_proxy"]) <= probe
        peak = max(rows, key=lambda row: int(row[entry+"_proxy"]))
        used = int(peak[entry+"_proxy"])
        assert lines[3] == f"Highest cold execution {used} key {peak['key']} sample {peak['sample']}"
        cap = int(lines[4].split()[-1])
        assert lines[4] == f"Minimum gas to forward for this input {cap}"
        assert used <= cap < 840000
        assert int(peak[entry+"_success_799999"]) == int(cap < 800000)
        assert all(r[entry+"_success_839999"] == "1" for r in rows)


def verify(root, summarize):
    def publish(name, text):
        if summarize:
            (root/name).write_text(text)
        else:
            assert (root/name).read_text() == text, name

    for init in (False, True):
        assert packed_image("1", init=init) == packed_image("v20", init=init)
    for file in ("ZKNOX_dilithium65.abi", "ZKNOX_dilithium65_storage.json"):
        assert (root/file).read_bytes() == (verity/"resultsV22"/file).read_bytes()
    with tempfile.TemporaryDirectory() as work:
        tmp = Path(work)
        for level in levels:
            (tmp/str(level)).symlink_to((root/str(level)).resolve(), target_is_directory=True)
        deployments(tmp, levels)
        publish("deployment.csv", (tmp/"deployment.csv").read_text())

    creation = read(root/"deployment.csv", 4, ["level", "version"])
    old = read(archive/"deployment.csv", 6, ["level", "version"])
    budgets, traces, scope = StringIO(), StringIO(), StringIO()
    writer(budgets).writerow((archive/"budgets.csv").read_text().splitlines()[0].split(","))
    writer(traces).writerow(profile_keys)
    writer(scope).writerow(["level", "corpus", "n", "cold_proxy_mean", "min", "max", "below_800000",
                            "forwarded_max", "success_799999"])
    for level in levels:
        name = str(level)
        folder = root/name
        for ext in (".abi", "_storage.json"):
            file = "ZKNOX_dilithium" + (name if level != 44 else "") + ext
            assert (root/file).read_bytes() == (archive/file).read_bytes()
        lines = (folder/"upgrade.log").read_text().splitlines()
        for i, label in enumerate(("Previous", "Current"), 1):
            assert lines[i] == f"{label} implementation uses V20 SHAKE {keccak(packed_image('v20')).hex()}"
        assert sum("sentinel intact" in line for line in lines) == 2
        # Check both APIs, direct and delegated, for a malformed hint and
        # an out-of-range last field on every possible response row.
        early = [line for line in lines if line.startswith(("Hint ", "Norm "))]
        assert len(early) == 4 * (1 + level % 10)
        for line in early:
            before, after, label, saved = line.split()[-4:]
            assert label == "saved" and int(before)-int(after) == int(saved) >= 0
        assert "OK: 15 inherited calls" in (folder/"inheritance.log").read_text()
        previous, current = [r for r in creation if r["level"] == name]
        original = next(row for row in old if row["level"] == name and row["version"] == "current")
        assert previous["version"] == "previous" and dict(previous, version="current") == original
        assert current["version"] == "current" and current["fresh_helper_gas"] == previous["fresh_helper_gas"]
        assert int(current["init_with_argument"]) <= 49152
        assert max(int(current[k]) for k in ("runtime", "matrix", "forward")) <= 24576
        check_level(root, level, archive/name, archive/name/"digests.csv", writer(budgets))
        # Compare actual 799,999-gas probes against a distinct regression ceiling.
        check_wallet_budget(root, name, 500000 if level == 44 else 840000)
        check_scope(folder, writer(traces), writer(scope))
    publish("budgets.csv", budgets.getvalue())
    publish("profile.csv", traces.getvalue())
    publish("scope.csv", scope.getvalue())
    summary = StringIO()
    writer(summary).writerow((archive/"summary.csv").read_text().splitlines()[0].split(","))
    writer(summary).writerows(report(root, levels))
    publish("summary.csv", summary.getvalue())
    caps = StringIO()
    targets(root, writer(caps), (("44", 500000), ("87", 800000)))
    publish("targets.csv", caps.getvalue())
    check_extra(root)
    print("Verified 335 paired calls and 1,024 digest pairs per level, plus 4,096 extra ML-DSA-87 signatures")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", nargs="?", type=Path, default=verity/"resultsV23")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--profile", nargs=2, type=Path, metavar=("PREVIOUS", "CURRENT"))
    mode.add_argument("--summarize", action="store_true")
    args = parser.parse_args()
    if args.profile:
        trace(args.root, *args.profile)
    else:
        verify(args.root, args.summarize)
