#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L22b: pieces of `sampleInBallKeccakPacked` in `verifyInternal` of ZKNOX_ethdilithium (pinned runtime
tests/eth/ZKNOX_ethdilithium.bin-runtime, L19f), from pc 2790 (the inlined entry, after the copy of c~ and the
`tau <= 64` check; L22a's split) to pc 3984 (entry of `dilithiumCore2DotPacked`), generated with the segment
machinery of tools/wire_gen.py as tools/l20f_gen.py and tools/l21c_gen.py extend it.

Run from the root of the Lake project with a Python that has pycryptodome. Every piece starts on a stack of
variables (`y0`, ...; the return pcs and the constants listed in `keep` stay literals) over a tail `S`; the
concrete state of a run (tools/l21c_trace.py, calldata of l21c_gen's `sig_ok_format`) only chooses the branches.
KECCAK256 cuts the pieces (L20f `run6_keccak` joins them); the start memory is the variable `mem`.

Pieces: `sbA` 2790 -> 2806 (KECCAK of c~), `sbB` 2807 -> 2816 (KECCAK of block 0), `sbC` 2817 -> 2823 (signs loop
head); `sgBody` 2823 -> 2823, `sgExit` 2823 -> 2841 (main loop head); `mlExit` 2841 -> 3984, `mlHead` 2841 -> 3035;
`rfA` 3035 -> 3199 (KECCAK of block ctr), `rfB` 3200 -> 3044, `noRf` 3035 -> 3044; `dRej` 3044 -> 2841 (byte > i),
`dAcc0` / `dAcc1` 3044 -> 2841 (accepted draw, c[j] zero / nonzero).

Writes L22b/Code.lean (segments not in L19f/L20f/L21c Code.lean) and L22b/Paths.lean. With --check, compare."""
import sys
import re
import runpy
from pathlib import Path

ROOT = Path.cwd()
ARGV = list(sys.argv)
sys.argv = ["tools/l21c_gen.py"]
G = runpy.run_path(str(ROOT / "tools/l21c_gen.py"), run_name="l22b")
sys.argv = ARGV
lit, Piece6, Conc6, SEG, seg_lean, swo_expand = G["lit"], G["Piece6"], G["Conc6"], G["SEG"], G["seg_lean"], G["swo_expand"]
abi, V4, PK, EXT, trun, keccak = G["abi"], G["V4"], G["PK"], G["EXT"], G["trun"], G["keccak"]
sig_ok_format, RUN = G["sig_ok_format"], G["G"]["run"]


def visits(cd, pc, limit=400):
    """(stack top first, memory) at the visits of pc."""
    out = []

    def hook(p, o, st, mem):
        if p == pc and len(out) < limit:
            out.append((list(st[::-1]), bytes(mem.b)))
    trun(cd, EXT, hook)
    return out


def mk(name, cd, start, stop, n, keep, doc, pred=lambda st, mem: True, kec_after=False):
    for st, mem in visits(cd, start):
        if pred(st, mem):
            break
    else:
        raise SystemExit(f"{name}: no visit")
    conc = Conc6(cd)
    conc.mem[:len(mem)] = mem
    stk = [(lit(v), v, i in keep) for i, v in enumerate(st[:n])]
    p = Piece6(name, start, stk, doc, conc)
    p.st0 = list(p.st)
    p.advance(stop)
    return p


def chain(names, cd, start, stops, n, keep, doc):
    """Pieces from the first visit of start, cut at the KECCAK256 of stops."""
    (st, mem), = visits(cd, start, 1)
    conc = Conc6(cd)
    conc.mem[:len(mem)] = mem
    stk = [(lit(v), v, i in keep) for i, v in enumerate(st[:n])]
    p = Piece6(names[0], start, stk, doc, conc)
    p.st0 = list(p.st)
    out = []
    for k, nm in enumerate(names):
        p.advance(stops[k])
        out.append(p)
        if k + 1 == len(names):
            break
        assert RUN[p.pc] == 0x20, p.pc
        s = list(p.st)
        a, m = s.pop(0), s.pop(0)
        s.insert(0, ("kec", int.from_bytes(keccak(bytes(conc.mem[a[1]:a[1] + m[1]])), "big")))
        stk = [(t, v, v is not None and t == lit(v)) for t, v in s]
        p = Piece6(names[k + 1], p.pc + 1, stk, doc, conc)
        p.st0 = list(p.st)
    return out


def main():
    CD = abi(V4, [("b", PK), ("b", b"m"), ("b", sig_ok_format()), ("b", b"")])
    D = "`sampleInBallKeccakPacked(signature[0:32], 39)` in `verifyInternal`: "
    P = []
    P += chain(["sbA", "sbB", "sbC"], CD, 2790, [2806, 2816, 2823], 11, {5, 7, 8, 9},
               D + "c = new uint256[](64) (zeroed by CALLDATACOPY from CALLDATASIZE), state = keccak256(c~), pool = block 0.")
    # loop states: signs loop [b, pool, signs, 1, zp, cp, ...]; main loop [signs, pool, pos, i, ctr, zp, cp, ...]
    P.append(mk("sgBody", CD, 2823, 2823, 8, {3}, D + "one sign byte (b < 8).", lambda st, m: st[0] < 8))
    P.append(mk("sgExit", CD, 2823, 2841, 8, {3}, D + "end of the sign loop (b = 8).", lambda st, m: st[0] == 8))
    P.append(mk("mlHead", CD, 2841, 3035, 8, set(), D + "main loop head, i < 256.", lambda st, m: st[3] < 256))
    P.append(mk("mlExit", CD, 2841, 3984, 16, {10, 12, 13, 14}, D + "main loop exit (i = 256): the call of "
                "`dilithiumCore2DotPacked(pk, z, c, hintMasks)`.", lambda st, m: st[3] == 256))
    P.append(mk("noRf", CD, 3035, 3044, 8, set(), D + "no refill (pos ≠ 32).", lambda st, m: st[2] != 32))
    P += [mk("rfA", CD, 3035, 3199, 8, set(), D + "refill (pos = 32): the counter word at 32.",
             lambda st, m: st[2] == 32)]
    P.append(mk("rfB", CD, 3200, 3044, 8, set(), D + "refill (pos = 32): pool = the new block, pos = 0."))

    def jv(st, m):
        return (st[1] >> (8 * (31 - st[2]))) & 255

    def lanev(st, m, j):
        cp = st[6]
        w = int.from_bytes(m[cp + 32 + 8 * (j & 0xfc):cp + 64 + 8 * (j & 0xfc)], "big")
        return (w >> (64 * (j & 3))) & (2**64 - 1)
    P.append(mk("dRej", CD, 3044, 2841, 8, set(), D + "a byte > i: rejected.", lambda st, m: jv(st, m) > st[3]))
    P.append(mk("dAcc0", CD, 3044, 2841, 8, set(), D + "an accepted byte j ≤ i with c[j] = 0.",
                lambda st, m: jv(st, m) <= st[3] and lanev(st, m, jv(st, m)) == 0))
    P.append(mk("dAcc1", CD, 3044, 2841, 8, set(), D + "an accepted byte j ≤ i with c[j] ≠ 0.",
                lambda st, m: jv(st, m) <= st[3] and lanev(st, m, jv(st, m)) != 0))
    for p in P:
        p.memdef = True

    HDR = ("attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword "
           "writeMem readMem grow")
    GEN = "   Generated by tools/l22b_gen.py from tests/eth/ZKNOX_ethdilithium.bin-runtime. Do not edit."
    OLD = set()
    for f in ("L19f/Code.lean", "L20f/Code.lean", "L21c/Code.lean"):
        OLD |= set(int(x) for x in re.findall(r"^def s(\d+) : List Op", (ROOT / f).read_text(), re.M))
    code = ["/- SPDX-License-Identifier: MIT", GEN,
            "   The straight-line segments of `sampleInBallKeccakPacked` that L19f/L20f/L21c Code.lean do not have. -/",
            "import L21c.Code", "import L20f.Code", "set_option autoImplicit false", "", "namespace L22b",
            "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire L19f", "", HDR, ""]
    for pc in sorted(SEG):
        if pc not in OLD:
            code += seg_lean(pc)
    code += ["end L22b", ""]
    paths = ["/- SPDX-License-Identifier: MIT", GEN,
             "   Pieces of `sampleInBallKeccakPacked` (pc 2790 to 3984), on stacks of variables. -/",
             "import L22b.Code", "import L21c.Code", "import L20f.Code", "import L20f.Mem",
             "set_option autoImplicit false", "set_option linter.unusedVariables false", "",
             "namespace L22b",
             "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L20f L21c", "",
             HDR, ""]
    for p in P:
        paths += p.emit()
    paths += ["end L22b", ""]
    OUT = {"L22b/Code.lean": swo_expand("\n".join(code)), "L22b/Paths.lean": "\n".join(paths)}
    bad = 0
    for rel, text in OUT.items():
        dst = ROOT / rel
        if "--check" in sys.argv:
            if not dst.exists() or dst.read_text() != text:
                print(f"{rel}: differs")
                bad = 1
        else:
            dst.write_text(text)
    if "--check" in sys.argv:
        print("l22b_gen: " + ("DIFFERENT" if bad else "all files match"))
        sys.exit(bad)
    print(f"wrote {len(OUT)} files: {len(P)} pieces")


if __name__ == "__main__":
    main()
