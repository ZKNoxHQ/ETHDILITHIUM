# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""Whole-transaction gas of the 4-way wire front end, next to the wire front end.

    python3 bench/mldsa/tx/sweep4x.py OUT [COUNT]

For ML-DSA-44, 65 and 87 under the Osaka and Amsterdam (Bogota) rules, on the
keys and signed digests of the committed benchmark: the transports of
ZKNOX_mldsa_wire4x around the cheapest one, and the cheapest transports of
ZKNOX_mldsa_wire (verity/V25.md) in the same harness. Every receipt is checked
against txgas.py. Writes OUT/receipts4x.csv and OUT/best4x.csv.
"""
import csv
import json
import subprocess
import sys
from pathlib import Path
from statistics import mean

import txgas

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
TXBENCH = HERE / "txbench" / "target" / "release" / "txbench"

WIRE4X = {
    (44, "OSAKA"): ["t23x0", "t10x0", "t23x4b1", "t23x4b2"],
    (65, "OSAKA"): ["t23x0", "t10x0", "t23x4b1", "t23x4b2"],
    (87, "OSAKA"): ["t10x0", "t23x0", "t23x4b3", "t23x5b2", "t10x4b1"],
    (44, "AMSTERDAM"): ["t10x0", "t10x3b1", "t10x4b1", "t10x4b1e1", "t10x5b1", "t10x2b2", "t10x4b2", "t10x6b1"],
    (65, "AMSTERDAM"): ["t10x0", "t10x6b3e3", "t10x7b3", "t10x7b3e2", "t10x8b3", "t10x7b3e3", "t10x12b2", "t10x9b3",
                        "t10x8b4"],
    (87, "AMSTERDAM"): ["t10x0", "t10x24b2", "t10x26b2", "t10x26b2e2", "t10x27b2e2", "t10x28b2", "t10x30b2",
                        "t10x20b3"],
}
# cheapest transports of ZKNOX_mldsa_wire (verity/V25.md), and their neighbours
WIRE = {
    (44, "OSAKA"): ["t23b0", "t10b0"], (65, "OSAKA"): ["t23b0"], (87, "OSAKA"): ["t10b0", "t23b0"],
    (44, "AMSTERDAM"): ["t10b3", "t10b4", "t10b5"], (65, "AMSTERDAM"): ["t10b15", "t10b16"],
    (87, "AMSTERDAM"): ["t10b36", "t10b37"],
}


def run(script, args, name, runs):
    scenario = runs / f"scenario-{name}.json"
    out = runs / f"{name}.json"
    subprocess.run([sys.executable, str(HERE / script), *args[:2], str(scenario), *args[2:]], check=True, cwd=ROOT)
    log = subprocess.run([str(TXBENCH), "run", str(scenario), str(out)], cwd=ROOT, capture_output=True, text=True)
    assert log.returncode == 0 and "MISMATCH" not in log.stdout, log.stdout + log.stderr
    scenario.unlink()
    return json.loads(out.read_text())


def main():
    out = Path(sys.argv[1])
    count = sys.argv[2] if len(sys.argv) > 2 else "100"
    runs = out / "runs4x"
    runs.mkdir(parents=True, exist_ok=True)
    rows, best = [], []
    for level in (44, 65, 87):
        for spec in ("OSAKA", "AMSTERDAM"):
            rule = txgas.amsterdam if spec == "AMSTERDAM" else txgas.osaka
            means = {}
            for script, front, variants in (("mkscen_wire.py", "wire", WIRE[level, spec]),
                                            ("mkscen_wire4x.py", "wire4x", WIRE4X[level, spec])):
                proxied = [f"--proxy={v}" for v in variants]
                doc = run(script, [str(level), spec, count, ",".join(variants), *proxied],
                          f"{front}-{level}-{spec.lower()}", runs)
                labels = {}
                for c in doc["calls"]:
                    used, floor = rule(c["len"], c["zeros"], c["exec"])
                    assert c["ok"] and used == c["receipt"] and floor == c["floor"], (level, spec, c)
                    labels.setdefault(c["label"], []).append(c)
                for label, calls in labels.items():
                    m = mean(c["receipt"] for c in calls)
                    means[label] = m
                    rows.append([level, spec.lower(), label, len(calls), f"{mean(c['len'] for c in calls):.1f}",
                                 f"{mean(c['exec'] for c in calls):.2f}", f"{mean(c['prefloor'] for c in calls):.2f}",
                                 f"{mean(c['floor'] for c in calls):.2f}", f"{m:.2f}",
                                 sum(c["receipt"] == c["floor"] for c in calls)])
            for route in ("direct", "proxy"):
                def pick(prefix):
                    return min((v, k) for k, v in means.items()
                               if k.startswith(prefix) and k.endswith(" proxy") == (route == "proxy"))
                old, new = pick("wire "), pick("wire4x ")
                best.append([level, spec.lower(), route, old[1], f"{old[0]:.2f}", new[1], f"{new[0]:.2f}",
                             f"{new[0] - old[0]:.2f}", f"{100 * (new[0] - old[0]) / old[0]:.2f}"])
                print(f"ML-DSA-{level} {spec.lower()} {route}: {old[1]} {old[0]:.0f} -> {new[1]} {new[0]:.0f}",
                      flush=True)
    with open(out / "receipts4x.csv", "w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["level", "rules", "route", "n", "calldata_bytes", "execution_mean", "before_floor_mean",
                    "floor_mean", "receipt_mean", "floor_bound"])
        w.writerows(rows)
    with open(out / "best4x.csv", "w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["level", "rules", "call", "wire_route", "wire_receipt", "wire4x_route", "wire4x_receipt", "change",
                    "change_percent"])
        w.writerows(best)


if __name__ == "__main__":
    main()
