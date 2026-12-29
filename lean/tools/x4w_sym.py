#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Symbolic pieces of the runtime of ZKNOX_mldsa_wire4x and their Lean text (used by tools/x4w_gen.py).

A piece runs from a pc to the first of a set of pcs, on a stack of variables y0, y1, ... The branches of its JUMPI
are those of a concrete run (tools/x4w_core.py), and their conditions are hypotheses of the piece. STATICCALL and
KECCAK256 end a piece. The method and the form of the statements are those of tools/wire_gen.py."""
import re

from x4w_core import DESTS, IMM, M, RUN, VAL, depth as path_depth, state, trace

MAXSEG, MINSEG = 56, 24
SINGLE = {0x5B, 0x56, 0x57, 0xFA, 0x3D, 0x3E, 0x39, 0xFD, 0xFE, 0xF3, 0x53, 0x20, 0x00}
PLAIN = {0x01: "add", 0x02: "mul", 0x03: "sub", 0x06: "mod", 0x09: "mulmod", 0x16: "and", 0x17: "or", 0x18: "xor",
         0x1B: "shl", 0x1C: "shr", 0x35: "cdl", 0x51: "mload", 0x52: "mstore", 0x50: "pop"}
BIN = {0x01: "wadd", 0x02: "wmul", 0x03: "wsub", 0x06: "wmod", 0x16: "wand", 0x17: "wor", 0x18: "wxor",
       0x1B: "wshl", 0x1C: "wshr"}
OTHER = {0x04, 0x15, 0x19, 0x10, 0x11, 0x12, 0x14, 0x1A, 0x30, 0x34, 0x36, 0x5A, 0x37, 0x5E}


def lit(v):
    return str(v) if v < 1000 else hex(v)


def ins_at(i):
    o = RUN[i]
    n = o - 0x5F if 0x5F <= o <= 0x7F else 0
    return (i, o, int.from_bytes(RUN[i + 1:i + 1 + n].ljust(n, b"\0"), "big"), n)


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


def swar_fold(a, b, made):
    """`wadd a b` as one round `swo o1 o2 o3 x M c` (x + (x and M) * c, operands in any order)."""
    for o1, (pt, x) in ((True, (a, b)), (False, (b, a))):
        p = split_app(pt)
        if not p or p[0] != "wmul" or len(p[1]) != 2 or pt not in made:
            continue
        for o2, (qt, c) in ((True, (p[1][0], p[1][1])), (False, (p[1][1], p[1][0]))):
            q = split_app(qt)
            if not q or q[0] != "wand" or len(q[1]) != 2 or qt not in made or not re.fullmatch(r"\w+", c):
                continue
            for o3, (xx, mm) in ((True, (q[1][0], q[1][1])), (False, (q[1][1], q[1][0]))):
                if xx == x and re.fullmatch(r"0x[0-9a-f]+", mm):
                    f = lambda v: "true" if v else "false"
                    return f"(swo {f(o1)} {f(o2)} {f(o3)} {x} {mm} {c})"
    return None


PURE = set(BIN.values()) | {"wmulmod", "wslt", "if", "then", "else", "swo", "spr", "true", "false"}


def closed(t):
    """A term without variables: its value is decided by `decide +kernel`."""
    return all(w in PURE for w in re.findall(r"[A-Za-z_][\w.']*", re.sub(r"0x[0-9a-f]+", "0", t)))


SW = {(8, "0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00"): "sw8",
      (16, "0xffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000"): "sw16",
      (32, "0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000"): "sw32",
      (32, "0xffffffff00000000"): "sw32lo"}


def or_fold(a, b, made):
    """`wor a b` as a byte swap `swN X`, or as two rounds `spr a b X m1 m2` of the bit spreading."""
    p, q = split_app(a), split_app(b)
    if not p or not q or p[0] != "wand" or q[0] != "wand":
        return None
    u, v = split_app(p[1][0]), split_app(q[1][0])
    if not u or not v or not {a, b, p[1][0], q[1][0]} <= made:
        return None
    if u[0] == "wshl" and v[0] == "wshr" and u[1] == v[1] and (int(u[1][0]), p[1][1]) in SW:
        return f"({SW[int(u[1][0]), p[1][1]]} {u[1][1]})"
    if v[0] == "wshl" and v[1][1] == p[1][0] and u[0] == "wor":
        w = split_app(u[1][0])
        if w and u[1][0] in made and w[0] == "wshl" and w[1][1] == u[1][1]:
            return f"(spr {w[1][0]} {v[1][0]} {u[1][1]} {p[1][1]} {q[1][1]})"
    return None


class Ctx:
    """Substitutions of a piece: values of closed terms, reads of memory through the writes of the piece, and the
    facts asked by the caller (tf: predicate on a term, replacement, name of the hypothesis)."""

    def __init__(self, memfacts=None, tf=None, through=True, sym=None):
        self.subs, self.memlog = [], []
        self.memfacts, self.tf, self.tf_used = memfacts or {}, tf or [], {}
        self.through = through
        self.sym, self.sym_used, self.lt_used = sym or {}, {}, {}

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

    def apart(self, at, av, n, a, aval, nt=None):
        """A proof that n bytes at `at` and the word at `a` are apart."""
        if av is None or n is None:
            return None
        if av + n <= aval:
            side, stmt = "inl", f"{at} + {nt or n} ≤ {a}"
        elif aval + 32 <= av:
            side, stmt = "inr", f"{a} + 32 ≤ {at}"
        else:
            return None
        if closed(at) and closed(a) and closed(nt or "0"):
            return "(by decide +kernel)"
        h = next((k for k, v in self.tf_used.items() if v == stmt), None)
        if h is None:
            h = f"hd{len(self.tf_used)}"
            self.tf_used[h] = stmt
        return f"(Or.{side} {h})"

    def read(self, mem, a, aval):
        lhs = f"(wordAt {mem} {a})"
        known = closed(a) and (aval in self.memfacts or aval in self.sym)
        if aval is None or mem == "mem" and not known:
            return lhs
        steps, saved = [], dict(self.tf_used)

        def fail():
            self.tf_used = saved
            return lhs
        for e in reversed(self.memlog):
            if e[0] == "st":
                _, at, av, vt, vv = e
                if at == a or (av == aval and closed(at) and closed(a)):
                    steps.append("rd_same")
                    if closed(vt):
                        rhs, proof = lit(vv % M), f"by rw [{', '.join(steps)}] <;> decide +kernel"
                    elif re.fullmatch(r"[\w.]+", vt):
                        self.lt_used[vt] = True
                        rhs, proof = vt, f"by rw [{', '.join(steps)}, Nat.mod_eq_of_lt hlt_{vt.replace('.', '_')}]"
                    else:
                        rhs, proof = f"({vt} % 2^256)", f"by rw [{', '.join(steps)}]"
                    self.subs.append((lhs, rhs, proof))
                    return rhs
                if not self.through and not (closed(at) and closed(a)):
                    return fail()
                p = self.apart(at, av, 32, a, aval)
                if not p:
                    return fail()
                steps.append(f"rd_ne _ {at} _ {a} {p}")
            else:
                _, dt, dv, nt, nv = e
                p = self.apart(dt, dv, nv, a, aval, nt)
                if not p:
                    return fail()
                steps.append(f"rd_wm _ {dt} _ {a} (by simp only [readMem, List.length_map, List.length_range, "
                             f"List.length_cons, List.length_nil, Nat.zero_add]; exact {p})")
        if aval in self.memfacts and closed(a):
            val, h = self.memfacts[aval]
            steps.append(h)
            self.subs.append((lhs, lit(val), f"by rw [{', '.join(steps)}]"))
            return lit(val)
        if aval in self.sym and closed(a):
            rhs = self.sym[aval]
            self.sym_used[aval] = rhs
            steps.append(f"hm{aval}")
            self.subs.append((lhs, rhs, f"by rw [{', '.join(steps)}]"))
            return rhs
        if not steps:
            return lhs
        rhs = f"(wordAt mem {a})"
        self.subs.append((lhs, rhs, f"by rw [{', '.join(steps)}]"))
        return rhs


def execute(ins, st, mem, fresh=None, conc=None, ctx=None):
    """Run a segment on a stack of (term, value) pairs, top first, and a memory term. Only the terms made by the
    segment are folded (`swo`, `spr`, `swN`), so that its theorem on variables gives the same terms."""
    st, made = list(st), set()

    def need(k):
        while len(st) < k:
            if fresh is None:
                raise IndexError
            st.append(fresh())

    def pop():
        need(1)
        return st.pop(0)

    def push(t, v):
        made.add(t)
        st.insert(0, (ctx.fact(t, v) if ctx else t, v))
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
                t = swar_fold(a[0], b[0], made) or t
            elif o == 0x17:
                t = or_fold(a[0], b[0], made) or t
            push(t, val)
        elif o == 0x09:
            a, b, m = pop(), pop(), pop()
            val = (a[1] * b[1] % m[1] if m[1] else 0) if None not in (a[1], b[1], m[1]) else None
            push(f"(wmulmod {a[0]} {b[0]} {m[0]})", val)
        elif o == 0x04:
            a, b = pop(), pop()
            val = VAL[o](a[1], b[1]) if a[1] is not None and b[1] is not None else None
            push(f"(if {b[0]} = 0 then 0 else {a[0]} / {b[0]})", val)
        elif o == 0x35:
            a = pop()
            v = int.from_bytes(conc.cdbytes(a[1], 32), "big") if conc else None
            st.insert(0, (f"(cdword E.toEnv.cd {a[0]})", v))
        elif o == 0x51:
            a = pop()
            v = conc.ml(a[1]) if conc else None
            st.insert(0, (ctx.read(mem, a[0], a[1]) if ctx else f"(wordAt {mem} {a[0]})", v))
        elif o == 0x52:
            a, b = pop(), pop()
            mem = f"(mstore {mem} {a[0]} {b[0]})"
            if ctx:
                ctx.memlog.append(("st", a[0], a[1], b[0], b[1]))
            if conc:
                conc.mem[a[1]:a[1] + 32] = b[1].to_bytes(32, "big")
        elif o == 0x15:
            a = pop()
            push(f"(if {a[0]} = 0 then 1 else 0)", None if a[1] is None else int(a[1] == 0))
        elif o == 0x19:
            a = pop()
            push(f"(2^256 - 1 - {a[0]})", None if a[1] is None else M - 1 - a[1])
        elif o in (0x10, 0x11, 0x14, 0x12):
            a, b = pop(), pop()
            val = VAL[o](a[1], b[1]) if a[1] is not None and b[1] is not None else None
            push({0x10: f"(if {a[0]} < {b[0]} then 1 else 0)", 0x11: f"(if {b[0]} < {a[0]} then 1 else 0)",
                  0x14: f"(if {a[0]} = {b[0]} then 1 else 0)", 0x12: f"(wslt {a[0]} {b[0]})"}[o], val)
        elif o == 0x1A:
            i, x = pop(), pop()
            val = None
            if i[1] is not None and x[1] is not None:
                val = (x[1] >> (8 * (31 - i[1]))) & 255 if i[1] < 32 else 0
            push(f"(if {i[0]} < 32 then {x[0]} / 256 ^ (31 - {i[0]}) % 256 else 0)", val)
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
                ctx.memlog.append(("wm", d[0], d[1], n_[0], n_[1]))
            if conc:
                conc.mem[d[1]:d[1] + n_[1]] = conc.cdbytes(off[1], n_[1])
        elif o == 0x5E:
            d, src, n_ = pop(), pop(), pop()
            mem = f"(writeMem {mem} {d[0]} (readMem {mem} {src[0]} {n_[0]}))"
            if ctx:
                ctx.memlog.append(("wm", d[0], d[1], n_[0], n_[1]))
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
        if i in IMM or RUN[i] in SINGLE:
            break
        x = ins_at(i)
        out.append(x)
        i += 1 + x[3]
    else:
        # A long run is cut after a write to memory, where no word is half computed.
        k = next((k for k in range(MAXSEG, MINSEG, -1) if out[k - 1][1] == 0x52), MAXSEG)
        out = out[:k]
        i = out[-1][0] + 1 + out[-1][3]
    assert out, pc
    vars_ = []

    def fresh():
        vars_.append(f"x{len(vars_)}")
        return (vars_[-1], None)
    execute(out, [], "mem", fresh)
    SEG[pc] = (i - pc, len(vars_), out)
    return SEG[pc]


def seg_proof(t):
    """The proof of `r<pc>`: by computation, after unfolding the folded words."""
    names = [n for n in ("swo", "spr", "sw8", "sw16", "sw32", "sw32lo") if f"({n} " in t]
    if not names:
        return "⟨_, rfl⟩"
    if any(n.startswith("sw") and n != "swo" for n in names):
        names += ["M8a", "M8b", "M16a", "M16b", "M32a", "M32b", "M32c", "M32d"]
    if "swo" in names:
        names += ["↓reduceIte", "Bool.false_eq_true"]
    return f"by\n  simp only [{', '.join(names)}]\n  exact ⟨_, rfl⟩"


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
            f"theorem k{pc} : w4Slice {pc} ((assemble s{pc}).map UInt8.toNat) = true ∧ "
            f"seg3OK s{pc} = true ∧ (assemble s{pc}).length = {size} := by decide +kernel", "",
            head, f"    run1 E s{pc} (.running ⟨{inp}, mem⟩, m) =",
            f"      (.running ⟨{out}, {mem}⟩, m') := " + seg_proof(out + mem), ""]


def jd_fact(d):
    assert d in DESTS, d
    return f"(C.jd {d} (by decide))"


def byte_fact(pc, o):
    assert RUN[pc] == o and pc not in IMM
    return f"(C.byte {pc} {o} (by decide +kernel))"


class JumpVar(Exception):
    def __init__(self, var):
        self.var = var


class Piece:
    def __init__(self, name, pc, stack, doc, conc, memfacts=None, tf=None, through=True, sym=None):
        self.name, self.pc0, self.doc = name, pc, doc
        self.ctx = Ctx(memfacts, tf, through, sym)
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
        self.hyps, self.steps = [], []
        self.end, self.memdef = None, True
        self.conc = conc

    def stack_term(self, st):
        return " :: ".join([t for t, _ in st] + ["S"])

    def add(self, s):
        self.steps.append(f"run_trans s ({s})")

    def advance(self, stops, maxsteps=1000000):
        for k in range(maxsteps):
            if self.pc in stops and k:
                return
            self.one()
            if self.end:
                return
        raise SystemExit(f"{self.name}: no stop")

    def one(self):
        pc, st = self.pc, self.st
        if pc in IMM:
            nm = "K." + IMM[pc]
            self.add(f"run_imm E {pc} {pc + 33} rfl {nm} (C.lt256 {nm} (by simp [Imms.all])) _ _ _ _ C.i{pc}")
            st.insert(0, (nm, self.conc.imms[nm[2:]]))
            self.pc += 33
            return
        o = RUN[pc]
        if o not in SINGLE:
            size, nvar, ins = segment(pc)
            k0 = len(self.ctx.subs)
            rst, rmem = execute(ins, st, self.mem)
            self.st, self.mem = execute(ins, st, self.mem, conc=self.conc, ctx=self.ctx)
            holes = " ".join(["_"] * (nvar + 2))
            self.add(f"run_segC C {pc} s{pc} {size} k{pc} {pc + size} rfl _ _ _ _ _ _ (r{pc} E {holes})")
            text = " ".join(t for t, _ in rst) + " " + rmem
            for lhs, rhs, proof in self.ctx.subs[k0:]:
                if lhs in text:
                    if proof.startswith("by "):
                        self.nsub += 1
                        self.steps.append(f"have e{self.nsub} : {lhs} = {rhs} := {proof}")
                        self.steps.append(f"rw [e{self.nsub}] at s")
                    else:
                        self.steps.append(f"rw [{proof}] at s")
                    text = text.replace(lhs, rhs)
            got = " ".join(t for t, _ in self.st) + " " + self.mem
            assert text == got, (self.name, pc, text, got)
            self.pc += size
            return
        if o == 0x5B:
            self.add(f"run_jumpdest E {pc} {pc + 1} rfl _ _ _ _ {byte_fact(pc, o)}")
            self.pc += 1
        elif o == 0x56:
            d = st.pop(0)
            if d[0] != lit(d[1]) and re.fullmatch(r"y\d+", d[0]):
                raise JumpVar(d[0])
            assert d[0] == lit(d[1]), (self.name, pc, d)
            self.add(f"run_jump E {pc} {d[1]} _ _ _ _ {byte_fact(pc, o)} {jd_fact(d[1])}")
            self.pc = d[1]
        elif o == 0x57:
            d, c = st.pop(0), st.pop(0)
            assert d[0] == lit(d[1]), (self.name, pc, d)
            take = c[1] != 0
            if closed(c[0]):
                proof = "(by decide +kernel)"
            else:
                h = f"hb{pc}"
                k = sum(1 for x in self.hyps if x[0] == h or x[0].startswith(h + "_"))
                h = h if k == 0 else f"{h}_{k}"
                self.hyps.append((h, f"{c[0]} {'≠' if take else '='} 0"))
                proof = h
            if take:
                self.add(f"run_jumpi_yes E {pc} {d[1]} _ _ _ _ _ {byte_fact(pc, o)} {proof} {jd_fact(d[1])}")
                self.pc = d[1]
            else:
                self.add(f"run_jumpi_no E {pc} {pc + 1} rfl _ _ _ _ _ _ {byte_fact(pc, o)} {proof}")
                self.pc += 1
        elif o == 0x53:
            a, v = st.pop(0), st.pop(0)
            self.add(f"run_mstore8 E {pc} {pc + 1} rfl _ _ _ _ _ _ {byte_fact(pc, o)}")
            self.mem = f"(writeMem {self.mem} {a[0]} [{v[0]} % 256])"
            self.ctx.memlog.append(("wm", a[0], a[1], "1", 1))
            self.conc.mem[a[1]] = v[1] & 255
            self.pc += 1
        elif o == 0x3D:
            self.add(f"run_rdsize E {pc} {pc + 1} rfl _ _ _ _ {byte_fact(pc, o)}")
            st.insert(0, (self.rds, len(self.conc.rd)))
            self.pc += 1
        elif o == 0x3E:
            d, off, n = st.pop(0), st.pop(0), st.pop(0)
            h = f"hrd{pc}"
            self.hyps.append((h, f"{off[0]} + {n[0]} ≤ {self.buf}.length"))
            self.add(f"run_rdcopy E {pc} {pc + 1} rfl _ _ _ _ _ _ _ {byte_fact(pc, o)} {h}")
            self.mem = f"(writeMem {self.mem} {d[0]} (({self.buf}.drop {off[0]}).take {n[0]}))"
            self.ctx.memlog.append(("wm", d[0], None, n[0], n[1]))
            self.pc += 1
        elif o in (0xF3, 0xFD):
            a, n = st[0], st[1]
            k, e = ("ret", "end_return") if o == 0xF3 else ("rev", "end_revert")
            self.end = (f"(.{k} (readMem {self.mem} {a[0]} {n[0]}))",
                        f"run_end s ({e} E {pc} _ _ _ _ _ _ {byte_fact(pc, o)})")
        else:
            raise SystemExit(f"{self.name}: opcode {o:#x} at {pc} is not a stop")

    def start(self):
        return f"⟨{self.pc0}, {self.stack_term(self.st0)}, mem, rds⟩"

    def binders(self):
        out = [f"({h} : wordAt mem {a} = {lit(v)})" for a, (v, h) in sorted(self.ctx.memfacts.items())]
        out += [f"(hm{a} : wordAt mem {a} = {v})" for a, v in self.ctx.sym_used.items()]
        out += [f"(hlt_{v.replace('.', '_')} : {v} < 2^256)" for v in self.ctx.lt_used]
        out += [f"({h} : {t})" for h, t in self.ctx.tf_used.items()]
        return out + [f"({h} : {t})" for h, t in self.hyps]

    def emit(self):
        sv = list(self.ctx.sym_used.values())
        vs = (" (" + " ".join(self.vars + sv) + " : Nat)") if self.vars + sv else ""
        lines = []
        if self.memdef and self.mem != "mem" and "buf" not in self.mem:
            used = sorted(set(re.findall(r"\by\d+\b", self.mem)), key=lambda v: int(v[1:]))
            used += [v for v in sv if re.search(rf"\b{v}\b", self.mem)]
            kb = " K" if "K." in self.mem else ""
            ub = (" (K : Imms)" if kb else "") + (f" ({' '.join(used)} : Nat)" if used else "")
            rb = " (rds : Nat)" if re.search(r"\brds\b", self.mem) else ""
            lines += [f"/-- The memory at the end of `{self.name}`. -/",
                      f"def {self.name}_mem (E : Env3) (mem : Nat → Nat){ub}{rb} : Nat → Nat :=", f"  {self.mem}", ""]
            raw = self.mem
            self.mem = f"({self.name}_mem E mem{kb}{''.join(' ' + u for u in used)}{' rds' if rb else ''})"
            if self.end:
                self.end = (self.end[0].replace(raw, self.mem), self.end[1])
        lines += [f"/-- {self.doc} -/",
                  f"theorem {self.name} (E : Env3) (K : Imms) (C : W4Code E K){vs}",
                  "    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)"]
        lines += [f"    {b}" for b in self.binders()]
        lines[-1] += " :"
        if self.end:
            lines.append(f"    RunEnd E {self.start()} buf {self.end[0]} := by")
        else:
            lines.append(f"    Run E {self.start()} buf")
            lines.append(f"      ⟨{self.pc}, {self.stack_term(self.st)}, {self.mem}, {self.rds}⟩ {self.buf} := by")
        first = self.steps[0].replace("run_trans s (", "", 1)[:-1]
        lines.append(f"  have s : Run E {self.start()} buf _ _ := {first}")
        for s in self.steps[1:]:
            lines.append(f"  {s}" if s.startswith(("have ", "rw ")) else f"  replace s := {s}")
        lines.append(f"  exact {self.end[1] if self.end else 's'}")
        return lines + [""]


def piece(name, cd, start, stops, doc, pred=None, keep=(), memdef=True, tf=None, memfacts=None, trim=True, through=True,
          sym=None, n=0, poke=None):
    """The piece from a visit of `start` to the first stop, on a stack of variables, at the first visit whose path
    (the pcs from `start` to the stop) satisfies `pred`."""
    tr = trace(cd)[0]
    stops = set(stops)
    for t, pc in enumerate(tr):
        if pc != start:
            continue
        if poke:
            m = state(cd, t)
            poke(m)
            m0 = m.copy()
            tr, t = [], 0
            while m.pc not in stops or not tr:
                tr.append(m.pc)
                m.step()
            tr.append(m.pc)
        u = t + 1
        while u < len(tr) and tr[u] not in stops:
            u += 1
        if u == len(tr) and stops:
            continue
        path = tr[t:u + 1]
        if start not in path[1:-1] and (pred is None or pred(path, tr[u + 1:u + 3000])):
            if n == 0:
                break
            n -= 1
    else:
        raise SystemExit(f"{name}: no visit of {start} with the path asked")
    m = m0 if poke else state(cd, t)
    base = [(lit(v), v) for v in reversed(m.st)]
    keep, depth = set(keep), path_depth(tr[t:u]) if trim else len(base)
    while True:
        stk = [(a, v, i in keep) for i, (a, v) in enumerate(base[:depth])]
        r = Piece(name, start, stk, doc, m.copy(), memfacts, tf, through, sym)
        r.memdef = memdef
        try:
            r.advance(stops)
            return r
        except JumpVar as e:
            keep.add([i for i, x in enumerate(stk) if not x[2]][int(e.var[1:])])
        except IndexError:
            assert depth < len(base), name
            depth += 1
