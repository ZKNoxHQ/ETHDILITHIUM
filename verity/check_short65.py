#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare the six short hint rows with the Verity model and scalar order."""
from random import Random

from check_v10_words import GEN, compile_yul, install


def main():
    source = (GEN / "shortRows65.yul").read_text()
    rows = (GEN / "shortRows65.hex").read_text().splitlines()
    assert len(rows) == 6
    rng = Random(6522)
    trials = 0
    for i, row in enumerate(rows):
        yul = install(compile_yul(source + f"""
            let distances := shr(208,calldataload(32))
            let x, d, bad := checkRow{i}(0,distances,div(not(calldatasize()),255))
            mstore(0,bad) mstore(32,d) mstore(64,x)
            return(0,96)
        """))
        # [one, counts, distances, finish, mask, ret] begin the fast branch.
        direct = install(bytes.fromhex("60015f60203560d01c5f60ff3619045f" + row +
                                       "5f526020525060405260605ff3"))
        for n in range(32):
            for _ in range(64):
                distances = bytearray(rng.randbytes(6))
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
    print("ML-DSA-65 Yul, bytecode and scalar order agree on", trials, "short rows")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    main()
