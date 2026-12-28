#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Check the two V14 scratch boundaries independently of the host allocator."""
from pathlib import Path
from random import Random
import sys

import pyrevm

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "bench/mldsa"))
from matrix_compare import COLUMNS, POLY_BYTES, address, generated, phase_code


def test(level, weight, count):
    rng = Random(14000 + level)
    machine = pyrevm.EVM(spec_id="CANCUN")
    caller, target = address(14001), address(14002)

    def call(data):
        return machine.message_call(caller, target, bytes(data), gas=5_000_000)

    # In the row frame only the first header holds a hint. Replace the
    # last length word without changing any coefficients or other inputs.
    slots = COLUMNS[level] + 1
    code = generated(level, ROOT)
    changes = [bytes(32), b"\xff"*32] + [(1 << i).to_bytes(32, "big") for i in range(256)]
    for body, size in [(code, 192 if level == 44 else 128), (phase_code(level, code), 2048)]:
        machine.insert_account_info(target, pyrevm.AccountInfo(code=body))
        frame = bytearray(rng.randbytes(slots * (3080 + POLY_BYTES)))
        start = len(frame) - POLY_BYTES
        frame[start:start+32] = (32).to_bytes(32, "big")
        expected = call(frame)
        assert len(expected) == size
        for word in changes:
            frame[start:start+32] = word
            assert call(frame) == expected, (level, size, word)

    # A short batch writes its shifted first sample to byte 2079,
    # the last byte of lane 252. Challenge indices up to 251 must leave
    # this lane untouched. Exercise collisions and self-copies at 252.
    suffix = "" if level == 65 else str(level)
    draw = bytes.fromhex((ROOT / "verity/generated" / f"draw{suffix}.hex").read_text())
    machine.insert_account_info(target, pyrevm.AccountInfo(code=draw + bytes.fromhex("6108006020f3")))
    tested = 0
    for first in (0, count):
        if first == 0 and count == 32:
            continue
        for index in range(257 - weight + first):
            for boundary in (0, 251, 252):
                record = bytearray(rng.randbytes(128))
                coeffs = [0]*256
                for n, i in enumerate(range(256 - weight, 256)):
                    j = index if n == first else rng.randrange(i+1)
                    if i >= 252:
                        j = boundary
                    sign = rng.randrange(2)
                    pos = n if n < count else n - count + 64
                    record[pos] = (j ^ 3) + (4 if i < 252 else 0)
                    record[pos+32] = sign*8
                    coeffs[i] = coeffs[j]
                    coeffs[j] = 8380416 if sign else 1
                expected = b"".join(coeffs[i ^ 3].to_bytes(8, "big") for i in range(256))
                assert call(record) == expected, (level, first, index, boundary)
                tested += 1
    print(f"ML-DSA-{level} passed {2*len(changes)} t1 substitutions and {tested} short-batch checks")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    for args in [(44, 39, 24), (65, 49, 24), (87, 60, 32)]:
        test(*args)
