# SPDX-License-Identifier: MIT
"""L16d: the Solidity host of DFS44G3 / DFS44G3C on the paths of its two `verify` functions (imported by
tools/l16d_gen.py). Port of tools/ks_hostg3_gen.py (the host of DFQ65G3, same tail/host.py family) to the runtime
of DFS44G3: regions, immutables (the address of deployment at 0, the SHAKE helper at 48626, the forward kernel
(hint parser) at 48663: all three are the address of deployment) and the two PUSH2 that differ in DFS44G3C (the
size of the key contract at 48712: 53110 or 47723, the offset of its directory at 48722: 53046 or 47659), which are
parameters of the code (`ksz`, `kof`) so that one set of pieces serves both forms.

Segments and single instructions as in ks_hostg3_gen.py: for each straight-line segment `k<pc>` states that its
assembly is the slice of the region (`decide +kernel`) and `r<pc>` what it computes (`rfl`); each piece of a path
chains them (`Run` / `RunEnd` of Evm4); its hypotheses are the conditions of the JUMPI taken or not, the results of
the calls and the bounds of RETURNDATACOPY."""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parent
run = bytes.fromhex((FORMAL / 'tests/deploy/DFS44G3.bin').read_text().strip())[68:]
runC = bytes.fromhex((FORMAL / 'tests/deploy/DFS44G3C.bin').read_text().strip())[68:]
M256 = 1 << 256
END = 51037
IMM = {0: "impl", 48626: "helper", 48663: "fw"}
IMM2 = {48712: "ksz", 48722: "kof"}
IMMLT = {"impl": "C.implLt", "helper": "C.helperLt", "fw": "C.fwLt"}
REGIONS = [("hA", 33, 861), ("hE", 48416, 48626), ("hF", 48659, 48663), ("hG", 48696, 48712), ("hH", 48715, 48722),
           ("hN", 48725, END)]
SINGLE = {0x5B, 0x56, 0x57, 0xFA, 0x3D, 0x3E, 0xFD, 0xFE, 0xF3, 0x53, 0x3B}
for p in IMM:
    assert run[p] == 0x7F and not any(run[p + 1:p + 33]), p
assert run[48712] == 0x61 and run[48722] == 0x61
assert int.from_bytes(run[48713:48715], 'big') == 53110 and int.from_bytes(run[48723:48725], 'big') == 53046
assert int.from_bytes(runC[48713:48715], 'big') == 47723 and int.from_bytes(runC[48723:48725], 'big') == 47659
for _, a, z in REGIONS:
    assert run[a:z] == runC[a:z]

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



# ---------------------------------------------------------------- HCode.lean
HEAD = ["open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3", "",
        "/- Without this the check of a result unfolds the word operations on symbolic operands. -/",
        "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
        "readMem grow", ""]
SEG = {}      # pc -> (region, base, offset, size, nvar, instructions)
ONE = {}      # pc -> (region, base, offset, opcode)
L = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l16d_gen.py (tools/l16d_host.py) from tests/deploy/DFS44G3.bin. Do not edit.",
     "   The Solidity host of DFS44G3 / DFS44G3C (the same bytes in these regions): bytes of its regions,",
     "   straight-line segments, and what each segment computes. -/", "import MLDSA.KS.Evm3", "",
     "set_option autoImplicit false", "", "namespace L16d.H"] + HEAD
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
      f"def hostJD : List Nat := {dests}", "", "end L16d.H", ""]
code_text = "\n".join(L)

# extra jump destinations outside the regions: the tail
EXTRA_JD = {19049: "C.jtail"}
P = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l16d_gen.py (tools/l16d_host.py) from tests/deploy/DFS44G3.bin. Do not edit.",
     "   The pieces of the paths of verify(bytes,bytes32,bytes) and of verify(bytes,bytes,bytes,bytes)",
     "   through the host of DFS44G3 / DFS44G3C. -/",
     "import MLDSA.KS.Evm4", "import L16d.HCode", "import L16d.Infra", "", "set_option autoImplicit false", "",
     "namespace L16d.H",
     "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L16d", "",
     "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
     "readMem grow", "",
     "/-- The code of the host on the paths of its external functions: the regions, the three PUSH32 whose",
     "    operands are written at deployment (`impl` at 0, `helper` at 48626, `fw` at 48663), the two PUSH2 that",
     "    differ between DFS44G3 and DFS44G3C (`ksz`, `kof`) and the jump destinations. -/",
     "structure HCode (E : Env3) (impl helper fw ksz kof : Nat) : Prop where",
     "  implLt : impl < 2^256", "  helperLt : helper < 2^256", "  fwLt : fw < 2^256", "  kszLt : ksz < 2^16",
     "  kofLt : kof < 2^16"]
for p, nm in IMM.items():
    P.append(f"  i{p} : CodeAt E.toEnv.code {p} ((assemble [Op.push 32 {nm}]).map UInt8.toNat)")
for p, nm in IMM2.items():
    P.append(f"  w{p} : CodeAt E.toEnv.code {p} ((assemble [Op.push 2 {nm}]).map UInt8.toNat)")
for name, a, z in REGIONS:
    P.append(f"  {name[1:].lower()} : CodeAt E.toEnv.code {a} {name}")
P += ["  jd : ∀ p, p ∈ hostJD → E.toEnv.jd p = true"]
for d, f in EXTRA_JD.items():
    P.append(f"  {f[2:]} : E.toEnv.jd {d} = true")
P.append("")


def jd_fact(d):
    if d in EXTRA_JD:
        return EXTRA_JD[d]
    assert d in dests, d
    return f"(C.jd {d} (by decide))"


def byte_fact(pc, o):
    name, base, off, op = ONE[pc]
    assert op == o, (pc, hex(op), hex(o))
    return f"(byteAt E {base} {name} C.{name[1:].lower()} {off} {o} {pc} (b{name[1:]} ({off}, {o}) (by decide)) rfl)"


class Piece:
    """One piece of a path, from a stack of variables and literals to a cut or to RETURN."""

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
            if getattr(self, 'tracer', None):
                self.tracer(self)
            first = False
            pc = self.pc
            if pc in IMM2:
                nm = IMM2[pc]
                self.steps.append(f"run_trans s (run_imm2 E {pc} {pc + 3} rfl {nm} C.{nm}Lt _ _ _ _ C.w{pc})")
                self.st.insert(0, (nm, None))
                self.pc += 3
            elif pc in IMM:
                nm = IMM[pc]
                self.steps.append(f"run_trans s (run_imm E {pc} {pc + 33} rfl {nm} {IMMLT[nm]} _ _ _ _ C.i{pc})")
                self.st.insert(0, (nm, None))
                self.pc += 33
            elif pc in SEG:
                name, base, off, size, nvar, ins = SEG[pc]
                assert len(self.st) >= nvar, (pc, len(self.st), nvar)
                self.st, self.mem = execute(ins, self.st, self.mem)
                holes = " ".join(["_"] * (nvar + 2))
                self.steps.append(f"run_trans s (run_seg E {base} {name} C.{name[1:].lower()} {off} s{pc} {size} k{pc} "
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
                    # EXTCODESIZE: the pieces stop before it (its result is a variable of the next piece)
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
                 f"theorem {self.name} (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof){vs}"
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
        at[c] = list(p.st)
        seq.append(list(p.st))
    return seq if abstract else at



def explore(decisions, start=0, stack=(), stop=None):
    """Print the JUMPIs, calls and jumps of a path (for choosing the decisions)."""
    p = Piece("master", start, list(stack), "", True)
    cnt = [0]

    def tr(q):
        cnt[0] += 1
        if cnt[0] > 20000:
            raise SystemExit('too long')
        pc = q.pc
        o = run[pc]
        if pc in ONE:
            if o == 0x57:
                c = q.st[1]
                print('JUMPI', pc, '->', q.st[0][1], 'cond', c[0][:150], c[1], 'TAKE' if decisions.get(pc) else '')
            elif o == 0x56:
                print('JUMP', pc, '->', q.st[0][1])
            elif o == 0xfa:
                print('CALL', pc, [x[0][:70] for x in q.st[:6]])
            elif o in (0xf3, 0xfd):
                print('END', pc, hex(o))
            elif o == 0x3b:
                print('EXTCODESIZE', pc)
    p.tracer = tr
    try:
        p.advance(decisions, stop)
    except BaseException as e:
        print('STOPPED', p.pc, repr(e)[:200])
    return p


if __name__ == '__main__' and '--explore' in sys.argv:
    import ast
    dec = ast.literal_eval(sys.argv[sys.argv.index('--explore') + 1])
    explore(dec)
    sys.exit(0)


def scenario(decisions, cuts, abstract=False):
    """Follow the path from the first byte; return the stack (terms and values) at each cut."""
    p = Piece("master", 0, [], "", abstract)
    at, seq = {}, []
    for c in cuts:
        p.advance(decisions, c)
        if p.end:
            break
        at[c] = list(p.st)
        seq.append(list(p.st))
    return seq if abstract else at


VARS = lambda n: [("?", None)] * n


def shape(stack, keep):
    """The stack of a cut with only the literals at the places `keep`; the others become variables."""
    return [(t, v) if (v is not None and i in keep) else ("?", None) for i, (t, v) in enumerate(stack)]


# The path of a signature of 2,420 bytes, verify(bytes,bytes32,bytes), up to the challenge stage (48910).
MAIN = {39: True, 54: True, 74: True, 48577: False, 48721: False, 48758: True, 49583: True}
at = scenario(MAIN, [40, 650, 48511, 48701, 48716])
at[48717] = [("?", None)] + at[48716][1:]
p_ = Piece("master", 48717, at[48717], "", False)
p_.advance(MAIN, 48910)
at[48910] = list(p_.st)
if __name__ == '__main__' and '--cuts' in sys.argv:
    for c, st in at.items():
        print(c, len(st), [t[:50] for t, _ in st])
    sys.exit(0)

SCENARIOS = [
    ("pHeadSelf", 0, [], {39: True}, 40,
     "A call at the address of deployment whose selector is not a marker of the kernels and is at least 256: the host is entered."),
    ("pHeadOther", 0, [], {39: False}, 40,
     "A frame at another address (a DELEGATECALL from a proxy): the host is entered."),
    ("pEnter", 40, at[40], MAIN, 650,
     "From the entry of the host to the test of the signature length: selector, ABI decoding of verify(bytes,bytes32,bytes)."),
    ("pLength", 650, at[650], {650: True}, None,
     "A signature whose length is not 2,420: the failure word is returned."),
    ("pSetup", 650, at[650], MAIN, 48511,
     "Length 2,420 and an empty key argument: the transcript header (tr slot, mode, length 32, the message), the return words, to the decoder."),
    ("pDecode", 48511, at[48511], MAIN, 48701,
     "The call of the hint parser (marker 0xface6501, 116 bytes) returns 128 bytes: the four responses are copied once, c̃ is copied, to the root check."),
    ("pReject", 48511, at[48511], {48577: True, 48480: True, 48508: False}, None,
     "The hint parser returns the 32-byte word 1 (hints rejected): the failure word is returned."),
    ("pMu0", 48701, at[48701], MAIN, 48716, "slot 0, to the EXTCODESIZE of the root key contract."),
    ("pMu1", 48717, at[48717], MAIN, 48910,
     "The size of the root key contract is ksz: its directory (tr) is copied in front of the transcript, which is not 800 bytes long, and the helper is called for µ."),
    ("pMuBad", 48717, at[48717], {48721: True}, None,
     "The code size of the root key contract is not ksz: revert."),
]

DST = dict(MAIN)
DST.update({48984: True, 49770: True, 49977: True})
_q = Piece("master", 48910, at[48910], "", True)
seqst = {}
for c_ in [49692, 49889, 49144, 49899, 49889, 49335]:
    _q.advance(DST, c_)
    seqst.setdefault(c_, list(_q.st))
SCENARIOS += [
    ("pSt0", 48910, at[48910], {48984: True}, 49692,
     "The challenge stage: SHAKE256 of c̃ by the helper (marker 0xface6504, 64 bytes; 136 bytes out at slot + 1848), the guard, the word of signs, to the head of the first filter."),
    ("pStFail", 48910, at[48910], {48984: False, 48991: True}, None,
     "The call of the helper on c̃ fails: revert with HelperCallFailed()."),
    ("pStA", 49144, shape(seqst[49144], {2, 3, 4, 6, 7, 9, 10, 13}), {}, 49899,
     "After the first filter: the record of 24 draws and their signs, to the head of the second filter."),
    ("pStB", 49335, shape(seqst[49335], {3, 4, 6, 7, 10}), {48995: False}, 19049,
     "After the second filter: the record of 15 draws and their signs; no refill: the size 128, the helper, the first word of the signature, to the tail."),
    ("pStRf", 49335, shape(seqst[49335], {3, 4, 6, 7, 10}), {48995: True}, 49016,
     "After the second filter, more than 128 candidates were needed: to the refill."),
]


def files(rts=None):
    out = {"HCode.lean": code_text}
    PP = list(P)
    for name, pc, stack, dec, stop, doc in SCENARIOS:
        piece = Piece(name, pc, stack, doc)
        piece.advance(dec, stop)
        assert (piece.end is None) == (stop is not None), name
        PP += piece.emit()
    PP += ["end L16d.H", ""]
    out["HPaths.lean"] = "\n".join(PP)
    return out

if __name__ == '__main__' and '--stage' in sys.argv:
    DST = dict(MAIN)
    DST.update({48984: True, 49770: True, 49977: True})
    q = Piece("master", 48910, at[48910], "", False)
    for c_ in [49692]:
        q.advance(DST, c_)
        print(c_, len(q.st), [t[:60] for t, _ in q.st])
    q.abstract = True
    for c_ in [49889, 49144, 49899, 49889, 49335, 48985]:
        q.advance(DST, c_)
        print(c_, len(q.st), [(t[:20], v) for t, v in q.st])
    sys.exit(0)
