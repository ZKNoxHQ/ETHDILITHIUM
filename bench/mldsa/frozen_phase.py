#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Replay every raw tail input on the frozen V19 image and the release candidate."""
from pathlib import Path
import re
import sys
import pyrevm

from matrix_compare import generated, address
from phase4487 import cases, scalar


def check(level):
    vm = pyrevm.EVM(spec_id="CANCUN")
    roots = (Path(sys.argv[1] if len(sys.argv) > 1 else "referenceV19"), Path("."))
    for i, root in enumerate(roots):
        source = (root/f"src/ZKNOX_matrix{level}.sol").read_text()
        split = int(re.search(rf"MATRIX{level}_PHASE_END\s*=\s*(\d+)", source)[1])
        code = bytes.fromhex("6108005f601837") + generated(level, root)[split:]
        vm.insert_account_info(address(20000+i), pyrevm.AccountInfo(code=code))
    padding = bytes((level % 10 + 1)*3080 - 2048)
    for n, (row, hints) in enumerate(cases(level), 1):
        expected = scalar(level, row, hints)
        for i, root in enumerate(roots):
            phase = row
            if level == 87 or i:
                # Swap the two central 64-bit lanes of each 256-bit word.
                phase = b"".join(row[j:j+8] + row[j+16:j+24] + row[j+8:j+16] + row[j+24:j+32]
                                 for j in range(0, 2048, 32))
            result = vm.message_call(address(30001), address(20000+i), phase+padding+hints.to_bytes(32, "big"),
                                     gas=2000000, is_static=True)
            assert result == expected, (level, root, n)
    print(f"ML-DSA-{level} passed {n} phase rows on both frozen V19 and current tails")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run with Python assertions enabled")
    for level in (44,65,87):
        check(level)
