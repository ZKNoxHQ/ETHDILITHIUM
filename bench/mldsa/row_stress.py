#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare packed row outputs against V17 with unrestricted kernel inputs."""
from pathlib import Path
from random import Random
import sys

import pyrevm
from matrix_compare import COLUMNS, POLY_BYTES, Q, address, generated


def check(level, reference, trials=20_000):
    rng = Random(170100 + level)
    slots = COLUMNS[level] + 1
    frame_size = slots * (3080 + POLY_BYTES)
    vm = pyrevm.EVM(spec_id="CANCUN")
    old, new, caller = map(address, (4000, 4001, 100000))
    for target, root in ((old, reference), (new, Path("."))):
        vm.insert_account_info(target, pyrevm.AccountInfo(code=generated(level, root)))

    def call(target, frame):
        result = vm.message_call(caller, target, frame, gas=5_000_000, is_static=True)
        assert len(result) == (192 if level == 44 else 128)
        return result

    # Cover all alternating pairs before mixing saturated words, identical
    # polynomials across columns and independent arbitrary input bytes.
    words = [x.to_bytes(4, "big") for x in
             (0, 1, 2, Q//2, Q-2, Q-1, Q, Q+1, 2**23-1, 2**31, 2**32-1)]
    for i in range(trials):
        if i < len(words)**2:
            a, b = divmod(i, len(words))
            raw = (words[a] + words[b]) * (frame_size // 8)
        elif i % 128 == 0:
            raw = b"".join(rng.choice(words) for _ in range(frame_size // 4))
        elif i % 8 == 0:
            raw = rng.randbytes(3080)*slots + rng.randbytes(POLY_BYTES)*slots
        else:
            raw = rng.randbytes(frame_size)
        assert len(raw) == frame_size and call(old, raw) == call(new, raw), (level, i)
    print(f"ML-DSA-{level} passed {trials} raw rows including {len(words)**2} alternating pairs", flush=True)


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    for level in (44, 65, 87):
        check(level, Path(sys.argv[1]) if len(sys.argv) > 1 else Path("referenceV17"))
