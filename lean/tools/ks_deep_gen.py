#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Lean data of the forward kernel of DFQ65G3 (EIP-8024) and the segment lemmas of its response decoder.

Run from bench/key-specific. Reads artifacts/DFQ65G3.bin, artifacts/DFQ65G2.bin and fast/forward.hex
and writes
- MLDSA/KS/Deep/Code.lean: the bytes of the kernel of DFQ65G3 (at 40162 in the runtime) that the
  proofs read, the instructions of its response decoder and of its transform (`DOp`, with DUPN,
  SWAPN and EXCHANGE), the 64 addresses of its adapter and the hint decoder;
- MLDSA/KS/Deep/DecSeg.lean: one lemma per segment of the response decoder (cut where every stack
  item is a constant, a stored word of DFQ65G2 or a flag accumulator, and every 24 instructions),
  closed by rfl: from any stack x0 :: x1 :: ... :: T, the terms that the segment leaves, on the
  x_i. Deep/Dec.lean chains them (rw) and compares the result with the values of DFQ65G2 by rfl.
The generator checks the layout of the kernel against fast/forward.hex (the kernel of DFQ65G2): the
header, the reject block, the size tests, the draw-record path and the challenge lift moved by 283
bytes, the hint decoder moved by 539 bytes, every two-byte address moved with its target; it runs
the decoders of both kernels on symbolic values (hash-consed expressions) and checks that the
decoder of DFQ65G3 leaves on its stack the values that the decoder of DFQ65G2 stores, in the order
in which the adapter of the challenge path pushes them. Lean checks everything again: the
generator is not trusted. With --check, compare instead of writing.
"""
import sys
from pathlib import Path

ROOT = Path.cwd()
FORMAL = Path(__file__).resolve().parents[1]
KB = 40162
RT = 45
DUPN, SWAPN, EXCHANGE = 0xE6, 0xE7, 0xE8


def hexfile(p):
    t = p.read_text().strip()
    return bytes.fromhex(t[2:] if t.startswith("0x") else t)


g2k = hexfile(ROOT / "fast/forward.hex")
rt3 = hexfile(ROOT / "artifacts/DFQ65G3.bin")[RT:]
rt2 = hexfile(ROOT / "artifacts/DFQ65G2.bin")[RT:]
assert rt3[:40] == rt2[:40] and rt3[802:819] == rt2[802:819]  # dispatch and selector test (Dec.DispG)
K3 = rt3[KB:KB + 12684]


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


# ---- layout of the kernel of DFQ65G3 against the kernel of DFQ65G2 (fast/forward.hex, relative addresses)
D1, D2 = 283, 539          # moves of the challenge region and of the hint decoder
TR3, RET3, REJ3 = 4149, 10275, 10276
LIFT3, ADAPT3, BACK3, HINT3 = 11248, 11584, 11840, 11844
assert K3[:9] == bytes.fromhex("366102841861") + (KB + 10002 + D1).to_bytes(2, "big") + b"\x57"
assert K3[4145:4150] == b"\x61" + (KB + REJ3).to_bytes(2, "big") + b"\x57\x5b"
assert K3[RET3 - 5:RET3 + 1] == bytes.fromhex("610800602" + "0f3")
# reject block, size tests, raw path, draw path, lift: G2 [9993, 11301) moved by 283
seg2, seg3 = g2k[9993:11301], K3[REJ3:ADAPT3]
diff = [i for i in range(len(seg2)) if seg2[i] != seg3[i]]
# the PUSH2 targets of this region: hint test, draw test, lift; each moved (kernel-relative) by its own shift
fix = {10003 + 5: (11305, D2), 10011 + 5: (10031, D1), 10019 + 9: (10965, D1)}
for p, (v, d) in fix.items():
    assert g2k[p - 1] == 0x61 and int.from_bytes(g2k[p:p + 2], "big") == v
    assert int.from_bytes(K3[p + D1:p + D1 + 2], "big") == KB + v + d, p
assert all(any(p <= 9993 + i < p + 2 for p in fix) for i in diff), diff
# adapter, then the jump back to the transform
adapter = ops(K3, ADAPT3, BACK3)
A = [v for _, o, v, _ in adapter if o == 0x61]
assert [o for _, o, _, _ in adapter] == [0x61, 0x51] * 64 and sorted(A) == list(range(32, 2080, 32))
assert K3[BACK3:BACK3 + 4] == b"\x61" + (KB + TR3).to_bytes(2, "big") + b"\x56"
assert g2k[11301:11305] == bytes.fromhex("610eec56")
# hint decoder: G2 [11305, 12145) moved by 539, its two-byte addresses moved with it
h2, h3 = g2k[11305:12145], K3[HINT3:12684]
hd = [i for i in range(len(h2)) if h2[i] != h3[i]]
assert len(hd) > 0
# the JUMPDESTs of the hint decoder in the runtime of DFQ65G3 (jump destination analysis: PUSH data only)
j, dests3 = 0, []
while j < len(rt3):
    o = rt3[j]
    if o == 0x5B and KB + HINT3 <= j < KB + 12684:
        dests3.append(j - KB - D2)
    j += 1 + (o - 0x5F if 0x60 <= o <= 0x7F else 0)
j, dests2 = 0, []
while j < len(rt2):
    o = rt2[j]
    if o == 0x5B and KB + 11305 <= j < KB + 12145:
        dests2.append(j - KB)
    j += 1 + (o - 0x5F if 0x60 <= o <= 0x7F else 0)
assert dests3 == dests2, "hint JUMPDESTs"
# the JUMPDESTs that the paths of the kernel use, in the runtime of DFQ65G3
jd3 = set()
j = 0
while j < len(rt3):
    o = rt3[j]
    if o == 0x5B:
        jd3.add(j)
    j += 1 + (o - 0x5F if 0x60 <= o <= 0x7F else 0)
for p in (TR3, REJ3, 10002 + D1, 10031 + D1, LIFT3):
    assert KB + p in jd3, p

# ---- symbolic runs (hash-consed expressions)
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


TAIL = DG.get("T")
st2, mem2 = srun(g2k, 9, 3816, [TAIL])
tr2 = []
srun(g2k, 9, 3816, [TAIL], trace=tr2)
o2 = ops(g2k, 9, 3816)
starts = [i for i in range(len(o2) - 3) if o2[i + 2][1] == 0x35 and o2[i + 3][1] == 0x80 and 0x60 <= o2[i + 1][1] <= 0x7F]
assert len(starts) == 22
tr3 = []
st3, mem3 = srun(K3, 9, 4145, [TAIL], trace=tr3)
assert not mem3
words = [mem2[a] for a in reversed(A)]
assert st3 == [st2[0]] + words + st2[1:], "decoder of DFQ65G3 against DFQ65G2"

# names of the values at the cuts
CONST = {"C%d" % (i + 1): v for i, (_, _, v, _) in enumerate(o2[:15])}
import re
_data = (FORMAL / "MLDSA/KS/Dec/Data.lean").read_text()
for nm in ("KA", "KB", "KD", "MASKF"):
    CONST[nm] = int(re.search(rf"^def {nm} : Nat := (\d+)$", _data, re.M).group(1))
NAME = {}
for nm, v in CONST.items():
    NAME[DG.get("c", v)] = nm
for a, x in mem2.items():
    NAME[x] = f"sval cd {a // 32 - 1}"
# the accumulators of the range check (accF cd b after block b, then the masked flags): named only to
# find the cuts; the segment lemmas take the accumulators they receive as variables
gb = starts[1:21] + [starts[21] + 1]  # block boundaries of ks_dec_gen.py (the last block starts one later)
ACC = {tr2[i - 1][0] for i in gb} | {st2[0], DG.nodes[st2[0]][2]}
for b, i in enumerate(gb):
    NAME[tr2[i - 1][0]] = f"accF cd {b}"
NAME[st2[0]] = "wand MASKF (accE cd)"
VARS = {}


def name(x):
    if x in NAME:
        return NAME[x]
    nd = DG.nodes[x]
    if nd[0] == "c":
        return str(nd[1])
    return None


def term(x):
    """A value as a Lean term: its name, or the operation that computes it on the terms of its operands."""
    if x in VARS:
        return VARS[x]
    n = None if x in ACC else name(x)
    if n is not None:
        return n if " " not in n else f"({n})"
    if x not in ACC:
        USED.add(x)
        return f"(dv{x} cd)"
    return body(x)


def body(x):
    """The operation that computes a value, on the terms of its operands."""
    nd = DG.nodes[x]
    if nd[0] == "cd":
        return f"(cdword cd {term(nd[1])})"
    return "(" + " ".join([nd[0]] + [term(y) for y in nd[1:]]) + ")"


USED = set()


def stk(st):
    assert st[-1] == TAIL
    return " :: ".join([term(x) for x in st[:-1]] + ["T"])


# cuts of the decoder of DFQ65G3: after the 15 constants, then the last instruction of each group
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
# shorter segments: every 24 instructions inside a group of named stacks (an rfl over a long segment
# exceeds the recursion depth of the elaborator)
fine = []
for a, b in zip([-1] + cuts[:-1], cuts):
    fine += list(range(a + 24, b - 8, 24)) + [b]
cuts = fine
o3 = ops(K3, 9, 4145)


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


def chunks(name, data, size=1024):
    cs = [list(data[i:i + size]) for i in range(0, len(data), size)]
    out = [f"def {name}{k} : List Nat := {c}" for k, c in enumerate(cs)]
    return out + ["", f"def {name} : List Nat := " + " ++ ".join(f"{name}{k}" for k in range(len(cs))), ""]


def oplist(name, L):
    return f"def {name} : List DOp := [" + ", ".join(dop(o, v, n) for _, o, v, n in L) + "]"


C = ["/- SPDX-License-Identifier: MIT",
     "   Generated by tools/ks_deep_gen.py from artifacts/DFQ65G3.bin. Do not edit.",
     "   The forward kernel of DFQ65G3 (EIP-8024) at 40162 in the runtime: the bytes that the proofs read",
     "   (offsets relative to the kernel), the instructions of the response decoder and of the transform,",
     "   the addresses of the adapter of the challenge path. -/",
     "import MLDSA.KS.Deep.Eip8024", "", "namespace MLDSA.KS.Deep", "open MLDSA.KS.Evm", ""]
C += ["/-- Bytes [9, 4145): the response decoder and its range check, before the PUSH2 of the reject block. -/"]
C += chunks("deepDecB", K3[9:4145])
bounds = [0] + [c + 1 for c in cuts]
for i in range(len(bounds) - 1):
    C.append(oplist(f"ddP{i}", o3[bounds[i]:bounds[i + 1]]))
C += ["", "def deepDecOps : List DOp := " + " ++ ".join(f"ddP{i}" for i in range(len(bounds) - 1)), ""]
C += ["/-- Bytes [4150, 10275): the transform, then PUSH2 2048, PUSH1 32 before its RETURN. -/"]
C += chunks("deepBodyB", K3[TR3 + 1:RET3])
ob = ops(K3, TR3 + 1, RET3 - 5)
PART = 128
parts = [ob[i:i + PART] for i in range(0, len(ob), PART)]
for i, p in enumerate(parts):
    C.append(oplist(f"dbP{i}", p))
C += ["", "def deepBodyParts : List (List DOp) := [" + ", ".join(f"dbP{i}" for i in range(len(parts))) + "]", ""]
C += ["/-- The addresses that the adapter of the challenge path loads, in the order of its PUSH2. -/",
      f"def adapterA : List Nat := {A}", ""]
C += ["/-- Bytes [11844, 12684): the hint decoder, the one of DFQ65G2 moved by 539 bytes. -/"]
C += chunks("hintBG3", h3, 420)
C += ["end MLDSA.KS.Deep", ""]

S = ["/- SPDX-License-Identifier: MIT",
     "   Generated by tools/ks_deep_gen.py. Do not edit.",
     "   The response decoder of the forward kernel of DFQ65G3, one lemma per segment, closed by rfl:",
     "   the decoder of DFQ65G2 with its stores replaced by values kept on the stack. -/",
     "import MLDSA.KS.Deep.Code", "import MLDSA.KS.Dec.Run", "", "namespace MLDSA.KS.Deep",
     "open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Dec", ""]


def lterm(x):
    """A value of a segment on the stack entries it starts from (x0, x1, ...), as a Lean term."""
    nd = DG.nodes[x]
    if nd[0] == "v":
        return f"x{nd[1]}"
    if nd[0] == "c":
        return str(nd[1])
    if nd[0] == "cd":
        return f"(cdword cd {lterm(nd[1])})"
    return "(" + " ".join([nd[0]] + [lterm(y) for y in nd[1:]]) + ")"


# each segment from any stack: its entries are variables, its results their terms
depth = len(tr3[-1])
for i in range(len(bounds) - 1):
    n = len(tr3[bounds[i] - 1]) - 1 if i else 0
    pre = [DG.get("v", j) for j in range(n)] + [TAIL]
    pa = o3[bounds[i]][0]
    pz = o3[bounds[i + 1]][0] if i + 2 < len(bounds) else 4145
    post, _ = srun(K3, pa, pz, pre)
    assert len(post) - 1 == len(tr3[bounds[i + 1] - 1]) - 1
    vs = " ".join(f"x{j}" for j in range(n))
    S += ["set_option maxRecDepth 100000 in",
          f"theorem dd{i} (cd : Nat → UInt8){' (' + vs + ' : Nat)' if vs else ''} (T : List Nat) (mem : Nat → Nat) :",
          f"    runP cd ddP{i} (.running ⟨{' :: '.join([f'x{j}' for j in range(n)] + ['T'])}, mem⟩) =",
          f"      .running ⟨{' :: '.join([lterm(x) for x in post[:-1]] + ['T'])}, mem⟩ := rfl", ""]
S += ["end MLDSA.KS.Deep", ""]

for nm, text in (("Code.lean", "\n".join(C)), ("DecSeg.lean", "\n".join(S))):
    dst = FORMAL / "MLDSA/KS/Deep" / nm
    if "--check" in sys.argv:
        assert dst.read_text() == text, f"{nm} is out of date"
    else:
        dst.write_text(text)
print("DFQ65G3 kernel data:", "match" if "--check" in sys.argv else "written",
      f"({len(bounds) - 1} decoder segments, {len(ob)} transform instructions in {len(parts)} parts)")
