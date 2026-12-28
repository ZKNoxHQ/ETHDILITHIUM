#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""The Solidity host of DFQ65X2 on the paths of its two `verify` functions.

Run from bench/key-specific. Writes five files from the runtime of
artifacts/DFQ65X2.bin.

MLDSA/KS/Host/Code.lean: the bytes of the regions of the host that these paths
run and, between JUMPDEST, JUMP, JUMPI, STATICCALL, RETURNDATASIZE,
RETURNDATACOPY, RETURN and REVERT, their straight-line segments as lists of
instructions. MSTORE8 is a single instruction too. For each segment, `k<pc>` states that its assembly is the slice
of the region (closed by `decide +kernel`) and `r<pc>` what it computes on a
symbolic stack and memory (closed by `rfl`).

MLDSA/KS/Host/Paths.lean: one theorem per piece of a path. This script follows
the path from the first byte of the runtime with the branches listed in
SCENARIOS, cuts it at the listed places, and states each piece as a run
(`Evm4.Run`, or `Evm4.RunEnd` when it ends in RETURN) from a stack of
variables: the hypotheses are the conditions of the JUMPI taken or not, the
results of the calls and the bounds of RETURNDATACOPY, the conclusion is the
stack, the memory and the return data at the end. The proof chains the
segments and the single instructions; Lean checks every step.

MLDSA/KS/Host/PathsRev.lean: the pieces of the paths that leave the host early.
The dispatcher without a selector or with an unknown one, the getter of the
helper address, `setKey`, each test of the ABI decoder of both `verify`
functions that fails, a helper with another code hash, a key argument that is
not empty and, with a context, another signature length or a context of more
than 255 bytes. They end in REVERT (`.rev` with the bytes of the revert data).

MLDSA/KS/Host/PathsSp.lean: the pieces of the sponge that hashes a transcript
of exactly 800 bytes (`_shake256Prefix64Compact`): allocation of the state,
head of the block loop for a full block and for the last one, one piece per
32-byte word of the XOR of a block, the return of the loop, the two words of
output, and the byte reversal `_reverseFourCompact` once per return site. The
loops are cut at each entry of the reversal and at each return from it, so
that every piece is straight-line. These pieces are followed without concrete
values (`abstract=True`): the script reads only the literals of the path
(jump targets, return addresses) and gives each piece a stack of variables
whose shape comes from the cut before it. The piece for a word of the XOR
keeps the stack under the five entries that `_xorBlockCompact` uses as one
variable, so that the refill uses the same pieces.

MLDSA/KS/Host/PathsRf.lean: the pieces of the refill of the challenge, from
the branch of the challenge stage that finds fewer than 49 accepted candidates
in the answer of the helper (22409) to the call of the kernel (22289):
`_refillBall` up to the absorption of c̃ (the second word of the short block
and the bit of lane 16 in the piece after it), the call of the permutation,
the call of the helper on c̃ and the cleared polynomial; the head of the block
loop; one piece per candidate (rejected, accepted, accepted as the last draw);
the end of a block (done, or one more permutation); one piece per word of the
squeeze; the byte reversal once per return site. Followed with `abstract=True`
as well, and cut at the head of each loop. BYTE is an instruction of these
pieces. `HostCode` also states that 22289 is a jump destination, where the
refill returns.

The operands of eight PUSH32 are immutables, zero in the artifact: the address
at which the contract is deployed (place 0), the SHAKE helper (152, 448, 793
and 21963), the hash of its code (482 and 827) and the forward kernel (21996).
The script checks that they are zero and takes them as parameters of the code
(`HostCode`).
With --check, compare instead of writing.
"""
import sys
from pathlib import Path

ROOT = Path.cwd()
FORMAL = Path(__file__).resolve().parents[1]
run = bytes.fromhex((ROOT / "artifacts/DFQ65X2.bin").read_text().strip())[6548:]
M256 = 1 << 256

IMM = {0: "impl", 448: "helper", 482: "hash", 793: "helper", 827: "hash", 21963: "helper", 21996: "fw", 152: "helper"}
IMMLT = {"impl": "C.implLt", "helper": "C.helperLt", "hash": "C.hashLt", "fw": "C.fwLt"}
REGIONS = [("hA", 33, 85), ("hB", 699, 793), ("hC", 826, 827), ("hD", 860, 1036), ("hE", 21557, 21963),
           ("hF", 22029, 22086), ("hG", 22951, 22998), ("hH", 283, 448), ("hI", 481, 482), ("hJ", 515, 593),
           ("hK", 85, 152), ("hL", 185, 283), ("hM", 593, 699),
           ("hN", 22086, 22241), ("hO", 22915, 22951), ("hP", 22998, 23037), ("hQ", 24048, 24384),
           ("hR", 22409, 22435), ("hS", 23490, 24048)]
SINGLE = {0x5B, 0x56, 0x57, 0xFA, 0x3D, 0x3E, 0xFD, 0xFE, 0xF3, 0x53}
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
L = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/ks_host_gen.py from artifacts/DFQ65X2.bin. Do not edit.",
     "   The host of DFQ65X2 on the paths of its two verify functions: bytes of its regions,",
     "   straight-line segments, and what each segment computes. -/", "import MLDSA.KS.Evm3", "",
     "namespace MLDSA.KS.Host"] + HEAD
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
      f"def hostJD : List Nat := {dests}", "", "end MLDSA.KS.Host", ""]
code_text = "\n".join(L)

# --------------------------------------------------------------- Paths.lean
P = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/ks_host_gen.py from artifacts/DFQ65X2.bin. Do not edit.",
     "   The pieces of the paths of verify(bytes,bytes32,bytes) and of verify(bytes,bytes,bytes,bytes)",
     "   through the host of DFQ65X2. -/",
     "import MLDSA.KS.Evm4", "import MLDSA.KS.Host.Code", "", "namespace MLDSA.KS.Host",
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
P += ["  jd : ∀ p, p ∈ hostJD → E.toEnv.jd p = true", "  jt : E.toEnv.jd 22241 = true",
      "  jk : E.toEnv.jd 22289 = true", ""]
assert run[22241] == 0x5B and run[22289] == 0x5B


def jd_fact(d):
    """The proof that d is a jump destination: a JUMPDEST of the regions, or the entry of the challenge stage."""
    if d == 22241:
        return "C.jt"
    if d == 22289:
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


# The path of an accepted or rejected signature of 3,309 bytes up to the challenge stage at 22241.
MAIN = {38: True, 53: True, 73: True, 22085: True, 22976: True}
SCENARIOS = []
at = scenario(MAIN, [39, 792, 21652, 22039, 22241])
SCENARIOS += [
    ("pHeadSelf", 0, [], {38: True}, 39,
     "A call at the address of deployment with another selector than the one of the kernel: the host is entered."),
    ("pHeadOther", 0, [], {38: False}, 39,
     "A frame at another address (a DELEGATECALL from a proxy): the host is entered."),
    ("pEnter", 39, at[39], MAIN, 792,
     "From the entry of the host to the test of the signature length: dispatcher, selector, ABI decoding."),
    ("pLength", 792, at[792], {792: True}, None,
     "A signature whose length is not 3,309: the failure word is returned."),
    ("pSetup", 792, at[792], MAIN, 21652,
     "Length 3,309: the helper code hash, the empty key argument, the transcript header and the return words."),
    ("pDecode", 21652, at[21652], MAIN, 22039,
     "The six calls of the forward kernel (hints, then the five polynomials of the response), all accepted."),
    ("pMu", 22039, at[22039], MAIN, 22241,
     "The directory of the root key contract, tr, and the call of the helper for µ."),
]
for k, c in enumerate([21724, 21768, 21804, 21840, 21876, 21912]):
    dec = dict(MAIN)
    dec.update({c: True, 21621: True})
    SCENARIOS.append((f"pReject{k}", 21652, at[21652], dec, None,
                      f"Call {k} of the forward kernel returns the 32-byte rejection word: the failure word is returned."))

# The same path for verify(bytes,bytes,bytes,bytes), whose transcript carries a context.
MAINC = {53: True, 84: True, 22085: True, 22976: True}
atc = scenario(MAINC, [39, 447, 21652, 22039, 22241])
SCENARIOS += [
    ("pEnterC", 39, atc[39], MAINC, 447,
     "verify with a context, from the entry of the host to the test of the signature length."),
    ("pSetupC", 447, atc[447], MAINC, 21652,
     "verify with a context, length 3,309: the helper code hash, the empty key argument, the context of at most "
     "255 bytes, the transcript and the return words."),
    ("pDecodeC", 21652, atc[21652], MAINC, 22039,
     "verify with a context: the six calls of the forward kernel, all accepted."),
    ("pMuC", 22039, atc[22039], MAINC, 22241,
     "verify with a context: the directory of the root key contract, tr, and the call of the helper for µ."),
]
for k, c in enumerate([21724, 21768, 21804, 21840, 21876, 21912]):
    dec = dict(MAINC)
    dec.update({c: True, 21621: True})
    SCENARIOS.append((f"pRejectC{k}", 21652, atc[21652], dec, None,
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
flips("pSetKeyAbi", {53: True, 95: True}, [(198, 0), (210, 0), (228, 0), (21580, 0), (21598, 0), (21612, 0)],
      ["the argument"], "setKey(bytes)")
flips("pAbi3_", B3, [(704, 0), (716, 0), (734, 0), (21580, 0), (21598, 0), (21612, 0), (768, 0), (21580, 1),
                     (21598, 1), (21612, 1)], ["the key argument", "the signature"], "verify(bytes,bytes32,bytes)")
REV += [
    ("pBadHelper3", 792, at[792], {864: True}, None,
     "Length 3,309 and a helper whose code hash is not the one of the constructor: revert with BadHelper()."),
    ("pBadKey3", 792, at[792], {868: True}, None,
     "Length 3,309 and a key argument that is not empty: revert with BadPubKeyBlob()."),
]
flips("pAbi4_", B4, [(288, 0), (300, 0), (318, 0), (21580, 0), (21598, 0), (21612, 0), (352, 0), (21580, 1),
                     (21598, 1), (21612, 1), (386, 0), (21580, 2), (21598, 2), (21612, 2), (422, 0), (21580, 3),
                     (21598, 3), (21612, 3)], ["the key argument", "the message", "the signature", "the context"],
      "verify(bytes,bytes,bytes,bytes)")
REV += [
    ("pLen4", 447, atc[447], {447: True}, None,
     "verify with a context, a signature whose length is not 3,309: revert with InvalidSignatureLength()."),
    ("pBadHelper4", 447, atc[447], {519: True}, None,
     "verify with a context, a helper whose code hash is not the one of the constructor: revert with BadHelper()."),
    ("pBadKey4", 447, atc[447], {523: True}, None,
     "verify with a context, a key argument that is not empty: revert with BadPubKeyBlob()."),
    ("pCtx4", 447, atc[447], {531: True}, None,
     "verify with a context of more than 255 bytes: revert with ContextTooLong()."),
]

# The host sponge on a transcript of exactly 800 bytes: five full blocks, the padded block, two words
# of output. The path is followed once on literals only (the memory terms of the whole path would not
# fit), and cut at every entry of the byte reversal, whose first test depends on the word.
D8 = dict(MAINC)
D8.update({22085: False, 23026: False, 22116: [False] * 5 + [True], 22142: [False] * 5 + [True]})
CUT8 = [39, 447, 21652, 22039, 22107]
for blk in range(6):
    CUT8 += [24238, 24064, 24238, 24064, 24238, 24064, 24238, 24064, 24238, 24206] + ([22107] if blk < 5 else [])
CUT8 += [24238, 22211, 24238, 22211, 22241]
seq8 = scenario(D8, CUT8, abstract=True)
assert len(seq8) == len(CUT8)


def shape(stack, keep):
    """The stack of a cut with only the literals at the places `keep`; the others become variables."""
    return [(t, v) if (v is not None and i in keep) else ("?", None) for i, (t, v) in enumerate(stack)]


if "--explore" in sys.argv:
    for c, st in zip(CUT8, seq8):
        print(c, [lit(v) if v is not None else "?" for _, v in st][:16], len(st))
    sys.exit(0)
assert CUT8[4] == 22107 and CUT8[59] == 22107 and CUT8[14] == 24206 and CUT8[69] == 24206

# The refill of the challenge, followed once on literals from its entry in the challenge stage.
DRF = {23502: False, 23026: False, 23533: True, 24146: [False, True], 24236: False, 23559: True, 23691: False,
       23763: [True, True, True, False], 23890: [False, True, True]}
CUTRF = [24238, 24064, 24238, 24064, 24238, 23715, 23721, 23756, 23756, 23756, 23756] + [24238, 23831] * 5 + \
    [23721, 23756]
prf = Piece("masterRf", 22409, [("?", None)] * 6, "", abstract=True)
seqrf = []
for c_ in CUTRF:
    prf.advance(DRF, c_)
    assert prf.end is None and prf.pc == c_, (c_, prf.pc)
    seqrf.append(list(prf.st))
if "--explore-rf" in sys.argv:
    for c, st in zip(CUTRF, seqrf):
        print(c, [lit(v) if v is not None else "?" for _, v in st][:22], len(st))
    sys.exit(0)
SP = [
    ("pSpInit", 22039, seq8[3], {22085: False, 23026: False}, 22107,
     "A transcript of 800 bytes: the directory, tr, the 25 words of the state taken at the free pointer and "
     "cleared, to the head of the block loop."),
    ("pBlkFull", 22107, shape(seq8[4], {5}), {22116: False}, 24238,
     "A full block: from the head of the loop to the byte reversal of its first word."),
    ("pBlkLast", 22107, shape(seq8[59], {5}), {22116: True}, 24238,
     "The last block: its bytes are copied above the free pointer, followed by 0x1f, zeros and the bit 0x80 of "
     "byte 135, to the byte reversal of its first word."),
]
for k, j in ((0, 6), (32, 8), (64, 10), (96, 12)):
    SP.append((f"pXor{k}", 24064, shape(seq8[j][:5], {1}), {24146: False}, 24238,
               f"The four lanes of the word at {k} are XORed into the state"
               + (", to the byte reversal of the next word." if k < 96 else
                  ", to the byte reversal of the word at 104, which holds the last lane.")))
SP += [
    ("pBlkNext", 24206, shape(seq8[14], {1, 2, 4, 11}), {24236: False, 22142: False}, 22107,
     "The last lane, the call of the helper on the 800 bytes of the state, and back to the head of the loop."),
    ("pBlkDone", 24206, shape(seq8[69], {1, 2, 4, 11}), {24236: False, 22142: True}, 24238,
     "After the last block: the last lane, the call of the helper, to the byte reversal of the second output word."),
    ("pSq1", 22211, seq8[71], {}, 24238, "The second output word is stored at 2560, to the byte reversal of the first."),
    ("pSq0", 22211, seq8[73], {}, 22241, "The first output word is stored at 2528: the challenge stage is entered."),
]
for tag, ret in (("A", 0x5E00), ("B", 0x5E8E), ("C", 0x56C3)):
    SP += [(f"pRev{tag}0", 24238, [("?", None), (lit(ret), ret)], {24244: True}, ret,
            "The byte reversal of the word 0 returns 0."),
           (f"pRev{tag}1", 24238, [("?", None), (lit(ret), ret)], {24244: False}, ret,
            "The byte reversal of a word that is not 0: three masked swaps.")]

# The refill of the challenge (`_refillBall`), entered from the challenge stage at 22409 when the first 128
# candidates do not supply the 49 draws, and left for the call of the kernel at 22289.
VARS = lambda n: [("?", None)] * n
RF = [
    ("pRf0", 22409, VARS(6), {23502: False, 23026: False, 23533: True}, 24238,
     "From the challenge stage into the refill: the length word of the polynomial, the 25 words of the state "
     "taken at the free pointer and cleared, the 48 bytes of c̃ copied above it and padded, to the byte reversal "
     "of the first word of the padded block."),
    ("pRf1", 24064, shape(seqrf[3], {1, 5}), {24146: True, 24236: False, 23559: True, 23691: False}, 24238,
     "The second word of the padded block, the bit of lane 16, the call of the helper on the state, the call of "
     "the helper on c̃ that writes the first 136 bytes of the stream again, the polynomial cleared, to the byte "
     "reversal of the word that ends with the eight sign bytes."),
    ("pRf2", 23715, shape(seqrf[5], {1}), {}, 23721, "The sign register: the reversed sign bytes, shifted by three bits."),
    ("pOuter", 23721, VARS(14), {}, 23756, "The head of the loop on the blocks: the two lanes 1 and q - 1 at 0 and 8."),
    ("pInRej", 23756, VARS(15), {23763: True, 23890: False}, 23756, "A candidate above the index of the draw is skipped."),
    ("pInAcc", 23756, VARS(15), {23763: True, 23890: True, 23958: False}, 23756,
     "A draw that is not the last: the lane of the candidate moves to the lane of the draw and takes the sign."),
    ("pInLast", 23756, VARS(15), {23763: True, 23890: True, 23958: True}, 23756,
     "The last draw: the same, and the cursor moves to the end of the block."),
    ("pInDone", 23756, shape(seqrf[7], {3}), {23763: False, 23774: True}, 22289,
     "The end of a block after the last draw: back to the challenge stage, at the call of the kernel."),
    ("pInMore", 23756, VARS(15), {23763: False, 23774: False, 24236: False}, 24238,
     "The end of a block with draws left: the call of the helper on the state, to the byte reversal of the "
     "four lanes at 13 of the output."),
    ("pSqN", 23831, VARS(15), {23845: False}, 24238,
     "A word of the block is stored, to the byte reversal of the four lanes of the next one."),
    ("pSqZ", 23831, VARS(15), {23845: True}, 23721, "The first word of the block is stored: back to the head of the loop."),
]
for tag, ret, dst in (("D", 0x5CA3, 23715), ("E", 0x5D17, 23831)):
    RF += [(f"pRev{tag}0", 24238, [("?", None), (lit(ret), ret)], {24244: True}, dst,
            "The byte reversal of the word 0 returns 0."),
           (f"pRev{tag}1", 24238, [("?", None), (lit(ret), ret)], {24244: False}, dst,
            "The byte reversal of a word that is not 0: three masked swaps.")]

npieces = 0
for name, pc, stack, dec, stop, doc in SCENARIOS:
    piece = Piece(name, pc, stack, doc)
    piece.advance(dec, stop)
    assert (piece.end is None) == (stop is not None), name
    P += piece.emit()
    npieces += 1
P += ["end MLDSA.KS.Host", ""]
paths_text = "\n".join(P)

R = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/ks_host_gen.py from artifacts/DFQ65X2.bin. Do not edit.",
     "   The pieces of the paths that leave the host of DFQ65X2 early: the dispatcher, the getter, setKey and",
     "   every test of both verify functions that fails. -/",
     "import MLDSA.KS.Host.Paths", "", "namespace MLDSA.KS.Host",
     "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
     "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
     "readMem grow", ""]
for name, pc, stack, dec, stop, doc in REV:
    piece = Piece(name, pc, stack, doc)
    piece.advance(dec, stop)
    assert piece.end is not None, name
    R += piece.emit()
    npieces += 1
R += ["end MLDSA.KS.Host", ""]
rev_text = "\n".join(R)

Q = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/ks_host_gen.py from artifacts/DFQ65X2.bin. Do not edit.",
     "   The pieces of the path of a transcript of exactly 800 bytes through the sponge of the host of DFQ65X2. -/",
     "import MLDSA.KS.Host.Paths", "", "namespace MLDSA.KS.Host",
     "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
     "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
     "readMem grow", ""]
for name, pc, stack, dec, stop, doc in SP:
    piece = Piece(name, pc, stack, doc)
    piece.advance(dec, stop)
    assert piece.end is None, name
    Q += piece.emit()
    npieces += 1
Q += ["end MLDSA.KS.Host", ""]
sp_text = "\n".join(Q)

F = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/ks_host_gen.py from artifacts/DFQ65X2.bin. Do not edit.",
     "   The pieces of the refill of the challenge in the host of DFQ65X2 (`_refillBall`). -/",
     "import MLDSA.KS.Host.Paths", "", "namespace MLDSA.KS.Host",
     "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
     "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
     "readMem grow", ""]
for name, pc, stack, dec, stop, doc in RF:
    piece = Piece(name, pc, stack, doc)
    piece.advance(dec, stop)
    assert piece.end is None, name
    F += piece.emit()
    npieces += 1
F += ["end MLDSA.KS.Host", ""]
rf_text = "\n".join(F)

out = [(FORMAL / "MLDSA/KS/Host/Code.lean", code_text), (FORMAL / "MLDSA/KS/Host/Paths.lean", paths_text),
       (FORMAL / "MLDSA/KS/Host/PathsRev.lean", rev_text), (FORMAL / "MLDSA/KS/Host/PathsSp.lean", sp_text),
       (FORMAL / "MLDSA/KS/Host/PathsRf.lean", rf_text)]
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
