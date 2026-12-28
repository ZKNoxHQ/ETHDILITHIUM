#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Lean data and block lemmas of the 44 response decoder of DFQ44X2.

Run from bench/key-specific (KSROOT). The runtime of DFQ44X2 is located in
artifacts/DFQ44X2.bin by tools/l5c_gen.py. Writes L5e/Dec44Data.lean:
- the bytes [1019, 5222) of the runtime (dec44B): the fourteen constants,
  the 22 decoder blocks and the mask of the range check;
- the instructions of each part, and one theorem per block closed by rfl:
  the three words it stores and the flags it adds to the range check, as
  functions of the two calldata words it loads; the last block on its word.
The generator checks the shape of every block (the same instructions up to
the calldata offsets, the depth of the constants on the stack and the lane
constant K of each store), and simulates the decoder on random calldata:
the stored words are inWordOf of k*q + 2^17 - field (DELTA on words 32 and
33) and the flags vanish exactly when every 18-bit field lies in
[79, 2^18 - 79]. Nothing here is trusted: Lean checks the instructions
against dec44B (decide), dec44B against the runtime bytes kern44A of L5c,
and every lemma by rfl. With --check, compare instead of writing.
"""
import importlib.util, random, sys
from pathlib import Path

ROOT = Path.cwd()
FORMAL = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("l5c_gen", FORMAL / "tools/l5c_gen.py")
l5c = importlib.util.module_from_spec(spec)
spec.loader.exec_module(l5c)
RT = l5c.runtime()
A0, Z0 = 1019, 5222
Q = 8380417
W = 2**256


def ops(b, a, z):
    i, out = a, []
    while i < z:
        o = b[i]
        n = o - 0x5F if 0x5F <= o <= 0x7F else 0
        out.append((i, o, int.from_bytes(b[i + 1:i + 1 + n], "big"), n))
        i += 1 + n
    assert i == z
    return out


NAMES = {0x01: "add", 0x02: "mul", 0x03: "sub", 0x09: "mulmod", 0x16: "and", 0x17: "or", 0x18: "xor",
         0x1B: "shl", 0x1C: "shr", 0x35: "cdl", 0x52: "mstore"}


def lean(o, v, n):
    if 0x5F <= o <= 0x7F:
        return f".push {n} {v}"
    if 0x80 <= o <= 0x8F:
        return f".dup {o - 0x7F}"
    if 0x90 <= o <= 0x9F:
        return f".swap {o - 0x8F}"
    if o in (0x59, 0x36):
        return f".other {o}"
    return "." + NAMES[o]


# around the decoder: JUMPDEST, CALLDATASIZE PUSH2 582 XOR PUSH2 11408 JUMPI | decoder | PUSH2 11399 JUMPI JUMPDEST
assert RT[1009:1019] == bytes.fromhex("5b366102461861" + "2c90" + "57")
assert RT[Z0:Z0 + 5] == bytes.fromhex("612c87575b")
assert RT[11399:11408] == bytes.fromhex("5b60015f5260205ff3")
allops = ops(RT, A0, Z0)
consts = allops[:14]
assert all(0x60 <= o <= 0x7F for _, o, _, _ in consts)
C = [v for _, _, v, _ in consts]
tx = [lean(o, v, n) for _, o, v, n in allops[14:]]
starts = [k for k in range(len(tx) - 3) if tx[k + 1] == ".cdl" and tx[k + 2] == ".dup 1" and tx[k].startswith(".push")]
assert len(starts) == 22
bounds = starts + [len(tx) - 2]
blocks = [tx[bounds[i]:bounds[i + 1]] for i in range(22)]
tail = tx[bounds[22]:]
MASK = sum((2**18 + 2**44 + 2**62) << (64 * l) for l in range(4))
assert tail == [f".push 32 {MASK}", ".and"], tail


def lanes(v):
    return sum(v << (64 * l) for l in range(4))


KR = [lanes(k * Q + 2**17) for k in (8, 2049, 1)]
DELTA = 0xc70639716326060cf3b00b13df378eca4cda4e10220992abf1094a6e00000000
KD = (KR[2] + DELTA) % W
assert C[13] == KR[0] and C[12] == lanes(2**18 - 1) and C[11] == W - 1
assert C[0] == lanes((2**19 - 79) + 2**26 * (2**18 - 79) + 2**44 * (2**19 - 80))
assert C[1] == lanes((3 * 2**18 - 158) + 2**26 * (2**18 - 158) + 2**44 * (3 * 2**18 - 158))
M17, M18, M19, M22 = (0x100000000000400000000000000001000, 0xfff3ffc0000fc00000000000ffffc03ffff,
                      0xfc000000000000000003fffffff00000000000, 0xffffff00000000000000003ffc0000000000ffffc000)


def block_shape(b, t):
    d = 0 if b == 0 else 1
    o2, o0 = 27 * b + 2, 27 * b
    pre = [f".push {1 if o2 < 256 else 2} {o2}", ".cdl", ".dup 1", f".push {0 if b == 0 else 1 if o0 < 256 else 2} {o0}",
           ".cdl", ".xor", f".dup {14 + d}", ".and", f".push 3 {0x10001}", ".mul", ".xor",
           f".dup {4 + d}", ".dup 2", f".dup {9 + d}", ".and", f".push 17 {M17}", ".mulmod", f".push 18 {M18}", ".and",
           f".dup {5 + d}", ".dup 3", f".dup {14 + d}", ".and", f".dup {11 + d}", ".mulmod", f".dup {12 + d}", ".and", ".add",
           f".dup {5 + d}", ".dup 3", f".push 19 {M19}", ".and", f".dup {9 + d}", ".mulmod", f".dup {14 + d}", ".and", ".add",
           ".swap 1", f".push 22 {M22}", ".and", f".dup {10 + d}", ".mul", f".dup {6 + d}", ".and", ".add"]
    assert t[:len(pre)] == pre, (b, [(x, y) for x, y in zip(t, pre) if x != y][:3])
    rest = t[len(pre):]
    ks, kcur = [], "K"
    for s, head in enumerate(([".dup 1", ".push 1 26", ".shr"], [".dup 1"], [".dup 1", ".push 1 44", ".shr"])):
        first = b == 0 and s == 0
        assert rest[:len(head)] == head, (b, s, rest[:4])
        rest = rest[len(head):]
        assert rest[0] == f".dup {4 + d}" and rest[1] == ".and", (b, s, rest[:3])
        rest = rest[2:]
        if rest[0] == f".dup {3 + d}":
            ks.append(kcur)
            rest = rest[1:]
        elif rest[0].startswith(".push") and rest[1] == f".swap {3 + d}":
            ks.append(kcur)
            kcur = rest[0].split()[2]
            rest = rest[2:]
        else:
            assert rest[0].startswith(".push 32"), (b, s, rest[:3])
            ks.append(rest[0].split()[2])
            rest = rest[1:]
        st = [".sub", ".push 1 32" if first else ".other 89", ".mstore"]
        assert rest[:3] == st, (b, s, rest[:3])
        rest = rest[3:]
    fin = [f".dup {15 + d}", ".add", ".dup 1", f".dup {15 + d}", ".sub", ".xor"] + ([".or"] if b else [])
    assert rest == fin, (b, rest)
    return ks, kcur


shapes = [block_shape(b, blocks[b]) for b in range(21)]
KN = {"K": "K", str(KR[1]): "KA44", str(KR[2]): "KB44", str(KD): "KD44"}
assert all(k in KN for ks, ka in shapes for k in ks + [ka]), shapes
# the lane constant of each word, followed through the blocks
kc, kw = str(KR[0]), []
for ks, ka in shapes:
    kw += [kc if k == "K" else k for k in ks]
    kc = kc if ka == "K" else ka
kw.append(kc)
exp = [str(KR[0])] * 8 + [str(KR[1])] * 16 + [str(KR[2])] * 40
exp[32] = exp[33] = str(KD)
assert kw == exp, [(i, KN.get(a, a), KN.get(b, b)) for i, (a, b) in enumerate(zip(kw, exp)) if a != b]
MA, MB, MC, MD, ME, MF = (450546028478023295055050355845920566259999729714200840153882540133683560448,
                          6582018230817343093511962883366747304984805074907324835585589248,
                          1393456292541243012415990840987950231322623,
                          1600660942523603594778126302917954936106392322975463157788672,
                          1569275434212045600291678277649696347032288146526321246212,
                          1645498280219470655562014530987141625936418866984847906328018944)
AL = 57896155047024186043842482377793013296743629345648840488914450443311811919793
BL = 86835563943635401119099531668408757118462418254598291211370783220876972916578
last = [".push 2 573", ".cdl", ".dup 1", ".push 1 172", ".shr", ".or", ".dup 5", ".dup 2", f".push 31 {MA}", ".and",
        f".push 27 {MB}", ".mulmod", f".push 18 {MC}", ".and", ".swap 1", f".push 25 {MD}", ".and", f".push 24 {ME}",
        ".mul", f".push 27 {MF}", ".and", ".add", ".dup 1", ".dup 4", ".sub", ".other 89", ".mstore", f".push 32 {AL}",
        ".add", ".dup 1", f".push 32 {BL}", ".sub", ".xor", ".or"]
assert blocks[21] == last, [(x, y) for x, y in zip(blocks[21], last) if x != y]

# ------------------------------------------------------------------ simulation
def run(cd):
    st, mem, msize = [], {}, 0

    def cdl(o):
        return int.from_bytes(bytes(cd[o + k] if o + k < len(cd) else 0 for k in range(32)), "big")
    for _, o, v, n in allops:
        if 0x5F <= o <= 0x7F:
            st.append(v)
        elif 0x80 <= o <= 0x8F:
            st.append(st[-(o - 0x7F)])
        elif 0x90 <= o <= 0x9F:
            k = o - 0x8F
            st[-1], st[-1 - k] = st[-1 - k], st[-1]
        elif o == 0x35:
            st.append(cdl(st.pop()))
        elif o == 0x59:
            st.append(msize)
        elif o == 0x52:
            a, x = st.pop(), st.pop()
            mem[a] = x
            msize = max(msize, (a + 63) // 32 * 32)
        else:
            a, b = st.pop(), st.pop()
            if o == 0x09:
                m = st.pop()
                st.append(a * b % m if m else 0)
            else:
                st.append({0x01: (a + b) % W, 0x02: a * b % W, 0x03: (a - b) % W, 0x16: a & b, 0x17: a | b,
                           0x18: a ^ b, 0x1C: b >> a if a < 256 else 0}[o])
    return st, mem


rng = random.Random(44)
for trial in range(300):
    lo = rng.choice([0, 70, 79, 2**18 - 90])
    hi = rng.choice([2**18, 2**18 - 78, 2**18 - 70, 100])
    f = [rng.randrange(min(lo, hi - 1), hi) for _ in range(256)]
    x = sum(v << (18 * k) for k, v in enumerate(f))
    cd = [0xFA, 0xCE, 0x65, 0x01, rng.randrange(256), rng.randrange(256)] + list(x.to_bytes(576, "little"))
    st, mem = run(cd)
    assert (st[-1] == 0) == all(79 <= v <= 2**18 - 79 for v in f), trial
    for n in range(64):
        kq = [8, 2049, 1][0 if n < 8 else 1 if n < 24 else 2] * Q + 2**17
        word = sum((kq - f[4 * n + l]) << (64 * l) for l in range(4)) % W
        if n in (32, 33):
            word = (word + DELTA) % W
        assert mem[32 * (n + 1)] == word, (trial, n)
    assert st[:-1] == C[:13] + [KR[2]], "final stack"

# ------------------------------------------------------------------ Lean
def chunks(name, data, size=1024):
    cs = [list(data[i:i + size]) for i in range(0, len(data), size)]
    out = [f"def {name}{k} : List Nat := {cs[k]}" for k in range(len(cs))]
    out += ["", f"def {name} : List Nat := " + " ++ ".join(f"{name}{k}" for k in range(len(cs)))]
    return out


def resolved(t, m):
    out = []
    for k, x in enumerate(t):
        if x == ".other 89":
            assert t[k + 1] == ".mstore" and m % 32 == 0
            out.append(f".push 32 {m}")
            m += 32
        else:
            if x == ".mstore" and t[k - 1] != ".other 89":
                assert t[k - 1] == ".push 1 32" and m == 0
                m = 64
            out.append(x)
    return out, m


CN = [f"E{i + 1}" for i in range(14)]
STK = "K :: lm :: c12 :: c11 :: c10 :: c9 :: c8 :: c7 :: c6 :: c5 :: c4 :: c3 :: B :: A :: T"
VARS = "K lm c12 c11 c10 c9 c8 c7 c6 c5 c4 c3 B A"
YE = "(y44 c3 c4 c5 c6 c7 c8 c9 c10 c11 c12 (cdword E.toEnv.cd {a}) (cdword E.toEnv.cd {b}))"
L = ["/- SPDX-License-Identifier: MIT",
     "   Generated by tools/l5e_gen.py from artifacts/DFQ44X2.bin: the response decoder of the",
     "   forward kernel of DFQ44X2, runtime bytes [1019, 5222). One theorem per decoder block, closed",
     "   by rfl. Do not edit. -/",
     "import L5e.Dec44Defs", "", "set_option autoImplicit false", "",
     "namespace MLDSA.KS.L5e", "open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm3", ""]
L += chunks("dec44B", RT[A0:Z0])
L += ["", "/-- The fourteen constants, in the order of their PUSH. -/"]
for i, v in enumerate(C):
    L.append(f"def E{i + 1} : Nat := {v}")
L += ["", f"def KA44 : Nat := {KR[1]}", f"def KB44 : Nat := {KR[2]}", f"def KD44 : Nat := {KD}",
      f"def MASK44 : Nat := {MASK}", "",
      "def dec44C : List Op := [" + ", ".join(lean(o, v, n) for _, o, v, n in consts) + "]", ""]
msz = [0]
for b in range(22):
    L.append(f"def dec44P{b} : List Op := [" + ", ".join(blocks[b]) + "]")
    q, m = resolved(blocks[b], msz[-1])
    msz.append(m)
    L.append(f"def dec44Q{b} : List Op := [" + ", ".join(q) + "]")
assert msz[1:] == [128 + 96 * b for b in range(21)] + [2080], msz
L += ["", "def dec44Z : List Op := [" + ", ".join(tail) + "]", "",
      "def dec44Ops : List Op := dec44C ++ (" + " ++ (".join(f"dec44P{b}" for b in range(22)) + " ++ dec44Z" + ")" * 22,
      "", "theorem consts44_run (E : Env3) (T : List Nat) (mem : Nat → Nat) :",
      "    run1 E dec44C (.running ⟨T, mem⟩, 0) =",
      "      (.running ⟨" + " :: ".join(reversed(CN)) + " :: T, mem⟩, 0) := rfl", ""]
for b in range(21):
    ks, kafter = shapes[b]
    ms = 32 + 96 * b
    y = YE.format(a=27 * b + 2, b=27 * b)
    acc_in = "" if b == 0 else "acc :: "
    acc_out = f"chk44 A B {y}" if b == 0 else f"wor (chk44 A B {y}) acc"
    stk_out = STK.replace("K ::", KN[kafter] + " ::", 1)
    L += [f"theorem blk44_{b} (E : Env3) ({'acc ' if b else ''}{VARS} : Nat) (T : List Nat) (mem : Nat → Nat) :",
          f"    run1 E dec44P{b} (.running ⟨{acc_in}{STK}, mem⟩, {ms if b else 0}) =",
          f"      (.running ⟨{acc_out} :: {stk_out},",
          f"        mstore (mstore (mstore mem {ms} (st44A {KN[ks[0]]} lm {y})) {ms + 32} (st44B {KN[ks[1]]} lm {y}))",
          f"          {ms + 64} (st44C {KN[ks[2]]} lm {y})⟩, {ms + 96}) :=",
          f"  run1_resolved E dec44P{b} dec44Q{b} {ms if b else 0} {ms + 96} _ _ (by decide) rfl", ""]
L += ["theorem blk44_21 (E : Env3) (acc K lm c12 : Nat) (T : List Nat) (mem : Nat → Nat) :",
      "    run1 E dec44P21 (.running ⟨acc :: K :: lm :: c12 :: T, mem⟩, 2048) =",
      "      (.running ⟨wor (chkL44 (yLast44 c12 (cdword E.toEnv.cd 573))) acc :: K :: lm :: c12 :: T,",
      "        mstore mem 2048 (wsub K (yLast44 c12 (cdword E.toEnv.cd 573)))⟩, 2080) :=",
      "  run1_resolved E dec44P21 dec44Q21 2048 2080 _ _ (by decide) rfl", "",
      "theorem tail44_run (E : Env3) (acc : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :",
      "    run1 E dec44Z (.running ⟨acc :: T, mem⟩, m) = (.running ⟨wand MASK44 acc :: T, mem⟩, m) := rfl", ""]
text = "\n".join(L + ["end MLDSA.KS.L5e", ""])
dst = FORMAL / "L5e/Dec44Data.lean"
if "--check" in sys.argv:
    ok = dst.read_text() == text
    print("L5e/Dec44Data.lean:", "match" if ok else "DIFFERS")
    sys.exit(0 if ok else 1)
dst.write_text(text)
print("wrote", dst)
