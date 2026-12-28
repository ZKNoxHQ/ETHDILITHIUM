#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""The wire front end `src/ZKNOX_mldsa_wire.sol` of mldsa-verity on its pinned bytecode.

Run from the root of the Lake project. Reads tests/wire/ZKNOX_mldsa_wire.bin-runtime (the output of
solc 0.8.30 `--via-ir --optimize --optimize-runs 1000000 --evm-version osaka --bin-runtime`, as
formal/tests/check_wire.py compiles it) and writes

MLDSA/KS/Wire/Image.lean: the runtime as one big-endian number (`wireN`, byte `pc` is `wireByte pc`),
  the nine places of PUSH32 whose operands the constructor writes (`wireImm`), and the JUMPDEST
  instructions of the runtime (`wireJD`) with the proof that decoding from pc 0 reaches each of them.

MLDSA/KS/Wire/Code.lean: the straight-line segments that the paths below run (between JUMPDEST, JUMP,
  JUMPI, STATICCALL, RETURNDATASIZE, RETURNDATACOPY, KECCAK256, RETURN, REVERT and the immutable
  PUSH32): `k<pc>` states that the assembly is the image from pc on (`decide +kernel`), `r<pc>` what it
  computes on a symbolic stack and memory (`rfl`).

MLDSA/KS/Wire/Paths.lean: one theorem per piece of a path, in the style of tools/ks_host_gen.py: a run
  (`Evm4.Run`, or `RunEnd` for RETURN and REVERT) from a stack of variables, with the conditions of the
  JUMPI taken or not as hypotheses. Each path is followed on a concrete calldata (SCENARIOS) only to
  choose the branches; the statements are symbolic in the calldata and the memory.

With --check, compare instead of writing.
"""
import sys
from pathlib import Path

ROOT = Path.cwd()
RUNTIME = bytes.fromhex((ROOT / "tests/wire/ZKNOX_mldsa_wire.bin-runtime").read_text().strip())
run = RUNTIME
M256 = 1 << 256

# immutables (solc immutableReferences: 14, 16, 18 = verifier44/65/87, 21, 23, 25 = helper44/65/87)
IMM = {566: "v44", 4659: "v44", 456: "v65", 4716: "v65", 164: "v87", 4776: "v87",
       4845: "h44", 4902: "h65", 4962: "h87"}
IMMLT = {n: f"(C.lt256.{i})" for i, n in [(1, "v44"), (2, "v65"), (3, "v87"), (4, "h44"), (5, "h65"), (6, "h87")]}
IMMLT = {"v44": "C.lt256.1", "v65": "C.lt256.2.1", "v87": "C.lt256.2.2.1", "h44": "C.lt256.2.2.2.1",
         "h65": "C.lt256.2.2.2.2.1", "h87": "C.lt256.2.2.2.2.2"}
for p in IMM:
    assert run[p] == 0x7F and not any(run[p + 1:p + 33]), p
M1 = "0xfffffffffffffffffffffff00000000000000000000000"
M2 = "0xfffffffffffc00000000000000000000fffffffffffc00000000000"
M3 = "0x3fffff80000000003fffff80000000003fffff80000000003fffff800000"
MAXSEG = 48
SINGLE = {0x5B, 0x56, 0x57, 0xFA, 0x3D, 0x3E, 0xFD, 0xFE, 0xF3, 0x53, 0x20, 0x00}
PLAIN = {0x01: "add", 0x02: "mul", 0x03: "sub", 0x06: "mod", 0x09: "mulmod", 0x16: "and", 0x17: "or", 0x18: "xor",
         0x1B: "shl", 0x1C: "shr", 0x35: "cdl", 0x51: "mload", 0x52: "mstore", 0x50: "pop"}
BIN = {0x01: "wadd", 0x02: "wmul", 0x03: "wsub", 0x06: "wmod", 0x16: "wand", 0x17: "wor", 0x18: "wxor",
       0x1B: "wshl", 0x1C: "wshr"}
OTHER = {0x04, 0x15, 0x19, 0x10, 0x11, 0x12, 0x14, 0x1A, 0x30, 0x34, 0x36, 0x5A, 0x37, 0x5E}


def sint(x):
    return x if x < (1 << 255) else x - M256


VAL = {0x01: lambda a, b: (a + b) % M256, 0x02: lambda a, b: a * b % M256, 0x03: lambda a, b: (a - b) % M256,
       0x06: lambda a, b: a % b if b else 0,
       0x16: lambda a, b: a & b, 0x17: lambda a, b: a | b, 0x18: lambda a, b: a ^ b,
       0x1B: lambda a, b: (b << a) % M256 if a < 256 else 0, 0x1C: lambda a, b: b >> a if a < 256 else 0,
       0x10: lambda a, b: int(a < b), 0x11: lambda a, b: int(a > b), 0x12: lambda a, b: int(sint(a) < sint(b)),
       0x14: lambda a, b: int(a == b), 0x04: lambda a, b: a // b if b else 0}


def lit(v):
    return str(v) if v < 1000 else hex(v)


def ins_at(i):
    o = run[i]
    n = o - 0x5F if 0x5F <= o <= 0x7F else 0
    return (i, o, int.from_bytes(run[i + 1:i + 1 + n].ljust(n, b"\0"), "big"), n)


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


class Conc:
    """Concrete machine state used only to choose branches: calldata bytes and memory bytes."""

    def __init__(self, cd, imms):
        self.cd = cd
        self.mem = bytearray(1 << 18)
        self.imms = imms

    def cdword(self, a):
        return int.from_bytes(bytes(self.cd[a + i] if a + i < len(self.cd) else 0 for i in range(32)), "big")

    def mload(self, a):
        return int.from_bytes(self.mem[a:a + 32], "big")

    def mstore(self, a, v):
        self.mem[a:a + 32] = v.to_bytes(32, "big")


import re


def split_app(t):
    """(f a b) -> (f, [a, b]) at the top level, or None."""
    if not (t.startswith("(") and t.endswith(")")):
        return None
    body, args, depth, cur = t[1:-1], [], 0, ""
    for ch in body:
        if ch == " " and depth == 0:
            args.append(cur)
            cur = ""
            continue
        depth += (ch == "(") - (ch == ")")
        cur += ch
    args.append(cur)
    return args[0], args[1:]


def swar_fold(a, b):
    """`wadd a b` as one round `swo o1 o2 o3 x M c` (x + (x and M) * c, operands in any order)."""
    for o1, (pt, x) in ((True, (a, b)), (False, (b, a))):
        p = split_app(pt)
        if not p or p[0] != "wmul" or len(p[1]) != 2:
            continue
        for o2, (qt, c) in ((True, (p[1][0], p[1][1])), (False, (p[1][1], p[1][0]))):
            q = split_app(qt)
            if not q or q[0] != "wand" or len(q[1]) != 2 or not re.fullmatch(r"\w+", c):
                continue
            for o3, (xx, mm) in ((True, (q[1][0], q[1][1])), (False, (q[1][1], q[1][0]))):
                if xx == x and re.fullmatch(r"0x[0-9a-f]+", mm):
                    f = lambda v: "true" if v else "false"
                    return f"(swo {f(o1)} {f(o2)} {f(o3)} {x} {mm} {c})"
    return None



def swo_expand(s):
    """The bytecode form of every `swo o1 o2 o3 x M c` of s (the r lemmas state it: their proof is `rfl`)."""
    def args(i, n):
        out = []
        while len(out) < n:
            while s[i] == " ":
                i += 1
            if s[i] == "(":
                d, j = 0, i
                while True:
                    d += (s[j] == "(") - (s[j] == ")")
                    if d == 0:
                        break
                    j += 1
                out.append(s[i:j + 1])
                i = j + 1
            else:
                j = i
                while s[j] not in " )":
                    j += 1
                out.append(s[i:j])
                i = j
        return out, i
    while True:
        k = s.find("(swo ")
        if k < 0:
            return s
        (o1, o2, o3, x, mm, c), i = args(k + 5, 6)
        x = swo_expand(x)
        t = f"(wand {x} {mm})" if o3 == "true" else f"(wand {mm} {x})"
        t = f"(wmul {t} {c})" if o2 == "true" else f"(wmul {c} {t})"
        t = f"(wadd {t} {x})" if o1 == "true" else f"(wadd {x} {t})"
        s = s[:k] + t + s[i + 1:]


def closed(t):
    """A term without variables: its value is decided by `decide +kernel`."""
    return not re.search(r"\b(y\d+|x\d+|out\d+|mem|S)\b|E\.|\b[vh](44|65|87)\b|wordAt|cdword|List", t)


class Ctx:
    """Substitutions of a piece: reads of memory and term facts (see Piece)."""

    def __init__(self, memfacts=None, tf=None):
        self.subs = []          # (lhs, rhs, proof) in order of creation
        self.memlog = []        # writes since the start of the piece
        self.memfacts = memfacts or {}   # address -> (literal, hypothesis) about the start memory
        self.tf = tf or []      # (predicate, replacement, hypothesis name)
        self.tf_used = {}       # hypothesis -> statement

    def fact(self, t, v=None):
        if closed(t) and v is not None and t != lit(v):
            self.subs.append((t, lit(v), "by decide +kernel"))
            return lit(v)
        for pred, repl, h in self.tf:
            if pred(t):
                self.tf_used[h] = f"{t} = {repl}"
                self.subs.append((t, repl, h))
                return repl
        return t

    def read(self, mem, a, aval):
        """The term of `wordAt mem a` after substitution, and the proof of the equation."""
        lhs = f"(wordAt {mem} {a})"
        if aval is None or not closed(a):
            return lhs
        steps = []
        for e in reversed(self.memlog):
            if e[0] == "st":
                _, at, av, vt, vv = e
                if av is None or not closed(at):
                    return lhs
                if av == aval:
                    steps.append("rd_same")
                    if closed(vt):
                        rhs = lit(vv % M256)
                        proof = f"by rw [{', '.join(steps)}] <;> decide +kernel"
                    else:
                        rhs = f"({vt} % 2^256)"
                        proof = f"by rw [{', '.join(steps)}]"
                    self.subs.append((lhs, rhs, proof))
                    return rhs
                if av + 32 <= aval or aval + 32 <= av:
                    steps.append(f"rd_ne _ {at} _ {a} (by decide +kernel)")
                    continue
                return lhs
            else:
                _, dt, dv, nv, ok = e
                if not ok or dv is None or nv is None:
                    return lhs
                if dv + nv <= aval or aval + 32 <= dv:
                    steps.append(f"rd_wm _ {dt} _ {a} (by simp only [readMem, List.length_map, List.length_range]; "
                                 f"decide +kernel)")
                    continue
                return lhs
        if aval in self.memfacts:
            val, h = self.memfacts[aval]
            steps.append(h)
            self.subs.append((lhs, lit(val), f"by rw [{', '.join(steps)}]"))
            return lit(val)
        return lhs


def execute(ins, st, mem, fresh=None, conc=None, ctx=None):
    """Run a segment on a stack of (term, value) pairs, top first, and a memory term. Values are
    concrete when `conc` is given (branch choice), else None for non-literals."""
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
            t = f"({BIN[o]} {a[0]} {b[0]})"
            if o == 0x01:
                t = swar_fold(a[0], b[0]) or t
            st.insert(0, (ctx.fact(t, val) if ctx else t, val))
        elif o == 0x09:
            a, b, m = pop(), pop(), pop()
            val = (a[1] * b[1] % m[1] if m[1] else 0) if None not in (a[1], b[1], m[1]) else None
            t = f"(wmulmod {a[0]} {b[0]} {m[0]})"
            st.insert(0, (ctx.fact(t, val) if ctx else t, val))
        elif o == 0x04:
            a, b = pop(), pop()
            val = VAL[o](a[1], b[1]) if a[1] is not None and b[1] is not None else None
            t = f"(if {b[0]} = 0 then 0 else {a[0]} / {b[0]})"
            st.insert(0, (ctx.fact(t, val) if ctx else t, val))
        elif o == 0x35:
            a = pop()
            st.insert(0, (f"(cdword E.toEnv.cd {a[0]})", conc.cdword(a[1]) if conc and a[1] is not None else None))
        elif o == 0x51:
            a = pop()
            v = conc.mload(a[1]) if conc and a[1] is not None else None
            st.insert(0, (ctx.read(mem, a[0], a[1]) if ctx else f"(wordAt {mem} {a[0]})", v))
        elif o == 0x52:
            a, b = pop(), pop()
            mem = f"(mstore {mem} {a[0]} {b[0]})"
            if ctx:
                ctx.memlog.append(("st", a[0], a[1], b[0], b[1]))
            if conc:
                conc.mstore(a[1], b[1])
        elif o == 0x15:
            a = pop()
            t = f"(if {a[0]} = 0 then 1 else 0)"
            val = None if a[1] is None else int(a[1] == 0)
            st.insert(0, (ctx.fact(t, val) if ctx else t, val))
        elif o == 0x19:
            a = pop()
            t = f"(2^256 - 1 - {a[0]})"
            val = None if a[1] is None else M256 - 1 - a[1]
            st.insert(0, (ctx.fact(t, val) if ctx else t, val))
        elif o in (0x10, 0x11, 0x14, 0x12):
            a, b = pop(), pop()
            val = VAL[o](a[1], b[1]) if a[1] is not None and b[1] is not None else None
            term = {0x10: f"(if {a[0]} < {b[0]} then 1 else 0)", 0x11: f"(if {b[0]} < {a[0]} then 1 else 0)",
                    0x14: f"(if {a[0]} = {b[0]} then 1 else 0)", 0x12: f"(wslt {a[0]} {b[0]})"}[o]
            st.insert(0, (ctx.fact(term, val) if ctx else term, val))
        elif o == 0x1A:
            i, x = pop(), pop()
            val = None
            if i[1] is not None and x[1] is not None:
                val = (x[1] >> (8 * (31 - i[1]))) & 255 if i[1] < 32 else 0
            t = f"(if {i[0]} < 32 then {x[0]} / 256 ^ (31 - {i[0]}) % 256 else 0)"
            st.insert(0, (ctx.fact(t, val) if ctx else t, val))
        elif o == 0x30:
            st.insert(0, ("E.self", None))
        elif o == 0x34:
            st.insert(0, ("E.callvalue", 0 if conc else None))
        elif o == 0x36:
            st.insert(0, ("E.cdsize", len(conc.cd) if conc else None))
        elif o == 0x5A:
            st.insert(0, ("E.toEnv.gas", 1 << 40 if conc else None))
        elif o == 0x37:
            d, off, n_ = pop(), pop(), pop()
            mem = f"(writeMem {mem} {d[0]} ((List.range {n_[0]}).map fun i => (E.toEnv.cd ({off[0]} + i)).toNat))"
            if ctx:
                ctx.memlog.append(("wm", d[0], d[1], n_[1], closed(d[0]) and closed(n_[0])))
            if conc:
                for i in range(n_[1]):
                    a = off[1] + i
                    conc.mem[d[1] + i] = conc.cd[a] if a < len(conc.cd) else 0
        elif o == 0x5E:
            d, src, n_ = pop(), pop(), pop()
            mem = f"(writeMem {mem} {d[0]} (readMem {mem} {src[0]} {n_[0]}))"
            if ctx:
                ctx.memlog.append(("wm", d[0], d[1], n_[1], closed(d[0]) and closed(n_[0])))
            if conc:
                conc.mem[d[1]:d[1] + n_[1]] = bytes(conc.mem[src[1]:src[1] + n_[1]])
        else:
            raise SystemExit(f"opcode {o:#x}")
    return st, mem


SEG = {}       # pc -> (size, nvar, instructions)


def segment(pc):
    """The straight-line segment from pc: up to the next single instruction or immutable PUSH32."""
    if pc in SEG:
        return SEG[pc]
    i, out = pc, []
    while len(out) < MAXSEG:
        if i in IMM or run[i] in SINGLE:
            break
        x = ins_at(i)
        out.append(x)
        i += 1 + x[3]
    assert out, pc
    vars_ = []

    def fresh():
        vars_.append(f"x{len(vars_)}")
        return (vars_[-1], None)
    execute(out, [], "mem", fresh)
    SEG[pc] = (i - pc, len(vars_), out)
    return SEG[pc]


def seg_lean(pc):
    size, nvar, seg = SEG[pc]
    ops = ", ".join(op_lean(o, v, n) for _, o, v, n in seg)
    vars_ = []

    def fresh():
        vars_.append(f"x{len(vars_)}")
        return (vars_[-1], None)
    st, mem = execute(seg, [], "mem", fresh)
    xs = " ".join(vars_)
    inp = " :: ".join(vars_ + ["S"])
    out = " :: ".join([t for t, _ in st] + ["S"])
    head = (f"theorem r{pc} (E : Env3) ({xs} : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',"
            if nvar else f"theorem r{pc} (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',")
    return [f"def s{pc} : List Op := [{ops}]", "",
            f"theorem k{pc} : wireSlice {pc} ((assemble s{pc}).map UInt8.toNat) = true ∧ "
            f"seg3OK s{pc} = true ∧ (assemble s{pc}).length = {size} := by decide +kernel", "",
            head, f"    run1 E s{pc} (.running ⟨{inp}, mem⟩, m) =",
            f"      (.running ⟨{out}, {mem}⟩, m') := ⟨_, rfl⟩", ""]


# jump destinations of the whole runtime (code part, before the metadata)
META = int.from_bytes(run[-2:], "big") + 2
CODE_END = len(run) - META
dests, j = [], 0
while j < CODE_END:
    o = run[j]
    if o == 0x5B:
        dests.append(j)
    j += 1 + (o - 0x5F if 0x60 <= o <= 0x7F else 0)


def jd_fact(d):
    assert d in dests, d
    return f"(C.jd {d} (by decide))"


def byte_fact(pc, o):
    assert run[pc] == o and pc not in IMM
    return f"(C.byte {pc} {o} (by decide +kernel))"


class JumpVar(Exception):
    def __init__(self, var):
        self.var = var


class Piece:
    def __init__(self, name, pc, stack, doc, conc, memfacts=None, tf=None):
        self.name, self.pc0, self.doc = name, pc, doc
        self.ctx = Ctx(memfacts, tf)
        self.nsub = 0
        self.vars, self.st = [], []
        for term, val, keep in stack:
            if keep:
                self.st.append((lit(val), val))
            else:
                self.vars.append(f"y{len(self.vars)}")
                self.st.append((self.vars[-1], val))
        self.st0 = list(self.st)
        self.mem, self.rds, self.buf = "mem", "rds", "buf"
        self.pc = pc
        self.hyps, self.outs, self.steps = [], [], []
        self.end = None
        self.conc = conc

    def stack_term(self, st):
        return " :: ".join([t for t, _ in st] + ["S"])

    def state(self):
        return f"⟨{self.pc}, {self.stack_term(self.st)}, {self.mem}, {self.rds}⟩"

    def advance(self, stop, maxsteps=100000):
        first = True
        for _ in range(maxsteps):
            if self.pc == stop and not first:
                return
            first = False
            pc = self.pc
            if pc in IMM:
                nm = IMM[pc]
                self.steps.append(f"run_trans s (run_imm E {pc} {pc + 33} rfl {nm} {IMMLT[nm]} _ _ _ _ C.i{pc})")
                self.st.insert(0, (nm, self.conc.imms[nm]))
                self.pc += 33
                continue
            o = run[pc]
            if o not in SINGLE:
                size, nvar, ins = segment(pc)
                k0 = len(self.ctx.subs)
                rst, rmem = execute(ins, self.st, self.mem)
                self.st, self.mem = execute(ins, self.st, self.mem, conc=self.conc, ctx=self.ctx)
                holes = " ".join(["_"] * (nvar + 2))
                self.steps.append(f"run_trans s (run_segW C {pc} s{pc} {size} k{pc} {pc + size} rfl _ _ _ _ _ _ "
                                  f"(r{pc} E {holes}))")
                text = " ".join(t for t, _ in rst) + " " + rmem
                for lhs, rhs, proof in self.ctx.subs[k0:]:
                    if lhs in text:
                        if proof.startswith("by "):
                            self.nsub += 1
                            self.steps.append(f"RAW have e{self.nsub} : {lhs} = {rhs} := {proof}")
                            self.steps.append(f"RAW rw [e{self.nsub}] at s")
                        else:
                            self.steps.append(f"RAW rw [{proof}] at s")
                        text = text.replace(lhs, rhs)
                assert text == " ".join(t for t, _ in self.st) + " " + self.mem, (self.name, pc)
                self.pc += size
                continue
            if o == 0x5B:
                self.steps.append(f"run_trans s (run_jumpdest E {pc} {pc + 1} rfl _ _ _ _ {byte_fact(pc, o)})")
                self.pc += 1
            elif o == 0x56:
                d = self.st.pop(0)
                if d[0] != lit(d[1]) and d[0].startswith("y") and d[0][1:].isdigit():
                    raise JumpVar(d[0])
                assert d[0] == lit(d[1]), (self.name, pc, d)
                self.steps.append(f"run_trans s (run_jump E {pc} {d[1]} _ _ _ _ {byte_fact(pc, o)} {jd_fact(d[1])})")
                self.pc = d[1]
            elif o == 0x57:
                d, c = self.st.pop(0), self.st.pop(0)
                assert d[0] == lit(d[1]), (self.name, pc, d)
                take = c[1] != 0
                if closed(c[0]):
                    assert (c[1] != 0) == take
                    proof = "(by decide +kernel)"
                else:
                    h = f"hb{pc}"
                    k = sum(1 for x in self.hyps if x[0] == h or x[0].startswith(h + "_"))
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
            elif o == 0xF3 or o == 0xFD:
                a, n_ = self.st[0], self.st[1]
                k = "ret" if o == 0xF3 else "rev"
                e = "end_return" if o == 0xF3 else "end_revert"
                self.end = (f"(.{k} (readMem {self.mem} {a[0]} {n_[0]}))",
                            f"run_end s ({e} E {pc} _ _ _ _ _ _ {byte_fact(pc, o)})")
                return
            else:
                raise SystemExit(f"{self.name}: opcode {o:#x} at {pc}")
        raise SystemExit(f"{self.name}: no stop")

    def emit(self):
        vs = (" (" + " ".join(self.vars) + " : Nat)") if self.vars else ""
        lines = []
        if getattr(self, "memdef", False) and self.mem != "mem":
            used = sorted(set(re.findall(r"\by\d+\b", self.mem)), key=lambda v: int(v[1:]))
            lines += [f"/-- The memory at the end of `{self.name}`. -/",
                      f"def {self.name}_mem (E : Env3) (mem : Nat → Nat)" + (f" ({' '.join(used)} : Nat)" if used else "")
                      + " : Nat → Nat :=", f"  {self.mem}", ""]
            raw = self.mem
            self.mem = f"({self.name}_mem E mem{''.join(' ' + u for u in used)})"
            if "(swo " in raw:
              lines += ["set_option linter.unusedSimpArgs false in", f"theorem {self.name}_mem_raw (E : Env3) (mem : Nat → Nat)"
                      + (f" ({' '.join(used)} : Nat)" if used else "") + " :",
                      f"    {self.mem[1:-1]} =", f"      {swo_expand(raw)} := by",
                      f"  unfold {self.name}_mem; simp only [swo, ↓reduceIte, Bool.false_eq_true]", ""]
              self.memraw = True
            if self.end:
                self.end = (self.end[0].replace(raw, self.mem), self.end[1])
        lines += [f"/-- {self.doc} -/",
                 f"theorem {self.name} (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) "
                 f"(C : WireCode E v44 v65 v87 h44 h65 h87){vs}",
                 "    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)"]
        for a, (v, h) in sorted(self.ctx.memfacts.items()):
            lines.append(f"    ({h} : wordAt mem {a} = {lit(v)})")
        for h, t in self.ctx.tf_used.items():
            lines.append(f"    ({h} : {t})")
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
            if s.startswith("RAW "):
                lines.append("  " + s[4:])
            else:
                lines.append(f"  replace s := {s}")
        if getattr(self, "memraw", False):
            lines.append(f"  rw [{self.name}_mem_raw]")
        lines.append(f"  exact {self.end[1] if self.end else 's'}")
        lines.append("")
        return lines


# ------------------------------------------------------------------ scenarios
IMMS = {"v44": 0x4444, "v65": 0x6565, "v87": 0x8787, "h44": 0x1444, "h65": 0x1565, "h87": 0x1787}


def abi_bytes_call(sel, key, extra_words=(), tail=b""):
    """Calldata of f(bytes) (or f(bytes, words...)) with the canonical head."""
    head = sel.to_bytes(4, "big")
    nhead = 1 + len(extra_words)
    body = (32 * nhead).to_bytes(32, "big") + b"".join(w.to_bytes(32, "big") for w in extra_words)
    body += len(key).to_bytes(32, "big") + key + b"\0" * ((-len(key)) % 32) + tail
    return head + body


def follow(name, cd, cuts, doc, final=None):
    """Pieces along the path of a concrete calldata from pc 0, cut at `cuts` (pc values, in order of
    visit, or (pc, options) where the options of the piece that starts there are `memfacts` (facts on
    its start memory), `tf` (term facts) and `keep` (indices of the start stack that stay literals));
    with `final`, the last cut ends the path (no piece after it)."""
    conc = Conc(cd, IMMS)
    p = Piece(f"{name}0", 0, [], doc, conc)
    pieces = []
    for k, c in enumerate(cuts + [None]):
        if c is None and final:
            break
        opts = {}
        if isinstance(c, tuple):
            c, opts = c
        p.advance(c if c is not None else -1)
        pieces.append(p)
        if p.end:
            break
        keep = opts.get("keep", ())
        stk = [(t, v, (v is not None and t == lit(v)) or i in keep) for i, (t, v) in enumerate(p.st)]
        nxt = Piece(f"{name}{k + 1}", p.pc, stk, doc, conc, opts.get("memfacts"), opts.get("tf"))
        nxt.st0 = list(nxt.st)
        p = nxt
    return pieces


SCEN = []
EXPAND, SETKEY, VERIFY = 0xf7c01dce, 0x218ebfa3, 0x024ad318


def abstract(name, cd, start, occ, stop, doc, keep=(), kept_values=False):
    """The piece from the `occ`-th visit of `start` (1 = first) to the next visit of `stop`, on a stack of
    variables: an entry stays a literal only if it is a jump target of the piece (found by retrying)
    or its index is in `keep`."""
    conc = Conc(cd, IMMS)
    p = Piece("scout", 0, [], "", conc)
    for _ in range(occ):
        p.advance(start)
    import copy
    base_st, base_conc = list(p.st), conc
    keep = set(keep)
    while True:
        c2 = copy.deepcopy(base_conc)
        stk = [(t, v, i in keep) for i, (t, v) in enumerate(base_st)]
        q = Piece(name, start, stk, doc, c2)
        try:
            q.advance(stop)
            q.memdef = True
            return q
        except JumpVar as e:
            idx = int(e.var[1:])
            # the index of the variable in the start stack
            pos = [i for i, (t, v, k) in enumerate(stk) if not k]
            keep.add(pos[idx])


def mode_key(b0, rest=b""):
    return bytes([b0]) + rest


# expandKey(bytes) whose level bits are 0: BadWireKey
BYTE0_ = "(if 0 < 32 then (cdword E.toEnv.cd y0) / 256 ^ (31 - 0) % 256 else 0)"
SCEN.append(("wExpandLevel0", abi_bytes_call(EXPAND, mode_key(0x00, b"\x11" * 40)),
             [(4625, {"memfacts": {64: (128, "hm64")},
                      "tf": [(lambda t: t == f"(wshr 6 {BYTE0_})", "0", "hlev0")]})],
             "expandKey(bytes) with a key whose level bits (6 and 7 of the mode) are 0: revert with BadWireKey()."))

import random as _random
_r = _random.Random(1)
KEY44 = bytes([0x40]) + (0xffff).to_bytes(2, "big") + bytes(_r.randrange(256) for _ in range(64 + 20 * 736))
CD44 = abi_bytes_call(EXPAND, KEY44)
BYTE0 = "(if 0 < 32 then (cdword E.toEnv.cd y0) / 256 ^ (31 - 0) % 256 else 0)"
for lv, (k, l) in {44: (4, 4), 65: (6, 5), 87: (8, 7)}.items():
    nA = k * l
    m = (nA + 7) // 8
    key = bytes([{44: 0x40, 65: 0x80, 87: 0xC0}[lv]]) + ((1 << nA) - 1).to_bytes(m, "big") + \
        bytes(_r.randrange(256) for _ in range(64 + (k + nA) * 736))
    tf = [(lambda t: t.startswith(f"(wmul (wshr 6 {BYTE0})"), str({44: 1, 65: 2, 87: 3}[lv]), "hlev"),
          (lambda t: t == f"(wand {BYTE0} 63)", "0", "hmode"),
          (lambda t, sh=256 - 8 * m: t == f"(wshr {sh} (wshl 8 (cdword E.toEnv.cd y0)))",
           lit((1 << nA) - 1), "hmask")]
    SCEN.append((f"wExp{lv}_", abi_bytes_call(EXPAND, key),
                 [(4625, {"memfacts": {64: (128, "hm64")}, "tf": tf, "keep": (1, 3)}), 6868],
                 f"expandKey(bytes), ML-DSA-{lv}, mode 0 (t1 in 23-bit fields), all polynomials of A explicit.", True))

ABS = [
    ("wU8", CD44, 1573, 1, 1573, "unpack23: one turn of the loop of eight words (dst < end - 224)."),
    ("wUExit", CD44, 1573, 5, 6868, "unpack23: the end of both loops (dst >= end - 224, dst >= end) and the return "
     "to the loop over the polynomials of t1."),
    ("wT1Next", CD44, 6868, 1, 1573, "The loop over the polynomials of t1: the length word, then unpack23."),
    ("wT1Exit", CD44, 6868, 5, 5511, "The end of the loop over t1: the loop over the polynomials of A."),
    ("wAExplicit", CD44, 5511, 1, 5511, "The loop over A, a polynomial whose bit of the mask is set: the length "
     "word and 32 words of 23-bit fields."),
    ("wAExit", CD44, 5511, 17, -1, "The end of the loop over A: the key ends with its last polynomial; "
     "expandKey returns the expanded key."),
]

PIECES = []
for sc in SCEN:
    PIECES += follow(*sc)
for name, cd, start, occ, stop, doc in ABS:
    PIECES.append(abstract(name, cd, start, occ, stop, doc))

# ------------------------------------------------------------------ output
HDR = "attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword " \
      "writeMem readMem grow"
img = ["/- SPDX-License-Identifier: MIT",
       "   Generated by tools/wire_gen.py from tests/wire/ZKNOX_mldsa_wire.bin-runtime. Do not edit.",
       "   The runtime of the wire front end as one big-endian number: byte `pc` is `wireByte pc`. -/", "",
       "namespace MLDSA.KS.Wire", "",
       f"def wireLen : Nat := {len(run)}", "",
       f"def wireN : Nat := 0x{run.hex()}", "",
       "def wireByte (pc : Nat) : Nat := wireN / 256 ^ (wireLen - 1 - pc) % 256", "",
       "/-- The places of the PUSH32 whose operands the constructor writes (immutables). -/",
       f"def wireImm : List Nat := {sorted(IMM)}", "",
       "/-- A byte of the runtime that the constructor does not write. -/",
       "def wireFree (p : Nat) : Bool := decide (p < wireLen) && wireImm.all fun i => decide (p < i + 1 ∨ i + 33 ≤ p)", "",
       "/-- The JUMPDEST instructions of the code part (before the metadata). -/",
       f"def wireJD : List Nat := {dests}", "",
       "/-- One pass of decoding from `pc` (an opcode 0x60..0x7f is followed by its immediate) that meets the",
       "    elements of `ds`, in increasing order, each at an instruction start whose byte is 0x5b. -/",
       "def jdScan : Nat → Nat → List Nat → Bool",
       "  | _, _, [] => true",
       "  | 0, _, _ :: _ => false",
       "  | f + 1, pc, d :: ds =>",
       "    if d < pc then false",
       "    else",
       "      let o := wireByte pc",
       "      let next := pc + (if 0x60 ≤ o ∧ o ≤ 0x7f then o - 0x5f + 1 else 1)",
       "      if pc = d then o == 0x5b && jdScan f next ds else jdScan f next (d :: ds)", "",
       "/-- The elements of `wireJD` are JUMPDEST instructions of the image: the jump destinations of the EVM. -/",
       "theorem wireJD_valid : jdScan wireLen 0 wireJD = true := by decide +kernel", "",
       "end MLDSA.KS.Wire", ""]
code = ["/- SPDX-License-Identifier: MIT",
        "   Generated by tools/wire_gen.py from tests/wire/ZKNOX_mldsa_wire.bin-runtime. Do not edit.",
        "   The straight-line segments of the wire front end on the paths of Wire/Paths.lean. -/",
        "import MLDSA.KS.Wire.Base", "", "namespace MLDSA.KS.Wire",
        "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3", "", HDR, ""]
for pc in sorted(SEG):
    code += ["set_option maxRecDepth 100000 in" if False else ""] + seg_lean(pc)
code += ["end MLDSA.KS.Wire", ""]
paths = ["/- SPDX-License-Identifier: MIT",
         "   Generated by tools/wire_gen.py from tests/wire/ZKNOX_mldsa_wire.bin-runtime. Do not edit.",
         "   Pieces of the paths of the wire front end. -/",
         "import MLDSA.KS.Wire.Code", "", "namespace MLDSA.KS.Wire",
         "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "", HDR, ""]
for p in PIECES:
    paths += p.emit()
paths += ["end MLDSA.KS.Wire", ""]

OUT = {"MLDSA/KS/Wire/Image.lean": "\n".join(img), "MLDSA/KS/Wire/Code.lean": swo_expand("\n".join(code)),
       "MLDSA/KS/Wire/Paths.lean": "\n".join(paths)}
bad = 0
for rel, text in OUT.items():
    dst = ROOT / rel
    if "--check" in sys.argv:
        if not dst.exists() or dst.read_text() != text:
            print(f"{rel}: differs")
            bad = 1
    else:
        dst.write_text(text)
if "--check" in sys.argv:
    print("wire_gen: " + ("DIFFERENT" if bad else "all files match"))
    sys.exit(bad)
print(f"wrote {len(OUT)} files: {len(SEG)} segments, {len(PIECES)} pieces")
