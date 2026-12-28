#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L20b: the Solidity host of DFQ44G3 (ML-DSA-44, Bogota) on the paths of its external functions.

Run from bench/key-specific (KSROOT). This is tools/l18b_gen.py (the host of DFQ87G3, L18b) retargeted to the
runtime of artifacts/DFQ44G3.bin (after its 71-byte constructor). The host of DFQ44G3 [58189, 61028) is aligned
instruction by instruction with the host of DFQ87G3 [56858, 59844) (difflib on the opcodes, 1675 vs 1759
instructions; the head [33, 870) is aligned one to one): every place of L18b's tables is mapped to its place in
DFQ44G3 by that alignment (the numbers below), and the asserts of the scenarios check the map against the bytes.
The differences: five kernel calls (hints on 116 bytes, four polynomials of 582 bytes) instead of eight, a 32-byte
c-tilde, one key contract of 51,898 bytes (with tr), memory constants, an extra SWAP1 between the two PUSH32 of the
forward kernel and the helper (region hS), and the record words of the challenge stage (tau = 39).

Writes L20b/HCode.lean (regions, segments, `HostCode44G`), L20b/HPaths.lean (the pieces of the path of verify3),
L20b/HStage.lean (the challenge stage), L20b/HRf.lean, HSp.lean, HCtx.lean, HRev.lean (refill, host sponge, the
context entry, the paths that leave the host early), namespace L20b.

EXTCODESIZE (0x3b) is not an instruction of Evm3/Evm4: the pieces stop before it (pc 58650) and resume after
it (58651) with its result as a variable on the stack (L5f/Evm5.lean adds the instruction).

The operands of four PUSH32 are immutables, zero in the artifact and all set to the address of deployment by the
constructor: impl (0), fw (58559), helper (58593) and T (58991).
With --check, compare instead of writing.
"""
import sys
from pathlib import Path

ROOT = Path.cwd()
FORMAL = Path(__file__).resolve().parents[1]
_cr = bytes.fromhex((ROOT / "artifacts/DFQ44G3.bin").read_text().strip())
assert len(_cr) == 61153 and _cr[:3] == bytes([0x60, 0xE0, 0x80])
run = _cr[71:]
assert len(run) == 61082
M256 = 1 << 256
TRACE = [] if "--explore" in sys.argv else None

IMM = {0: "impl", 58559: "fw", 58593: "helper", 58991: "T"}
IMMLT = {"impl": "C.implLt", "helper": "C.helperLt", "fw": "C.fwLt", "T": "C.tLt"}
END = 61028
TAIL = 50156
REGIONS = [("hA", 33, 870), ("hE", 58189, 58559), ("hS", 58592, 58593), ("hF", 58626, 58991), ("hN", 59024, 59690), ("hL", 59690, 60098),
           ("hW", 60098, END)]
SINGLE = {0x5B, 0x56, 0x57, 0xFA, 0x3D, 0x3E, 0xFD, 0xFE, 0xF3, 0x53, 0x3B}
for p in IMM:
    assert run[p] == 0x7F and not any(run[p + 1:p + 33]), p

PLAIN = {0x01: "add", 0x02: "mul", 0x03: "sub", 0x16: "and", 0x17: "or", 0x18: "xor", 0x1B: "shl", 0x1C: "shr",
         0x35: "cdl", 0x51: "mload", 0x52: "mstore", 0x50: "pop"}
BIN = {0x01: "wadd", 0x02: "wmul", 0x03: "wsub", 0x16: "wand", 0x17: "wor", 0x18: "wxor", 0x1B: "wshl", 0x1C: "wshr"}
OTHER = {0x15, 0x19, 0x10, 0x11, 0x12, 0x14, 0x1A, 0x30, 0x34, 0x36, 0x5A, 0x37, 0x5E, 0x3C, 0x3F, 0x54}


def sint(x):
    return x if x < (1 << 255) else x - M256


VAL = {0x01: lambda a, b: (a + b) % M256, 0x02: lambda a, b: a * b % M256, 0x03: lambda a, b: (a - b) % M256,
       0x16: lambda a, b: a & b, 0x17: lambda a, b: a | b, 0x18: lambda a, b: a ^ b,
       0x1B: lambda a, b: (b << a) % M256 if a < 256 else 0, 0x1C: lambda a, b: b >> a if a < 256 else 0,
       0x10: lambda a, b: int(a < b), 0x11: lambda a, b: int(a > b), 0x12: lambda a, b: int(sint(a) < sint(b)),
       0x14: lambda a, b: int(a == b)}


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
    """Run a segment on a stack of (term, value) pairs, top first, and a memory term. `fresh` supplies
    the stack entries below the given ones (the generic variables of a segment theorem)."""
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
        elif o == 0x35:
            st.insert(0, (f"(cdword E.toEnv.cd {pop()[0]})", None))
        elif o == 0x51:
            st.insert(0, (f"(wordAt {mem} {pop()[0]})", None))
        elif o == 0x52:
            a, b = pop(), pop()
            mem = f"(mstore {mem} {a[0]} {b[0]})"
        elif o == 0x15:
            a = pop()
            st.insert(0, (f"(if {a[0]} = 0 then 1 else 0)", None if a[1] is None else int(a[1] == 0)))
        elif o == 0x19:
            a = pop()
            st.insert(0, (f"(2^256 - 1 - {a[0]})", None if a[1] is None else M256 - 1 - a[1]))
        elif o in (0x10, 0x11, 0x14, 0x12):
            a, b = pop(), pop()
            val = VAL[o](a[1], b[1]) if a[1] is not None and b[1] is not None else None
            term = {0x10: f"(if {a[0]} < {b[0]} then 1 else 0)", 0x11: f"(if {b[0]} < {a[0]} then 1 else 0)",
                    0x14: f"(if {a[0]} = {b[0]} then 1 else 0)", 0x12: f"(wslt {a[0]} {b[0]})"}[o]
            st.insert(0, (term, val))
        elif o == 0x1A:
            i, x = pop(), pop()
            val = None
            if i[1] is not None and x[1] is not None:
                val = (x[1] >> (8 * (31 - i[1]))) & 255 if i[1] < 32 else 0
            st.insert(0, (f"(if {i[0]} < 32 then {x[0]} / 256 ^ (31 - {i[0]}) % 256 else 0)", val))
        elif o == 0x30:
            st.insert(0, ("E.self", None))
        elif o == 0x34:
            st.insert(0, ("E.callvalue", None))
        elif o == 0x36:
            st.insert(0, ("E.cdsize", None))
        elif o == 0x5A:
            st.insert(0, ("E.toEnv.gas", None))
        elif o == 0x3F:
            st.insert(0, (f"(E.codehash {pop()[0]})", None))
        elif o == 0x54:
            st.insert(0, (f"(E.sload {pop()[0]})", None))
        elif o == 0x37:
            d, off, n_ = pop(), pop(), pop()
            mem = f"(writeMem {mem} {d[0]} ((List.range {n_[0]}).map fun i => (E.toEnv.cd ({off[0]} + i)).toNat))"
        elif o == 0x3C:
            a, d, off, n_ = pop(), pop(), pop(), pop()
            mem = f"(writeMem {mem} {d[0]} ((List.range {n_[0]}).map fun i => E.extcode {a[0]} ({off[0]} + i)))"
        elif o == 0x5E:
            d, src, n_ = pop(), pop(), pop()
            mem = f"(writeMem {mem} {d[0]} (readMem {mem} {src[0]} {n_[0]}))"
        else:
            raise SystemExit(f"opcode {o:#x}")
    return st, mem


# ---------------------------------------------------------------- Code.lean
HEAD = ["open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3", "",
        "/- Without this the check of a result unfolds the word operations on symbolic operands. -/",
        "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
        "readMem grow", ""]
L = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l20b_gen.py from artifacts/DFQ44G3.bin. Do not edit.",
     "   The host of DFQ44G3 on the paths of its external functions: bytes of its regions,",
     "   straight-line segments, and what each segment computes. -/", "import MLDSA.KS.Evm3", "",
     "set_option autoImplicit false", "", "namespace L20b"] + HEAD
SEG = {}      # pc -> (region, base, offset, size, nvar, instructions)
ONE = {}      # pc -> (region, base, offset, opcode)
count = 0
for name, a, z in REGIONS:
    data = list(run[a:z])
    L += [f"/-- Bytes [{a}, {z}) of the runtime. -/", f"def {name} : List Nat := {data}", ""]
    seg = []
    def flush():
        global count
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
        L.extend([f"def s{pc} : List Op := [{ops}]", "",
                  f"theorem k{pc} : sliceOK {name} {pc - a} ((assemble s{pc}).map UInt8.toNat) = true ∧ "
                  f"seg3OK s{pc} = true ∧ (assemble s{pc}).length = {size} := by decide +kernel", "",
                  "set_option maxRecDepth 100000 in",
                  f"theorem r{pc} (E : Env3) ({xs} : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',"
                  if nvar else
                  f"theorem r{pc} (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',",
                  f"    run1 E s{pc} (.running ⟨{inp}, mem⟩, m) =",
                  f"      (.running ⟨{out}, {mem}⟩, m') := ⟨_, rfl⟩", ""])
        SEG[pc] = (name, a, pc - a, size, nvar, list(seg))
        count += 1
        seg.clear()
    for ins in decode(a, z):
        if ins[1] in SINGLE:
            flush()
            ONE[ins[0]] = (name, a, ins[0] - a, ins[1])
        else:
            seg.append(ins)
    flush()
for name, a, z in REGIONS:
    here = sorted((off, o) for nm, _, off, o in ONE.values() if nm == name)
    if here:
        L += [f"theorem b{name[1:]} : ∀ p ∈ ([{', '.join(f'({off}, {o})' for off, o in here)}] : List (Nat × Nat)), "
              f"{name}.getD p.1 0 = p.2 ∧ p.1 < {name}.length := by decide +kernel", ""]
j, dests = 0, []
while j < len(run):
    o = run[j]
    if o == 0x5B and any(a <= j < z for _, a, z in REGIONS):
        dests.append(j)
    j += 1 + (o - 0x5F if 0x60 <= o <= 0x7F else 0)
L += ["/-- The JUMPDESTs of the regions under the jump destination analysis of the whole runtime. -/",
      f"def hostJD : List Nat := {dests}", "", "end L20b", ""]
code_text = "\n".join(L)

# --------------------------------------------------------------- Paths.lean
P = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l20b_gen.py from artifacts/DFQ44G3.bin. Do not edit.",
     "   The pieces of the path of verify(bytes,bytes32,bytes)",
     "   through the host of DFQ44G3. -/",
     "import MLDSA.KS.Evm4", "import L20b.HCode", "", "set_option autoImplicit false", "", "namespace L20b",
     "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
     "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
     "readMem grow", "",
     "/-- The code of the host of DFQ44G3 on the paths of its external functions: the regions, the four PUSH32",
     "    whose operands are written at deployment (`impl` at 0, `fw` at 58559, `helper` at 58593, `T` at 58991: all",
     "    four are the address of deployment) and the jump destinations (with the entry of the tail at 50156). -/",
     "structure HostCode44G (E : Env3) (impl helper fw T : Nat) : Prop where",
     "  implLt : impl < 2^256", "  helperLt : helper < 2^256", "  fwLt : fw < 2^256",
     "  tLt : T < 2^256"]
for p, nm in IMM.items():
    P.append(f"  i{p} : CodeAt E.toEnv.code {p} ((assemble [Op.push 32 {nm}]).map UInt8.toNat)")
for name, a, z in REGIONS:
    P.append(f"  {name[1:].lower()} : CodeAt E.toEnv.code {a} {name}")
P += ["  jd : ∀ p, p ∈ hostJD → E.toEnv.jd p = true", f"  jtail : E.toEnv.jd {TAIL} = true", ""]
assert run[TAIL] == 0x5B




def cf(name):
    """The structure that holds a region: HostCode87 (C) or, for the regions of L14c, HostCode87X (X)."""
    return "C"


def jd_fact(d):
    """The proof that d is a jump destination: a JUMPDEST of the regions, or the entry of the challenge stage."""
    if d == TAIL:
        return "C.jtail"
    assert d in dests, d
    return f"(C.jd {d} (by decide))"


def byte_fact(pc, o):
    name, base, off, op = ONE[pc]
    assert op == o, (pc, hex(op), hex(o))
    return (f"(byteAt E {base} {name} {cf(name)}.{name[1:].lower()} {off} {o} {pc} (b{name[1:]} ({off}, {o}) (by decide)) "
            f"rfl)")


class Piece:
    """One piece of a path, from a stack of variables and literals to a cut or to RETURN."""
    xs = False      # the piece also takes the regions of L14c (HostCode87X)

    def __init__(self, name, pc, stack, doc, abstract=False):
        self.name, self.pc0, self.doc, self.abstract = name, pc, doc, abstract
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
        """Execute until the place `stop` (before its instruction) or RETURN."""
        first = True
        while True:
            if self.abstract:       # only the shape of the stack is followed
                self.st = [(t, v) if v is not None else ("?", None) for t, v in self.st]
                self.mem = "mem"
            if self.pc == stop and not first:
                return
            first = False
            pc = self.pc
            if TRACE is not None:
                TRACE.append(pc)
                if len(TRACE) > 200000:
                    raise SystemExit(f"trace too long: {TRACE[-40:]}")
            if pc in IMM:
                nm = IMM[pc]
                self.steps.append(f"run_trans s (run_imm E {pc} {pc + 33} rfl {nm} {IMMLT[nm]} _ _ _ _ C.i{pc})")
                self.st.insert(0, (nm, None))
                self.pc += 33
            elif pc in SEG:
                name, base, off, size, nvar, ins = SEG[pc]
                assert len(self.st) >= nvar, (pc, len(self.st), nvar)
                self.st, self.mem = execute(ins, self.st, self.mem)
                holes = " ".join(["_"] * (nvar + 2))
                self.steps.append(f"run_trans s (run_seg E {base} {name} {cf(name)}.{name[1:].lower()} {off} s{pc} {size} k{pc} "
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
                        k = sum(1 for x in self.hyps if x[0].split("_")[0] == h)
                        take = decisions.get(pc, False)
                        if isinstance(take, list):      # one decision per visit of this JUMPI
                            take = take[k] if k < len(take) else False
                        h = h if k == 0 else f"{h}_{k}"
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
                elif o == 0x3B:
                    # EXTCODESIZE: only the master scenarios step over it (with an unknown result).
                    assert self.name.startswith("master"), (self.name, pc)
                    self.st[0] = ("?", None)
                    self.pc += 1
                elif o == 0x3D:
                    self.steps.append(f"run_trans s (run_rdsize E {pc} {pc + 1} rfl _ _ _ _ {byte_fact(pc, o)})")
                    self.st.insert(0, (self.rds, None))
                    self.pc += 1
                elif o == 0x3E:
                    d, off, n_ = (self.st.pop(0) for _ in range(3))
                    h = f"hr{pc}"
                    self.hyps.append((h, f"{off[0]} + {n_[0]} ≤ List.length {self.buf}"))
                    self.steps.append(f"run_trans s (run_rdcopy E {pc} {pc + 1} rfl _ _ _ _ _ _ _ {byte_fact(pc, o)} {h})")
                    self.mem = f"(writeMem {self.mem} {d[0]} (List.take {n_[0]} (List.drop {off[0]} {self.buf})))"
                    self.pc += 1
                elif o == 0x53:
                    a, v = self.st.pop(0), self.st.pop(0)
                    self.steps.append(f"run_trans s (run_mstore8 E {pc} {pc + 1} rfl _ _ _ _ _ _ {byte_fact(pc, o)})")
                    self.mem = f"(writeMem {self.mem} {a[0]} [{v[0]} % 256])"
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
        lines = [f"/-- {self.doc} -/",
                 f"theorem {self.name} (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)"
                 f"{' (X : HostCode87X E)' if self.xs else ''}{vs}"
                 f" (S : List Nat)", f"    (mem : Nat → Nat) (rds : Nat) (buf : List Nat){os_}"]
        for h, t in self.hyps:
            lines.append(f"    ({h} : {t})")
        start = f"⟨{self.pc0}, {self.stack_term(self.st0)}, mem, rds⟩"
        if self.end:
            lines[-1] += " :"
            lines.append(f"    RunEnd E {start} buf {self.end[0]} := by")
        else:
            lines[-1] += " :"
            lines.append(f"    Run E {start} buf")
            lines.append(f"      {self.state()} {self.buf} := by")
        assert self.steps
        first = self.steps[0].replace("run_trans s (", "", 1)[:-1]
        lines.append(f"  have s : Run E {start} buf _ _ := {first}")
        for s in self.steps[1:]:
            lines.append(f"  replace s := {s}")
        lines.append(f"  exact {self.end[1] if self.end else 's'}")
        lines.append("")
        return lines


def scenario(decisions, cuts, abstract=False):
    """Follow the path from the first byte; return the stack (terms and values) at each cut. With
    `abstract` only the literals are followed, and the result lists the stack at every cut in order."""
    p = Piece("master", 0, [], "", abstract)
    at, seq = {}, []
    for c in cuts:
        p.advance(decisions, c)
        if p.end:
            break
        # The word `impl` that the head pushes (DUP1 at 33) stays below every frame of the host: it is left in
        # the generic rest S of the stack, so that the pieces have the stacks of DFQ87X2's.
        assert p.st and p.st[-1][1] is None
        at[c] = list(p.st[:-1])
        seq.append(list(p.st[:-1]))
    return seq if abstract else at


def after_ext(stack):
    """The stack after EXTCODESIZE: its result is a variable."""
    return [("?", None)] + list(stack[1:])


# ---------------------------------------------------------------- the path of verify(bytes,bytes32,bytes)
# The path of a signature of 2,420 bytes up to the jump into the tail at TAIL. The root key contract is
# tested with EXTCODESIZE at 22112: the pieces stop before it and resume after it. The two filters of the
# challenge stage (entries 23108 and 23315, return block 23309) are left to L5k/Loop87.lean: the master
# scenario leaves them at once.
MAIN = {39: True, 54: True, 74: True, 58692: True, 59584: True, 58916: True, 59772: True, 59979: True}
CUTS = [40, 650, 58284, 58635, 58650, 58651, 58848, 59690, 59233, 59897, 59379, TAIL]
seq = scenario(MAIN, CUTS, abstract=True)
assert len(seq) == len(CUTS)
at = dict(zip(CUTS, seq))


def after_filter(stack):
    """The stack at the return of a filter: the cursor and the window above what lay below its entry."""
    return [("?", None), ("?", None)] + list(stack[2:])


SCENARIOS = [
    ("pHeadSelf", 0, [], {39: True}, 40,
     "A call at the address of deployment with another selector than the one of the kernel: the host is entered."),
    ("pHeadOther", 0, [], {39: False}, 40,
     "A frame at another address (a DELEGATECALL from a proxy): the host is entered."),
    ("pEnter", 40, [], MAIN, 650,
     "From the entry of the host to the test of the signature length: dispatcher, selector, ABI decoding."),
    ("pLength", 650, at[650], {650: True}, None,
     "A signature whose length is not 2,420: the failure word is returned."),
    ("pSetup", 650, at[650], MAIN, 58284,
     "Length 2,420: the helper code hash, the empty key argument, the transcript header and the return words."),
    ("pDecode", 58284, at[58284], MAIN, 58635,
     "The five calls of the forward kernel (hints, then the four polynomials of the response), all accepted."),
    ("pDir", 58635, at[58635], MAIN, 58650,
     "The root key contract read from slot 0, up to the EXTCODESIZE of its code."),
    ("pMu", 58651, after_ext(at[58650]), MAIN, 58848,
     "A root contract of 51,898 bytes: the directory, tr, and the call of the helper for µ."),
    ("pDirBad", 58651, after_ext(at[58650]), {58655: True}, None,
     "A root contract whose code size is not 51,898 bytes: the call reverts."),
]
REJ = [58356, 58400, 58436, 58472, 58508]
for k, c in enumerate(REJ):
    dec = dict(MAIN)
    dec.update({c: True, 58253: True})
    SCENARIOS.append((f"pReject{k}", 58284, at[58284], dec, None,
                      f"Call {k} of the forward kernel returns the 32-byte rejection word: the failure word is returned."))
STAGE = [
    ("pStA", 58848, at[58848], MAIN, 59690,
     "The challenge stage: the call of the helper on the 32 bytes of c̃, the guard of 64 bytes, the masks and "
     "the word of signs, to the entry of the first filter."),
    ("pStB", 59233, after_filter(at[59690]), MAIN, 59897,
     "After the first filter: the first two words of the record, to the entry of the second filter."),
    ("pStC", 59379, after_filter(at[59897]), MAIN, TAIL,
     "After the second filter: the last two words of the record, the tests, the call of the kernel on the "
     "record, the stores of the terminal, the helper and c̃, and the jump into the tail."),
]

def xpieces(specs, header, imports="import L20b.HPaths"):
    """The text of a file of pieces that take both HostCode87 and HostCode87X."""
    F = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l20b_gen.py from artifacts/DFQ44G3.bin. Do not edit.",
         f"   {header} -/", imports, "", "set_option autoImplicit false", "",
         "namespace L20b", "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
         "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
         "readMem grow", ""]
    global npx
    for name, pc, stack, dec, stop, doc in specs:
        piece = Piece(name, pc, stack, doc)
        piece.advance(dec, stop)
        assert (piece.end is None) == (stop is not None), name
        F += piece.emit()
        npx += 1
    F += ["end L20b", ""]
    return "\n".join(F)


npx = 0
VARS = lambda n: [("?", None)] * n


def shape(stack, keep):
    """The stack of a cut with only the literals at the places `keep`; the others become variables."""
    return [(t, v) if (v is not None and i in keep) else ("?", None) for i, (t, v) in enumerate(stack)]


def show(st):
    return [lit(v) if v is not None else "?" for _, v in st]


# The refill of the challenge (port of L5f's RF pieces, places +309, entry 22478, exit 22358).
SH = lambda pc: pc + 309
DECR = dict(MAIN)
DECR[58931] = True
p_ = Piece("masterR", 59379, after_filter(at[59897]), "", abstract=True)
p_.advance(DECR, 59042)
assert p_.end is None and p_.pc == 59042
st_rf = list(p_.st)
# c̃ has 32 bytes: the padded block has two words to XOR (offsets 0 and 32), as in DFQ44X2 (DFQ87G3: three).
DRF = {60110: False, 59634: False, 60138: True, 60790: [False, True], 60880: False, 60164: True, 60335: False,
       60407: [True, True, True, False], 60534: [False, True, True]}
CUTRF = ([60882, 60708, 60882, 60708, 60882, 60359, 60365, 60400, 60400, 60400, 60400] +
         [60882, 60475] * 5 + [60365, 60400])
if "--explore-x" in sys.argv:
    print("22478", show(st_rf), len(st_rf))
    prf = Piece("masterRf", 59042, shape(st_rf, set()), "", abstract=True)
    for c_ in CUTRF:
        prf.advance(DRF, c_)
        print(c_, prf.pc, prf.end, show(prf.st)[:24], len(prf.st))
        if prf.end is not None or prf.pc != c_:
            break
    q_ = Piece("masterD", 60400, shape(prf.st, {3}), "", abstract=True)
    q_.advance({60407: False, 60418: True}, 58932)
    print(58932, q_.pc, show(q_.st)[:24], len(q_.st))
    sys.exit(0)


prf = Piece("masterRf", 59042, shape(st_rf, set()), "", abstract=True)
seqrf = []
for c_ in CUTRF:
    prf.advance(DRF, c_)
    assert prf.end is None and prf.pc == c_, (c_, prf.pc)
    seqrf.append(list(prf.st))
def gen(stack):
    """The stack of a cut of the challenge stage with the word 0xfdb52ce7 of `verify(bytes,bytes32,bytes)` as a
    variable and nothing below it, so that the piece also serves `verify(bytes,bytes,bytes,bytes)`."""
    k = [v for _, v in stack].index(0xfdb52ce7)
    return list(stack[:k]) + [("?", None)]


RF = [
    ("pStAG", 58848, gen(at[58848]), MAIN, 59690,
     "The challenge stage (L5k's pStA with the word below the helper as a variable): the call of the helper "
     "on the 32 bytes of c̃, the guard of 64 bytes, the masks and the word of signs, to the first filter."),
    ("pStBG", 59233, gen(after_filter(at[59690])), MAIN, 59897,
     "After the first filter (L5k's pStB, generic below the helper)."),
    ("pStCG", 59379, gen(after_filter(at[59897])), MAIN, TAIL,
     "After the second filter (L5k's pStC, generic below the helper): to the jump into the tail."),
    ("pStR", 59379, gen(after_filter(at[59897])), DECR, 59042,
     "After the second filter, when the cursor lies beyond the place that 39 draws within the candidates leave: "
     "the last two words of the record, the tests, to the entry of the refill."),
    ("pRf0", 59042, VARS(6), {60110: False, 59634: False, 60138: True}, 60882,
     "From the challenge stage into the refill: the length word of the polynomial, the 25 words of the state "
     "taken at the free pointer and cleared, the bytes of c̃ copied above it and padded, to the byte reversal "
     "of the first word of the padded block."),
    ("pRf1", 60708, shape(seqrf[3][:21], {1, 5}), {60790: True, 60880: False, 60164: True, 60335: False}, 60882,
     "The second word of the padded block, the bit of lane 16, the call of the helper on the state, the call of "
     "the helper on c̃ that writes the first 136 bytes of the stream again, the polynomial cleared, to the byte "
     "reversal of the word that ends with the eight sign bytes."),
    ("pRf2", 60359, shape(seqrf[5][:15], {1}), {}, 60365, "The sign register: the reversed sign bytes, shifted by three bits."),
    ("pOuter", 60365, VARS(14), {}, 60400, "The head of the loop on the blocks: the two lanes 1 and q - 1 at 0 and 8."),
    ("pInRej", 60400, VARS(15), {60407: True, 60534: False}, 60400, "A candidate above the index of the draw is skipped."),
    ("pInAcc", 60400, VARS(15), {60407: True, 60534: True, 60602: False}, 60400,
     "A draw that is not the last: the lane of the candidate moves to the lane of the draw and takes the sign."),
    ("pInLast", 60400, VARS(15), {60407: True, 60534: True, 60602: True}, 60400,
     "The last draw: the same, and the cursor moves to the end of the block."),
    ("pInDone", 60400, shape(seqrf[7][:15], {3}), {60407: False, 60418: True}, 58932,
     "The end of a block after the last draw: back to the challenge stage, at the call of the kernel."),
    ("pInMore", 60400, VARS(15), {60407: False, 60418: False, 60880: False}, 60882,
     "The end of a block with draws left: the call of the helper on the state, to the byte reversal of the "
     "four lanes at 13 of the output."),
    ("pSqN", 60475, VARS(15), {60489: False}, 60882,
     "A word of the block is stored, to the byte reversal of the four lanes of the next one."),
    ("pSqZ", 60475, VARS(15), {60489: True}, 60365, "The first word of the block is stored: back to the head of the loop."),
    ("pStPost", 58932, [("2048", 2048), ("?", None), ("0x2cc0", 0x2cc0), ("2048", 2048), ("?", None), ("?", None),
                        ("?", None)], MAIN, TAIL,
     "After the refill: the call of the kernel on the selector word and the 2,048 bytes of the polynomial, the "
     "stores of the terminal, the helper and c̃, and the jump into the tail."),
]
for tag, ret, dst in (("D", 0xebc7, 60359), ("E", 0xec3b, 60475)):
    RF += [(f"pRev{tag}0", 60882, [("?", None), (lit(ret), ret)], {60888: True}, dst,
            "The byte reversal of the word 0 returns 0."),
           (f"pRev{tag}1", 60882, [("?", None), (lit(ret), ret)], {60888: False}, dst,
            "The byte reversal of a word that is not 0: three masked swaps.")]

# The same path for verify(bytes,bytes,bytes,bytes), whose transcript carries a context (port of L5f's).
MAINC = {54: True, 85: True, 58692: True, 59584: True}
atc = scenario(MAINC, [40, 417, 58284, 58635, 58650, 58651, 58848])
REJ_C = [58356, 58400, 58436, 58472, 58508]
CTX = [
    ("pEnterC", 40, atc[40], MAINC, 417,
     "verify with a context, from the entry of the host to the test of the signature length."),
    ("pSetupC", 417, atc[417], MAINC, 58284,
     "verify with a context, length 2,420: the helper code hash, the empty key argument, the context of at most "
     "255 bytes, the transcript and the return words."),
    ("pDecodeC", 58284, atc[58284], MAINC, 58635,
     "verify with a context: the five calls of the forward kernel, all accepted."),
    ("pDirC", 58635, atc[58635], MAINC, 58650,
     "verify with a context: the root key contract read from slot 0, up to the EXTCODESIZE of its code."),
    ("pMuC", 58651, after_ext(atc[58650]), MAINC, 58848,
     "verify with a context: the directory, tr, and the call of the helper for µ."),
    ("pDirBadC", 58651, after_ext(atc[58650]), {58655: True}, None,
     "verify with a context: a root contract whose code size is not 51,898 bytes: the call reverts."),
]
for k, c in enumerate(REJ_C):
    dec = dict(MAINC)
    dec.update({c: True, 58253: True})
    CTX.append((f"pRejectC{k}", 58284, atc[58284], dec, None,
                f"verify with a context: call {k} of the forward kernel returns the rejection word, false is returned."))

# The paths that leave the host early (port of L5f's; the ABI decoder of the arguments is at 21553).
REV = []
B3 = {54: True, 74: True}
B4 = {54: True, 85: True}
TESTS = ["a value is sent", "the calldata is too short for the head", "the offset of {0} is above 2^64 - 1",
         "the length word of {0} is outside the calldata", "the length of {0} is above 2^64 - 1",
         "{0} ends outside the calldata"]


def flips(prefix, base, places, args, what):
    """One piece per test of the ABI decoder that fails, the earlier ones passing."""
    for k, (pc, visit) in enumerate(places):
        dec = dict(base)
        dec[pc] = [False] * visit + [True]
        arg = args[(k - 2) // 4] if k >= 2 else ""
        why = TESTS[k] if k < 2 else TESTS[2 + (k - 2) % 4].format(arg)
        REV.append((f"{prefix}{k}", 40, [("?", None)], dec, None, f"{what}: {why}. The call reverts without data."))


REV += [
    ("pNoSel", 40, [("?", None)], {54: False}, None, "Less than four bytes of calldata: the call reverts without data."),
    ("pUnknown", 40, [("?", None)], {54: True}, None, "A selector that the contract does not have: the call reverts without data."),
    ("pGetter", 40, [("?", None)], {54: True, 106: True}, None,
     "f1600Helper(): the address of the SHAKE helper, an immutable, is returned."),
    ("pGetterV", 40, [("?", None)], {54: True, 106: True, 115: True}, None, "f1600Helper() with a value: the call reverts."),
    ("pGetterS", 40, [("?", None)], {54: True, 106: True, 126: True}, None,
     "f1600Helper() when the calldata size minus four is negative as a signed word: the call reverts."),
    ("pSetKey", 40, [("?", None)], {54: True, 96: True}, None,
     "setKey(bytes) with a well-formed argument: the call reverts with BadKeyLength()."),
]
flips("pSetKeyAbi", {54: True, 96: True}, [(168, 0), (180, 0), (198, 0), (58212, 0), (58230, 0), (58244, 0)],
      ["the argument"], "setKey(bytes)")
flips("pAbi3_", B3, [(562, 0), (574, 0), (592, 0), (58212, 0), (58230, 0), (58244, 0), (626, 0), (58212, 1),
                     (58230, 1), (58244, 1)], ["the key argument", "the signature"], "verify(bytes,bytes32,bytes)")
REV += [
    ("pBadKey3", 650, at[650], {654: True}, None,
     "Length 2,420 and a key argument that is not empty: revert with BadPubKeyBlob()."),
]
flips("pAbi4_", B4, [(258, 0), (270, 0), (288, 0), (58212, 0), (58230, 0), (58244, 0), (322, 0), (58212, 1),
                     (58230, 1), (58244, 1), (356, 0), (58212, 2), (58230, 2), (58244, 2), (392, 0), (58212, 3),
                     (58230, 3), (58244, 3)], ["the key argument", "the message", "the signature", "the context"],
      "verify(bytes,bytes,bytes,bytes)")
REV += [
    ("pLen4", 417, atc[417], {417: True}, None,
     "verify with a context, a signature whose length is not 2,420: revert with InvalidSignatureLength()."),
    ("pBadKey4", 417, atc[417], {421: True}, None,
     "verify with a context, a key argument that is not empty: revert with BadPubKeyBlob()."),
    ("pCtx4", 417, atc[417], {429: True}, None,
     "verify with a context of more than 255 bytes: revert with ContextTooLong()."),
]

# The host sponge on a transcript of exactly 800 bytes: five full blocks, the padded block, two words of output,
# followed on literals only and cut at every entry of the byte reversal (port of L5f's, places +270 and +309).
D8 = dict(MAINC)
D8.update({58692: False, 59634: False, 58723: [False] * 5 + [True], 58749: [False] * 5 + [True]})
CUT8 = [40, 417, 58284, 58635, 58651, 58714]
for blk in range(6):
    CUT8 += [60882, 60708, 60882, 60708, 60882, 60708, 60882, 60708, 60882, 60850] + ([58714] if blk < 5 else [])
CUT8 += [60882, 58818, 60882, 58818, 58848]
seq8 = scenario(D8, CUT8, abstract=True)
assert len(seq8) == len(CUT8)
assert CUT8[5] == 58714 and CUT8[60] == 58714 and CUT8[15] == 60850 and CUT8[70] == 60850
SP = [
    ("pSpInit", 58651, seq8[4], {58692: False, 59634: False}, 58714,
     "A transcript of 800 bytes, after the EXTCODESIZE test: the directory, tr, the 25 words of the state taken at "
     "the free pointer and cleared, to the head of the block loop."),
    ("pBlkFull", 58714, shape(seq8[5], {5}), {58723: False}, 60882,
     "A full block: from the head of the loop to the byte reversal of its first word."),
    ("pBlkLast", 58714, shape(seq8[60], {5}), {58723: True}, 60882,
     "The last block: its bytes are copied above the free pointer, followed by 0x1f, zeros and the bit 0x80 of "
     "byte 135, to the byte reversal of its first word."),
]
for k, j in ((0, 7), (32, 9), (64, 11), (96, 13)):
    SP.append((f"pXor{k}", 60708, shape(seq8[j][:5], {1}), {60790: False}, 60882,
               f"The four lanes of the word at {k} are XORed into the state"
               + (", to the byte reversal of the next word." if k < 96 else
                  ", to the byte reversal of the word at 104, which holds the last lane.")))
SP += [
    ("pBlkNext", 60850, shape(seq8[15], {1, 2, 4, 11}), {60880: False, 58749: False}, 58714,
     "The last lane, the call of the helper on the 800 bytes of the state, and back to the head of the loop."),
    ("pBlkDone", 60850, shape(seq8[70], {1, 2, 4, 11}), {60880: False, 58749: True}, 60882,
     "After the last block: the last lane, the call of the helper, to the byte reversal of the second output word."),
    ("pSq1", 58818, seq8[72], {}, 60882, "The second output word is stored at 2656, to the byte reversal of the first."),
    ("pSq0", 58818, seq8[74], {}, 58848, "The first output word is stored at 2624: the challenge stage is entered."),
]
for tag, ret in (("A", 0xed24), ("B", 0xedb2), ("C", 0xe5c2)):
    SP += [(f"pRev{tag}0", 60882, [("?", None), (lit(ret), ret)], {60888: True}, ret,
            "The byte reversal of the word 0 returns 0."),
           (f"pRev{tag}1", 60882, [("?", None), (lit(ret), ret)], {60888: False}, ret,
            "The byte reversal of a word that is not 0: three masked swaps.")]

sp_text = xpieces(SP, "L20b: the pieces of the path of a transcript of exactly 800 bytes through the sponge of the host\n"
                  "   of DFQ44G3.")
rf_text = xpieces(RF, "L20b: the pieces of the refill of the challenge in the host of DFQ44G3 (`_refillBall`), and of the\n"
                  "   challenge stage around it.", "import L20b.HSp")
ctx_text = xpieces(CTX, "L20b: the pieces of the path of verify(bytes,bytes,bytes,bytes) through the host of DFQ44G3.")
rev_text = xpieces(REV, "L20b: the pieces of the paths that leave the host of DFQ44G3 early: the dispatcher, the getter,\n"
                   "   setKey and every test of both verify functions that fails.")


if "--explore" in sys.argv:
    for c, st in zip(CUTS, seq):
        print(c, [lit(v) if v is not None else "?" for _, v in st][:24], len(st))
    sys.exit(0)

npieces = 0
for name, pc, stack, dec, stop, doc in SCENARIOS:
    piece = Piece(name, pc, stack, doc)
    piece.advance(dec, stop)
    assert (piece.end is None) == (stop is not None), name
    P += piece.emit()
    npieces += 1
P += ["end L20b", ""]
paths_text = "\n".join(P)

Q = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l20b_gen.py from artifacts/DFQ44G3.bin. Do not edit.",
     "   The pieces of the challenge stage of DFQ44G3 (`_prepareChallenge87` and the call of the kernel), cut at",
     "   the two calls of `filterDraws`. -/",
     "import L20b.HPaths", "", "set_option autoImplicit false", "", "namespace L20b",
     "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
     "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
     "readMem grow", ""]
for name, pc, stack, dec, stop, doc in STAGE:
    piece = Piece(name, pc, stack, doc)
    piece.advance(dec, stop)
    assert piece.end is None, name
    Q += piece.emit()
    npieces += 1
Q += ["end L20b", ""]
stage_text = "\n".join(Q)

out = [(FORMAL / "L20b/HCode.lean", code_text), (FORMAL / "L20b/HPaths.lean", paths_text),
       (FORMAL / "L20b/HRf.lean", rf_text), (FORMAL / "L20b/HSp.lean", sp_text), (FORMAL / "L20b/HCtx.lean", ctx_text),
       (FORMAL / "L20b/HRev.lean", rev_text), (FORMAL / "L20b/HStage.lean", stage_text)]
if "--check" in sys.argv:
    for dst, text in out:
        assert dst.read_text() == text, f"{dst.name} is out of date"
    print("host code and paths: match")
else:
    for dst, text in out:
        dst.parent.mkdir(exist_ok=True)
        dst.write_text(text)
    print(f"host: {sum(z - a for _, a, z in REGIONS)} bytes, {count} segments, {len(ONE)} single instructions, "
          f"{npieces} path pieces")
