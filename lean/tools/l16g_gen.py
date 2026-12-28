#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L16g generator: the glue of the tail of DFS44G3 / DFS44G3C (sring/kernel.py at 19049, the same bytes in both
artifacts), [19049, 23302): residents, the four response calls of s_dec and their stores, the guard, the challenge
replay (the record of sring/Draw44S.sol on 7-byte slots), the load of the challenge words and the jump into s_fwd,
the store of the challenge outputs, the STATICCALL to the key contract, the four calls of s_inv and the copies of
their 192 bytes, the final SHAKE256 call to the helper, the comparison with c̃ and the reply; the refill path.

Writes L16g/TCode.lean (the bytes, straight-line segments `s<pc>`, their slice checks `k<pc>` and what they compute
`r<pc>`) and L16g/TPaths.lean (`TCode`, the pieces of the paths). Port of tools/l16d_host.py (L16d) to the tail.

usage: l16g_gen.py [--check] [--ks KSROOT]   (--ks / KS16ROOT: also rebuild the tail with sring/kernel.py and compare)"""
import sys, os
from pathlib import Path

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parent
OUT = FORMAL / 'L16g'
run = bytes.fromhex((FORMAL / 'tests/deploy/DFS44G3.bin').read_text().strip())[68:]
runC = bytes.fromhex((FORMAL / 'tests/deploy/DFS44G3C.bin').read_text().strip())[68:]
M256 = 1 << 256
TA, TZ = 19049, 23302
assert run[TA:48416] == runC[TA:48416]
_CUTS = [19049, 19727, 20065, 20403, 20741, 21062, 21192, 21508, 21737, 21967, 22229, 22660, 23021, 23302]
REGIONS = [(f"t{i}", a, b) for i, (a, b) in enumerate(zip(_CUTS, _CUTS[1:]))]
SINGLE = {0x5B, 0x56, 0x57, 0xFA, 0x3D, 0x3E, 0xFD, 0xFE, 0xF3, 0x53, 0x3B}
# forced segment starts (keeps each `rfl` check small)
SPLIT = {21238} | set([21254, 21269, 21277, 21294, 21302, 21319, 21327, 21344, 21352, 21369, 21377, 21394, 21402, 21419, 21427, 21444, 21452, 21469, 21477, 21494, 21502, 21519, 21527, 21544, 21552, 21569, 21577, 21594, 21602, 21619, 21627, 21644, 21652, 21669, 21677, 21694, 21702, 21719, 21727, 21744, 21752, 21769, 21777, 21794, 21802, 21819, 21827, 21844, 21852, 21867, 21875, 21892, 21900, 21917, 21925, 21942, 21950, 21967, 21975, 21992, 22000, 22017, 22025, 22042, 22050, 22067, 22075, 22092, 22100, 22117, 22125, 22142, 22150, 22167, 22175, 22192, 22200, 22217])

PLAIN = {0x01: "add", 0x02: "mul", 0x03: "sub", 0x06: "mod", 0x16: "and", 0x17: "or", 0x18: "xor", 0x1B: "shl",
         0x1C: "shr", 0x35: "cdl", 0x51: "mload", 0x52: "mstore", 0x50: "pop"}
BIN = {0x01: "wadd", 0x02: "wmul", 0x03: "wsub", 0x06: "wmod", 0x16: "wand", 0x17: "wor", 0x18: "wxor",
       0x1B: "wshl", 0x1C: "wshr"}
OTHER = {0x15, 0x19, 0x10, 0x11, 0x12, 0x14, 0x1A, 0x30, 0x34, 0x36, 0x5A, 0x37, 0x5E, 0x3C, 0x3F, 0x54}


def sint(x):
    return x if x < (1 << 255) else x - M256


VAL = {0x01: lambda a, b: (a + b) % M256, 0x02: lambda a, b: a * b % M256, 0x03: lambda a, b: (a - b) % M256,
       0x06: lambda a, b: a % b if b else 0,
       0x16: lambda a, b: a & b, 0x17: lambda a, b: a | b, 0x18: lambda a, b: a ^ b,
       0x1B: lambda a, b: (b << a) % M256 if a < 256 else 0, 0x1C: lambda a, b: b >> a if a < 256 else 0}


def decode(a, z):
    i, out = a, []
    while i < z:
        o = run[i]
        n = o - 0x5F if 0x5F <= o <= 0x7F else 0
        out.append((i, o, int.from_bytes(run[i + 1:i + 1 + n], "big"), n))
        i += 1 + n
    assert i == z, (a, z)
    return out


def lit(v):
    return str(v) if v < 1000 else hex(v)


def op_lean(o, v, n):
    if n or o == 0x5F:
        return f".push {n} {lit(v)}"
    if 0x80 <= o <= 0x8F:
        return f".dup {o - 0x7F}"
    if 0x90 <= o <= 0x9F:
        return f".swap {o - 0x8F}"
    if o in PLAIN:
        return "." + PLAIN[o]
    assert o in OTHER, hex(o)
    return f".other {o}"


def execute(ins, st, mem, fresh=None):
    """Run a segment on a stack of (term, value) pairs, top first, and a memory term."""
    st = list(st)

    def need(k):
        while len(st) < k:
            st.append(fresh())

    def pop():
        need(1)
        return st.pop(0)
    for _, o, v, n in ins:
        if n or o == 0x5F:
            st.insert(0, (lit(v), v))
        elif 0x80 <= o <= 0x8F:
            need(o - 0x7F)
            st.insert(0, st[o - 0x80])
        elif 0x90 <= o <= 0x9F:
            k = o - 0x8F
            need(k + 1)
            st[0], st[k] = st[k], st[0]
        elif o == 0x50:
            pop()
        elif o in BIN:
            a, b = pop(), pop()
            val = VAL[o](a[1], b[1]) if a[1] is not None and b[1] is not None else None
            st.insert(0, (f"({BIN[o]} {a[0]} {b[0]})", val))
        elif o == 0x51:
            st.insert(0, (f"(wordAt {mem} {pop()[0]})", None))
        elif o == 0x52:
            a, b = pop(), pop()
            mem = f"(mstore {mem} {a[0]} {b[0]})"
        elif o == 0x15:
            a = pop()
            st.insert(0, (f"(if {a[0]} = 0 then 1 else 0)", None if a[1] is None else int(a[1] == 0)))
        elif o == 0x1A:
            i, x = pop(), pop()
            val = None
            if i[1] is not None and x[1] is not None:
                val = (x[1] >> (8 * (31 - i[1]))) & 255 if i[1] < 32 else 0
            st.insert(0, (f"(if {i[0]} < 32 then {x[0]} / 256 ^ (31 - {i[0]}) % 256 else 0)", val))
        elif o == 0x5A:
            st.insert(0, ("E.toEnv.gas", None))
        elif o == 0x5E:
            d, src, n_ = pop(), pop(), pop()
            mem = f"(mcopyM {mem} {d[0]} {src[0]} {n_[0]})"
        else:
            raise SystemExit(f"opcode {o:#x}")
    return st, mem


HEAD = ["open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3", "",
        "/- Without this the check of a result unfolds the word operations on symbolic operands. -/",
        "attribute [local irreducible] wadd wmul wsub wmod wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
        "readMem grow", ""]
SEG, ONE = {}, {}
KL, RL = {}, {}
L = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l16g_gen.py from tests/deploy/DFS44G3.bin. Do not edit.",
     "   The glue of the tail of DFS44G3 / DFS44G3C (the same bytes in both): bytes [19049, 23302), straight-line",
     "   segments, and what each segment computes. -/", "import MLDSA.KS.Evm3", "",
     "set_option autoImplicit false", "", "namespace L16g.T"] + HEAD + [
     "/-- MCOPY as the frame model computes it (one occurrence of the memory in the term). -/",
     "def mcopyM (mem : Nat → Nat) (d s n : Nat) : Nat → Nat := writeMem mem d (readMem mem s n)", ""]
for name, a, z in REGIONS:
    L += [f"/-- Bytes [{a}, {z}) of the runtime. -/", f"def {name} : List Nat := {list(run[a:z])}", ""]
    seg = []

    def flush():
        if not seg:
            return
        pc = seg[0][0]
        size = sum(1 + n for _, _, _, n in seg)
        ops = ", ".join(op_lean(o, v, n) for _, o, v, n in seg)
        vars_ = []

        def fresh():
            vars_.append(f"x{len(vars_)}")
            return (vars_[-1], None)
        st, mem = execute(seg, [], "mem", fresh)
        nvar = len(vars_)
        xs = " ".join(vars_)
        inp = " :: ".join(vars_ + ["S"])
        out = " :: ".join([t for t, _ in st] + ["S"])
        L.extend([f"def s{pc} : List Op := [{ops}]", ""])
        KL.setdefault(name, []).extend([
                  f"theorem k{pc} : sliceOK {name} {pc - a} ((assemble s{pc}).map UInt8.toNat) = true ∧ "
                  f"seg3OK s{pc} = true ∧ (assemble s{pc}).length = {size} := by decide +kernel", ""])
        RL.setdefault(name, []).extend([
                  "set_option maxRecDepth 100000 in",
                  (f"theorem r{pc} (E : Env3) ({xs} : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',"
                   if nvar else f"theorem r{pc} (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',"),
                  f"    run1 E s{pc} (.running ⟨{inp}, mem⟩, m) =",
                  f"      (.running ⟨{out}, {mem}⟩, m') := ⟨_, rfl⟩", ""])
        SEG[pc] = (name, a, pc - a, size, nvar, list(seg))
        seg.clear()
    for ins in decode(a, z):
        if ins[1] in SINGLE:
            flush()
            ONE[ins[0]] = (name, a, ins[0] - a, ins[1])
        else:
            if ins[0] in SPLIT:
                flush()
            seg.append(ins)
    flush()
for name, a, z in REGIONS:
    here = sorted((off, o) for nm, _, off, o in ONE.values() if nm == name)
    L += [f"theorem b{name[1:]} : ∀ p ∈ ([{', '.join(f'({off}, {o})' for off, o in here)}] : List (Nat × Nat)), "
          f"{name}.getD p.1 0 = p.2 ∧ p.1 < {name}.length := by decide +kernel", ""]
dests = sorted(pc for pc, (_, _, _, o) in ONE.items() if o == 0x5B)
L += ["/-- The JUMPDESTs of the glue (instruction starts), and the entries of s_dec, s_fwd, s_inv. -/",
      f"def tailJD : List Nat := {sorted(dests + [23302, 32630, 39897])}", "", "end L16g.T", ""]
code_text = "\n".join(L)
SUB = []
for name, a, z in REGIONS:
    hdr = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l16g_gen.py from tests/deploy/DFS44G3.bin. Do not edit.",
           f"   The segments of the tail glue in [{a}, {z}): slice checks (`k`) and what they compute (`r`). -/",
           "import L16g.TCode", "", "set_option autoImplicit false", "", "namespace L16g.T"] + HEAD
    SUB.append((f"TSeg{name[1:]}.lean", "\n".join(hdr + KL.get(name, []) + RL.get(name, []) + ["end L16g.T", ""])))

P = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l16g_gen.py from tests/deploy/DFS44G3.bin. Do not edit.",
     "   The pieces of the paths through the glue of the tail of DFS44G3 / DFS44G3C. -/",
     "import MLDSA.KS.Evm4"] + [f"import L16g.TSeg{n[1:]}" for n, _, _ in REGIONS] + ["", "set_option autoImplicit false", "",
     "namespace L16g.T", "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
     "attribute [local irreducible] wadd wmul wsub wmod wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
     "readMem grow mcopyM", "",
     "/-- The code of the glue of the tail: its bytes and the jump destinations it uses. -/",
     "structure TCode (E : Env3) : Prop where",
     "  jd : ∀ p, p ∈ tailJD → E.toEnv.jd p = true"] + [f"  c{n[1:]} : CodeAt E.toEnv.code {a} {n}" for n, a, z in REGIONS] + [""]
TAILJD = sorted(dests + [23302, 32630, 39897])


def jd_fact(d):
    assert d in TAILJD, d
    return f"(C.jd {d} (by decide))"


def byte_fact(pc, o):
    name, base, off, op = ONE[pc]
    assert op == o, (pc, hex(op), hex(o))
    return f"(byteAt E {base} {name} C.c{name[1:]} {off} {o} {pc} (b{name[1:]} ({off}, {o}) (by decide)) rfl)"


class Piece:
    def __init__(self, name, pc, stack, doc):
        self.name, self.pc0, self.doc = name, pc, doc
        self.vars, self.st = [], []
        for term, val in stack:
            if val is None:
                self.vars.append(f"y{len(self.vars)}")
                self.st.append((self.vars[-1], None))
            else:
                self.st.append((lit(val), val))
        self.st0 = list(self.st)
        self.mem, self.rds, self.buf = "mem", "rds", "buf"
        self.pc = pc
        self.hyps, self.outs, self.steps = [], [], []
        self.end = None

    def stack_term(self, st):
        return " :: ".join([t for t, _ in st] + ["S"])

    def state(self):
        return f"⟨{self.pc}, {self.stack_term(self.st)}, {self.mem}, {self.rds}⟩"

    def advance(self, decisions, stop):
        first = True
        while True:
            if self.pc == stop and not first:
                return
            first = False
            pc = self.pc
            if pc in SEG:
                name, base, off, size, nvar, ins = SEG[pc]
                assert len(self.st) >= nvar, (self.name, pc, len(self.st), nvar)
                self.st, self.mem = execute(ins, self.st, self.mem)
                holes = " ".join(["_"] * (nvar + 2))
                self.steps.append(f"run_trans s (run_seg E {base} {name} C.c{name[1:]} {off} s{pc} {size} k{pc} "
                                  f"{pc} {pc + size} rfl rfl _ _ _ _ _ _ (r{pc} E {holes}))")
                self.pc += size
            else:
                o = run[pc]
                assert pc in ONE, (self.name, pc, hex(o))
                if o == 0x5B:
                    self.steps.append(f"run_trans s (run_jumpdest E {pc} {pc + 1} rfl _ _ _ _ {byte_fact(pc, o)})")
                    self.pc += 1
                elif o == 0x56:
                    d = self.st.pop(0)
                    assert d[1] is not None, (self.name, pc, d)
                    self.steps.append(f"run_trans s (run_jump E {pc} {d[1]} _ _ _ _ {byte_fact(pc, o)} {jd_fact(d[1])})")
                    self.pc = d[1]
                elif o == 0x57:
                    d, c = self.st.pop(0), self.st.pop(0)
                    assert d[1] is not None, (self.name, pc, d)
                    if c[1] is not None:
                        take = c[1] != 0
                        proof = "(by decide +kernel)"
                    else:
                        h = f"hb{pc}"
                        take = decisions.get(pc, False)
                        self.hyps.append((h, f"{c[0]} {'≠' if take else '='} 0"))
                        proof = h
                    if take:
                        self.steps.append(f"run_trans s (run_jumpi_yes E {pc} {d[1]} _ _ _ _ _ {byte_fact(pc, o)} {proof} "
                                          f"{jd_fact(d[1])})")
                        self.pc = d[1]
                    else:
                        self.steps.append(f"run_trans s (run_jumpi_no E {pc} {pc + 1} rfl _ _ _ _ _ _ {byte_fact(pc, o)} "
                                          f"{proof})")
                        self.pc += 1
                elif o == 0xFA:
                    g, a, ao, an, ro, rn = (self.st.pop(0) for _ in range(6))
                    out = f"out{len(self.outs) + 1}"
                    self.outs.append(out)
                    h = f"hc{len(self.outs)}"
                    self.hyps.append((h, f"E.toEnv.call {a[0]} (readMem {self.mem} {ao[0]} {an[0]}) = some {out}"))
                    self.steps.append(f"run_trans s (run_call E {pc} {pc + 1} rfl _ _ _ _ _ _ _ _ _ _ {byte_fact(pc, o)} "
                                      f"{out} {h})")
                    self.st.insert(0, ("1", 1))
                    self.mem = f"(writeMem {self.mem} {ro[0]} (List.take {rn[0]} {out}))"
                    self.rds, self.buf = f"(List.length {out})", out
                    self.pc += 1
                elif o == 0x3D:
                    self.steps.append(f"run_trans s (run_rdsize E {pc} {pc + 1} rfl _ _ _ _ {byte_fact(pc, o)})")
                    self.st.insert(0, (self.rds, None))
                    self.pc += 1
                elif o == 0xF3:
                    a, n_ = self.st[0], self.st[1]
                    self.end = (f"(.ret (readMem {self.mem} {a[0]} {n_[0]}))",
                                f"run_end s (end_return E {pc} _ _ _ _ _ _ {byte_fact(pc, o)})")
                    return
                elif o == 0xFD:
                    a, n_ = self.st[0], self.st[1]
                    self.end = (f"(.rev (readMem {self.mem} {a[0]} {n_[0]}))",
                                f"run_end s (end_revert E {pc} _ _ _ _ _ _ {byte_fact(pc, o)})")
                    return
                else:
                    raise SystemExit(f"{self.name}: opcode {o:#x} at {pc}")

    def emit(self):
        vs = (" (" + " ".join(self.vars) + " : Nat)") if self.vars else ""
        os_ = (" (" + " ".join(self.outs) + " : List Nat)") if self.outs else ""
        lines = [f"/-- {self.doc} -/", f"theorem {self.name} (E : Env3) (C : TCode E){vs} (S : List Nat)",
                 f"    (mem : Nat → Nat) (rds : Nat) (buf : List Nat){os_}"]
        for h, t in self.hyps:
            lines.append(f"    ({h} : {t})")
        start = f"⟨{self.pc0}, {self.stack_term(self.st0)}, mem, rds⟩"
        lines[-1] += " :"
        if self.end:
            lines.append(f"    RunEnd E {start} buf {self.end[0]} := by")
        else:
            lines.append(f"    Run E {start} buf")
            lines.append(f"      {self.state()} {self.buf} := by")
        first = self.steps[0].replace("run_trans s (", "", 1)[:-1]
        lines.append(f"  have s : Run E {start} buf _ _ := {first}")
        for s in self.steps[1:]:
            lines.append(f"  replace s := {s}")
        lines.append(f"  exact {self.end[1] if self.end else 's'}")
        lines.append("")
        return lines


V = lambda n: [("?", None)] * n
NOUT = 156      # residents (28) + inputs and outputs of the forward kernel (128) after s_dec + s_fwd
NRES = 28
SCENARIOS = [
    ("pT0", 19049, [], {}, 23302, "The entry of the tail: the 28 residents (ACC0..ACC3 = 0), the call of s_dec on response 0."),
    ("pR0", 19727, V(NOUT), {}, 23302, "Back from s_dec on response 0: its 64 outputs to ZS, response 1 to ZB, the call of s_dec."),
    ("pR1", 20065, V(NOUT), {}, 23302, "Back from s_dec on response 1: its outputs to ZS + 2048, response 2 to ZB, the call of s_dec."),
    ("pR2", 20403, V(NOUT), {}, 23302, "Back from s_dec on response 2: its outputs to ZS + 4096, response 3 to ZB, the call of s_dec."),
    ("pR3", 20741, V(NOUT), {}, 21062, "Back from s_dec on response 3: its outputs to ZS + 6144, to the guard."),
    ("pCh", 21192, V(NRES), {}, 22229,
     "The record size is 128: the signs word, the 39 draws of the record replayed on the 7-byte slots."),
    ("pLd", 22229, V(NRES), {}, 32630, "The 64 challenge words from the slots, the jump into s_fwd (return to s_rc)."),
    ("pRc", 22660, V(NOUT), {}, 39897,
     "Back from s_fwd: the challenge outputs to ZS + 8192; the key contract on [ZS, ZS + 10240) returns 8192 bytes to ZS; the first row to s_inv."),
    ("pW0", 23021, V(NRES), {}, 39897, "Back from s_inv on row 0: its 192 bytes to P + 64, row 1 to ZS, s_inv."),
    ("pW1", 23050, V(NRES), {}, 39897, "Back from s_inv on row 1: its 192 bytes to P + 256, row 2 to ZS, s_inv."),
    ("pW2", 23079, V(NRES), {}, 39897, "Back from s_inv on row 2: its 192 bytes to P + 448, row 3 to ZS, s_inv."),
    ("pW3", 23108, V(NRES), {}, None,
     "Back from s_inv on row 3: its 192 bytes to P + 640; the helper on the marker, µ and the four rows; its first word equals c̃'s: the success word."),
    ("pW3d", 23108, V(NRES), {23188: True}, None,
     "Back from s_inv on row 3: the helper's first word differs from c̃'s: the failure word."),
]


import re as _re
_REF = (FORMAL / "L16b/Ref.lean").read_text()


def _lst(name):
    return _re.search(r"def " + name + r" : List \w+ := \[(.*?)\]\n", _REF, _re.S).group(1)


FWD_OUT = [int(x) for x in _re.findall(r"\.v (\d+)", _lst("fwdOut"))]
FWD_E = [int(x) for x in _lst("fwdE").split(",")]
FWD_IN = [int(x) for x in _re.findall(r"\.v (\d+)", _lst("fwdIn"))]
OUT_TAIL = FWD_OUT[1:]
assert len(OUT_TAIL) == NOUT and OUT_TAIL[128:] == list(range(27, -1, -1))
STORE = {"pR0": (0, "pR0F"), "pR1": (1, "pR1F"), "pR2": (2, "pR2F"), "pR3": (3, "pR3F"), "pRc": (4, "pRcF")}


def store_order(term):
    """The stores of a piece (in execution order) as (address, index of the stack variable)."""
    pairs = _re.findall(r"(0x[0-9a-f]+|\d+) y(\d+)\)", term)
    return [(int(a, 0), int(k)) for a, k in pairs]


def wrapper(piece, j, wname):
    """The piece on the stack `fwdOut.tail.map f ++ S`: the stores as `mstoreAll mem (colSt j f)`."""
    st = piece.state()
    k = st.index("(mstore ")
    pairs = store_order(st)[:64]
    order = []
    for a, idx in pairs:
        n = FWD_E.index(OUT_TAIL[idx])
        assert a == 3264 + 2048 * j + 32 * n, (piece.name, a, idx, n)
        order.append(n)
    assert sorted(order) == list(range(64))
    return order


def files():
    out = {"TCode.lean": code_text}
    out.update(dict(SUB))
    PP = list(P)
    for name, pc, stack, dec, stop, doc in SCENARIOS:
        piece = Piece(name, pc, stack, doc)
        piece.advance(dec, stop)
        assert (piece.end is None) == (stop is not None), name
        PP += piece.emit()
    PP += ["end L16g.T", ""]
    out["TPaths.lean"] = "\n".join(PP)
    W = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l16g_gen.py. Do not edit.",
         "   The store pieces on the stack that s_dec + s_fwd leave (`fwdOut` of L16b): `f` gives the value of each entry;",
         "   the 64 outputs E_n go to ZS + 2048 j + 32 n (`colSt j f`, in the order of the code). -/",
         "import L16g.TPaths", "import L16b.Ref", "", "set_option autoImplicit false", "", "namespace L16g.T",
         "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "open L16b (Arg fwdOut fwdE)", "",
         "attribute [local irreducible] wadd wmul wsub wmod wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
         "readMem grow mcopyM", ""]
    order0 = None
    for name, pc, stack, dec, stop, doc in SCENARIOS:
        if name not in STORE:
            continue
        j, wname = STORE[name]
        piece = Piece(name, pc, stack, doc)
        piece.advance(dec, stop)
        order = wrapper(piece, j, wname)
        if order0 is None:
            order0 = order
            W += ["/-- The order of the stores of the outputs E_n (n) in the code. -/", f"def colOrd : List Nat := {order}", "",
                  "/-- The stores of the outputs of column j: E_n (the entry `.v fwdE[n]`) at ZS + 2048 j + 32 n. -/",
                  "def colSt (j : Nat) (f : Arg → Nat) : List (Nat × Nat) :=",
                  "  colOrd.map fun n => (3264 + 2048 * j + 32 * n, f (.v (fwdE.getD n 0)))", ""]
        assert order == order0
        nested = "mem"
        for a, k in store_order(piece.state())[:64]:
            nested = f"(mstore {nested} {lit(a)} y{k})"
        resid = " :: ".join(f"y{k}" for k in range(128, 156)) + " :: S"
        def sub(s):
            s = s.replace(nested, f"(mstoreAll mem (colSt {j} f))")
            s = s.replace(resid, "((fwdOut.tail.drop 128).map f ++ S)")
            return _re.sub(r"\by(\d+)\b", lambda m: f"(f (.v {OUT_TAIL[int(m.group(1))]}))", s)
        args = " ".join(f"(f (.v {i}))" for i in OUT_TAIL)
        lines = [f"/-- {doc} -/", f"theorem {wname} (E : Env3) (C : TCode E) (f : Arg → Nat) (S : List Nat)",
                 "    (mem : Nat → Nat) (rds : Nat) (buf : List Nat)" + (" (" + " ".join(piece.outs) + " : List Nat)" if piece.outs else "")]
        hs = []
        for h, ty in piece.hyps:
            lines.append(f"    ({h} : {sub(ty)})")
            hs.append(h)
        lines[-1] += " :"
        start = f"⟨{pc}, fwdOut.tail.map f ++ S, mem, rds⟩"
        if piece.end:
            lines.append(f"    RunEnd E {start} buf {sub(piece.end[0])} :=")
        else:
            lines.append(f"    Run E {start} buf")
            lines.append(f"      {sub(piece.state())} {piece.buf} :=")
        lines.append(f"  {name} E C {args} S mem rds buf {' '.join(piece.outs)} {' '.join(hs)}")
        lines.append("")
        W += lines
    W += ["/-! The pieces whose stack is the 28 residents that the forward kernel leaves (ACC3..ACC0, then the 24",
          "    residents, `(fwdOut.tail.drop 128).map f`). -/", ""]
    rs = " ".join(f"(f (.v {i}))" for i in OUT_TAIL[128:])
    for name, pc, stack, dec, stop, doc in SCENARIOS:
        if len(stack) != NRES:
            continue
        piece = Piece(name, pc, stack, doc)
        piece.advance(dec, stop)
        resid = " :: ".join(f"y{k}" for k in range(28)) + " :: S"
        def sub(s):
            return s.replace(resid, "((fwdOut.tail.drop 128).map f ++ S)")
        lines = [f"/-- {doc} -/", f"theorem {name}F (E : Env3) (C : TCode E) (f : Arg → Nat) (S : List Nat)",
                 "    (mem : Nat → Nat) (rds : Nat) (buf : List Nat)" + (" (" + " ".join(piece.outs) + " : List Nat)" if piece.outs else "")]
        hs = []
        for h, ty in piece.hyps:
            lines.append(f"    ({h} : {sub(ty)})")
            hs.append(h)
        lines[-1] += " :"
        start = f"⟨{pc}, (fwdOut.tail.drop 128).map f ++ S, mem, rds⟩"
        if piece.end:
            lines.append(f"    RunEnd E {start} buf {sub(piece.end[0])} :=")
        else:
            lines.append(f"    Run E {start} buf")
            lines.append(f"      {sub(piece.state())} {piece.buf} :=")
        lines.append(f"  {name} E C {rs} S mem rds buf {' '.join(piece.outs)} {' '.join(hs)}")
        lines.append("")
        W += lines
        if name == "pLd":
            st = sub(piece.stack_term(piece.st))
            tailt = "((fwdOut.tail.drop 128).map f ++ S)"
            assert st.endswith(tailt)
            W += ["/-- The stack that the loads leave: the 64 challenge words, the return label of s_rc, the rest. -/",
                  "def ldStack (mem : Nat → Nat) (R : List Nat) : List Nat := " + st[:-len(tailt)] + "R", "",
                  "theorem pLdM (E : Env3) (C : TCode E) (f : Arg → Nat) (S : List Nat)",
                  "    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :",
                  "    Run E ⟨22229, (fwdOut.tail.drop 128).map f ++ S, mem, rds⟩ buf",
                  "      ⟨32630, ldStack mem ((fwdOut.tail.drop 128).map f ++ S), mem, rds⟩ buf :=",
                  "  pLdF E C f S mem rds buf", ""]
        if name == "pCh":
            W += ["/-- The memory that the challenge stage leaves (the 39 slot copies of the record). -/",
                  f"def chMem (mem : Nat → Nat) : Nat → Nat := {piece.mem}", "",
                  "theorem pChM (E : Env3) (C : TCode E) (f : Arg → Nat) (S : List Nat)",
                  "    (mem : Nat → Nat) (rds : Nat) (buf : List Nat)",
                  "    (hb21202 : (wxor 128 (wordAt mem 0x860)) = 0) :",
                  "    Run E ⟨21192, (fwdOut.tail.drop 128).map f ++ S, mem, rds⟩ buf",
                  "      ⟨22229, (fwdOut.tail.drop 128).map f ++ S, chMem mem, rds⟩ buf :=",
                  "  pChF E C f S mem rds buf hb21202", ""]
    W += ["end L16g.T", ""]
    out["TWrap.lean"] = "\n".join(W)
    return out


def ks_check(ks):
    sys.path[:0] = [str(Path(ks) / "sring")]
    os.environ.pop("SRING_SLAB", None)
    cwd = os.getcwd()
    try:
        import make  # noqa: E402
        import kernel as sk
        l, t = make.s_layout()
        items, facts = sk.build(l, t["input"], t["out"], 0xFACE6504)
        code, labels = sk.assemble(items, base=TA)
    finally:
        os.chdir(cwd)
    assert run[TA:TA + len(code)] == code, "tail"
    want = dict(tail=19049, s_r0=19727, s_r1=20065, s_r2=20403, s_r3=20741, s_load=22229, s_rc=22660, s_w0=23021,
                s_w1=23050, s_w2=23079, s_w3=23108, differs=23199, fail=23210, s_refill=23223, s_rl=23225,
                s_dec=23302, s_fwd=32630, s_inv=39897)
    for k, v in want.items():
        assert labels[k] == v, (k, labels[k], v)
    assert facts["residents"] == NRES and len(facts["order_out"]) == 128
    assert l["ZS"] == 3264 and l["SLOT"] + 2048 == 13504 and l["A_TERM"] == 2144 and l["P"] == 2432
    print("ks: the tail of sring/kernel.py equals the runtime at 19049; labels and layout as used")


if __name__ == "__main__":
    fs = files()
    ks = None
    if "--ks" in sys.argv:
        ks = sys.argv[sys.argv.index("--ks") + 1]
    ks = ks or os.environ.get("KS16ROOT")
    if ks:
        ks_check(ks)
    if "--check" in sys.argv:
        bad = 0
        for n, t in fs.items():
            if (OUT / n).read_text() != t:
                print("DIFF", n); bad = 1
        print("l16g_gen: OK" if not bad else "l16g_gen: FAIL")
        sys.exit(bad)
    OUT.mkdir(exist_ok=True)
    for n, t in fs.items():
        (OUT / n).write_text(t)
    print("wrote", ", ".join(fs))
