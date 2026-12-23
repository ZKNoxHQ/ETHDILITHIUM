# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""Scenario of the wire front end as standalone transactions, for txbench.

    python bench/mldsa/tx/mkscen_wire.py LEVEL SPEC OUT.json COUNT VARIANTS [--expand] [--proxy=VARIANT]

VARIANTS is a comma separated list of transports. `t10b14` carries the 10-bit t1
of the FIPS key and leaves 14 SHAKE128 blocks of the matrix to RejNTTPoly;
`t23b0` carries the transformed t1 in 23-bit fields and every polynomial of A.
`v23` adds the direct call of the verifier with the expanded key.
--expand adds two expandKey calls per variant, compared with the expanded key.
--proxy=VARIANT adds the call through an ERC-1967 forwarding fixture whose
implementation is the front end.
"""
import json
import sys

from eth_abi import encode
from eth_utils import keccak

from common import ACCEPT, PROXY_CODE, SENDER, SLOT, artifact, create_address, inputs, wallet_call
from mkscen import base_scenario
import wire

EXPAND_SELECTOR = keccak(text="expandKey(bytes)")[:4]
WIRE_PROXY = "0x" + format(0x1968, "040x")


MODES = {"t23": 0, "t10": wire.FIPS_T1}


def variant(level, row, name):
    form, blocks = name.split("b")
    return wire.encode(level, row["pk"], row["blob"], wire.plan(level, row["pk"], int(blocks)), MODES[form])


def main():
    level, spec, out, count = int(sys.argv[1]), sys.argv[2], sys.argv[3], int(sys.argv[4])
    names = sys.argv[5].split(",")
    flags = sys.argv[6:]
    scenario, _, verifier = base_scenario(level, spec)
    codec = create_address(SENDER, 2)
    init, _ = artifact("ZKNOX_mldsa_wire")
    zero = "0x" + "00" * 20
    args = [verifier if level == v else zero for v in (44, 65, 87)]
    scenario["deploy"].append(dict(
        label="wire", init=(init + encode(["address", "address", "address"], args)).hex(), expect=codec))
    scenario["accounts"].append(dict(addr=WIRE_PROXY, code=PROXY_CODE.hex(),
                                     storage=[[format(SLOT, "064x"), codec[2:].rjust(64, "0")]]))
    proxied = [flag.split("=")[1] for flag in flags if flag.startswith("--proxy=")]
    rows = inputs(level)[:count]
    for i, row in enumerate(rows):
        accept = ACCEPT + keccak(row["blob"])
        for name in names:
            if name == "v23":
                scenario["calls"].append(dict(label="v23 direct", to=verifier,
                                              data=wallet_call(row["blob"], row["digest"], row["sig"]).hex(),
                                              expect=ACCEPT.hex()))
                continue
            key = variant(level, row, name)
            data = wallet_call(key, row["digest"], row["sig"]).hex()
            scenario["calls"].append(dict(label=f"wire {name}", to=codec, data=data, expect=accept.hex()))
            if name in proxied:
                scenario["calls"].append(dict(label=f"wire {name} proxy", to=WIRE_PROXY, data=data,
                                              expect=accept.hex()))
            if "--expand" in flags and i < 2:
                expanded = encode(["bytes"], [row["blob"]])
                scenario["calls"].append(dict(label=f"expand {name}", to=codec,
                                              data=(EXPAND_SELECTOR + encode(["bytes"], [key])).hex(),
                                              expect=expanded.hex()))
    with open(out, "w") as f:
        json.dump(scenario, f)


if __name__ == "__main__":
    main()
