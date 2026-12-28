#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L19d: the Solidity host of DFQ87G2 (ML-DSA-87, Bogota) on the paths of its external functions.

Run from bench/key-specific (KSROOT). The runtime of artifacts/DFQ87G2.bin is the runtime of DFQ87G3 with the forward
kernel replaced (L18a: the DFQ87X2 kernel at 35779, 539 bytes shorter than the deep kernel) and everything behind it
(the tail at 50276, the host regions from 56319) moved down by 539 bytes; the only other differences are the PUSH2
operands that name places behind the kernel (91 in the host regions above 56319, 11 in [33, 870)), all lower by 539.
`--diff` checks exactly this against both artifacts (instruction by instruction).

This script is tools/l18b_gen.py (the host theory generator of DFQ87G3, L18b) with every place of DFQ87G3 at or
above the tail (50815 .. 59969) moved by -539, DFQ87G3 -> DFQ87G2, namespace and directory L18b -> L19d (files
L19d/B/H*.lean). The generator reads the bytes of DFQ87G2.bin and asserts its scenarios (opcodes at every cut and
branch) against them; Lean checks every byte again (`decide +kernel`), so this transformation is not trusted.
With --check, compare instead of writing.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve()
SHIFT, LO, HI = 539, 50815, 60000


def shift_text(t):
    """Move every numeral (decimal or 0x) in [LO, HI] by -SHIFT, keeping its notation."""
    def f(m):
        s = m.group(0)
        if s.startswith("0x"):
            v = int(s, 16)
            return hex(v - SHIFT) if LO <= v <= HI else s
        v = int(s)
        return str(v - SHIFT) if LO <= v <= HI else s
    return re.sub(r"0x[0-9a-fA-F]+|\d+", f, t)


def diff_check(ks):
    a = ks / "artifacts"
    g3 = bytes.fromhex((a / "DFQ87G3.bin").read_text().strip())[71:]
    g2 = bytes.fromhex((a / "DFQ87G2.bin").read_text().strip())[71:]
    assert len(g3) - len(g2) == SHIFT
    def dec(run, x, z):
        i, out = x, []
        while i < z:
            o = run[i]
            n = o - 0x5F if 0x60 <= o <= 0x7F else 0
            out.append((i, o, int.from_bytes(run[i + 1:i + 1 + n], "big"), n))
            i += 1 + n
        assert i == z
        return out
    nd = 0
    for x3, z3 in ((0, 870), (56858, 59844)):
        x2 = x3 if x3 < LO else x3 - SHIFT
        a3, a2 = dec(g3, x3, z3), dec(g2, x2, z3 - SHIFT if z3 >= LO else z3)
        assert len(a3) == len(a2)
        for (p3, o3, v3, n3), (p2, o2, v2, n2) in zip(a3, a2):
            assert o3 == o2 and n3 == n2 and p2 == (p3 if p3 < LO else p3 - SHIFT)
            if v3 != v2:
                assert n3 == 2 and LO <= v3 <= HI and v2 == v3 - SHIFT, (p3, v3, v2)
                nd += 1
    assert g3[870:35779] == g2[870:35779]
    print(f"DFQ87G2 host = DFQ87G3 host moved by -{SHIFT}: {nd} PUSH2 operands differ, all by -{SHIFT}")


src = (HERE.parent / "l18b_gen.py").read_text()
src = shift_text(src)
src = src.replace("DFQ87G3", "DFQ87G2").replace("l18b_gen", "l19d_gen")
src = src.replace('FORMAL / "L18b/', 'FORMAL / "L19d/B/').replace("import L18b.", "import L19d.B.")
src = src.replace('"namespace L18b"', '"namespace L19d"').replace('"end L18b"', '"end L19d"')
src = src.replace("L18b: the", "L19d: the")
if "--diff" in sys.argv:
    diff_check(Path.cwd())
    sys.exit(0)
g = {"__name__": "__main__", "__file__": str(HERE)}
exec(compile(src, "l19d_gen(l18b_gen shifted)", "exec"), g)
