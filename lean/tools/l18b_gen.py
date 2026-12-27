#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L18b: the Solidity host of DFQ87G3 (ML-DSA-87, Bogota) on the paths of its external functions.

Run from bench/key-specific (KSROOT). This is tools/l5k_host_gen.py (the host of DFQ87X2, L5k + L14c) retargeted
to the runtime of artifacts/DFQ87G3.bin (after its 71-byte constructor). The host of DFQ87G3 is the host of
DFQ87X2 up to jump targets, memory constants (the host memory above 0xd00 lies 0x60 lower: three key contracts
instead of six) and the calls of the SHAKE helper, which is embedded (bytes [870, 18307), L4e's image) and called
by the contract itself with the marker word 0xface6504 in front of its input. Every place of L5k's tables is
mapped to its place in DFQ87G3 (the instructions are aligned one to one outside the helper calls; the map is
the dictionary in the tables below, checked against the bytes by the asserts of the scenarios).

Writes L18b/HCode.lean (regions, segments, `HostCode87G`), L18b/HPaths.lean (the pieces of the path of verify3),
L18b/HStage.lean (the challenge stage), L18b/HRf.lean, HSp.lean, HCtx.lean, HRev.lean (refill, host sponge, the
context entry, the paths that leave the host early), namespace L18b.

EXTCODESIZE (0x3b) is not an instruction of Evm3/Evm4: the pieces stop before it (pc 57428) and resume after
it (57429) with its result as a variable on the stack (L5f/Evm5.lean adds the instruction).

The operands of four PUSH32 are immutables, zero in the artifact and all set to the address of deployment by the
constructor: impl (0), helper (57337), fw (57370) and T (57772).
With --check, compare instead of writing.
"""
import sys
from pathlib import Path

ROOT = Path.cwd()
FORMAL = Path(__file__).resolve().parents[1]
_cr = bytes.fromhex((ROOT / "artifacts/DFQ87G3.bin").read_text().strip())
assert len(_cr) == 59969 and _cr[:3] == bytes([0x60, 0xE0, 0x80])
run = _cr[71:]
assert len(run) == 59898
M256 = 1 << 256
TRACE = [] if "--explore" in sys.argv else None

IMM = {0: "impl", 57337: "helper", 57370: "fw", 57772: "T"}
IMMLT = {"impl": "C.implLt", "helper": "C.helperLt", "fw": "C.fwLt", "T": "C.tLt"}
END = 59844
TAIL = 50815
REGIONS = [("hA", 33, 870), ("hE", 56858, 57337), ("hF", 57403, 57772), ("hN", 57805, 58506), ("hL", 58506, 58914),
           ("hW", 58914, END)]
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
L = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l18b_gen.py from artifacts/DFQ87G3.bin. Do not edit.",
     "   The host of DFQ87G3 on the paths of its external functions: bytes of its regions,",
     "   straight-line segments, and what each segment computes. -/", "import MLDSA.KS.Evm3", "",
     "set_option autoImplicit false", "", "namespace L18b"] + HEAD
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
      f"def hostJD : List Nat := {dests}", "", "end L18b", ""]
code_text = "\n".join(L)

# --------------------------------------------------------------- Paths.lean
P = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l18b_gen.py from artifacts/DFQ87G3.bin. Do not edit.",
     "   The pieces of the path of verify(bytes,bytes32,bytes)",
     "   through the host of DFQ87G3. -/",
     "import MLDSA.KS.Evm4", "import L18b.HCode", "", "set_option autoImplicit false", "", "namespace L18b",
     "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
     "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
     "readMem grow", "",
     "/-- The code of the host of DFQ87G3 on the paths of its external functions: the regions, the four PUSH32",
     "    whose operands are written at deployment (`impl` at 0, `helper` at 57337, `fw` at 57370, `T` at 57772: all",
     "    four are the address of deployment) and the jump destinations (with the entry of the tail at 50815). -/",
     "structure HostCode87G (E : Env3) (impl helper fw T : Nat) : Prop where",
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
                 f"theorem {self.name} (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T)"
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
# The path of a signature of 4,627 bytes up to the jump into the tail at TAIL. The root key contract is
# tested with EXTCODESIZE at 22112: the pieces stop before it and resume after it. The two filters of the
# challenge stage (entries 23108 and 23315, return block 23309) are left to L5k/Loop87.lean: the master
# scenario leaves them at once.
MAIN = {39: True, 54: True, 74: True, 57470: True, 58400: True, 57694: True, 58588: True, 58795: True}
CUTS = [40, 650, 56953, 57413, 57428, 57429, 57626, 58506, 58021, 58713, 58153, TAIL]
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
     "A signature whose length is not 4,627: the failure word is returned."),
    ("pSetup", 650, at[650], MAIN, 56953,
     "Length 4,627: the helper code hash, the empty key argument, the transcript header and the return words."),
    ("pDecode", 56953, at[56953], MAIN, 57413,
     "The eight calls of the forward kernel (hints, then the seven polynomials of the response), all accepted."),
    ("pDir", 57413, at[57413], MAIN, 57428,
     "The root key contract read from slot 0, up to the EXTCODESIZE of its code."),
    ("pMu", 57429, after_ext(at[57428]), MAIN, 57626,
     "A root contract of 23,842 bytes: the directory, tr, and the call of the helper for µ."),
    ("pDirBad", 57429, after_ext(at[57428]), {57433: True}, None,
     "A root contract whose code size is not 23,842 bytes: the call reverts."),
]
REJ = [57027, 57071, 57107, 57143, 57179, 57215, 57251, 57287]
for k, c in enumerate(REJ):
    dec = dict(MAIN)
    dec.update({c: True, 56922: True})
    SCENARIOS.append((f"pReject{k}", 56953, at[56953], dec, None,
                      f"Call {k} of the forward kernel returns the 32-byte rejection word: the failure word is returned."))
STAGE = [
    ("pStA", 57626, at[57626], MAIN, 58506,
     "The challenge stage: the call of the helper on the 64 bytes of c̃, the guard of 64 bytes, the masks and "
     "the word of signs, to the entry of the first filter."),
    ("pStB", 58021, after_filter(at[58506]), MAIN, 58713,
     "After the first filter: the first two words of the record, to the entry of the second filter."),
    ("pStC", 58153, after_filter(at[58713]), MAIN, TAIL,
     "After the second filter: the last two words of the record, the tests, the call of the kernel on the "
     "record, the stores of the terminal, the helper and c̃, and the jump into the tail."),
]

def xpieces(specs, header, imports="import L18b.HPaths"):
    """The text of a file of pieces that take both HostCode87 and HostCode87X."""
    F = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l18b_gen.py from artifacts/DFQ87G3.bin. Do not edit.",
         f"   {header} -/", imports, "", "set_option autoImplicit false", "",
         "namespace L18b", "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
         "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
         "readMem grow", ""]
    global npx
    for name, pc, stack, dec, stop, doc in specs:
        piece = Piece(name, pc, stack, doc)
        piece.advance(dec, stop)
        assert (piece.end is None) == (stop is not None), name
        F += piece.emit()
        npx += 1
    F += ["end L18b", ""]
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
DECR[57709] = True
p_ = Piece("masterR", 58153, after_filter(at[58713]), "", abstract=True)
p_.advance(DECR, 57830)
assert p_.end is None and p_.pc == 57830
st_rf = list(p_.st)
# c̃ has 64 bytes: the padded block has three words to XOR (offsets 0, 32, 64) where DFQ44X2 has two.
DRF = {58926: False, 58450: False, 58954: True, 59606: [False, False, True], 59696: False, 58980: True, 59151: False,
       59223: [True, True, True, False], 59350: [False, True, True]}
CUTRF = ([59698, 59524, 59698, 59524, 59698, 59524, 59698, 59175, 59181, 59216, 59216, 59216, 59216] +
         [59698, 59291] * 5 + [59181, 59216])
if "--explore-x" in sys.argv:
    print("22478", show(st_rf), len(st_rf))
    prf = Piece("masterRf", 57830, shape(st_rf, set()), "", abstract=True)
    for c_ in CUTRF:
        prf.advance(DRF, c_)
        print(c_, prf.pc, prf.end, show(prf.st)[:24], len(prf.st))
        if prf.end is not None or prf.pc != c_:
            break
    q_ = Piece("masterD", 59216, shape(prf.st, {3}), "", abstract=True)
    q_.advance({59223: False, 59234: True}, 57710)
    print(57710, q_.pc, show(q_.st)[:24], len(q_.st))
    sys.exit(0)


prf = Piece("masterRf", 57830, shape(st_rf, set()), "", abstract=True)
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
    ("pStAG", 57626, gen(at[57626]), MAIN, 58506,
     "The challenge stage (L5k's pStA with the word below the helper as a variable): the call of the helper "
     "on the 64 bytes of c̃, the guard of 64 bytes, the masks and the word of signs, to the first filter."),
    ("pStBG", 58021, gen(after_filter(at[58506])), MAIN, 58713,
     "After the first filter (L5k's pStB, generic below the helper)."),
    ("pStCG", 58153, gen(after_filter(at[58713])), MAIN, TAIL,
     "After the second filter (L5k's pStC, generic below the helper): to the jump into the tail."),
    ("pStR", 58153, gen(after_filter(at[58713])), DECR, 57830,
     "After the second filter, when the cursor lies beyond the place that 60 draws within the candidates leave: "
     "the last two words of the record, the tests, to the entry of the refill."),
    ("pRf0", 57830, VARS(6), {58926: False, 58450: False, 58954: True}, 59698,
     "From the challenge stage into the refill: the length word of the polynomial, the 25 words of the state "
     "taken at the free pointer and cleared, the bytes of c̃ copied above it and padded, to the byte reversal "
     "of the first word of the padded block."),
    ("pRf1", 59524, shape(seqrf[5][:21], {1, 5}), {59606: True, 59696: False, 58980: True, 59151: False}, 59698,
     "The third word of the padded block, the bit of lane 16, the call of the helper on the state, the call of "
     "the helper on c̃ that writes the first 136 bytes of the stream again, the polynomial cleared, to the byte "
     "reversal of the word that ends with the eight sign bytes."),
    ("pRf2", 59175, shape(seqrf[7][:15], {1}), {}, 59181, "The sign register: the reversed sign bytes, shifted by three bits."),
    ("pOuter", 59181, VARS(14), {}, 59216, "The head of the loop on the blocks: the two lanes 1 and q - 1 at 0 and 8."),
    ("pInRej", 59216, VARS(15), {59223: True, 59350: False}, 59216, "A candidate above the index of the draw is skipped."),
    ("pInAcc", 59216, VARS(15), {59223: True, 59350: True, 59418: False}, 59216,
     "A draw that is not the last: the lane of the candidate moves to the lane of the draw and takes the sign."),
    ("pInLast", 59216, VARS(15), {59223: True, 59350: True, 59418: True}, 59216,
     "The last draw: the same, and the cursor moves to the end of the block."),
    ("pInDone", 59216, shape(seqrf[9][:15], {3}), {59223: False, 59234: True}, 57710,
     "The end of a block after the last draw: back to the challenge stage, at the call of the kernel."),
    ("pInMore", 59216, VARS(15), {59223: False, 59234: False, 59696: False}, 59698,
     "The end of a block with draws left: the call of the helper on the state, to the byte reversal of the "
     "four lanes at 13 of the output."),
    ("pSqN", 59291, VARS(15), {59305: False}, 59698,
     "A word of the block is stored, to the byte reversal of the four lanes of the next one."),
    ("pSqZ", 59291, VARS(15), {59305: True}, 59181, "The first word of the block is stored: back to the head of the loop."),
    ("pStPost", 57710, [("2048", 2048), ("?", None), ("0x4600", 0x4600), ("2048", 2048), ("?", None), ("?", None),
                        ("?", None)], MAIN, TAIL,
     "After the refill: the call of the kernel on the selector word and the 2,048 bytes of the polynomial, the "
     "stores of the terminal, the helper and c̃, and the jump into the tail."),
]
for tag, ret, dst in (("D", 0xe727, 59175), ("E", 0xe79b, 59291)):
    RF += [(f"pRev{tag}0", 59698, [("?", None), (lit(ret), ret)], {59704: True}, dst,
            "The byte reversal of the word 0 returns 0."),
           (f"pRev{tag}1", 59698, [("?", None), (lit(ret), ret)], {59704: False}, dst,
            "The byte reversal of a word that is not 0: three masked swaps.")]

# The same path for verify(bytes,bytes,bytes,bytes), whose transcript carries a context (port of L5f's).
MAINC = {54: True, 85: True, 57470: True, 58400: True}
atc = scenario(MAINC, [40, 417, 56953, 57413, 57428, 57429, 57626])
REJ_C = [57027, 57071, 57107, 57143, 57179, 57215, 57251, 57287]
CTX = [
    ("pEnterC", 40, atc[40], MAINC, 417,
     "verify with a context, from the entry of the host to the test of the signature length."),
    ("pSetupC", 417, atc[417], MAINC, 56953,
     "verify with a context, length 4,627: the helper code hash, the empty key argument, the context of at most "
     "255 bytes, the transcript and the return words."),
    ("pDecodeC", 56953, atc[56953], MAINC, 57413,
     "verify with a context: the eight calls of the forward kernel, all accepted."),
    ("pDirC", 57413, atc[57413], MAINC, 57428,
     "verify with a context: the root key contract read from slot 0, up to the EXTCODESIZE of its code."),
    ("pMuC", 57429, after_ext(atc[57428]), MAINC, 57626,
     "verify with a context: the directory, tr, and the call of the helper for µ."),
    ("pDirBadC", 57429, after_ext(atc[57428]), {57433: True}, None,
     "verify with a context: a root contract whose code size is not 23,842 bytes: the call reverts."),
]
for k, c in enumerate(REJ_C):
    dec = dict(MAINC)
    dec.update({c: True, 56922: True})
    CTX.append((f"pRejectC{k}", 56953, atc[56953], dec, None,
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
flips("pSetKeyAbi", {54: True, 96: True}, [(168, 0), (180, 0), (198, 0), (56881, 0), (56899, 0), (56913, 0)],
      ["the argument"], "setKey(bytes)")
flips("pAbi3_", B3, [(562, 0), (574, 0), (592, 0), (56881, 0), (56899, 0), (56913, 0), (626, 0), (56881, 1),
                     (56899, 1), (56913, 1)], ["the key argument", "the signature"], "verify(bytes,bytes32,bytes)")
REV += [
    ("pBadKey3", 650, at[650], {654: True}, None,
     "Length 4,627 and a key argument that is not empty: revert with BadPubKeyBlob()."),
]
flips("pAbi4_", B4, [(258, 0), (270, 0), (288, 0), (56881, 0), (56899, 0), (56913, 0), (322, 0), (56881, 1),
                     (56899, 1), (56913, 1), (356, 0), (56881, 2), (56899, 2), (56913, 2), (392, 0), (56881, 3),
                     (56899, 3), (56913, 3)], ["the key argument", "the message", "the signature", "the context"],
      "verify(bytes,bytes,bytes,bytes)")
REV += [
    ("pLen4", 417, atc[417], {417: True}, None,
     "verify with a context, a signature whose length is not 4,627: revert with InvalidSignatureLength()."),
    ("pBadKey4", 417, atc[417], {421: True}, None,
     "verify with a context, a key argument that is not empty: revert with BadPubKeyBlob()."),
    ("pCtx4", 417, atc[417], {429: True}, None,
     "verify with a context of more than 255 bytes: revert with ContextTooLong()."),
]

# The host sponge on a transcript of exactly 800 bytes: five full blocks, the padded block, two words of output,
# followed on literals only and cut at every entry of the byte reversal (port of L5f's, places +270 and +309).
D8 = dict(MAINC)
D8.update({57470: False, 58450: False, 57501: [False] * 5 + [True], 57527: [False] * 5 + [True]})
CUT8 = [40, 417, 56953, 57413, 57429, 57492]
for blk in range(6):
    CUT8 += [59698, 59524, 59698, 59524, 59698, 59524, 59698, 59524, 59698, 59666] + ([57492] if blk < 5 else [])
CUT8 += [59698, 57596, 59698, 57596, 57626]
seq8 = scenario(D8, CUT8, abstract=True)
assert len(seq8) == len(CUT8)
assert CUT8[5] == 57492 and CUT8[60] == 57492 and CUT8[15] == 59666 and CUT8[70] == 59666
SP = [
    ("pSpInit", 57429, seq8[4], {57470: False, 58450: False}, 57492,
     "A transcript of 800 bytes, after the EXTCODESIZE test: the directory, tr, the 25 words of the state taken at "
     "the free pointer and cleared, to the head of the block loop."),
    ("pBlkFull", 57492, shape(seq8[5], {5}), {57501: False}, 59698,
     "A full block: from the head of the loop to the byte reversal of its first word."),
    ("pBlkLast", 57492, shape(seq8[60], {5}), {57501: True}, 59698,
     "The last block: its bytes are copied above the free pointer, followed by 0x1f, zeros and the bit 0x80 of "
     "byte 135, to the byte reversal of its first word."),
]
for k, j in ((0, 7), (32, 9), (64, 11), (96, 13)):
    SP.append((f"pXor{k}", 59524, shape(seq8[j][:5], {1}), {59606: False}, 59698,
               f"The four lanes of the word at {k} are XORed into the state"
               + (", to the byte reversal of the next word." if k < 96 else
                  ", to the byte reversal of the word at 104, which holds the last lane.")))
SP += [
    ("pBlkNext", 59666, shape(seq8[15], {1, 2, 4, 11}), {59696: False, 57527: False}, 57492,
     "The last lane, the call of the helper on the 800 bytes of the state, and back to the head of the loop."),
    ("pBlkDone", 59666, shape(seq8[70], {1, 2, 4, 11}), {59696: False, 57527: True}, 59698,
     "After the last block: the last lane, the call of the helper, to the byte reversal of the second output word."),
    ("pSq1", 57596, seq8[72], {}, 59698, "The second output word is stored at 2656, to the byte reversal of the first."),
    ("pSq0", 57596, seq8[74], {}, 57626, "The first output word is stored at 2624: the challenge stage is entered."),
]
for tag, ret in (("A", 0xe884), ("B", 0xe912), ("C", 0xe0fc)):
    SP += [(f"pRev{tag}0", 59698, [("?", None), (lit(ret), ret)], {59704: True}, ret,
            "The byte reversal of the word 0 returns 0."),
           (f"pRev{tag}1", 59698, [("?", None), (lit(ret), ret)], {59704: False}, ret,
            "The byte reversal of a word that is not 0: three masked swaps.")]

sp_text = xpieces(SP, "L18b: the pieces of the path of a transcript of exactly 800 bytes through the sponge of the host\n"
                  "   of DFQ87G3.")
rf_text = xpieces(RF, "L18b: the pieces of the refill of the challenge in the host of DFQ87G3 (`_refillBall`), and of the\n"
                  "   challenge stage around it.", "import L18b.HSp")
ctx_text = xpieces(CTX, "L18b: the pieces of the path of verify(bytes,bytes,bytes,bytes) through the host of DFQ87G3.")
rev_text = xpieces(REV, "L18b: the pieces of the paths that leave the host of DFQ87G3 early: the dispatcher, the getter,\n"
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
P += ["end L18b", ""]
paths_text = "\n".join(P)

Q = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l18b_gen.py from artifacts/DFQ87G3.bin. Do not edit.",
     "   The pieces of the challenge stage of DFQ87G3 (`_prepareChallenge87` and the call of the kernel), cut at",
     "   the two calls of `filterDraws`. -/",
     "import L18b.HPaths", "", "set_option autoImplicit false", "", "namespace L18b",
     "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
     "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
     "readMem grow", ""]
for name, pc, stack, dec, stop, doc in STAGE:
    piece = Piece(name, pc, stack, doc)
    piece.advance(dec, stop)
    assert piece.end is None, name
    Q += piece.emit()
    npieces += 1
Q += ["end L18b", ""]
stage_text = "\n".join(Q)

out = [(FORMAL / "L18b/HCode.lean", code_text), (FORMAL / "L18b/HPaths.lean", paths_text),
       (FORMAL / "L18b/HRf.lean", rf_text), (FORMAL / "L18b/HSp.lean", sp_text), (FORMAL / "L18b/HCtx.lean", ctx_text),
       (FORMAL / "L18b/HRev.lean", rev_text), (FORMAL / "L18b/HStage.lean", stage_text)]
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
