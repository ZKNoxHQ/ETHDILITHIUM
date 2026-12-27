# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""Scenario of the V23 verifiers as standalone transactions, for txbench.

    python bench/mldsa/tx/mkscen.py LEVEL SPEC OUT.json [COUNT]

Creations: the Keccak-f[1600] helper, then the verifier with its two kernels.
Calls: the 100 signed digests of the committed benchmark, sent to the verifier
and to the ERC-1967 forwarding fixture.
"""
import json
import sys

from eth_abi import encode

from common import (ACCEPT, LEVELS, PROXY, PROXY_CODE, SENDER, SLOT, artifact, create_address,
                    helper_init, inputs, wallet_call)


def base_scenario(level, spec):
    p = LEVELS[level]
    helper = create_address(SENDER, 0)
    verifier = create_address(SENDER, 1)
    init, _ = artifact(p["contract"])
    scenario = dict(
        sender=SENDER,
        spec=spec,
        accounts=[dict(addr=PROXY, code=PROXY_CODE.hex(),
                       storage=[[format(SLOT, "064x"), verifier[2:].rjust(64, "0")]])],
        deploy=[
            dict(label="helper", init=helper_init().hex(), expect=helper),
            dict(label=f"verifier{level}", init=(init + encode(["address"], [helper])).hex(), expect=verifier),
        ],
        calls=[],
    )
    return scenario, helper, verifier


def main():
    level, spec, out = int(sys.argv[1]), sys.argv[2], sys.argv[3]
    count = int(sys.argv[4]) if len(sys.argv) > 4 else 100
    scenario, _, verifier = base_scenario(level, spec)
    for row in inputs(level)[:count]:
        data = wallet_call(row["blob"], row["digest"], row["sig"])
        for label, to in (("v23 direct", verifier), ("v23 proxy", PROXY)):
            scenario["calls"].append(dict(label=label, to=to, data=data.hex(), expect=ACCEPT.hex()))
    with open(out, "w") as f:
        json.dump(scenario, f)


if __name__ == "__main__":
    main()
