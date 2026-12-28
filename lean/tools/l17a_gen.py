#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L17a: the generic ML-DSA-44 verifier `src/ZKNOX_dilithium.sol` of mldsa-verity on its pinned bytecode
(the ML-DSA-44 instance of tools/l12_gen.py, L12).

Run from the root of the Lake project. Reads tests/generic/ZKNOX_dilithium.bin-runtime (pinned by L12,
tools/l12_pin.sh) and tests/generic/matrix44.hex and writes

L17a/Image44.lean: the runtime as one number, its six immutable PUSH32 (helper at 142, 900, 1854, its selected
  code hash at 867, the forward kernel at 1898, the matrix kernel at 2021), its JUMPDEST instructions with the
  proof that decoding from pc 0 meets each of them; and the matrix kernel as a byte list.
L17a/Code44.lean, L17a/Paths44.lean: the segments and pieces of the reject paths (as L12/Code65, Paths65).
L17a/MatrixData44.lean: the matrix kernel as a program (registers, 64 groups of 4+1 columns, `mtail`).

The segment machinery is the one of tools/wire_gen.py (L6), loaded from its text, as in tools/l12_gen.py.
With --check, compare instead of writing.
"""
import re
import sys
from pathlib import Path

ROOT = Path.cwd()
RT = bytes.fromhex((ROOT / "tests/generic/ZKNOX_dilithium.bin-runtime").read_text().strip())
MATRIX = bytes.fromhex((ROOT / "tests/generic/matrix44.hex").read_text().strip())

src = (ROOT / "tools/wire_gen.py").read_text().split("# ------------------------------------------------------------------ scenarios")[0]


def sub(old, new, count=1):
    global src
    assert src.count(old) == count, (old, src.count(old))
    src = src.replace(old, new)


sub('RUNTIME = bytes.fromhex((ROOT / "tests/wire/ZKNOX_mldsa_wire.bin-runtime").read_text().strip())', "RUNTIME = RT0")
sub('''IMM = {566: "v44", 4659: "v44", 456: "v65", 4716: "v65", 164: "v87", 4776: "v87",
       4845: "h44", 4902: "h65", 4962: "h87"}''', 'IMM = {142: "hp", 867: "hh", 900: "hp", 1854: "hp", 1898: "fw", 2021: "mx"}')
sub('''IMMLT = {"v44": "C.lt256.1", "v65": "C.lt256.2.1", "v87": "C.lt256.2.2.1", "h44": "C.lt256.2.2.2.1",
         "h65": "C.lt256.2.2.2.2.1", "h87": "C.lt256.2.2.2.2.2"}''',
    'IMMLT = {"hp": "C.lt256.1", "hh": "C.lt256.2.1", "fw": "C.lt256.2.2.1", "mx": "C.lt256.2.2.2"}')
sub(r'''\b[vh](44|65|87)\b''', r'''\b(hp|hh|fw|mx)\b''')
sub('''        elif o == 0x30:
            st.insert(0, ("E.self", None))''', '''        elif o == 0x30:
            st.insert(0, ("E.self", None))
        elif o == 0x3F:
            a = pop()
            st.insert(0, (f"(E.codehash {a[0]})", conc.codehash if conc else None))''')
sub("OTHER = {0x04,", "OTHER = {0x3F, 0x04,")
sub('wireSlice', 'v44Slice', 1)
sub('run_segW C', 'run_segV44 C', 1)
sub('''f"theorem {self.name} (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) "
                 f"(C : WireCode E v44 v65 v87 h44 h65 h87){vs}"''',
    '''f"theorem {self.name} (E : Env3) (hp hh fw mx : Nat) "
                 f"(C : VCode44 E hp hh fw mx){vs}"''')
g = {"__name__": "l12_head", "RT0": RT}
exec(compile(src, "tools/wire_gen.py (L17a)", "exec"), g)
globals().update({k: v for k, v in g.items() if not k.startswith("__")})

IMMS = {"hp": 0x2222222222222222222222222222222222222222, "hh": 0xC81C32521076A8D972E911488F29316721043E88B33E02914CAAE8432B89C20B,
        "fw": 0x671D353A77015FA0B747F24EB2A50B0E3340BD1D, "mx": 0x8EA53755A6CB335DD77E8DFBE91078CF210015C7}
WALLET = 0x024AD318


def wbytes(n):
    return (n % (1 << 256)).to_bytes(32, "big")


def verify_input(blob, dig, sig):
    """`verifyInput` of Wire/VBase.lean."""
    return (WALLET.to_bytes(4, "big") + wbytes(96) + dig + wbytes(128 + len(blob)) + wbytes(len(blob)) + blob
            + wbytes(len(sig)) + sig + bytes((-len(sig)) % 32))


def blob_ok(bad=None):
    b = bytearray(21216)
    for i in range(20):
        b[1056 * i:1056 * i + 32] = wbytes(32)
    b[1056 * 20:1056 * 20 + 32] = wbytes(64)
    if bad is not None:
        b[bad + 31] ^= 1
    return bytes(b)


class Conc2(Conc):
    codehash = IMMS["hh"]


def follow2(name, cd, cuts, doc):
    conc = Conc2(cd, IMMS)
    p = Piece(f"{name}0", 0, [], doc, conc)
    pieces = []
    for k, c in enumerate(cuts + [None]):
        p.advance(c if c is not None else -1)
        pieces.append(p)
        if p.end:
            break
        stk = [(t, v, v is not None and t == lit(v)) for t, v in p.st]
        nxt = Piece(f"{name}{k + 1}", p.pc, stk, doc, conc)
        nxt.st0 = list(nxt.st)
        p = nxt
    return pieces


DIG = bytes(range(32))
DOC = {
    "gAbi": "verify(bytes,bytes32,bytes) of the generic ML-DSA-44 verifier from pc 0: the selector, CALLVALUE and the "
            "ABI decoding of the key and the signature (solc's checks as hypotheses), up to the length test of the "
            "signature at 722.",
    "gSig": "A signature whose length is not 2420: return the left-aligned word 0xffffffff.",
    "gGo": "A signature of 2420 bytes: on to `_validate` at 865.",
    "gLen": "`_validate`: the helper's code hash is the selected one, the key's length is not 21216: revert "
            "BadPubKeyBlob().",
    "gVal": "`_validate`: the helper's code hash is the selected one, the key has 21216 bytes: on to the header check.",
    "gHdr": "The header check of a key at the canonical offset 132 (VERITY REQUIREKEY): some of the 20 length words "
            "is not 32 or the word of tr is not 64: revert BadPubKeyBlob().",
}
# (name, scenario, [cuts], index of the piece kept)
_SC = {"sig": verify_input(blob_ok(), DIG, bytes(100)), "len": verify_input(bytes(1000), DIG, bytes(2420)),
       "hdr": verify_input(blob_ok(bad=1056 * 7), DIG, bytes(2420))}
_WANT = [("gAbi", "sig", [722], 0), ("gSig", "sig", [722], 1), ("gGo", "len", [722, 865], 1),
         ("gLen", "len", [722, 865], 2), ("gVal", "hdr", [722, 865, 947], 2), ("gHdr", "hdr", [722, 865, 947], 3)]
PIECES = []
for name, sc, cuts, k in _WANT:
    q = follow2(name, _SC[sc], cuts, "")[k]
    q.name, q.doc = name, DOC[name]
    PIECES.append(q)

HDR = ("attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword "
       "writeMem readMem grow")
GEN = "   Generated by tools/l17a_gen.py from tests/generic/ZKNOX_dilithium.bin-runtime. Do not edit."
img = ["/- SPDX-License-Identifier: MIT", GEN,
       "   The runtime of the generic ML-DSA-44 verifier as one big-endian number (`v44Byte pc` is byte pc), and the",
       "   runtime of its matrix kernel (tests/generic/matrix44.hex = MLDSAVerity/generated-ref/matrix44.hex). -/",
       "set_option autoImplicit false", "", "namespace L17a", "",
       f"def v44Len : Nat := {len(RT)}", "", f"def v44N : Nat := 0x{RT.hex()}", "",
       "def v44Byte (pc : Nat) : Nat := v44N / 256 ^ (v44Len - 1 - pc) % 256", "",
       "/-- The places of the PUSH32 whose operands the constructor writes (immutables): the helper at 142, 900 and",
       "    1854, its selected code hash at 867, the forward kernel at 1898 and the matrix kernel at 2021. -/",
       f"def v44Imm : List Nat := {sorted(IMM)}", "",
       "/-- A byte of the runtime that the constructor does not write. -/",
       "def v44Free (p : Nat) : Bool := decide (p < v44Len) && v44Imm.all fun i => decide (p < i + 1 ∨ i + 33 ≤ p)", "",
       "/-- The JUMPDEST instructions of the code part (before the metadata). -/",
       f"def v44JD : List Nat := {dests}", "",
       "/-- One pass of decoding from `pc` that meets the elements of `ds`, in increasing order, each at an",
       "    instruction start whose byte is 0x5b. -/",
       "def jdScan44 : Nat → Nat → List Nat → Bool",
       "  | _, _, [] => true",
       "  | 0, _, _ :: _ => false",
       "  | f + 1, pc, d :: ds =>",
       "    if d < pc then false",
       "    else",
       "      let o := v44Byte pc",
       "      let next := pc + (if 0x60 ≤ o ∧ o ≤ 0x7f then o - 0x5f + 1 else 1)",
       "      if pc = d then o == 0x5b && jdScan44 f next ds else jdScan44 f next (d :: ds)", "",
       "/-- The elements of `v44JD` are JUMPDEST instructions of the image: jump destinations of the EVM. -/",
       "theorem v44JD_valid : jdScan44 v44Len 0 v44JD = true := by decide +kernel", "",
       f"def matrix44Len : Nat := {len(MATRIX)}", "",
       f"def matrix44N : Nat := 0x{MATRIX.hex()}", "",
       "/-- The runtime of the matrix kernel created by the constructor (the Verity image). -/",
       "def matrix44Code : List UInt8 := (List.range matrix44Len).map fun i => UInt8.ofNat (matrix44N / 256 ^ (matrix44Len - 1 - i) % 256)", "",
       "end L17a", ""]
code = ["/- SPDX-License-Identifier: MIT", GEN,
        "   The straight-line segments of the generic ML-DSA-44 verifier on the paths of L17a/Paths44.lean. -/",
        "import L17a.Base44", "set_option autoImplicit false", "", "namespace L17a",
        "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire", "", HDR, ""]
for pc in sorted(SEG):
    code += seg_lean(pc)
code += ["end L17a", ""]
paths = ["/- SPDX-License-Identifier: MIT", GEN,
         "   Pieces of the reject paths of verify(bytes,bytes32,bytes) of the generic ML-DSA-44 verifier. -/",
         "import L17a.Code44", "set_option autoImplicit false", "", "namespace L17a",
         "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire", "", HDR, ""]
for p in PIECES:
    paths += p.emit()
paths += ["end L17a", ""]


# ------------------------------------------------------------------ the matrix kernel (Verity image)
import importlib.util as _ilu
_MBASE = 15400


def _ins_list(code):
    out, pc = [], 0
    while pc < len(code):
        o = code[pc]
        n = o - 0x5F if 0x5F <= o <= 0x7F else 0
        out.append((pc, o, int.from_bytes(code[pc + 1:pc + 1 + n], "big") if n else (0 if o == 0x5F else None), n))
        pc += 1 + n
    return out


def _kaddr(n, j, o):
    return _MBASE + j * 1056 + 32 * (n // 2) + 32 - 16 * (n % 2) - 4 * o


def _zaddr(n, j, o):
    return j * 3080 + n * 48 + 24 * o


MI = _ins_list(MATRIX)
# the 64 groups (gen_matrix44.py `group(n)`, n = 63 down to 0) occupy instructions 7 .. 7 + 64 * 122
GSTART, GLEN = 7, 122
_g63 = MI[GSTART:GSTART + GLEN]
_cand = {**{("K", j, o): _kaddr(63, j, o) for j in range(5) for o in (0, 1)},
         **{("Z", j, o): _zaddr(63, j, o) for j in range(5) for o in (0, 1)},
         **{("S", k): 32 * 63 + 8 * k for k in range(4)}}
SKEL, _t = [], 0
for pc, o, v, n in _g63:
    if 0x5F <= o <= 0x7F:
        if o == 0x72:
            SKEL.append(("T", _t)); _t += 1
        else:
            ks = [c for c, x in _cand.items() if x == v]
            assert len(ks) == 1, (pc, v)
            SKEL.append(ks[0])
    else:
        SKEL.append(o)
TWT = []
for gi in range(64):
    nn = 63 - gi
    seq = MI[GSTART + gi * GLEN:GSTART + (gi + 1) * GLEN]
    TWT.append([v for (pc, o, v, w), sk in zip(seq, SKEL) if isinstance(sk, tuple) and sk[0] == "T"])
TWT.reverse()  # TWT[n]
MTAIL = MI[GSTART + 64 * GLEN:]
MHDR = MI[:GSTART]
assert MTAIL[0][0] == 14625 and MTAIL[-1][1] == 0xF3


def _op_plain(o, v, n):
    """An instruction of the straight-line model `MLDSA.KS.Evm` (the kernel uses no other)."""
    return ".ret" if o == 0xF3 else op_lean(o, v, n)


def _grp_op(sk):
    if isinstance(sk, int):
        return _op_plain(sk, None, 0)
    if sk[0] == "K":
        return f".push 2 (kaddr n {sk[1]} {sk[2]})"
    if sk[0] == "Z":
        return f".push (aw n (zaddr n {sk[1]} {sk[2]})) (zaddr n {sk[1]} {sk[2]})"
    if sk[0] == "S":
        return f".push (aw n (32 * n + {8 * sk[1]})) (32 * n + {8 * sk[1]})"
    return f".push (tw n t{sk[1]}) t{sk[1]}"


mdata = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l17a_gen.py from tests/generic/matrix44.hex "
         "(= MLDSAVerity/generated-ref/matrix44.hex). Do not edit.",
         "   The matrix kernel of the generic ML-DSA-44 verifier as a program: the seven registers, the 64 groups of",
         "   pythonref/ntt_mont/gen_matrix44.py (one template `grp`, the twiddles of each group in `twTab`), and the",
         "   inverse octets and columns (`mtail`). -/",
         "import MLDSA.KS.Evm", "set_option autoImplicit false", "", "namespace L17a", "open MLDSA.KS.Evm", "",
         "/-- The width of a minimal PUSH of v. -/",
         "def mw (v : Nat) : Nat := if v = 0 then 0 else (Nat.log2 v + 8) / 8", "",
         "/-- Address pushes are PUSH2 in the 62 template groups, minimal in groups 0 and 1. -/",
         "def aw (n v : Nat) : Nat := if 2 ≤ n then 2 else mw v", "",
         "/-- Twiddle pushes are PUSH19 in the template groups, minimal in groups 0 and 1. -/",
         "def tw (n v : Nat) : Nat := if 2 ≤ n then 19 else mw v", "",
         "/-- The calldata address of the key word of column j (j = 4: t1) for group n, odd (o = 1) or even. -/",
         f"def kaddr (n j o : Nat) : Nat := {_MBASE} + j * 1056 + 32 * (n / 2) + 32 - 16 * (n % 2) - 4 * o", "",
         "/-- The calldata address of the response word of column j (j = 4: the challenge) for group n. -/",
         "def zaddr (n j o : Nat) : Nat := j * 3080 + n * 48 + 24 * o", "",
         "/-- Group n of the dot product (gen_matrix44.py `group(n)`), twiddles t0 t1 t2. -/",
         "def grp (n t0 t1 t2 : Nat) : List Op :=", "  [" + ",\n   ".join(_grp_op(sk) for sk in SKEL) + "]", "",
         "/-- The twiddles of group n. -/",
         "def twTab : List (Nat × Nat × Nat) :=", "  [" + ",\n   ".join(f"({lit(a)}, {lit(b)}, {lit(c)})" for a, b, c in TWT) + "]", "",
         "def grpN (n : Nat) : List Op := grp n (twTab.getD n (0, 0, 0)).1 (twTab.getD n (0, 0, 0)).2.1 (twTab.getD n (0, 0, 0)).2.2", "",
         "/-- The 64 groups, n = 63 down to 0. -/",
         "def groups : List Op := (List.range 64).reverse.flatMap grpN", "",
         "/-- The seven registers: shift128, DBIAS, K0, q, DLN02, DOFFE, DME. -/",
         "def mhdr : List Op := [" + ", ".join(_op_plain(o, v, n) for _, o, v, n in MHDR) + "]", "",
         "/-- The inverse octets, the columns and RETURN (from byte 14625 on). -/",
         "def mtail : List Op :=", "  [" + ",\n   ".join(_op_plain(o, v, n) for _, o, v, n in MTAIL) + "]", "",
         "def matrixProg : List Op := mhdr ++ groups ++ mtail", "", "end L17a", ""]
OUT_M = {"L17a/MatrixData44.lean": "\n".join(mdata)}

OUT = {"L17a/Image44.lean": "\n".join(img), "L17a/Code44.lean": swo_expand("\n".join(code)),
       "L17a/Paths44.lean": "\n".join(paths), **OUT_M}
bad = 0
for lv in (44, 65, 87):
    a = (ROOT / f"tests/generic/matrix{lv}.hex").read_text().strip()
    b = (ROOT / f"MLDSAVerity/generated-ref/matrix{lv}.hex").read_text().strip()
    if a != b:
        print(f"tests/generic/matrix{lv}.hex differs from the Verity image MLDSAVerity/generated-ref/matrix{lv}.hex")
        bad = 1
for rel, text in OUT.items():
    dst = ROOT / rel
    if "--check" in sys.argv:
        if not dst.exists() or dst.read_text() != text:
            print(f"{rel}: differs")
            bad = 1
    else:
        dst.write_text(text)
if "--check" in sys.argv:
    print("l12_gen: " + ("DIFFERENT" if bad else "all files match; deployed matrix kernels = Verity images"))
    sys.exit(bad)
print(f"wrote {len(OUT)} files: {len(SEG)} segments, {len(PIECES)} pieces")
