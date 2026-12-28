#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""The Solidity host of DFQ44X2 (ML-DSA-44) on the paths of its two `verify` functions (L5f).

Run from bench/key-specific. This is tools/ks_host_gen.py retargeted to the runtime of
artifacts/DFQ44X2.bin (offset 6338). The two hosts come from the same Solidity (tail/DFQ44X2.sol versus
tail/DFQ65X2.sol): the dispatcher and the ABI decoder are identical up to jump targets; the differences are
the signature length 2420, five kernel calls (hints, four polynomials of 582 bytes), the EXTCODESIZE test of
the root key contract (18026 bytes), a directory of 128 bytes, a c̃ of 32 bytes and the challenge stage
(39 draws). Writes L5f/H44{Code,Paths,PathsRev,PathsSp,PathsRf}.lean (namespace MLDSA.KS.H44).

EXTCODESIZE (0x3b) is not an instruction of Evm3/Evm4: the pieces stop before it (pc 21842) and resume after
it (21843) with its result as a variable on the stack; L5f/Evm5.lean adds the instruction.

The operands of eight PUSH32 are immutables, zero in the artifact: the address of deployment (0), the
helper (152, 481, 799, 21785), the hash of its code (448, 766) and the forward kernel (21751). The places
are those that the constructor writes (its MSTOREs at runtime offsets 0x1, 0x99, 0x1c1, 0x1e2, 0x2ff, 0x320,
0x54f8, 0x551a and 0x5683, the last one being the terminal). The terminal (22146) is in the challenge stage (L5f/Rec44Code).
With --check, compare instead of writing.
"""
import sys
from pathlib import Path

ROOT = Path.cwd()
FORMAL = Path(__file__).resolve().parents[1]
run = bytes.fromhex((ROOT / "artifacts/DFQ44X2.bin").read_text().strip())[6338:]
M256 = 1 << 256

IMM = {0: "impl", 152: "helper", 448: "hash", 481: "helper", 766: "hash", 799: "helper", 21751: "fw", 21785: "helper"}
IMMLT = {"impl": "C.implLt", "helper": "C.helperLt", "hash": "C.hashLt", "fw": "C.fwLt"}
REGIONS = [("hA", 33, 85), ("hK", 85, 152), ("hL", 185, 283), ("hH", 283, 448), ("hI", 514, 515),
           ("hJ", 515, 593), ("hM", 593, 672), ("hB", 672, 766), ("hC", 832, 833), ("hD", 833, 1009),
           ("hE", 21381, 21751), ("hT", 21784, 21785), ("hF", 21818, 21885), ("hN", 21885, 22040),
           ("hO", 22632, 22668), ("hG", 22668, 22715), ("hP", 22715, 22754), ("hR", 22197, 22223),
           ("hS", 23207, 23765), ("hQ", 23765, 24101)]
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
L = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l5f_host_gen.py from artifacts/DFQ44X2.bin. Do not edit.",
     "   The host of DFQ44X2 on the paths of its two verify functions: bytes of its regions,",
     "   straight-line segments, and what each segment computes. -/", "import MLDSA.KS.Evm3", "",
     "set_option autoImplicit false", "", "namespace MLDSA.KS.H44"] + HEAD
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
      f"def hostJD : List Nat := {dests}", "", "end MLDSA.KS.H44", ""]
code_text = "\n".join(L)

# --------------------------------------------------------------- Paths.lean
P = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l5f_host_gen.py from artifacts/DFQ44X2.bin. Do not edit.",
     "   The pieces of the paths of verify(bytes,bytes32,bytes) and of verify(bytes,bytes,bytes,bytes)",
     "   through the host of DFQ44X2. -/",
     "import MLDSA.KS.Evm4", "import L5f.H44Code", "", "set_option autoImplicit false", "", "namespace MLDSA.KS.H44",
     "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
     "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
     "readMem grow", "",
     "/-- The code of the host on the paths of its external functions: the regions, the eight PUSH32 whose",
     "    operands are written at deployment (`impl`, the address at which the contract is deployed, the SHAKE",
     "    helper at four places, the hash of its code at two places, the forward kernel) and the jump",
     "    destinations. -/",
     "structure HostCode (E : Env3) (impl helper hash fw : Nat) : Prop where",
     "  implLt : impl < 2^256", "  helperLt : helper < 2^256", "  hashLt : hash < 2^256", "  fwLt : fw < 2^256"]
for p, nm in IMM.items():
    P.append(f"  i{p} : CodeAt E.toEnv.code {p} ((assemble [Op.push 32 {nm}]).map UInt8.toNat)")
for name, a, z in REGIONS:
    P.append(f"  {name[1:].lower()} : CodeAt E.toEnv.code {a} {name}")
P += ["  jd : ∀ p, p ∈ hostJD → E.toEnv.jd p = true", "  jt : E.toEnv.jd 22040 = true",
      "  jk : E.toEnv.jd 22087 = true", ""]
assert run[22040] == 0x5B and run[22087] == 0x5B


def jd_fact(d):
    """The proof that d is a jump destination: a JUMPDEST of the regions, or the entry of the challenge stage."""
    if d == 22040:
        return "C.jt"
    if d == 22087:
        return "C.jk"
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
            first = False
            pc = self.pc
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
                 f"theorem {self.name} (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw){vs}"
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


def after_ext(stack):
    """The stack after EXTCODESIZE: its result is a variable."""
    return [("?", None)] + list(stack[1:])


# The path of a signature of 2,420 bytes up to the challenge stage at 22040. The root key contract is
# tested with EXTCODESIZE at 21842: the pieces stop before it and resume after it.
MAIN = {38: True, 53: True, 73: True, 21884: True, 22693: True}
SCENARIOS = []
at = scenario(MAIN, [39, 765, 21476, 21827, 21842, 21843, 22040])
SCENARIOS += [
    ("pHeadSelf", 0, [], {38: True}, 39,
     "A call at the address of deployment with another selector than the one of the kernel: the host is entered."),
    ("pHeadOther", 0, [], {38: False}, 39,
     "A frame at another address (a DELEGATECALL from a proxy): the host is entered."),
    ("pEnter", 39, at[39], MAIN, 765,
     "From the entry of the host to the test of the signature length: dispatcher, selector, ABI decoding."),
    ("pLength", 765, at[765], {765: True}, None,
     "A signature whose length is not 2,420: the failure word is returned."),
    ("pSetup", 765, at[765], MAIN, 21476,
     "Length 2,420: the helper code hash, the empty key argument, the transcript header and the return words."),
    ("pDecode", 21476, at[21476], MAIN, 21827,
     "The five calls of the forward kernel (hints, then the four polynomials of the response), all accepted."),
    ("pDir", 21827, at[21827], MAIN, 21842,
     "The root key contract read from slot 0, up to the EXTCODESIZE of its code."),
    ("pMu", 21843, after_ext(at[21842]), MAIN, 22040,
     "A root contract of 18,026 bytes: the directory, tr, and the call of the helper for µ."),
    ("pDirBad", 21843, after_ext(at[21842]), {21847: True}, None,
     "A root contract whose code size is not 18,026 bytes: the call reverts."),
]
for k, c in enumerate([21548, 21592, 21628, 21664, 21700]):
    dec = dict(MAIN)
    dec.update({c: True, 21445: True})
    SCENARIOS.append((f"pReject{k}", 21476, at[21476], dec, None,
                      f"Call {k} of the forward kernel returns the 32-byte rejection word: the failure word is returned."))

# The same path for verify(bytes,bytes,bytes,bytes), whose transcript carries a context.
MAINC = {53: True, 84: True, 21884: True, 22693: True}
atc = scenario(MAINC, [39, 447, 21476, 21827, 21842, 21843, 22040])
SCENARIOS += [
    ("pEnterC", 39, atc[39], MAINC, 447,
     "verify with a context, from the entry of the host to the test of the signature length."),
    ("pSetupC", 447, atc[447], MAINC, 21476,
     "verify with a context, length 2,420: the helper code hash, the empty key argument, the context of at most "
     "255 bytes, the transcript and the return words."),
    ("pDecodeC", 21476, atc[21476], MAINC, 21827,
     "verify with a context: the five calls of the forward kernel, all accepted."),
    ("pDirC", 21827, atc[21827], MAINC, 21842,
     "verify with a context: the root key contract read from slot 0, up to the EXTCODESIZE of its code."),
    ("pMuC", 21843, after_ext(atc[21842]), MAINC, 22040,
     "verify with a context: the directory, tr, and the call of the helper for µ."),
    ("pDirBadC", 21843, after_ext(atc[21842]), {21847: True}, None,
     "verify with a context: a root contract whose code size is not 18,026 bytes: the call reverts."),
]
for k, c in enumerate([21548, 21592, 21628, 21664, 21700]):
    dec = dict(MAINC)
    dec.update({c: True, 21445: True})
    SCENARIOS.append((f"pRejectC{k}", 21476, atc[21476], dec, None,
                      f"verify with a context: call {k} of the forward kernel returns the rejection word, false is "
                      "returned."))

# The paths that leave the host early.
REV = []
B3 = {53: True, 73: True}
B4 = {53: True, 84: True}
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
        REV.append((f"{prefix}{k}", 39, [], dec, None, f"{what}: {why}. The call reverts without data."))


REV += [
    ("pNoSel", 39, [], {53: False}, None, "Less than four bytes of calldata: the call reverts without data."),
    ("pUnknown", 39, [], {53: True}, None, "A selector that the contract does not have: the call reverts without data."),
    ("pGetter", 39, [], {53: True, 105: True}, None,
     "f1600Helper(): the address of the SHAKE helper, an immutable, is returned."),
    ("pGetterV", 39, [], {53: True, 105: True, 114: True}, None, "f1600Helper() with a value: the call reverts."),
    ("pGetterS", 39, [], {53: True, 105: True, 125: True}, None,
     "f1600Helper() when the calldata size minus four is negative as a signed word: the call reverts."),
    ("pSetKey", 39, [], {53: True, 95: True}, None,
     "setKey(bytes) with a well-formed argument: the call reverts with BadKeyLength()."),
]
flips("pSetKeyAbi", {53: True, 95: True}, [(198, 0), (210, 0), (228, 0), (21404, 0), (21422, 0), (21436, 0)],
      ["the argument"], "setKey(bytes)")
flips("pAbi3_", B3, [(677, 0), (689, 0), (707, 0), (21404, 0), (21422, 0), (21436, 0), (741, 0), (21404, 1),
                     (21422, 1), (21436, 1)], ["the key argument", "the signature"], "verify(bytes,bytes32,bytes)")
REV += [
    ("pBadHelper3", 765, at[765], {837: True}, None,
     "Length 2,420 and a helper whose code hash is not the one of the constructor: revert with BadHelper()."),
    ("pBadKey3", 765, at[765], {841: True}, None,
     "Length 2,420 and a key argument that is not empty: revert with BadPubKeyBlob()."),
]
flips("pAbi4_", B4, [(288, 0), (300, 0), (318, 0), (21404, 0), (21422, 0), (21436, 0), (352, 0), (21404, 1),
                     (21422, 1), (21436, 1), (386, 0), (21404, 2), (21422, 2), (21436, 2), (422, 0), (21404, 3),
                     (21422, 3), (21436, 3)], ["the key argument", "the message", "the signature", "the context"],
      "verify(bytes,bytes,bytes,bytes)")
REV += [
    ("pLen4", 447, atc[447], {447: True}, None,
     "verify with a context, a signature whose length is not 2,420: revert with InvalidSignatureLength()."),
    ("pBadHelper4", 447, atc[447], {519: True}, None,
     "verify with a context, a helper whose code hash is not the one of the constructor: revert with BadHelper()."),
    ("pBadKey4", 447, atc[447], {523: True}, None,
     "verify with a context, a key argument that is not empty: revert with BadPubKeyBlob()."),
    ("pCtx4", 447, atc[447], {531: True}, None,
     "verify with a context of more than 255 bytes: revert with ContextTooLong()."),
]

# The host sponge on a transcript of exactly 800 bytes: five full blocks, the padded block, two words
# of output, followed on literals only and cut at every entry of the byte reversal.
D8 = dict(MAINC)
D8.update({21884: False, 22743: False, 21915: [False] * 5 + [True], 21941: [False] * 5 + [True]})
CUT8 = [39, 447, 21476, 21827, 21843, 21906]
for blk in range(6):
    CUT8 += [23955, 23781, 23955, 23781, 23955, 23781, 23955, 23781, 23955, 23923] + ([21906] if blk < 5 else [])
CUT8 += [23955, 22010, 23955, 22010, 22040]
seq8 = scenario(D8, CUT8, abstract=True)
assert len(seq8) == len(CUT8)


def shape(stack, keep):
    """The stack of a cut with only the literals at the places `keep`; the others become variables."""
    return [(t, v) if (v is not None and i in keep) else ("?", None) for i, (t, v) in enumerate(stack)]


if "--explore" in sys.argv:
    for c, st in zip(CUT8, seq8):
        print(c, [lit(v) if v is not None else "?" for _, v in st][:16], len(st))
    sys.exit(0)
assert CUT8[5] == 21906 and CUT8[60] == 21906 and CUT8[15] == 23923 and CUT8[70] == 23923

# The refill of the challenge, followed once on literals from its entry in the challenge stage.
DRF = {23219: False, 22743: False, 23250: True, 23863: [False, True], 23953: False, 23276: True, 23408: False,
       23480: [True, True, True, False], 23607: [False, True, True]}
CUTRF = [23955, 23781, 23955, 23781, 23955, 23432, 23438, 23473, 23473, 23473, 23473] + [23955, 23548] * 5 + \
    [23438, 23473]
if "--explore-rf" in sys.argv:
    prf = Piece("masterRf", 22197, [("?", None)] * 6, "", abstract=True)
    for c_ in CUTRF:
        prf.advance(DRF, c_)
        print(c_, prf.pc, prf.end, [lit(v) if v is not None else "?" for _, v in prf.st][:22], len(prf.st))
        if prf.end is not None or prf.pc != c_:
            break
    sys.exit(0)
prf = Piece("masterRf", 22197, [("?", None)] * 6, "", abstract=True)
seqrf = []
for c_ in CUTRF:
    prf.advance(DRF, c_)
    assert prf.end is None and prf.pc == c_, (c_, prf.pc)
    seqrf.append(list(prf.st))
SP = [
    ("pSpInit", 21843, seq8[4], {21884: False, 22743: False}, 21906,
     "A transcript of 800 bytes, after the EXTCODESIZE test: the directory, tr, the 25 words of the state taken at "
     "the free pointer and cleared, to the head of the block loop."),
    ("pBlkFull", 21906, shape(seq8[5], {5}), {21915: False}, 23955,
     "A full block: from the head of the loop to the byte reversal of its first word."),
    ("pBlkLast", 21906, shape(seq8[60], {5}), {21915: True}, 23955,
     "The last block: its bytes are copied above the free pointer, followed by 0x1f, zeros and the bit 0x80 of "
     "byte 135, to the byte reversal of its first word."),
]
for k, j in ((0, 7), (32, 9), (64, 11), (96, 13)):
    SP.append((f"pXor{k}", 23781, shape(seq8[j][:5], {1}), {23863: False}, 23955,
               f"The four lanes of the word at {k} are XORed into the state"
               + (", to the byte reversal of the next word." if k < 96 else
                  ", to the byte reversal of the word at 104, which holds the last lane.")))
SP += [
    ("pBlkNext", 23923, shape(seq8[15], {1, 2, 4, 11}), {23953: False, 21941: False}, 21906,
     "The last lane, the call of the helper on the 800 bytes of the state, and back to the head of the loop."),
    ("pBlkDone", 23923, shape(seq8[70], {1, 2, 4, 11}), {23953: False, 21941: True}, 23955,
     "After the last block: the last lane, the call of the helper, to the byte reversal of the second output word."),
    ("pSq1", 22010, seq8[72], {}, 23955, "The second output word is stored at 2560, to the byte reversal of the first."),
    ("pSq0", 22010, seq8[74], {}, 22040, "The first output word is stored at 2528: the challenge stage is entered."),
]
for tag, ret in (("A", 0x5CE5), ("B", 0x5D73), ("C", 0x55FA)):
    SP += [(f"pRev{tag}0", 23955, [("?", None), (lit(ret), ret)], {23961: True}, ret,
            "The byte reversal of the word 0 returns 0."),
           (f"pRev{tag}1", 23955, [("?", None), (lit(ret), ret)], {23961: False}, ret,
            "The byte reversal of a word that is not 0: three masked swaps.")]

# The refill of the challenge (`_refillBall`), entered from the challenge stage at 22197 when the first 128
# candidates do not supply the 39 draws, and left for the call of the kernel at 22087.
VARS = lambda n: [("?", None)] * n
RF = [
    ("pRf0", 22197, VARS(6), {23219: False, 22743: False, 23250: True}, 23955,
     "From the challenge stage into the refill: the length word of the polynomial, the 25 words of the state "
     "taken at the free pointer and cleared, the 32 bytes of c̃ copied above it and padded, to the byte reversal "
     "of the first word of the padded block."),
    ("pRf1", 23781, shape(seqrf[3], {1, 5}), {23863: True, 23953: False, 23276: True, 23408: False}, 23955,
     "The second word of the padded block, the bit of lane 16, the call of the helper on the state, the call of "
     "the helper on c̃ that writes the first 136 bytes of the stream again, the polynomial cleared, to the byte "
     "reversal of the word that ends with the eight sign bytes."),
    ("pRf2", 23432, shape(seqrf[5], {1}), {}, 23438, "The sign register: the reversed sign bytes, shifted by three bits."),
    ("pOuter", 23438, VARS(14), {}, 23473, "The head of the loop on the blocks: the two lanes 1 and q - 1 at 0 and 8."),
    ("pInRej", 23473, VARS(15), {23480: True, 23607: False}, 23473, "A candidate above the index of the draw is skipped."),
    ("pInAcc", 23473, VARS(15), {23480: True, 23607: True, 23675: False}, 23473,
     "A draw that is not the last: the lane of the candidate moves to the lane of the draw and takes the sign."),
    ("pInLast", 23473, VARS(15), {23480: True, 23607: True, 23675: True}, 23473,
     "The last draw: the same, and the cursor moves to the end of the block."),
    ("pInDone", 23473, shape(seqrf[7], {3}), {23480: False, 23491: True}, 22087,
     "The end of a block after the last draw: back to the challenge stage, at the call of the kernel."),
    ("pInMore", 23473, VARS(15), {23480: False, 23491: False, 23953: False}, 23955,
     "The end of a block with draws left: the call of the helper on the state, to the byte reversal of the "
     "four lanes at 13 of the output."),
    ("pSqN", 23548, VARS(15), {23562: False}, 23955,
     "A word of the block is stored, to the byte reversal of the four lanes of the next one."),
    ("pSqZ", 23548, VARS(15), {23562: True}, 23438, "The first word of the block is stored: back to the head of the loop."),
]
for tag, ret, dst in (("D", 0x5B88, 23432), ("E", 0x5BFC, 23548)):
    RF += [(f"pRev{tag}0", 23955, [("?", None), (lit(ret), ret)], {23961: True}, dst,
            "The byte reversal of the word 0 returns 0."),
           (f"pRev{tag}1", 23955, [("?", None), (lit(ret), ret)], {23961: False}, dst,
            "The byte reversal of a word that is not 0: three masked swaps.")]

npieces = 0
for name, pc, stack, dec, stop, doc in SCENARIOS:
    piece = Piece(name, pc, stack, doc)
    piece.advance(dec, stop)
    assert (piece.end is None) == (stop is not None), name
    P += piece.emit()
    npieces += 1
P += ["end MLDSA.KS.H44", ""]
paths_text = "\n".join(P)

R = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l5f_host_gen.py from artifacts/DFQ44X2.bin. Do not edit.",
     "   The pieces of the paths that leave the host of DFQ44X2 early: the dispatcher, the getter, setKey and",
     "   every test of both verify functions that fails. -/",
     "import L5f.H44Paths", "", "set_option autoImplicit false", "", "namespace MLDSA.KS.H44",
     "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
     "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
     "readMem grow", ""]
for name, pc, stack, dec, stop, doc in REV:
    piece = Piece(name, pc, stack, doc)
    piece.advance(dec, stop)
    assert piece.end is not None, name
    R += piece.emit()
    npieces += 1
R += ["end MLDSA.KS.H44", ""]
rev_text = "\n".join(R)

Q = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l5f_host_gen.py from artifacts/DFQ44X2.bin. Do not edit.",
     "   The pieces of the path of a transcript of exactly 800 bytes through the sponge of the host of DFQ44X2. -/",
     "import L5f.H44Paths", "", "set_option autoImplicit false", "", "namespace MLDSA.KS.H44",
     "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
     "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
     "readMem grow", ""]
for name, pc, stack, dec, stop, doc in SP:
    piece = Piece(name, pc, stack, doc)
    piece.advance(dec, stop)
    assert piece.end is None, name
    Q += piece.emit()
    npieces += 1
Q += ["end MLDSA.KS.H44", ""]
sp_text = "\n".join(Q)

F = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l5f_host_gen.py from artifacts/DFQ44X2.bin. Do not edit.",
     "   The pieces of the refill of the challenge in the host of DFQ44X2 (`_refillBall`). -/",
     "import L5f.H44Paths", "", "set_option autoImplicit false", "", "namespace MLDSA.KS.H44",
     "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
     "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
     "readMem grow", ""]
for name, pc, stack, dec, stop, doc in RF:
    piece = Piece(name, pc, stack, doc)
    piece.advance(dec, stop)
    assert piece.end is None, name
    F += piece.emit()
    npieces += 1
F += ["end MLDSA.KS.H44", ""]
rf_text = "\n".join(F)

out = [(FORMAL / "L5f/H44Code.lean", code_text), (FORMAL / "L5f/H44Paths.lean", paths_text),
       (FORMAL / "L5f/H44PathsRev.lean", rev_text), (FORMAL / "L5f/H44PathsSp.lean", sp_text),
       (FORMAL / "L5f/H44PathsRf.lean", rf_text)]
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
