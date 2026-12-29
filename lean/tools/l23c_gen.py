#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L23c: pieces of `_parseHintCalldata44` of ZKNOX_ethdilithium (pinned runtime
tests/eth/ZKNOX_ethdilithium.bin-runtime, L19f), pc 4425 -> 3500 (L22a's `HintRun`), with the row helper at
22723 (0x58c3) and its slow loop at 22670 (0x588e), generated with the segment machinery of tools/wire_gen.py as
tools/l20f_gen.py, tools/l21c_gen.py and tools/l22b_gen.py extend it.

Run from the root of the Lake project with a Python that has pycryptodome. Every piece starts on a stack of
variables (`y0`, ...; the return pcs listed in `keep` stay literals) over a tail `S`; the concrete state of a
run (tools/l21c_trace.py) only chooses the branches. The helper pieces stop before their final JUMP to the
return address (a variable).

Writes L23c/Code.lean (segments not in L19f/L20f/L21c/L22a/L22b Code.lean) and L23c/Paths.lean.
With --check, compare."""
import sys
import re
import runpy
from pathlib import Path

ROOT = Path.cwd()
ARGV = list(sys.argv)
sys.argv = ["tools/l21c_gen.py"]
G = runpy.run_path(str(ROOT / "tools/l21c_gen.py"), run_name="l23c")
sys.argv = ARGV
lit, Piece6, Conc6, SEG, seg_lean, swo_expand = G["lit"], G["Piece6"], G["Conc6"], G["SEG"], G["seg_lean"], G["swo_expand"]
abi, V4, PK, EXT, trun = G["abi"], G["V4"], G["PK"], G["EXT"], G["trun"]
sig_ok_format = G["sig_ok_format"]


def visits(cd, pc, limit=400):
    out = []

    def hook(p, o, st, mem):
        if p == pc and len(out) < limit:
            out.append((list(st[::-1]), bytes(mem.b)))
    trun(cd, EXT, hook)
    return out


def mk(name, cd, start, stop, n, keep, doc, pred=lambda st, mem: True):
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


def sig_hint(rows):
    """sig_ok_format with the hint section of the given rows (lists of increasing indices)."""
    s = bytearray(sig_ok_format())
    idx, cnt = [], []
    for r in rows:
        idx += r
        cnt.append(len(idx))
    assert len(idx) <= 80 and len(cnt) == 4
    s[2336:2336 + len(idx)] = bytes(idx)
    s[2416:2420] = bytes(cnt)
    return bytes(s)


def cd_of(sig):
    return abi(V4, [("b", PK), ("b", b"mm"), ("b", sig), ("b", b"c")])


def scan_term(s, i):
    """End index of the balanced term starting at s[i] (a parenthesised term or an atom)."""
    if s[i] == "(":
        d = 0
        j = i
        while True:
            if s[j] == "(":
                d += 1
            elif s[j] == ")":
                d -= 1
                if d == 0:
                    return j + 1
            j += 1
    j = i
    while j < len(s) and s[j] not in " )":
        j += 1
    return j


def fold_bt(s):
    """`(if K < 32 then X / 256 ^ (31 - K) % 256 else 0)` -> `(bt K X)` (MLDSA.KS.Dec.bt, definitionally equal)."""
    out, i = [], 0
    pat = re.compile(r"\(if (\d+) < 32 then ")
    while True:
        m = pat.search(s, i)
        if not m:
            out.append(s[i:])
            return "".join(out)
        k = m.group(1)
        a = m.end()
        b = scan_term(s, a)
        tail = f" / 256 ^ (31 - {k}) % 256 else 0)"
        if s[b:b + len(tail)] != tail:
            out.append(s[i:a])
            i = a
            continue
        x = fold_bt(s[a:b])
        out.append(s[i:m.start()] + f"(bt {k} {x})")
        i = b + len(tail)


PADT = ("(wor (wand (cdword E.toEnv.cd y0) (2^256 - 1 - (wshl (wshl 3 y1) "
        "0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff))) (wshl (wshl 3 y1) (wmul (wand 255 "
        "(cdword E.toEnv.cd y0)) 0x101010101010101010101010101010101010101010101010101010101010101)))")


def clean(lines):
    """Fold the statement (lines up to `:= by`): `bt` and `padW` (both definitionally equal)."""
    out, stmt = [], True
    for ln in lines:
        if stmt:
            ln = fold_bt(ln.replace(PADT, "(padW (cdword E.toEnv.cd y0) y1)"))
        if ln.endswith(":= by"):
            stmt = False
        out.append(ln)
    return out


def main():
    if "--explore" in sys.argv:
        rows = eval(sys.argv[2])
        a, b, n = int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5])
        keep = set(int(x) for x in sys.argv[6].split(",")) if len(sys.argv) > 6 and sys.argv[6] else set()
        occ = int(sys.argv[7]) if len(sys.argv) > 7 else 1
        cd = cd_of(sig_hint(rows))
        cnt = [0]

        def pred(st, m):
            cnt[0] += 1
            return cnt[0] == occ
        p = mk("x", cd, a, b, n, keep, "", pred)
        print("\n".join(clean(p.emit())))
        return
    R1 = cd_of(sig_hint([list(range(3)), list(range(20)), list(range(30)), []]))
    R2 = cd_of(sig_hint([list(range(40)), [0, 1], [], list(range(38))]))
    s = bytearray(sig_hint([[], [], [], []]))
    s[2416] = 1
    RB = cd_of(bytes(s))
    D = "`_parseHintCalldata44(signature[2336:2420])` (L22a's `HintRun`): "
    H = "the row helper (0x58c3) on (j, n, err) with return address r: "
    P = [
        mk("hRej", RB, 4425, 3500, 2, {1}, D + "the masks allocated at the free pointer and zeroed by CALLDATACOPY "
           "from CALLDATASIZE; the count test fails: return (0, masks)."),
        mk("hAcc", R1, 4425, 22723, 2, {1}, D + "the count test passes: the padding test word, then the call of the "
           "row helper on row 0."),
        mk("rF1", R1, 22723, 23055, 4, set(), H + "1 ≤ n ≤ 17 (one-hot bytes 15..31 of the padded word).",
           lambda st, m: 1 <= st[1] <= 17),
        mk("rF2", R1, 22723, 23127, 4, set(), H + "17 < n ≤ 24 (bytes 8..31).", lambda st, m: 17 < st[1] <= 24),
        mk("rF3", R1, 22723, 23193, 4, set(), H + "24 < n ≤ 32 (bytes 0..31).", lambda st, m: 24 < st[1] <= 32),
        mk("rS", R2, 22723, 22683, 4, set(), H + "n = 0 or n > 32: the slow loop over the bytes j+32-n .. j+31.",
           lambda st, m: st[1] > 32),
        mk("lB", R2, 22683, 22683, 4, set(), H + "slow loop, one byte.", lambda st, m: st[1] < st[0]),
        mk("lX", R2, 22683, 23210, 6, {4}, H + "slow loop, exit.", lambda st, m: st[1] >= st[0]),
        mk("c1", R1, 4652, 22723, 15, {2, 4, 5, 7, 10, 11, 14}, D + "mask of row 0 stored at M; call on row 1."),
        mk("c2", R1, 4671, 22723, 14, {3, 4, 6, 9, 10, 13}, D + "mask of row 1 stored at M+32; call on row 2."),
        mk("c3", R1, 4695, 22723, 12, {2, 4, 7, 8, 11}, D + "mask of row 2 stored at M+64; call on row 3."),
        mk("c4", R1, 4710, 3500, 6, {2, 5}, D + "mask of row 3 stored at M+96; return (iszero err, masks)."),
    ]
    HDR = ("attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword "
           "writeMem readMem grow")
    GEN = "   Generated by tools/l23c_gen.py from tests/eth/ZKNOX_ethdilithium.bin-runtime. Do not edit."
    OLD = set()
    for f in ("L19f/Code.lean", "L20f/Code.lean", "L22a/Code.lean"):
        OLD |= set(int(x) for x in re.findall(r"^def s(\d+) : List Op", (ROOT / f).read_text(), re.M))
    code = ["/- SPDX-License-Identifier: MIT", GEN,
            "   The straight-line segments of `_parseHintCalldata44` that L19f/L20f/L22a Code.lean do not have. -/",
            "import L22a.Code", "import L20f.Code", "set_option autoImplicit false", "", "namespace L23c",
            "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire L19f", "", HDR, ""]
    for pc in sorted(SEG):
        if pc not in OLD:
            code += seg_lean(pc)
    code += ["end L23c", ""]
    paths = ["/- SPDX-License-Identifier: MIT", GEN,
             "   Pieces of `_parseHintCalldata44` (pc 4425 to 3500) and of its row helper, on stacks of variables. -/",
             "import L23c.Code", "import L23c.Defs", "import L22a.Code", "import L20f.Code", "import L20f.Mem",
             "set_option autoImplicit false", "set_option linter.unusedVariables false", "",
             "namespace L23c",
             "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L20f L22a",
             "open MLDSA.KS.Dec (bt)", "", HDR, ""]
    for p in P:
        paths += clean(p.emit())
    paths += ["end L23c", ""]
    trees = ["/- SPDX-License-Identifier: MIT", GEN,
             "   The masks of the fast paths of the row helper (pieces rF1, rF2, rF3) as `ohs v lo (32 - lo)`: the OR of",
             "   the one-hot words of bytes lo..31 of v. -/",
             "import L23c.Defs", "set_option autoImplicit false", "", "namespace L23c",
             "open MLDSA.KS", "open MLDSA.KS.Dec (bt)", ""]
    for p, lo in ((P[2], 15), (P[3], 8), (P[4], 0)):
        tt = fold_bt(p.st[1][0].replace(PADT, "v").replace("(padW (cdword E.toEnv.cd y0) y1)", "v"))
        assert "y0" not in tt and "y1" not in tt, tt[:200]
        trees += [f"theorem tree_{p.name} (v : Nat) :", f"    {tt} =", f"      ohs v {lo} {32 - lo} := by",
                  "  simp only [ohs, wor, Nat.or_assoc, wand255, Nat.or_zero]", ""]
    trees += ["end L23c", ""]
    OUT = {"L23c/Code.lean": swo_expand("\n".join(code)), "L23c/Paths.lean": "\n".join(paths),
           "L23c/Trees.lean": "\n".join(trees)}
    bad = 0
    for rel, text in OUT.items():
        dst = ROOT / rel
        if "--check" in sys.argv:
            if not dst.exists() or dst.read_text() != text:
                print(f"{rel}: differs")
                bad = 1
        else:
            dst.parent.mkdir(exist_ok=True)
            dst.write_text(text)
    if "--check" in sys.argv:
        print("l23c_gen: " + ("DIFFERENT" if bad else "all files match"))
        sys.exit(bad)
    print(f"wrote {len(OUT)} files: {len(P)} pieces")


if __name__ == "__main__":
    main()
