#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare each short hint row in isolation with Verity Yul and scalar order."""
from random import Random

from check_v10_words import GEN, compile_yul, install


def check(level, count):
    source = (GEN / f"shortRows{level}.yul").read_text()
    rows = (GEN / f"shortRows{level}.hex").read_text().splitlines()
    assert len(rows) == count
    rng = Random(2300 + level)
    trials = 0
    for i, row in enumerate(rows):
        yul = install(compile_yul(source + f"""
            let distances := shr({256-8*count},calldataload(32))
            let x, d, bad := checkRow{i}(0,distances,div(not(calldatasize()),255))
            mstore(0,bad) mstore(32,d) mstore(64,x)
            return(0,96)
        """))
        if level == 44:
            # [one, counts, distances, finish, mask, ret] -> [..., x, 0, d, bad]
            setup = "60015f60203560e01c5f60ff3619045f"
            finish = "5f526020525060405260605ff3"
        else:
            # [one, counts, distances, mask] -> [..., x, 0, d, bad]
            setup = "60015f60203560c01c60ff361904"
            finish = "5f526020525060405260605ff3"
        direct = install(bytes.fromhex(setup + row + finish))
        for n in range(32):
            for _ in range(64):
                distances = bytearray(rng.randbytes(count))
                distances[i] = n * 8
                for x in (rng.randbytes(32), bytes(sorted(rng.sample(range(256), 32)))):
                    frame = x + distances
                    out = direct(frame)
                    assert out == yul(frame)
                    assert out[32:] == (8*n).to_bytes(32, "big") + x
                    active = x[32-n:]
                    assert bool(int.from_bytes(out[:32], "big")) == any(
                        a >= b for a, b in zip(active, active[1:]))
                    trials += 1
    print(f"ML-DSA-{level} Yul, bytecode and scalar order agree on {trials} short rows")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    check(44, 4)
    check(87, 8)
