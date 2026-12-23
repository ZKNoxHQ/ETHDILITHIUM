# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""expandKey of the wire front end on the benchmark keys, with random numbers of blocks.

    python3 bench/mldsa/tx/fuzz_expand.py OUT

For ML-DSA-44, 65 and 87 and each of the 100 keys of the committed benchmark, two
wire keys, one per form of t1: a random set of polynomials derived from 1 to 7
SHAKE128 blocks or completely, or a plan of wire.plan for a random total. txbench
replays the 600 calls and compares each answer with the expanded key of the JS
tooling. The draws are seeded: the run is the same every time.
"""
import json
import random
import subprocess
import sys
from pathlib import Path

from eth_abi import encode
from eth_utils import keccak

from common import SENDER, artifact, create_address, inputs
from mkscen import base_scenario
import wire

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
TXBENCH = HERE / "txbench" / "target" / "release" / "txbench"
EXPAND_SELECTOR = keccak(text="expandKey(bytes)")[:4]
SHARE = {"few": 0.15, "most": 0.6, "all": 1.0}


def scenario(level, rnd):
    doc, _, verifier = base_scenario(level, "AMSTERDAM")
    doc["calls"] = []
    codec = create_address(SENDER, 2)
    init, _ = artifact("ZKNOX_mldsa_wire")
    zero = "0x" + "00" * 20
    args = [verifier if level == v else zero for v in (44, 65, 87)]
    doc["deploy"].append(dict(label="wire", init=(init + encode(["address"] * 3, args)).hex(), expect=codec))
    n_a = wire.shape(level)[2]
    derived = 0
    for row in inputs(level):
        for mode in (0, wire.FIPS_T1):
            kind = rnd.choice(["few", "most", "all", "plan"])
            if kind == "plan":
                blocks = wire.plan(level, row["pk"], rnd.randrange(0, 4 * n_a + 1))
            else:
                blocks = {f: rnd.choice([1, 2, 3, 4, 5, 6, 7, 255]) for f in range(n_a) if rnd.random() < SHARE[kind]}
            key = wire.encode(level, row["pk"], row["blob"], blocks, mode)
            derived += len(blocks)
            doc["calls"].append(dict(label=f"expand {kind}", to=codec, data=(EXPAND_SELECTOR + encode(["bytes"], [key])).hex(),
                                     expect=encode(["bytes"], [row["blob"]]).hex()))
    return doc, derived


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    total = 0
    for level in (44, 65, 87):
        doc, derived = scenario(level, random.Random(level))
        path = out / f"fuzz-{level}.json"
        path.write_text(json.dumps(doc))
        log = subprocess.run([str(TXBENCH), "run", str(path), str(out / f"fuzz-{level}.out.json")], cwd=ROOT,
                             capture_output=True, text=True)
        assert log.returncode == 0 and "MISMATCH" not in log.stdout, log.stdout + log.stderr
        answers = json.loads((out / f"fuzz-{level}.out.json").read_text())["calls"]
        assert len(answers) == len(doc["calls"]) == 200 and all(c["ok"] for c in answers)
        path.unlink()
        total += len(answers)
        print(f"ML-DSA-{level}: {len(answers)} wire keys, {derived} polynomials derived", flush=True)
    print(f"{total} expansions equal to the expanded key of the JS tooling")


if __name__ == "__main__":
    main()
