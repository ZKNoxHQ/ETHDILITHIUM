#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare the Verity header, its linked stack layout, and scalar checks."""
from random import Random

from check_v10_words import GEN, compile_yul, install


def cases(rng, rows, omega):
    # For every used length, try all individual padding and index positions.
    for used in range(omega + 1):
        counts = bytes([used]) * rows
        yield bytes(omega), counts
        for pos in range(omega):
            fields = bytearray(omega)
            fields[pos] = 0x80
            yield bytes(fields), counts
    # Cover all count bytes, including values making 8*(omega-used) negative.
    for pos in range(rows):
        for value in range(256):
            counts = bytearray([omega // 2] * rows)
            counts[pos] = value
            yield bytes(omega), bytes(counts)
    for _ in range(1024):
        counts = bytes(sorted(rng.choices(range(omega + 1), k=rows)))
        yield rng.randbytes(counts[-1]) + bytes(omega - counts[-1]), counts
        yield rng.randbytes(omega), rng.randbytes(rows)


def check(level, rows, omega):
    body = (GEN / f"hintHeader{level}.yul").read_text()
    yul = install(compile_yul(body + """
        mstore(0, bad)
        mstore(32, widths)
        mstore(64, counts)
        return(0,96)
    """))
    # Before the first output store the stack must be [mask,counts,widths,bad].
    code = bytes.fromhex((GEN / f"hintHeader{level}.hex").read_text())
    linked = install(code + bytes.fromhex("5f5260205260405260605260805ff3"))
    mask = ((1 << 256) // 255 - 1).to_bytes(32, "big")
    rng = Random(level)
    for i, (fields, counts) in enumerate(cases(rng, rows, omega), 1):
        frame = rng.randbytes(32) + fields + counts
        result = yul(frame)
        assert linked(frame) == result + mask
        bad = any(a > b for a, b in zip(counts, counts[1:]))
        bad |= counts[-1] > omega or any(fields[counts[-1]:])
        assert bool(int.from_bytes(result[:32], "big")) == bad
        assert result[64:] == counts.rjust(32, b"\0")
        if not bad:
            widths = bytes(b - a for a, b in zip(b"\0" + counts, counts))
            assert result[32:64] == widths.rjust(32, b"\0")
    print(f"ML-DSA-{level} passed {i} comparisons of Yul, linked header and scalar checks")


if __name__ == "__main__":
    if not __debug__:
        raise SystemExit("Run without -O to keep assertions enabled")
    check(44, 4, 80)
    check(65, 6, 55)
    check(87, 8, 75)
