#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Run the Lean transcription of FIPS 202 against Python hashlib.

Run from the project root after `lake build nist`:  python3 tests/check_fips202.py

Each line gives a message and an output length to .lake/build/bin/nist. The
program computes SHAKE128 or SHAKE256 with the transcription of FIPS 202 in
MLDSA/Fips202.lean, bit by bit, and with the SHAKE of the models, and compares
both with the bytes of hashlib. The lengths sit on both sides of the block
boundaries of the absorbing and of the squeezing phase. `shake128_eq` and
`shake256_eq` prove that the two Lean functions agree on every input: this
test is about the transcription, which is written by hand.
"""
from concurrent.futures import ThreadPoolExecutor
import hashlib
import os
import random
import subprocess

RATES = {128: 168, 256: 136}


def cases():
    rng = random.Random(0x202)
    for strength, rate in RATES.items():
        lengths = {0, 1, 7, 32, 64, 66, rate - 2, rate - 1, rate, rate + 1, 2 * rate - 1, 2 * rate,
                   2 * rate + 1, 3 * rate + 5}
        for m in sorted(lengths):
            message = rng.randbytes(m)
            for n in (1, 32, rate - 1, rate, rate + 1, 2 * rate + 3):
                yield strength, n, message
        for message in (b"", b"abc", bytes(rate - 1), bytes([255]) * rate):
            yield strength, 64, message
        # the budgets of the replays: 6 blocks of SHAKE128 and 3 of SHAKE256
        yield strength, {128: 1008, 256: 408}[strength], rng.randbytes(34)


def line(case):
    strength, n, message = case
    xof = hashlib.shake_128 if strength == 128 else hashlib.shake_256
    return f"shake:{strength}:{n}:{message.hex()}:{xof(message).hexdigest(n)}"


def run(chunk):
    text = "".join(item + "\n" for item in chunk)
    out = subprocess.run([".lake/build/bin/nist"], input=text, text=True, stdout=subprocess.PIPE, check=True)
    assert out.stdout.strip() == f"{len(chunk)} lines agree with the Lean models", out.stdout


def main():
    lines = [line(case) for case in cases()]
    chunks = [lines[i:i + 8] for i in range(0, len(lines), 8)]
    with ThreadPoolExecutor(max_workers=max(1, min(6, os.cpu_count() or 1))) as pool:
        list(pool.map(run, chunks))
    absorbed = max(len(bytes.fromhex(item.split(":")[3])) for item in lines)
    print(f"OK: {len(lines)} outputs of SHAKE128 and SHAKE256. The transcription of FIPS 202 and the "
          f"SHAKE of the models give the bytes of hashlib, for messages up to {absorbed} bytes.")


if __name__ == "__main__":
    main()
