#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Lean data of the forward kernel of DFQ44G3 (EIP-8024), lot L19e (tools/l18a_gen.py retargeted to ML-DSA-44).

Run from bench/key-specific (KSROOT). Reads artifacts/DFQ44G3.bin, artifacts/DFQ44G2.bin, artifacts/DFQ44X2.bin,
artifacts/DFQ65G3.bin, deep/generated/forward44.hex and forward.json, levels/hint4487.py, and writes
- L19e/FData.lean: runtime [37345, 50156) of DFQ44G3 (the JUMPDEST of the kernel, then
  deep/generated/forward44.hex linked at kb = 37346), the instructions of its response decoder (with
  DUPN, SWAPN, EXCHANGE), the JUMPDESTs its paths use; runtime [37345, 49603) of DFQ44G2 (the kernel of DFQ44X2
  relocated by +36336);
- L19e/FDecSeg.lean: one lemma per segment of the deep 44 decoder, closed by rfl.
The checks: the dispatch of both runtimes is the one of DFQ65G3 with the kernel label 37345; the G3
kernel is forward44.hex relocated to 37346; its layout (header, reject, size tests, draw path equal to
the one of DFQ44X2, lift, adapter equal to the one of DFQ65G3, jump back, hint decoder equal to
hint_code(49420, 44)); its transform is byte for byte the one of DFQ65G3; the deep decoder of 44
leaves on its stack the values that the decoder of DFQ44X2 (L5e) stores, in the order of the
adapter (symbolic run on hash-consed expressions); the G2 kernel is the X2 kernel relocated by
+36336 with hint_code(48867, 44). Lean checks the bytes again: nothing here is trusted.
With --check, compare instead of writing.
"""
import importlib.util
import json
import re
import sys
sys.dont_write_bytecode = True
from pathlib import Path

ROOT = Path.cwd()
FORMAL = Path(__file__).resolve().parents[1]
CT = 71                       # constructor of DFQ44G2/G3
KB = 37346                    # first byte of the kernel (JUMPDEST at KB - 1)
DUPN, SWAPN, EXCHANGE = 0xE6, 0xE7, 0xE8
H0X, H1X = 12531, 13267       # hint decoder of DFQ44X2 (L5e)
HG3 = KB + 12074              # 49420
HG2 = HG3 - 553               # 48867


def hexfile(p):
    t = p.read_text().strip()
    return bytes.fromhex(t[2:] if t.startswith("0x") else t)


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


rt3 = hexfile(ROOT / "artifacts/DFQ44G3.bin")[CT:]
rt2 = hexfile(ROOT / "artifacts/DFQ44G2.bin")[CT:]
rt65 = hexfile(ROOT / "artifacts/DFQ65G3.bin")[45:]
assert len(rt3) == 61082 and len(rt2) == 60529
ctor = hexfile(ROOT / "artifacts/DFQ44G3.bin")[:CT]
assert ctor[22:25] == bytes([0x61]) + len(rt3).to_bytes(2, "big") and ctor[27:30] == bytes([0x61, 0, CT])

# ---- dispatch: the bytes of DFQ65G3 (Dec.DispG) with the kernel label 37345
for rt in (rt3, rt2):
    assert rt[:802] [:40] == rt65[:40]
    assert rt[802:815] == rt65[802:815]
    assert rt[815:819] == bytes([0x61]) + (KB - 1).to_bytes(2, "big") + bytes([0x57])
    assert rt[KB - 1] == 0x5B

# ---- the G3 kernel: forward44.hex linked at KB
f44 = hexfile(ROOT / "deep/generated/forward44.hex")
rels = json.loads((ROOT / "deep/generated/forward.json").read_text())["44"]["rels"]
lk = bytearray(f44)
for r in rels:
    lk[r:r + 2] = (int.from_bytes(lk[r:r + 2], "big") + KB).to_bytes(2, "big")
K3 = rt3[KB:KB + len(f44)]
assert K3 == bytes(lk) and len(K3) == 12810
K65 = rt65[40162:40162 + 12684]
TR, RET, REJ, OTH, DRW, LIFT, ADAPT, BACK, HINT = 4559, 10685, 10686, 10695, 10724, 11478, 11814, 12070, 12074
DEC = 4555
assert K3[:9] == bytes.fromhex("366102461861") + (KB + OTH).to_bytes(2, "big") + b"\x57"
assert K3[DEC:TR + 1] == b"\x61" + (KB + REJ).to_bytes(2, "big") + b"\x57\x5b"
assert K3[TR:RET + 1] == K65[4149:10276], "transform of DFQ65G3"
assert K3[REJ:OTH + 1] == bytes.fromhex("5b60015f5260205ff35b")
route = (bytes([0x36, 0x60, 116, 0x14, 0x61]) + (KB + HINT).to_bytes(2, "big") + bytes([0x57, 0x36, 0x60, 160, 0x14, 0x61])
         + (KB + DRW).to_bytes(2, "big") + bytes.fromhex("5761080060206020" + "3761") + (KB + LIFT).to_bytes(2, "big")
         + bytes([0x56]))
assert K3[OTH + 1:DRW] == route
x2 = hexfile(ROOT / "artifacts/DFQ44X2.bin")
pat = bytes([0x7F]) + bytes(32) + bytes([0x30, 0x14])
X2RT = x2[x2.find(pat):]
XK = X2RT[1010:1010 + 12257]
assert X2RT[1009] == 0x5B
assert K3[DRW:LIFT] == X2RT[11437:12191], "draw path of DFQ44X2"
assert K3[LIFT:ADAPT] == K65[11248:11584], "lift"
assert K3[ADAPT:BACK] == K65[11584:11840], "adapter of DFQ65G3"
assert K3[BACK:HINT] == b"\x61" + (KB + TR).to_bytes(2, "big") + b"\x56"
sys.path.insert(0, str(ROOT / "pythonref/ntt_mont"))
hmod = load("v23hint", ROOT / "levels/hint4487.py")
H3B = hmod.hint_code(HG3, 44)
assert K3[HINT:] == H3B and len(H3B) == 736
H2B = hmod.hint_code(HG2, 44)
HXB = hmod.hint_code(H0X, 44)
assert X2RT[H0X:H1X] == HXB

# ---- the G2 kernel: the X2 kernel relocated by +36336
D2 = KB - 1010
K2 = rt2[KB:KB + 12257]
assert rt2[HG2:HG2 + 736] == H2B
xrel = bytearray(XK)
i = 0
while i < H0X - 1010:
    o = XK[i]
    n = o - 0x5F if 0x5F <= o <= 0x7F else 0
    if o == 0x61:
        v = int.from_bytes(XK[i + 1:i + 3], "big")
        if 1009 <= v < 13267 and X2RT[v] == 0x5B:
            xrel[i + 1:i + 3] = (v + D2).to_bytes(2, "big")
    i += 1 + n
xrel[H0X - 1010:] = H2B
assert K2 == bytes(xrel), "G2 kernel = X2 kernel relocated"


def ops(b, a, z, deep=True):
    i, out = a, []
    while i < z:
        o = b[i]
        n = o - 0x5F if 0x5F <= o <= 0x7F else (1 if deep and o in (DUPN, SWAPN, EXCHANGE) else 0)
        out.append((i, o, int.from_bytes(b[i + 1:i + 1 + n], "big"), n))
        i += 1 + n
    assert i == z, (a, z)
    return out


def ds(x):
    assert not 90 < x < 128
    return (x + 145) % 256


def dp(x):
    assert not 81 < x < 128
    k = x ^ 143
    q, r = divmod(k, 16)
    return (q + 1, r + 1) if q < r else (r + 1, 29 - q)


def jumpdests(b, a, z):
    out, j = [], 0
    while j < len(b):
        o = b[j]
        if o == 0x5B and a <= j < z:
            out.append(j)
        j += 1 + (o - 0x5F if 0x60 <= o <= 0x7F else 0)
    return out


# the JUMPDESTs of the hint decoders (instruction aligned in the whole runtime)
dX = jumpdests(X2RT, H0X, H1X)
d3 = jumpdests(rt3, HG3, HG3 + 736)
d2 = jumpdests(rt2, HG2, HG2 + 736)
assert d3 == [p + HG3 - H0X for p in dX] and d2 == [p + HG2 - H0X for p in dX]
jd3all = set(jumpdests(rt3, 0, len(rt3)))
JD3 = [KB - 1] + [KB + p for p in (TR, REJ, OTH, DRW, LIFT)]
assert all(p in jd3all for p in JD3)
jd2all = set(jumpdests(rt2, 0, len(rt2)))
XJD = [p for p in jumpdests(X2RT, 1010, H0X)]
JD2 = [KB - 1] + [p + D2 for p in XJD]
assert all(p in jd2all for p in JD2)


# ---- symbolic runs (hash-consed expressions), as tools/ks_deep_gen.py
class Dag:
    def __init__(s):
        s.ids, s.nodes = {}, []

    def get(s, *key):
        if key not in s.ids:
            s.ids[key] = len(s.nodes)
            s.nodes.append(key)
        return s.ids[key]


DG = Dag()
BIN = {0x01: "wadd", 0x02: "wmul", 0x03: "wsub", 0x16: "wand", 0x17: "wor", 0x18: "wxor", 0x1B: "wshl",
       0x1C: "wshr", 0x06: "wmod"}


def srun(code, a, z, st, msize=0, trace=None):
    st, mem = list(st), {}
    for pc, o, v, n in ops(code, a, z):
        if 0x5F <= o <= 0x7F:
            st.insert(0, DG.get("c", v))
        elif 0x80 <= o <= 0x8F:
            st.insert(0, st[o - 0x80])
        elif 0x90 <= o <= 0x9F:
            d = o - 0x8F
            st[0], st[d] = st[d], st[0]
        elif o == DUPN:
            st.insert(0, st[ds(v) - 1])
        elif o == SWAPN:
            d = ds(v)
            st[0], st[d] = st[d], st[0]
        elif o == EXCHANGE:
            p, q = dp(v)
            st[p], st[q] = st[q], st[p]
        elif o in BIN:
            x, y = st.pop(0), st.pop(0)
            st.insert(0, DG.get(BIN[o], x, y))
        elif o == 0x09:
            x, y, w = st.pop(0), st.pop(0), st.pop(0)
            st.insert(0, DG.get("wmulmod", x, y, w))
        elif o == 0x35:
            st.insert(0, DG.get("cd", st.pop(0)))
        elif o == 0x59:
            st.insert(0, DG.get("c", msize))
        elif o == 0x52:
            x, y = st.pop(0), st.pop(0)
            assert DG.nodes[x][0] == "c"
            mem[DG.nodes[x][1]] = y
            msize = max(msize, (DG.nodes[x][1] + 63) // 32 * 32)
        else:
            raise SystemExit(f"opcode {o:#x} at {pc}")
        if trace is not None:
            trace.append(list(st))
    return st, mem


A = [v for _, o, v, _ in ops(K3, ADAPT, BACK) if o == 0x61]
assert sorted(A) == list(range(32, 2080, 32))
TAIL = DG.get("T")
st2, mem2 = srun(XK, 9, 4212, [TAIL])
tr2 = []
srun(XK, 9, 4212, [TAIL], trace=tr2)
o2 = ops(XK, 9, 4212)
starts = [i for i in range(len(o2) - 3) if o2[i + 2][1] == 0x35 and o2[i + 3][1] == 0x80 and 0x60 <= o2[i + 1][1] <= 0x7F]
assert len(starts) == 22
tr3 = []
st3, mem3 = srun(K3, 9, DEC, [TAIL], trace=tr3)
assert not mem3
words = [mem2[a] for a in reversed(A)]
assert st3 == [st2[0]] + words + st2[1:], "deep decoder of DFQ44G3 against the decoder of DFQ44X2"

NAME = {}
for v in [v for _, _, v, _ in o2[:14]]:
    NAME[DG.get("c", v)] = "const"
for a, x in mem2.items():
    NAME[x] = "sval"
gb = starts[1:21] + [starts[21] + 1]
for b, i in enumerate(gb):
    NAME[tr2[i - 1][0]] = "acc"
NAME[st2[0]] = "flags"


def name(x):
    if x in NAME:
        return NAME[x]
    nd = DG.nodes[x]
    if nd[0] == "c":
        return str(nd[1])
    return None


ok = [j for j, s in enumerate(tr3) if all(x == TAIL or name(x) is not None for x in s)]
groups, cur = [], [ok[0]]
for j in ok[1:]:
    if j == cur[-1] + 1:
        cur.append(j)
    else:
        groups.append(cur)
        cur = [j]
groups.append(cur)
cuts = [g[-1] for g in groups]
assert cuts[-1] == len(tr3) - 1
fine = []
for a, b in zip([-1] + cuts[:-1], cuts):
    fine += list(range(a + 24, b - 8, 24)) + [b]
cuts = fine
o3 = ops(K3, 9, DEC)


def dop(o, v, n):
    if 0x5F <= o <= 0x7F:
        return f".op (.push {n} {v})"
    if 0x80 <= o <= 0x8F:
        return f".op (.dup {o - 0x7F})"
    if 0x90 <= o <= 0x9F:
        return f".op (.swap {o - 0x8F})"
    if o == DUPN:
        return f".dupn {v}"
    if o == SWAPN:
        return f".swapn {v}"
    if o == EXCHANGE:
        return f".exch {v}"
    nm = {0x01: "add", 0x02: "mul", 0x03: "sub", 0x09: "mulmod", 0x16: "and", 0x17: "or", 0x18: "xor",
          0x1B: "shl", 0x1C: "shr", 0x35: "cdl", 0x52: "mstore", 0x51: "mload", 0x06: "mod", 0x50: "pop"}
    return f".op .{nm[o]}"


def chunks(nm, data, size=1024):
    cs = [list(data[i:i + size]) for i in range(0, len(data), size)]
    out = [f"def {nm}c{k} : List Nat := {c}" for k, c in enumerate(cs)]
    return out + ["", f"def {nm} : List Nat := " + " ++ ".join(f"{nm}c{k}" for k in range(len(cs))), ""]


def oplist(nm, L):
    return f"def {nm} : List DOp := [" + ", ".join(dop(o, v, n) for _, o, v, n in L) + "]"


HDR = ["/- SPDX-License-Identifier: MIT"]
C = HDR + [
    "   Generated by tools/l19e_fwd_gen.py from artifacts/DFQ44G3.bin and DFQ44G2.bin. Do not edit.",
    "   The forward kernel of DFQ44G3 (EIP-8024): runtime [37345, 50156), the JUMPDEST at 37345, then",
    "   deep/generated/forward44.hex linked at kb = 37346; the instructions of its response decoder; the",
    "   JUMPDESTs that its paths use. The forward kernel of DFQ44G2: runtime [37345, 49603), the kernel of",
    "   DFQ44X2 relocated by +36336. -/",
    "import MLDSA.KS.Deep.Eip8024", "", "set_option autoImplicit false", "",
    "namespace L19e", "open MLDSA.KS.Evm MLDSA.KS.Deep", ""]
C += ["/-- Runtime [37345, 50156) of DFQ44G3. -/"]
C += chunks("kern44G3", bytes([0x5B]) + K3)
C += ["/-- The JUMPDESTs of the response, draw and raw paths of DFQ44G3: the kernel entry 37345, then",
      "    kb + 4559 (transform), 10686 (reject), 10695 (route), 10724 (draw), 11478 (lift). -/",
      f"def jdK44G3 : List Nat := {JD3}", ""]
C += ["/-- Runtime [37345, 49603) of DFQ44G2. -/"]
C += chunks("kern44G2", bytes([0x5B]) + K2)
C += ["/-- The JUMPDESTs of the kernel of DFQ44G2 before its hint decoder (those of DFQ44X2 moved by +36336). -/",
      f"def jdK44G2 : List Nat := {JD2}", ""]
C += ["/-- Bytes [9, 4555) of the G3 kernel: the deep response decoder of 44 and its range check. -/"]
C += chunks("d44DecB", K3[9:DEC])
bounds = [0] + [c + 1 for c in cuts]
for i in range(len(bounds) - 1):
    C.append(oplist(f"d44P{i}", o3[bounds[i]:bounds[i + 1]]))
C += ["", "def d44DecOps : List DOp := " + " ++ ".join(f"d44P{i}" for i in range(len(bounds) - 1)), ""]
C += ["end L19e", ""]

S = HDR + ["   Generated by tools/l19e_fwd_gen.py. Do not edit.",
           "   The deep response decoder of DFQ44G3, one lemma per segment, closed by rfl: the decoder of",
           "   DFQ44X2 (L5e) with its stores replaced by values kept on the stack. -/",
           "import L19e.FData", "import MLDSA.KS.Deep.Code", "import MLDSA.KS.Dec.Run", "",
           "set_option autoImplicit false", "", "namespace L19e",
           "open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Dec MLDSA.KS.Deep", ""]


def lterm(x):
    nd = DG.nodes[x]
    if nd[0] == "v":
        return f"x{nd[1]}"
    if nd[0] == "c":
        return str(nd[1])
    if nd[0] == "cd":
        return f"(cdword cd {lterm(nd[1])})"
    return "(" + " ".join([nd[0]] + [lterm(y) for y in nd[1:]]) + ")"


for i in range(len(bounds) - 1):
    n = len(tr3[bounds[i] - 1]) - 1 if i else 0
    pre = [DG.get("v", j) for j in range(n)] + [TAIL]
    pa = o3[bounds[i]][0]
    pz = o3[bounds[i + 1]][0] if i + 2 < len(bounds) else DEC
    post, _ = srun(K3, pa, pz, pre)
    assert len(post) - 1 == len(tr3[bounds[i + 1] - 1]) - 1
    vs = " ".join(f"x{j}" for j in range(n))
    S += ["set_option maxRecDepth 100000 in",
          f"theorem d44_{i} (cd : Nat → UInt8){' (' + vs + ' : Nat)' if vs else ''} (T : List Nat) (mem : Nat → Nat) :",
          f"    runP cd d44P{i} (.running ⟨{' :: '.join([f'x{j}' for j in range(n)] + ['T'])}, mem⟩) =",
          f"      .running ⟨{' :: '.join([lterm(x) for x in post[:-1]] + ['T'])}, mem⟩ := rfl", ""]
S += ["end L19e", ""]
NSEG = len(bounds) - 1


FILES = {"FData.lean": "\n".join(C), "FDecSeg.lean": "\n".join(S)}

bad = []
for nm, text in FILES.items():
    dst = FORMAL / "L19e" / nm
    if "--check" in sys.argv:
        if not dst.exists() or dst.read_text() != text:
            bad.append(nm)
    else:
        dst.parent.mkdir(exist_ok=True)
        dst.write_text(text)
assert not bad, f"out of date: {bad}"
print("DFQ44G3/G2 forward kernels:", "match" if "--check" in sys.argv else "written",
      f"({NSEG} deep decoder segments, hint decoders at {HG3} and {HG2})")
