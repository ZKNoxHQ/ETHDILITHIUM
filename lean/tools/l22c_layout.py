#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L22c: check, on the traced run of verify(bytes,bytes,bytes,bytes) of tools/l21c_gen.py (valid signature), that
the memory at the entry of dilithiumCore2DotPacked (pc 3984) satisfies the two layout facts that L22c adds to
L21c's PreSpec (`PreSpecX`): `Core2Lo` (key pointers >= 96) and `KeyContig` (stride 1056 inside each row of A).
Run from the root of the Lake project."""
import sys
import runpy

ARGV = list(sys.argv)
sys.argv = ["tools/l21c_gen.py"]
G = runpy.run_path("tools/l21c_gen.py", run_name="l22c_layout")
sys.argv = ARGV
CD = G["abi"](G["V4"], [("b", G["PK"]), ("b", b"m"), ("b", G["sig_ok_format"]()), ("b", b"")])
st, mem = G["state_at"](CD, 3984, 1)


def w(a):
    return int.from_bytes(bytes(mem[a:a + 32]), "big")


pk = st[0]
A, T = w(pk), w(pk + 64)
a1 = [w(A + 32 + 32 * i) for i in range(4)]
a2 = [[w(a + 32 + 32 * j) for j in range(4)] for a in a1]
t1 = [w(T + 32 + 32 * i) for i in range(4)]
lo = A >= 96 and T >= 96 and all(x >= 96 for x in a1 + t1) and all(y >= 96 for r in a2 for y in r)
kc = all(a2[i][j] == a2[i][0] + 1056 * j for i in range(4) for j in range(4))
if not (lo and kc):
    raise SystemExit(f"L22c layout: Core2Lo {lo}, KeyContig {kc} at pc 3984 (pk = {pk:#x})")
print(f"OK: L22c layout at pc 3984 (pk = {pk:#x}): Core2Lo and KeyContig hold on the traced run.")
