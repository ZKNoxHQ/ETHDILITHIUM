#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Lean data and block lemmas of the response decoder of the forward kernel.

Run from bench/key-specific. Reads fast/forward.hex and writes
MLDSA/KS/Dec/Data.lean:
- the bytes [9, 3816) of the kernel: the fifteen constants, the 22 decoder
  blocks and the mask of the range check (the entry test before them and the
  jump after them carry addresses that move with the kernel);
- the instructions of each part;
- one theorem per block, closed by rfl: the three words it stores and the
  flags it adds to the range check, as functions of the two calldata words
  it loads;
- their composition `dec_run`.
The generator checks the shape of every block (the same instructions up to
the calldata offsets, the depth of the constants on the stack and the lane
constant K of each store) and the place of the kernel in the runtimes of
artifacts/DFQ65X2.bin and artifacts/DFQ65G2.bin, with the bytes of their
dispatch and of the tests of the calldata size that Dec/Call.lean assumes.
With --check, compare instead of writing.
"""
import sys
from pathlib import Path

ROOT = Path.cwd()
FORMAL = Path(__file__).resolve().parents[1]
fw = bytes.fromhex((ROOT / "fast/forward.hex").read_text().strip())
END = 3820  # JUMPDEST of the NTT body
Q = 8380417


def ops(b, a, z):
    i = a
    out = []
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


# entry: CALLDATASIZE PUSH2 644 XOR PUSH2 0x2712 JUMPI
assert fw[:9] == bytes.fromhex("3661028418612712" + "57"), fw[:9].hex()
assert fw[END] == 0x5B and fw[END - 4:END] == bytes.fromhex("61270957")
allops = ops(fw, 9, END - 4)  # up to the PUSH2 0x2709 before the JUMPI
consts = allops[:15]
assert all(0x60 <= o <= 0x7F for _, o, _, _ in consts)
C = [v for _, _, v, _ in consts]  # C[0] = c1 ... C[14] = c15
body = allops[15:]
tx = [lean(o, v, n) for _, o, v, n in body]
starts = [k for k in range(len(tx) - 3) if tx[k + 2] == ".cdl" and tx[k + 3] == ".dup 1" and tx[k + 1].startswith(".push")]
assert len(starts) == 22
# a block begins one instruction before its first PUSH offset (the DUP of c1), except the last one
bounds = [s for s in starts[:21]] + [starts[21] + 1, len(tx) - 2]
blocks = [tx[bounds[i]:bounds[i + 1]] for i in range(22)]
tail = tx[bounds[22]:]
assert tail == [f".push 32 {0x8000008000080000800000800008000080000080000800008000008000080000}", ".and"], tail
REJECT = bytes.fromhex("5b60015f5260205ff3")  # JUMPDEST, MSTORE(0, 1), RETURN(0, 32)
assert fw[0x2709:0x2709 + 9] == REJECT

M1 = 0x10000000000000000000000100000000000000000000000
M11 = 0xfff00000ff00000fff0f00
M21 = 0xfff00fff00000000ffff000000fffff0ffffff0000
KA = sum((2049 * Q + 2**19) << (64 * l) for l in range(4))
KB = sum((Q + 2**19) << (64 * l) for l in range(4))
DELTA = 0xc70639716326060cf3b00b13df378eca4cda4e10220992abf1094a6e00000000
KD = (KB + DELTA) % 2**256
assert C[14] == sum((8 * Q + 2**19) << (64 * l) for l in range(4)) and C[13] == sum(0xFFFFF << (64 * l) for l in range(4))
assert C[10] == 2**244 - 1


def block_shape(b, t):
    """Check block b < 21 against the common shape; return the K of its three stores and the K left."""
    d = 0 if b == 0 else 1  # the flags word lies above the constants from block 1 on
    pre = [f".dup {15 + d}", f".push {1 if 30 * b + 2 < 256 else 2} {30 * b + 2}", ".cdl", ".dup 1",
           f".push {0 if b == 0 else 1 if 30 * b < 256 else 2} {30 * b}", ".cdl", ".xor", f".dup {13 + d}", ".and",
           f".push 3 {0x10001}", ".mul", ".xor", f".dup {7 + d}", ".dup 2", f".dup {11 + d}", ".and",
           f".push 24 {M1}", ".mulmod", f".dup {15 + d}", ".and", ".dup 2", f".push 11 {M11}", ".and",
           f".dup {15 + d}", ".mul", f".dup {10 + d}", ".and", ".add", f".dup {8 + d}", ".dup 3", f".dup {13 + d}",
           ".and", f".dup {14 + d}", ".mulmod", f".push 21 {M21}", ".and", ".add", ".swap 2", ".and",
           f".dup {6 + d}", ".mul", f".dup {5 + d}", ".and", ".add"]
    assert t[:len(pre)] == pre, (b, t[:len(pre)], pre)
    rest = t[len(pre):]
    ks, kcur = [], "K"
    for s, (head, first) in enumerate(((".dup 1 .push 1 20 .shr".split(" ."), b == 0), ([".dup 1"], False),
                                       (".dup 1 .push 1 44 .shr".split(" ."), False))):
        head = [h if h.startswith(".") else "." + h for h in head]
        assert rest[:len(head)] == head, (b, s, rest[:6])
        rest = rest[len(head):]
        assert rest[0] == f".dup {4 + d}" and rest[1] == ".and", (b, s, rest[:4])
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
    fin = [f".dup {15 + d}", ".add", ".dup 1", f".dup {15 + d}", ".sub", ".and"] + ([".or"] if b else [])
    assert rest == fin, (b, rest)
    return ks, kcur


shapes = [block_shape(b, blocks[b]) for b in range(21)]
assert [s for s in shapes if s != (["K", "K", "K"], "K")] == [
    (["K", "K", str(KA)], str(KA)), (["K", "K", "K"], str(KB)), (["K", "K", str(KD)], "K"), ([str(KD), "K", "K"], "K")]
assert shapes[2][1] == str(KA) and shapes[7][1] == str(KB) and shapes[10][0][2] == str(KD) and shapes[11][0][0] == str(KD)
# the last block
MA = 0xff00ff000000ff000000000000000000000000000000ff000000ff0000000000
MB = 0x1000000000000001000000000000000000000010001000000000010000000
MC = 0xffff000000000000000f00000000000fffff
MD = 0xff000000000000000000000000000000ffff0000ff00ff00
ME = 0x10000000100000000001000000000000000000000010001000
MF = 0xfffff00000000000f000000000000000ffff00000000000000000
AL = 0xffffffffffffff3affffffffffffff3affffffffffffff3affffffffffffff3b
BL = 0xffe7600000000000ffe7600000000000ffe7600000000000ffe76
last = [f".push 2 {0x27a}", ".cdl", ".dup 1", ".push 1 168", ".shr", ".or", ".dup 7", ".dup 2", f".push 32 {MA}", ".and",
        f".push 31 {MB}", ".mulmod", f".push 18 {MC}", ".and", ".swap 1", f".push 24 {MD}", ".and", f".push 25 {ME}",
        ".mul", f".push 27 {MF}", ".and", ".or", ".dup 1", ".dup 4", ".sub", ".other 89", ".mstore", f".push 32 {AL}",
        ".add", ".dup 1", f".push 27 {BL}", ".sub", ".and", ".or"]
assert blocks[21] == last, blocks[21]

# the kernel in the runtimes (see ks_fwd_gen.py for the offsets)
for name, rt, kb in (("DFQ65X2", 6548, 1037), ("DFQ65G2", 45, 40162)):
    run = bytes.fromhex((ROOT / f"artifacts/{name}.bin").read_text().strip())[rt:]
    assert run[kb:kb + 5] == fw[:5] and run[kb + 9:kb + END - 4] == fw[9:END - 4], name
    # the two absolute targets of the decoder, moved with the kernel, and the reject path
    assert run[kb + 5:kb + 9] == bytes([0x61]) + (kb + 0x2712).to_bytes(2, "big") + bytes([0x57]), name
    assert run[kb + END - 4:kb + END + 1] == bytes([0x61]) + (kb + 0x2709).to_bytes(2, "big") + bytes([0x57, 0x5B]), name
    assert run[kb + 0x2709:kb + 0x2709 + 9] == REJECT, name
    # the sizes other than 644: hints (93), draw record (160), raw challenge (Dec/Call.lean, RawCode)
    raw = (bytes.fromhex("5b36605d1461") + (kb + 0x2C29).to_bytes(2, "big") + bytes.fromhex("573660a01461")
           + (kb + 0x272F).to_bytes(2, "big") + bytes.fromhex("5761080060206020" + "3761") + (kb + 0x2AD5).to_bytes(2, "big")
           + bytes([0x56]))
    assert len(raw) == 29 and run[kb + 0x2712:kb + 0x2712 + 29] == raw, name
    assert run[kb + 0x2AD5] == 0x5B and run[kb + 0x272F] == 0x5B and run[kb + 0x2C29] == 0x5B, name
    # the dispatch (Dec/Call.lean, DispX and DispG): PUSH32 of the address, zero before deployment
    assert run[0] == 0x7F and not any(run[1:33]), name
    if name == "DFQ65X2":
        assert run[33:39] == bytes.fromhex("30146103f857"), name
        assert run[1016:1037] == bytes.fromhex("5b5f3560e01c63face65011461040c57615435565b") and kb == 1037, name
    else:
        assert run[33:40] == bytes.fromhex("80301461032257"), name
        assert run[802:819] == bytes.fromhex("5b5f3560e01c8063face650114619ce157"), name
        assert run[40161] == 0x5B and kb == 40162, name


def chunks(name, data, size=1024):
    cs = [list(data[i:i + size]) for i in range(0, len(data), size)]
    out = [f"def {name}{k} : List Nat := {c}" for k, c in enumerate(cs)]
    out += ["", f"def {name} : List Nat := " + " ++ ".join(f"{name}{k}" for k in range(len(cs)))]
    return out


CN = [f"C{i + 1}" for i in range(15)]
STK = "K :: lm :: c13 :: c12 :: c11 :: c10 :: c9 :: c8 :: c7 :: c6 :: c5 :: c4 :: B :: A :: c1 :: T"
VARS = "K lm c13 c12 c11 c10 c9 c8 c7 c6 c5 c4 B A c1"
YE = "(yOf c1 c4 c5 c6 c7 c8 c9 c10 c11 c12 c13 (cdword E.toEnv.cd {a}) (cdword E.toEnv.cd {b}))"
KNAME = {str(KA): "KA", str(KB): "KB", str(KD): "KD", "K": "K"}

L = ["/- SPDX-License-Identifier: MIT",
     "   Generated by formal/tools/ks_dec_gen.py from fast/forward.hex: the response decoder of the",
     "   forward kernel, bytes [9, 3816). One theorem per decoder block, closed by rfl. -/",
     "import MLDSA.KS.Dec.Defs", "", "namespace MLDSA.KS.Dec", "open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm3", ""]
L += chunks("decB", fw[9:END - 4])
L += ["", "/-- The fifteen constants, in the order of their PUSH. -/"]
for i, v in enumerate(C):
    L.append(f"def C{i + 1} : Nat := {v}")
L += ["", f"def KA : Nat := {KA}", f"def KB : Nat := {KB}", f"def KD : Nat := {KD}",
      f"def MASKF : Nat := {0x8000008000080000800000800008000080000080000800008000008000080000}", "",
      "def decC : List Op := [" + ", ".join(lean(o, v, n) for _, o, v, n in consts) + "]", ""]


def resolved(t, m):
    """MSIZE replaced by the PUSH of its value (Evm3.resolve); returns the instructions and the final size."""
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


msz = [0]
for b in range(22):
    L.append(f"def decP{b} : List Op := [" + ", ".join(blocks[b]) + "]")
    q, m = resolved(blocks[b], msz[-1])
    msz.append(m)
    L.append(f"def decQ{b} : List Op := [" + ", ".join(q) + "]")
assert msz[1:] == [128 + 96 * b for b in range(21)] + [2080], msz
L += ["", "def decZ : List Op := [" + ", ".join(tail) + "]", "",
      "def decOps : List Op := decC ++ (" + " ++ (".join(f"decP{b}" for b in range(22)) + " ++ decZ" + ")" * 22, "",
      "theorem consts_run (E : Env3) (T : List Nat) (mem : Nat → Nat) :",
      "    run1 E decC (.running ⟨T, mem⟩, 0) =",
      "      (.running ⟨" + " :: ".join(reversed(CN)) + " :: T, mem⟩, 0) := rfl", ""]
for b in range(21):
    ks, kafter = shapes[b]
    ms = 32 + 96 * b
    y = YE.format(a=30 * b + 2, b=30 * b)
    acc_in = "" if b == 0 else "acc :: "
    acc_out = f"chk A B {y}" if b == 0 else f"wor (chk A B {y}) acc"
    stk_out = STK.replace("K ::", KNAME[kafter] + " ::", 1)
    L += [f"theorem blk{b} (E : Env3) ({'acc ' if b else ''}{VARS} : Nat) (T : List Nat) (mem : Nat → Nat) :",
          f"    run1 E decP{b} (.running ⟨{acc_in}{STK}, mem⟩, {ms if b else 0}) =",
          f"      (.running ⟨{acc_out} :: {stk_out},",
          f"        mstore (mstore (mstore mem {ms} (stA {KNAME[ks[0]]} lm {y})) {ms + 32} (stB {KNAME[ks[1]]} lm {y}))",
          f"          {ms + 64} (stC {KNAME[ks[2]]} lm {y})⟩, {ms + 96}) :=",
          f"  run1_resolved E decP{b} decQ{b} {ms if b else 0} {ms + 96} _ _ (by decide) rfl", ""]
VL = "K lm c13 c12 c11"
SL = "K :: lm :: c13 :: c12 :: c11 :: T"
L += ["theorem blk21 (E : Env3) (acc " + VL + " : Nat) (T : List Nat) (mem : Nat → Nat) :",
      "    run1 E decP21 (.running ⟨acc :: " + SL + ", mem⟩, 2048) =",
      "      (.running ⟨wor (chkL (yLast c11 (cdword E.toEnv.cd 634))) acc :: " + SL + ",",
      "        mstore mem 2048 (wsub K (yLast c11 (cdword E.toEnv.cd 634)))⟩, 2080) :=",
      "  run1_resolved E decP21 decQ21 2048 2080 _ _ (by decide) rfl", "",
      "theorem tail_run (E : Env3) (acc : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :",
      "    run1 E decZ (.running ⟨acc :: T, mem⟩, m) = (.running ⟨wand MASKF acc :: T, mem⟩, m) := rfl", ""]
text = "\n".join(L + ["end MLDSA.KS.Dec", ""])
dst = FORMAL / "MLDSA/KS/Dec/Data.lean"
if "--check" in sys.argv:
    assert dst.read_text() == text, "Dec/Data.lean is out of date"
    print("decoder data: match")
else:
    dst.parent.mkdir(exist_ok=True)
    dst.write_text(text)
    print("decoder data written:", END - 13, "bytes,", len(allops), "instructions")
