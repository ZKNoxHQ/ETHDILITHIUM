#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L21a: the Solidity host of DFQ44G2 (ML-DSA-44, Bogota) on the paths of its external functions.

Run from bench/key-specific (KSROOT). The runtime of artifacts/DFQ44G2.bin is the runtime of DFQ44G3 with the
forward kernel replaced (L20a: the DFQ44X2 kernel at 37346, 553 bytes shorter than the deep kernel) and everything
behind it (the tail at 49603, the host regions from 57636) moved down by 553 bytes; in the head [0, 870) and in the
host [58189, 61028) of DFQ44G3 the only other differences are the PUSH2 operands that name places behind the kernel
(11 in the head, 88 in the host), all lower by 553. `--diff` checks exactly this against both artifacts, instruction
by instruction, and checks that every numeral that tools/l21a_port.py moves in L20b's proofs (the tail entry 50156
and the numerals in [58189, 61028]) is an instruction boundary of the DFQ44G3 head/host or the tail entry, whose
instruction in DFQ44G2 at the moved place is the same.

This script is tools/l20b_gen.py (the host theory generator of DFQ44G3, L20b) with every place of DFQ44G3 at the
tail entry (50156) or in the host (58189 .. 61028) moved by -553, DFQ44G3 -> DFQ44G2, the lengths of the artifact,
namespace and directory L20b -> L21a.G2 (files L21a/G2/H*.lean). The generator reads the bytes of DFQ44G2.bin and
asserts its scenarios (opcodes at every cut and branch) against them; Lean checks every byte again
(`decide +kernel`), so this transformation is not trusted.
With --check, compare instead of writing.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve()
SHIFT, TAIL3, LO, HI = 553, 50156, 58189, 61028


def moved(v):
    return v == TAIL3 or LO <= v <= HI


def shift_text(t):
    """Move every numeral (decimal or 0x) at 50156 or in [58189, 61028] by -553, keeping its notation; a numeral is
    a maximal run of digits (also inside an identifier such as `r58200`) or a 0x literal."""
    def f(m):
        s = m.group(0)
        if s.startswith("0x"):
            v = int(s, 16)
            return hex(v - SHIFT) if moved(v) else s
        v = int(s)
        return str(v - SHIFT) if moved(v) else s
    return re.sub(r"0x[0-9a-fA-F]+|\d+", f, t)


def dec(run, x, z):
    i, out = x, []
    while i < z:
        o = run[i]
        n = o - 0x5F if 0x60 <= o <= 0x7F else 0
        out.append((i, o, int.from_bytes(run[i + 1:i + 1 + n], "big"), n))
        i += 1 + n
    assert i == z
    return out


def diff_check(ks):
    a = ks / "artifacts"
    g3 = bytes.fromhex((a / "DFQ44G3.bin").read_text().strip())[71:]
    g2 = bytes.fromhex((a / "DFQ44G2.bin").read_text().strip())[71:]
    assert len(g3) == 61082 and len(g3) - len(g2) == SHIFT
    nd = 0
    bound3 = {}
    for x3, z3 in ((0, 870), (LO, HI)):
        x2 = x3 if x3 < LO else x3 - SHIFT
        a3, a2 = dec(g3, x3, z3), dec(g2, x2, z3 - SHIFT if z3 >= LO else z3)
        assert len(a3) == len(a2)
        for (p3, o3, v3, n3), (p2, o2, v2, n2) in zip(a3, a2):
            assert o3 == o2 and n3 == n2 and p2 == (p3 if p3 < LO else p3 - SHIFT), (p3, p2)
            bound3[p3] = o3
            if v3 != v2:
                assert n3 == 2 and moved(v3) and v2 == v3 - SHIFT, (p3, v3, v2)
                nd += 1
    # the bytes before the kernels are equal; the tail entry is a JUMPDEST in both
    assert g3[870:37346] == g2[870:37346]
    assert g3[TAIL3] == 0x5B and g2[TAIL3 - SHIFT] == 0x5B
    bound3[TAIL3] = 0x5B
    print(f"DFQ44G2 host = DFQ44G3 host moved by -{SHIFT}: {nd} PUSH2 operands differ, all by -{SHIFT}")
    # every numeral moved by the port of L20b's proofs is a place of DFQ44G3 with the same instruction in DFQ44G2
    formal = HERE.parents[1]
    nm, bad = 0, []
    for f in sorted((formal / "L20b").glob("*.lean")):
        t = re.sub(r"/-.*?-/", " ", f.read_text(), flags=re.S)
        t = re.sub(r"--[^\n]*", " ", t)
        for m in re.finditer(r"0x[0-9a-fA-F]+|\d+", t):
            s = m.group(0)
            v = int(s, 16) if s.startswith("0x") else int(s)
            if moved(v):
                nm += 1
                if v in bound3:
                    assert g2[v - SHIFT] == bound3[v], (f.name, v)
                elif bound3.get(v - 1) == 0x7F:       # the operand of an immutable PUSH32 (`pushOK` at p + 1)
                    assert g2[v - 1 - SHIFT] == 0x7F, (f.name, v)
                elif v != HI:
                    bad.append((f.name, v))
    # HI (61028) is the end of the host region (the metadata follows): a bound, not an instruction
    assert not bad, bad
    print(f"L20b numerals moved by the port: {nm}, each an instruction boundary of DFQ44G3 (or the end {HI}) "
          f"with the same opcode at the moved place of DFQ44G2")


def source():
    src = (HERE.parent / "l20b_gen.py").read_text()
    src = shift_text(src)
    src = src.replace("assert len(_cr) == 61153", "assert len(_cr) == 60600").replace(
        "assert len(run) == 61082", "assert len(run) == 60529")
    src = src.replace("DFQ44G3", "DFQ44G2").replace("l20b_gen", "l21a_gen")
    src = src.replace('FORMAL / "L20b/', 'FORMAL / "L21a/G2/').replace("import L20b.", "import L21a.G2.")
    src = src.replace('"namespace L20b"', '"namespace L21a.G2"').replace('"end L20b"', '"end L21a.G2"')
    src = src.replace("L20b: the", "L21a: the")
    return src


if __name__ == "__main__":
    if "--diff" in sys.argv:
        diff_check(Path.cwd())
        sys.exit(0)
    g = {"__name__": "__main__", "__file__": str(HERE)}
    exec(compile(source(), "l21a_gen(l20b_gen shifted)", "exec"), g)
