#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare both 65 hint paths with V20 for all row widths, including rejections."""
from collections import defaultdict
from pathlib import Path
import random
import re
import sys

import pyrevm
from check_hints import cases, oracle


def main(reference):
    targets = ("0x" + "31"*20, "0x" + "32"*20)
    caller = "0x" + "41"*20
    vm = pyrevm.EVM(spec_id="CANCUN")
    for addr, root in zip(targets, (reference, Path(".")), strict=True):
        src = (root / "src/ZKNOX_fused65.sol").read_text()
        raw = re.search(r'FUSED65_CODE\s*=\s*hex"([a-f0-9]+)"', src)[1]
        vm.insert_account_info(addr, pyrevm.AccountInfo(code=bytes.fromhex(raw)))

    rng = random.Random(2265)
    savings = defaultdict(list)
    covered = set()
    for data in cases():
        valid, masks = oracle(data)
        expected = b"".join(n.to_bytes(32, "big") for n in masks) if valid else (1).to_bytes(32, "big")
        frame = rng.randbytes(32) + data
        costs = []
        for addr in targets:
            got = vm.message_call(caller, addr, frame, gas=7000000, is_static=True)
            assert got == expected, (data.hex(), addr)
            costs.append(vm.result.gas_used)
        saved = costs[0] - costs[1]
        label = "invalid"
        if valid:
            widths = [v.bit_count() for v in masks]
            covered.update(enumerate(widths))
            label = "wide" if max(widths) >= 32 else "short"
            assert saved == (12 if label == "wide" else 91), (widths, saved)
        savings[label].append(saved)
    assert covered == {(i,n) for i in range(6) for n in range(56)}
    for label in ("short", "wide", "invalid"):
        samples = savings[label]
        print(f"{label} rows, {len(samples)} matching frames, V20 minus V22 gas {min(samples)}..{max(samples)}")
    print("All 56 possible widths in all six rows covered")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else Path("referenceV20"))
