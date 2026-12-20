#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Attribute the cold wallet replay to individual calls on a local Osaka node."""
import csv
import sys
from pathlib import Path
from statistics import mean

from eth_abi import decode, encode

from osaka import anvil
from warm65 import address, helper_mode, packed_image, payloads, PROXY, PROXY_CODE, SLOT, unhex


def profile(rpc, deploy, compiled, level, mode, rows, version):
    cols = level % 10
    k = level // 10
    helper = deploy(packed_image(mode, init=True))["contractAddress"]
    assert unhex(rpc("eth_getCode", helper, "latest")) == packed_image(mode)
    name = "ZKNOX_dilithium" + (str(level) if level != 44 else "")
    image = unhex((compiled / (name + ".bin")).read_text())
    target = deploy(image + encode(["address"], [helper]))["contractAddress"]
    proxy = address(PROXY)
    rpc("anvil_setCode", proxy, "0x" + PROXY_CODE.hex())
    rpc("anvil_setStorageAt", proxy, hex(SLOT), "0x" + target[2:].zfill(64))
    traces = []
    # In a valid call every stage below has a distinct input length.
    widths = {
        {44: 116, 65: 93, 87: 115}[level]: "hints",
        582 if level == 44 else 644: "responses",
        128: "challenge_ntt",
        (cols + 1) * (3080 + 1056): "matrix",
        {44: 32, 65: 48, 87: 64}[level]: "shake_seed",
        98: "shake_mu",
        1088 if level == 87 else 832: "shake_final",
    }
    for label, data, expected in payloads(level):
        if not label.startswith("Wallet32 "):
            continue
        t = rpc("debug_traceCall", {"to": proxy, "data": "0x" + data.hex(), "gas": hex(6000000)},
                "latest", {"tracer": "callTracer"})
        assert unhex(t["output"]) == expected
        [impl] = t["calls"]
        assert impl["type"] == "DELEGATECALL" and impl["to"].lower() == target.lower()
        direct = int(rows[label][version + "_direct"])
        total = int(rows[label][version + "_proxy"])
        assert int(impl["gasUsed"], 16) == direct
        stages = {v: 0 for v in widths.values()}
        seen = []
        for child in impl["calls"]:
            assert child["type"] == "STATICCALL" and "error" not in child and not child.get("calls")
            stage = widths[len(unhex(child["input"]))]
            assert (child["to"].lower() == helper.lower()) == stage.startswith("shake_")
            stages[stage] += int(child["gasUsed"], 16)
            seen.append(stage)
        assert seen == (["hints"] + ["responses"] * cols + ["shake_seed", "challenge_ntt"]
                        + ["matrix"] * k + ["shake_mu", "shake_final"])
        # Reconstruct the signed input from the live bytes of the staged frames.
        # The hint and response kernels ignore overlapping prefixes.
        _, _, signature = decode(["bytes", "bytes32", "bytes"], data[4:])
        hints, *responses, seed = [unhex(c["input"]) for c in impl["calls"][:cols + 2]]
        pad = 6 if level == 44 else 4
        assert seed + b"".join(row[pad:] for row in responses) + hints[32:] == signature, (level, label)
        # Charge call opcodes, access costs, memory expansion and glue to the caller.
        stages["host"] = direct - sum(stages.values())
        stages["proxy"] = total - direct
        assert min(stages.values()) > 0
        stages["total"] = total
        traces.append(stages)
    assert len(traces) == 100
    return {key: mean(row[key] for row in traces) for key in traces[0]}


def main(before, after, root, revision="--v9"):
    baseline, current = {
        "--v9": ("v8", "v9"), "--v10": ("v9", "v10"),
        "--v11": ("v10", "v11"), "--v12": ("v11", "v12"),
        "--v13": ("v12", "v13"), "--v14": ("v13", "v14"),
        "--v15": ("v14", "v15"), "--v16": ("v15", "v16"),
        "--v17": ("v16", "v17"), "--v18": ("v17", "v18"),
        "--v19": ("v18", "v19"),
        "--v20": ("v19", "v20"),
    }[revision]
    mode = helper_mode() or "1"
    # V13 and V14 share V12 SHAKE. Their profile labels identify the
    # verifier revision, independently of the selected SHAKE image.
    previous_mode = baseline
    if revision in ("--v13", "--v14", "--v15"):
        previous_mode = "v11" if mode == "v11" else "v12"
        if revision != "--v15" or mode != "1":
            for init in (False, True):
                assert packed_image(previous_mode, init=init) == packed_image(mode, init=init)
    if revision == "--v16":
        previous_mode = "v12" if mode == "v12" else "v15"
    assert mode in ("1", previous_mode)
    with (root / "profile.csv").open("w") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["level", "stage", baseline + "_mean", current + "_mean", "saved", current + "_percent"])
        for level in (44, 65, 87):
            with (root / str(level) / "execution.csv").open() as f:
                rows = {r["input"]: r for r in csv.DictReader(f)}
            with anvil() as (rpc, deploy):
                old = profile(rpc, deploy, before, level, previous_mode, rows, "previous")
                new = profile(rpc, deploy, after, level, mode, rows, "current")
            for key, value in new.items():
                writer.writerow([level, key, f"{old[key]:.2f}", f"{value:.2f}", f"{old[key]-value:.2f}",
                                 f"{value*100/new['total']:.2f}"])
            print("Validated 200 call traces at level", level, flush=True)


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run with assertions enabled")
    main(*map(Path, sys.argv[1:4]), *sys.argv[4:])
