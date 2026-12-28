# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""expandKey of the 4-way wire front end on the benchmark keys, with random block counts.

    python3 bench/mldsa/tx/fuzz_expand4x.py OUT

For ML-DSA-44, 65 and 87, each of the 100 keys of the committed benchmark and
both rule sets (the Osaka helper test/f1600x4.hex, the EIP-8024 helper
test/f1600x4_8024.hex under Amsterdam): two wire keys, one per form of t1, with
a random set of polynomials derived from 1 to 7 SHAKE128 blocks or completely
(255), or a plan of wire4x.plan. txbench replays the 1,200 calls and compares
each answer with the expanded key of the JS tooling. Seeded: the run is the
same every time.
"""
import json
import random
import subprocess
import sys
from pathlib import Path

from eth_abi import encode
from eth_utils import keccak

from common import inputs
import mkscen_wire4x
import wire4x

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
TXBENCH = HERE / "txbench" / "target" / "release" / "txbench"
EXPAND_SELECTOR = keccak(text="expandKey(bytes)")[:4]
SHARE = {"few": 0.15, "most": 0.6, "all": 1.0}


def scenario(level, spec, rnd, tmp):
    base = tmp / f"base-{level}-{spec}.json"
    subprocess.run([sys.executable, str(HERE / "mkscen_wire4x.py"), str(level), spec, str(base), "0", "t23x0"],
                   check=True, cwd=ROOT)
    doc = json.loads(base.read_text())
    base.unlink()
    codec = doc["deploy"][-1]["expect"]
    n_a = wire4x.shape(level)[2]
    groups = {1: 0, 2: 0, 3: 0, 4: 0}
    for row in inputs(level):
        for mode in (0, wire4x.FIPS_T1):
            kind = rnd.choice(["few", "most", "all", "plan"])
            if kind == "plan":
                count = rnd.randrange(0, n_a + 1)
                blocks = wire4x.plan(level, row["pk"], count, rnd.choice([1, 2, 3, 4]))
            else:
                blocks = {f: rnd.choice([1, 2, 3, 4, 5, 6, 7, 255]) for f in range(n_a) if rnd.random() < SHARE[kind]}
            fs = sorted(blocks)
            for g in range(0, len(fs), 4):
                groups[len(fs[g:g + 4])] += 1
            key = wire4x.encode(level, row["pk"], row["blob"], blocks, mode)
            doc["calls"].append(dict(label=f"expand4x {kind}", to=codec,
                                     data=(EXPAND_SELECTOR + encode(["bytes"], [key])).hex(),
                                     expect=encode(["bytes"], [row["blob"]]).hex()))
    return doc, groups


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    rnd = random.Random(4)
    total = 0
    for spec in ("OSAKA", "AMSTERDAM"):
        for level in (44, 65, 87):
            doc, groups = scenario(level, spec, rnd, out)
            path = out / f"fuzz4x-{level}-{spec.lower()}.json"
            path.write_text(json.dumps(doc))
            log = subprocess.run([str(TXBENCH), "run", str(path), str(out / f"fuzz4x-{level}-{spec.lower()}.out.json")],
                                 cwd=ROOT, capture_output=True, text=True)
            assert log.returncode == 0 and "MISMATCH" not in log.stdout, log.stdout + log.stderr
            res = json.loads((out / f"fuzz4x-{level}-{spec.lower()}.out.json").read_text())
            assert len(res["calls"]) == 200 and all(c["ok"] for c in res["calls"])
            total += len(res["calls"])
            path.unlink()
            print(f"ML-DSA-{level} {spec.lower()}: 200 expansions, groups of 1/2/3/4 polynomials: "
                  f"{groups[1]}/{groups[2]}/{groups[3]}/{groups[4]}", flush=True)
    print(f"{total} expansions equal to the expanded key of the JS tooling")


if __name__ == "__main__":
    main()
