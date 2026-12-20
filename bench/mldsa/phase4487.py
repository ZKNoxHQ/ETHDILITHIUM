#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Exercise the actual post-bias matrix tails on arbitrary phase words.

Run from the repository root. No forward or inverse transform is involved.
"""
from pathlib import Path
from random import Random
import re
from subprocess import check_output

import pyrevm

from matrix_compare import address, generated


def scalar(level, row, hints):
    bits, cells = (6, 88) if level == 44 else (4, 32)
    result = 0
    for i in range(256):
        pos = (i // 4) * 32 + (3 - i % 4) * 8
        phase = int.from_bytes(row[pos:pos + 4], "big")
        lower = (phase * cells) >> 32
        adjusted = ((lower ^ ((hints >> i) & 1)) + 1) % cells
        result |= (adjusted >> 1) << (bits * i)
    return result.to_bytes(32 * bits, "little")


def cases(level):
    rng = Random(8380417 + level)
    cells = 88 if level == 44 else 32
    # Every transition of floor(phase * cells / 2**32) and both
    # neighbours. Cycle the mask bytes to cover both quartets
    # at each boundary with every possible 8-bit hint pattern.
    for cell in range(cells):
        edge = ((cell << 32) + cells - 1) // cells
        for delta in (-1, 0, 1):
            high = (edge + delta) % (1 << 32)
            lane = ((high << 32) | rng.getrandbits(32)).to_bytes(8, "big")
            for start in range(0, 256, 32):
                yield lane * 256, int.from_bytes(bytes(range(start, start + 32)), "little")
    for bit in range(256):
        row = rng.randbytes(2048)
        yield row, 1 << bit
        yield row, ((1 << 256) - 1) ^ (1 << bit)
    for _ in range(1024):
        yield rng.randbytes(2048), rng.getrandbits(256)


def check(level):
    source = Path(f"src/ZKNOX_matrix{level}.sol").read_text()
    end = int(re.search(rf"MATRIX{level}_PHASE_END\s*=\s*(\d+)", source)[1])
    # CALLDATACOPY(24, 0, 2048), followed by the deployed packing suffix.
    code = bytes.fromhex("6108005f601837") + generated(level)[end:]
    evm = pyrevm.EVM(spec_id="CANCUN")
    target = address(20000)
    evm.insert_account_info(target, pyrevm.AccountInfo(code=code))
    if level == 87:
        # Replay the Verity Yul separately from the compact stack emitter.
        source = Path("verity/generated/phase87.yul").read_text()
        yul = "{ calldatacopy(24,0,2048) " + source + " }"
        result = check_output(["solc", "--strict-assembly", "--optimize", "--evm-version", "osaka",
                               "--bin", "-"], input=yul, text=True)
        reference = bytes.fromhex(result.strip().splitlines()[-1])
        evm.insert_account_info(address(20001), pyrevm.AccountInfo(code=reference))
    padding = bytes((level % 10 + 1) * 3080 - 2048)
    for n, (row, hints) in enumerate(cases(level), 1):
        # The oracle receives canonical lane order. Both 87 implementations
        # consume the transposed words emitted by the inverse transform.
        frame = row
        if level == 87:
            frame = b"".join(row[p+off:p+off+8] for p in range(0, 2048, 32)
                             for off in (0, 16, 8, 24))
        data = frame + padding + hints.to_bytes(32, "big")
        result = evm.message_call(address(30001), target, data, gas=2000000)
        assert result == scalar(level, row, hints), (level, n, hints)
        if level == 87:
            assert evm.message_call(address(30001), address(20001), data, gas=2000000) == result, n
    print(f"ML-DSA-{level}: {n} matrix suffix outputs match the scalar oracle")


if __name__ == "__main__":
    for level in (44, 87):
        check(level)
