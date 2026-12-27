#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare the post-V22 short and wide entries against the pinned fused code."""
from collections import defaultdict
from pathlib import Path
import random
import re
import sys

import pyrevm
from check_hints4487 import inputs, scalar


def check(level, rows, omega, reference):
    targets = ("0x" + "31"*20, "0x" + "32"*20)
    caller = "0x" + "41"*20
    vm = pyrevm.EVM(spec_id="CANCUN")
    for addr, root in zip(targets, (reference, Path(".")), strict=True):
        src = (root / f"src/ZKNOX_fused{level}.sol").read_text()
        raw = re.search(rf'FUSED{level}_CODE\s*=\s*hex"([a-f0-9]+)"', src)[1]
        vm.insert_account_info(addr, pyrevm.AccountInfo(code=bytes.fromhex(raw)))

    rng = random.Random(2300 + level)
    savings = defaultdict(list)
    covered = set()

    def compare(data):
        masks = scalar(data, omega)
        expected = ((1).to_bytes(32, "big") if masks is None
                    else b"".join(n.to_bytes(32, "big") for n in masks))
        frame = rng.randbytes(32) + data
        costs = []
        for addr in targets:
            got = vm.message_call(caller, addr, frame, gas=7000000, is_static=True)
            assert got == expected, (data.hex(), addr)
            costs.append(vm.result.gas_used)
        saved = costs[0] - costs[1]
        label = "invalid"
        if masks is not None:
            widths = [v.bit_count() for v in masks]
            covered.update(enumerate(widths))
            label = "wide" if max(widths) >= 32 else "short"
        savings[label].append(saved)
    for data in inputs(rows, omega):
        compare(data)
    for _ in range(4096):
        compare(rng.randbytes(omega + rows))
    # Keep the active indices sorted and corrupt only the final padding byte.
    # Detect a lost early rejection even if the final mask still matches.
    for used in range(omega):
        counts = bytes((i+1)*used//rows for i in range(rows))
        compare(bytes(range(used)) + bytes(omega-used-1) + b"\x01" + counts)
    assert covered == {(i,n) for i in range(rows) for n in range(omega+1)}
    for label in ("short", "wide", "invalid"):
        samples = savings[label]
        assert min(samples) >= 0, (level, label, min(samples))
        print(f"ML-DSA-{level} {label}: {len(samples)} matching frames, "
              f"V22 minus current gas {min(samples)}..{max(samples)}")
    print(f"All {omega+1} possible widths in all {rows} rows covered")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    previous = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("referenceV22")
    check(44, 4, 80, previous)
    check(87, 8, 75, previous)
