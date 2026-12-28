#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Run from formal/ after lake build with lake env python3 tests/check_shake.py."""

import hashlib
from pathlib import Path
import random
import subprocess

ROOT = Path(__file__).resolve().parents[1]
rng = random.Random(0x5A4B45)


def cases_for(strength):
    rate = {128: 168, 256: 136}[strength]
    inputs = {0, 1, 7, 8, 9, 31, 32, 33, 34, 48, 64, 66, 98, 799, 800, 801,
              832, 1088, 1312, 1952, 2592, 3300, 4096}
    inputs.update(k * rate + i for i in (-1, 0, 1) for k in (1, 2, 3, 5))
    outputs = [0, 1, 32, 48, 64, rate - 1, rate, rate + 1, 2 * rate, 2 * rate + 1, 840]
    for n in sorted(inputs):
        message = rng.randbytes(n)
        for size in outputs:
            yield strength, size, message
    for message in (b"abc", bytes(800), bytes(range(256)), bytes([255]) * (rate - 1)):
        yield strength, 1024, message


def main():
    cases = [case for strength in [128, 256] for case in cases_for(strength)]
    lines = [" ".join(map(str, (s, n, *msg))) for s, n, msg in cases]
    result = subprocess.run(
        ["lean", "--run", "tests/ShakeVectors.lean"], cwd=ROOT, check=True,
        text=True, input="\n".join(lines) + "\n", stdout=subprocess.PIPE,
    )
    for (strength, size, message), reply in zip(cases, result.stdout.splitlines(), strict=True):
        expected = {128: hashlib.shake_128, 256: hashlib.shake_256}[strength](message).digest(size)
        if bytes(map(int, reply.split())) != expected:
            raise ValueError(f"SHAKE{strength} mismatch for input {len(message)}, output {size}")
    print(f"OK: {len(cases)} Lean SHAKE128/256 results match Python hashlib.")


if __name__ == "__main__":
    main()
