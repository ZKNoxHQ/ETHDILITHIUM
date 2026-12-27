# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""Whole-transaction gas of the verifiers and of the wire front end.

    python3 bench/mldsa/tx/sweep.py OUT [COUNT]

For ML-DSA-44, 65 and 87, on the keys and signed digests of the committed
benchmark: the V23 verifier under the Osaka and Amsterdam rules, then the wire
front end with both forms of t1 and every number of SHAKE128 blocks of the
matrix up to a few past the balance of the calldata floor.
Writes OUT/receipts.csv, OUT/deployment.csv and one JSON per run in OUT/runs.
Every receipt is checked against the formulas of txgas.py.
"""
import csv
import json
import subprocess
import sys
from pathlib import Path
from statistics import mean

import txgas
from common import artifact

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
TXBENCH = HERE / "txbench" / "target" / "release" / "txbench"
# SHAKE128 blocks of the matrix left to RejNTTPoly, with the 10-bit t1. Under the
# Amsterdam rules: every count from none to a few past the balance of an empty
# payload, so that the tables can follow a payload down to no block at all.
BLOCKS = {44: range(0, 8), 65: range(0, 21), 87: range(0, 42)}
# The same with the transformed t1 in 23-bit fields, around its own balance.
BLOCKS_T23 = {44: range(8, 12), 65: range(23, 27), 87: range(47, 51)}
# Blocks of the cheapest transport of each level (verity/V25.md), also replayed
# through the forwarding fixture and under the Osaka rules.
BEST = {44: 4, 65: 16, 87: 37}
BLOCKS_OSAKA = range(0, 10)


def run(script, arguments, name, runs):
    """Build a scenario, replay it, return what txbench measured."""
    scenario = runs / f"scenario-{name}.json"
    out = runs / f"{name}.json"
    subprocess.run([sys.executable, str(HERE / script), *arguments[:2], str(scenario), *arguments[2:]],
                   check=True, cwd=ROOT)
    log = subprocess.run([str(TXBENCH), "run", str(scenario), str(out)], cwd=ROOT, capture_output=True, text=True)
    assert log.returncode == 0 and "MISMATCH" not in log.stdout, log.stdout + log.stderr
    scenario.unlink()
    return json.loads(out.read_text())


def aggregate(level, doc, rows):
    spec = doc["spec"]
    rule = txgas.amsterdam if spec == "AMSTERDAM" else txgas.osaka
    labels = {}
    for c in doc["calls"]:
        used, floor = rule(c["len"], c["zeros"], c["exec"])
        assert c["ok"] and used == c["receipt"] and floor == c["floor"], (level, spec, c)
        labels.setdefault(c["label"], []).append(c)
    for label, calls in labels.items():
        rows.append([level, spec.lower(), label, len(calls),
                     f"{mean(c['len'] for c in calls):.1f}",
                     f"{mean(c['exec'] for c in calls):.2f}", min(c["exec"] for c in calls),
                     max(c["exec"] for c in calls),
                     f"{mean(c['prefloor'] for c in calls):.2f}", f"{mean(c['floor'] for c in calls):.2f}",
                     f"{mean(c['receipt'] for c in calls):.2f}", min(c["receipt"] for c in calls),
                     max(c["receipt"] for c in calls), sum(c["receipt"] == c["floor"] for c in calls)])


def main():
    out = Path(sys.argv[1])
    count = sys.argv[2] if len(sys.argv) > 2 else "100"
    runs = out / "runs"
    runs.mkdir(parents=True, exist_ok=True)
    rows, deploys = [], []
    for level in (44, 65, 87):
        for spec in ("OSAKA", "AMSTERDAM"):
            doc = run("mkscen.py", [str(level), spec, count], f"v23-{level}-{spec.lower()}", runs)
            aggregate(level, doc, rows)
            for d in doc["deploys"]:
                deploys.append([level, spec.lower(), d["label"], d["init"], d["gas"], d["state"]])
            best, before = f"t10b{BEST[level]}", f"t10b{BEST[level] - 1}"
            if spec == "AMSTERDAM":
                variants = ["t23b0"] + [f"t23b{b}" for b in BLOCKS_T23[level]] + [f"t10b{b}" for b in BLOCKS[level]]
            else:
                # Calldata is paid 16 gas per byte and the floor of EIP-7623 is 40: a
                # block pays for itself only while that floor binds.
                variants = [f"t23b{b}" for b in BLOCKS_OSAKA] + ["t10b0", "t10b1", before, best]
            # through the forwarding fixture: both keys without a block, the cheapest
            # transport of the Amsterdam rules and the one before it
            flags = ["--proxy=t23b0", "--proxy=t10b0", f"--proxy={before}", f"--proxy={best}"]
            doc = run("mkscen_wire.py", [str(level), spec, count, ",".join(variants), *flags],
                      f"wire-{level}-{spec.lower()}", runs)
            aggregate(level, doc, rows)
            if spec == "AMSTERDAM":
                # EIP-8037: a creation deposits its code and a new account at CPSB per byte
                runtime = {"helper": len((ROOT / "test" / "f1600_65.hex").read_text().strip()) // 2,
                           "wire": len(artifact("ZKNOX_mldsa_wire")[1])}
                for d in doc["deploys"]:
                    size = runtime.get(d["label"])
                    assert size is None or d["state"] == txgas.code_deposit(size), (level, d["label"])
            seen = set()
            for d in doc["deploys"]:
                if d["label"] in ("helper", f"verifier{level}") or d["label"] in seen:
                    continue
                seen.add(d["label"])
                same = [x for x in doc["deploys"] if x["label"] == d["label"]]
                deploys.append([level, spec.lower(), d["label"], d["init"],
                                f"{mean(x['gas'] for x in same):.2f}", d["state"]])
            print(f"ML-DSA-{level} {spec.lower()} done", flush=True)
    with open(out / "receipts.csv", "w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["level", "rules", "route", "n", "calldata_bytes", "execution_mean", "execution_min",
                    "execution_max", "before_floor_mean", "floor_mean", "receipt_mean", "receipt_min",
                    "receipt_max", "floor_bound"])
        w.writerows(rows)
    with open(out / "deployment.csv", "w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["level", "rules", "contract", "init_bytes", "gas", "state_gas"])
        w.writerows(deploys)


if __name__ == "__main__":
    main()
