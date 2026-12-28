# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""Scenario of the 4-way wire front end as standalone transactions, for txbench.

    python bench/mldsa/tx/mkscen_wire4x.py LEVEL SPEC OUT.json COUNT VARIANTS [--expand] [--proxy=VARIANT]

A transport is named by the form of t1, the number of derived polynomials and
their blocks: `t10x8b4` carries the 10-bit t1 and derives 8 polynomials of A
from 4 SHAKE128 blocks each; `t10x8b4e2` derives one more from 2 blocks.
`t23x0` carries the transformed t1 and every polynomial of A.
Creations: the Keccak-f helper, the verifier, the 4-way helper (test/f1600x4.hex
under Osaka, test/f1600x4_8024.hex under Amsterdam), the front end.
"""
import json
import re
import sys

from eth_abi import encode
from eth_utils import keccak

from common import ACCEPT, PROXY_CODE, ROOT, SENDER, SLOT, artifact, create_address, inputs, unhex, wallet_call
from mkscen import base_scenario
import wire4x

EXPAND_SELECTOR = keccak(text="expandKey(bytes)")[:4]
WIRE_PROXY = "0x" + format(0x1968, "040x")
MODES = {"t23": 0, "t10": wire4x.FIPS_T1}


def parse(name):
    m = re.fullmatch(r"(t10|t23)x(\d+)(?:b(\d+))?(?:e(\d+))?", name)
    assert m, name
    return MODES[m[1]], int(m[2]), int(m[3] or 4), int(m[4] or 0)


def variant(level, row, name):
    mode, count, per, extra = parse(name)
    blocks = wire4x.plan(level, row["pk"], count, per, extra) if count or extra else {}
    return wire4x.encode(level, row["pk"], row["blob"], blocks, mode)


def x4_init(spec):
    name = "f1600x4_8024" if spec == "AMSTERDAM" else "f1600x4"
    return unhex((ROOT / "test" / f"{name}_init.hex").read_text().strip())


def main():
    level, spec, out, count = int(sys.argv[1]), sys.argv[2], sys.argv[3], int(sys.argv[4])
    names = sys.argv[5].split(",")
    flags = sys.argv[6:]
    scenario, _, verifier = base_scenario(level, spec)
    k4 = create_address(SENDER, 2)
    codec = create_address(SENDER, 3)
    scenario["deploy"].append(dict(label="helper4x", init=x4_init(spec).hex(), expect=k4))
    init, _ = artifact("ZKNOX_mldsa_wire4x")
    zero = "0x" + "00" * 20
    args = [verifier if level == v else zero for v in (44, 65, 87)] + [k4]
    scenario["deploy"].append(dict(
        label="wire4x", init=(init + encode(["address"] * 4, args)).hex(), expect=codec))
    scenario["accounts"].append(dict(addr=WIRE_PROXY, code=PROXY_CODE.hex(),
                                     storage=[[format(SLOT, "064x"), codec[2:].rjust(64, "0")]]))
    proxied = [flag.split("=")[1] for flag in flags if flag.startswith("--proxy=")]
    rows = inputs(level)[:count]
    for i, row in enumerate(rows):
        accept = ACCEPT + keccak(row["blob"])
        for name in names:
            key = variant(level, row, name)
            assert wire4x.expand(level, key) == row["blob"]
            data = wallet_call(key, row["digest"], row["sig"]).hex()
            scenario["calls"].append(dict(label=f"wire4x {name}", to=codec, data=data, expect=accept.hex()))
            if name in proxied:
                scenario["calls"].append(dict(label=f"wire4x {name} proxy", to=WIRE_PROXY, data=data,
                                              expect=accept.hex()))
            if "--expand" in flags and i < 2:
                expanded = encode(["bytes"], [row["blob"]])
                scenario["calls"].append(dict(label=f"expand4x {name}", to=codec,
                                              data=(EXPAND_SELECTOR + encode(["bytes"], [key])).hex(),
                                              expect=expanded.hex()))
    with open(out, "w") as f:
        json.dump(scenario, f)


if __name__ == "__main__":
    main()
