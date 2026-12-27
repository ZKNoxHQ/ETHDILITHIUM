#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L12e differential test: the pinned generic ML-DSA-65 forward kernel (tests/generic/forward65.hex), run in revm on
random challenges (64 words of four canonical 64-bit lanes, 2055 bytes of calldata), returns exactly
`L12e.fwdOut` of the forward NTT (FIPS 204 NTT, zeta = 1753, bit-reversed order): coefficient k as 8 big-endian
bytes at 48 (k / 4) + [24, 48, 16, 40][k % 4], zero elsewhere.

Usage: python -I tools/l12e_check.py [tests/generic]  (needs pyrevm)."""
import random
import sys
from pathlib import Path

import pyrevm

Q = 8380417
DIR = Path(sys.argv[1] if len(sys.argv) > 1 else "tests/generic")
CODE = bytes.fromhex((DIR / "forward65.hex").read_text().strip().replace("0x", ""))


def rev8(k):
    return int(f"{k:08b}"[::-1], 2)


def ntt(v):
    a = list(v)
    for stage in range(8):
        groups = 2 ** stage
        half = 128 // groups
        for g in range(groups):
            w = pow(1753, rev8(groups + g), Q)
            for off in range(half):
                i = 2 * half * g + off
                j = i + half
                x, y = a[i], a[j] * w
                a[i], a[j] = (x + y) % Q, (x - y) % Q
    return a


def fwd_out(y):
    b = bytearray(3080)
    for k in range(256):
        p = 48 * (k // 4) + [24, 48, 16, 40][k % 4]
        b[p:p + 8] = y[k].to_bytes(8, "big")
    return bytes(b)


def raw_cd(c):
    words = b"".join(sum(x << (64 * i) for i, x in enumerate(c[4 * n:4 * n + 4])).to_bytes(32, "big") for n in range(64))
    return words + bytes(7)


CALLER = "0x" + "11" * 20
KER = "0x" + "22" * 20
m = pyrevm.EVM(spec_id="CANCUN")
m.insert_account_info(CALLER, pyrevm.AccountInfo(balance=10 ** 30))
m.insert_account_info(KER, pyrevm.AccountInfo(code=CODE))
r = random.Random(12)
for t in range(24):
    c = [r.randrange(Q) for _ in range(256)] if t else [0] * 256
    out = bytes(m.message_call(CALLER, KER, raw_cd(c), gas=30_000_000))
    if out != fwd_out(ntt(c)):
        sys.exit(f"l12e_check: MISMATCH on challenge {t}")
print("l12e_check: 24 challenges: revm output of the forward kernel = fwdOut (forward NTT)")
