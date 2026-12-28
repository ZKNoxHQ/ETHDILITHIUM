#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Generate the Lean files of the inverse kernel proof from fast/inverse.hex.

Run from bench/key-specific. The emitted proofs are checked by Lean; this
script only chooses the order of the rewriting steps and the lane formulas.
"""
import random, sys
from pathlib import Path

Q = 8380417
M = 2**256
OUT = Path(__file__).resolve().parents[1] / "MLDSA/KS/Inv"
CODE = bytes.fromhex(Path("fast/inverse.hex").read_text())
OPN = {1: "add", 2: "mul", 3: "sub", 6: "mod", 9: "mulmod", 0x16: "and", 0x17: "or", 0x18: "xor",
       0x1b: "shl", 0x1c: "shr", 0x35: "cdl", 0x50: "pop", 0x51: "mload", 0x52: "mstore", 0xf3: "ret"}
L16 = 16 * Q * (1 + 2**64 + 2**128 + 2**192)
L6 = 6 * Q * (1 + 2**64 + 2**128 + 2**192)
LO = 0xffffffff * (1 + 2**64 + 2**128 + 2**192)
HI = (2**64 - 2**32) * (1 + 2**64 + 2**128 + 2**192)
SC = Q << 192
MX = 2**256 - 1
REGS = ["z0", "z1", "z2", "z3", "z4", "z5", "z6", "l16", "mx", "l6", "lo", "hi", "sc"]
REGV = {"z0": 0, "z1": 0, "z2": 0, "z3": 0, "z4": 0, "z5": 0, "z6": 0,
        "l16": L16, "mx": MX, "l6": L6, "lo": LO, "hi": HI, "sc": SC}


def ops(lo, hi):
    out, i = [], lo
    while i < hi:
        o = CODE[i]
        if 0x5f <= o <= 0x7f:
            n = o - 0x5f
            out.append(("push", n, int.from_bytes(CODE[i + 1:i + 1 + n], "big")))
            i += 1 + n
            continue
        if 0x80 <= o <= 0x8f:
            out.append(("dup", o - 0x7f))
        elif 0x90 <= o <= 0x9f:
            out.append(("swap", o - 0x8f))
        else:
            out.append((OPN[o],))
        i += 1
    assert i == hi
    return out


def lean_op(o):
    if o[0] == "push":
        return f".push {o[1]} {o[2]}"
    if o[0] in ("dup", "swap"):
        return f".{o[0]} {o[1]}"
    return "." + {"and": "and", "cdl": "cdl"}.get(o[0], o[0])


class Sym:
    """Symbolic execution of straight-line code with memoized nodes."""

    def __init__(self, stack):
        self.nodes = []
        self.stack = [self.node(("reg", r)) for r in stack]
        self.stores = []

    def node(self, n):
        self.nodes.append(n)
        return len(self.nodes) - 1

    def run(self, seq):
        st = self.stack
        for o in seq:
            k = o[0]
            if k == "push":
                st.append(self.node(("num", o[2])))
            elif k == "dup":
                st.append(st[-o[1]])
            elif k == "swap":
                st[-1], st[-1 - o[1]] = st[-1 - o[1]], st[-1]
            elif k == "pop":
                st.pop()
            elif k == "cdl":
                a = self.nodes[st.pop()]
                assert a[0] == "num"
                st.append(self.node(("cd", a[1])))
            elif k == "mstore":
                a = self.nodes[st.pop()]
                assert a[0] == "num"
                self.stores.append((a[1], st.pop()))
            elif k == "mulmod":
                a, b, n = st.pop(), st.pop(), st.pop()
                st.append(self.node(("mulmod", a, b, n)))
            else:
                a, b = st.pop(), st.pop()
                st.append(self.node((k, a, b)))

    def expr(self, i, regs=None):
        n = self.nodes[i]
        k = n[0]
        if k == "reg":
            return n[1] if regs is None else str(regs[n[1]])
        if k == "num":
            return str(n[1])
        if k == "cd":
            return f"(cdword cd {n[1]})"
        f = {"add": "wadd", "mul": "wmul", "sub": "wsub", "and": "wand", "or": "wor", "xor": "wxor",
             "mulmod": "wmulmod", "shl": "wshl", "shr": "wshr", "mod": "wmod"}[k]
        return "(" + f + " " + " ".join(self.expr(a, regs) for a in n[1:]) + ")"

    def value(self, i, env):
        n = self.nodes[i]
        k = n[0]
        if k == "reg":
            return REGV[n[1]]
        if k == "num":
            return n[1]
        if k == "cd":
            return env(n[1])
        v = [self.value(a, env) for a in n[1:]]
        a, b = v[0], v[1]
        if k == "add":
            return (a + b) % M
        if k == "mul":
            return a * b % M
        if k == "sub":
            return (a - b) % M
        if k == "and":
            return a & b
        if k == "mulmod":
            return a * b % v[2] if v[2] else 0
        raise ValueError(k)


def factor(r):
    return (2**64 * r + Q - 1) // Q + 2048


def root_of(c):
    for r in range(max(0, c * Q // 2**64 - 3), c * Q // 2**64 + 3):
        if r < Q and factor(r) == c:
            return r
    return None


class Lanes:
    """Lane formulas and the rewriting proof of one straight-line segment."""

    def __init__(self, sym, var):
        self.s, self.var, self.memo, self.steps, self.facts = sym, var, {}, [], {}

    def lanes(self, i):
        if i in self.memo:
            return self.memo[i]
        s = self.s
        n = s.nodes[i]
        k = n[0]
        res = None
        if k == "cd":
            res = self.var(n[1])
        elif k == "reg" and n[1] in ("l16", "l6"):
            res = [str(REGV[n[1]] % 2**64)] * 4
        elif k == "add":
            a, b = self.lanes(n[1]), self.lanes(n[2])
            res = [f"({x} + {y})" for x, y in zip(a, b)]
            self.steps.append(("wadd_pk", a, b, res))
        elif k == "sub":
            a, b = self.lanes(n[1]), self.lanes(n[2])
            res = [f"({x} - {y})" for x, y in zip(a, b)]
            self.steps.append(("wsub_pk", a, b, res))
        elif k == "and" and s.nodes[n[1]] == ("reg", "lo"):
            mm = s.nodes[n[2]]
            assert mm[0] == "mulmod" and s.nodes[mm[1]] == ("reg", "sc") and s.nodes[mm[3]] == ("reg", "mx")
            hh = s.nodes[mm[2]]
            assert hh[0] == "and" and s.nodes[hh[1]] == ("reg", "hi")
            p = s.nodes[hh[2]]
            if p[0] == "add":
                m2, m1 = s.nodes[p[1]], s.nodes[p[2]]
                assert m2[0] == "mul" and m1[0] == "mul"
                cb, ca = s.nodes[m2[1]], s.nodes[m1[1]]
                if cb[0] == "reg":
                    raise ValueError("register coefficient")
                A, B = root_of(ca[1]), root_of(cb[1])
                assert A is not None and B is not None
                x, y = self.lanes(m1[2]), self.lanes(m2[2])
                self.facts[ca[1]] = A
                self.facts[cb[1]] = B
                res = [f"(({A} * {u} + {B} * {v}) % 8380417)" for u, v in zip(x, y)]
                self.steps.append(("rec_pair", A, B, x, y, res))
            else:
                assert p[0] == "mul"
                c = s.nodes[p[1]]
                cval = c[1] if c[0] == "num" else REGV.get(c[1])
                A = root_of(cval)
                assert A is not None, c
                x = self.lanes(p[2])
                self.facts[cval] = A
                res = [f"(({A} * {u}) % 8380417)" for u in x]
                self.steps.append(("rec_single", A, x, res))
        else:
            raise ValueError(n)
        self.memo[i] = res
        return res


def pk(ls):
    return "(pk " + " ".join(ls) + ")"


def proof_lines(lanes, hyps):
    out = []
    for st in lanes.steps:
        if st[0] in ("wadd_pk", "wsub_pk"):
            a, b = st[1], st[2]
            if st[0] == "wadd_pk":
                conds = " ".join(f"(by omega)" for _ in range(4))
            else:
                conds = " ".join(f"⟨by omega, by omega⟩" for _ in range(4))
            out.append(f"  rw [{st[0]} {' '.join(a)} {' '.join(b)} {conds}]")
        elif st[0] == "rec_pair":
            A, B, x, y = st[1:5]
            conds = " ".join("⟨by omega, by omega⟩" for _ in range(4))
            out.append(f"  rw [rec_pair {A} {B} {' '.join(x)} {' '.join(y)} (by decide) (by decide) {conds}]")
        else:
            A, x = st[1], st[2]
            conds = " ".join("⟨by omega, by omega⟩" for _ in range(4))
            out.append(f"  rw [rec_single {A} {' '.join(x)} (by decide) {conds}]")
    return out


# ---------------------------------------------------------------------------
# Octets: blocks 7..2 share one template.

OCT_STARTS = [188 + 327 * i for i in range(6)]
OCT_LEN = 327


def oct_template():
    blocks = [ops(s, s + OCT_LEN) for s in OCT_STARTS]
    shape = lambda b: [o if o[0] != "push" else ("push", o[1]) for o in b]
    assert all(shape(b) == shape(blocks[0]) for b in blocks)
    bases = []
    consts = []
    for b in blocks:
        cds = [o[2] for o in b if o[0] == "push" and o[1] == 2]
        base = min(cds)
        assert all(0 <= c - base <= 224 and (c - base) % 32 == 0 for c in cds)
        bases.append(base)
        consts.append([o[2] for o in b if o[0] == "push" and o[1] != 2])
    tmpl = []
    ki = 0
    for o in blocks[0]:
        if o[0] == "push" and o[1] == 2:
            tmpl.append(f".push 2 (b + {o[2] - bases[0]})")
        elif o[0] == "push":
            tmpl.append(f".push {o[1]} (K {ki})")
            ki += 1
        else:
            tmpl.append(lean_op(o))
    return blocks, bases, consts, tmpl


def oct_stores_lean(block):
    """Stores of one octet as Lean lets over the register variables."""
    sym = Sym(REGS)
    sym.run(block)
    assert [sym.nodes[i] for i in sym.stack] == [("reg", r) for r in REGS]
    base = min(a for a, _ in sym.stores)
    kidx = {}
    for o in block:
        if o[0] == "push" and o[1] != 2:
            kidx.setdefault(o[2], len(kidx))
    names, lines = {}, []

    def nm(i):
        n = sym.nodes[i]
        if n[0] == "reg":
            return n[1]
        if n[0] == "num":
            return f"(K {kidx[n[1]]})"
        if n[0] == "cd":
            return f"(cdword cd (b + {n[1] - base}))"
        if i not in names:
            args = [nm(a) for a in n[1:]]
            f = {"add": "wadd", "mul": "wmul", "sub": "wsub", "and": "wand", "mulmod": "wmulmod"}[n[0]]
            names[i] = f"t{len(names)}"
            lines.append(f"  let {names[i]} := {f} {' '.join(args)}")
        return names[i]

    outs = [(a - base, nm(v)) for a, v in sym.stores]
    return lines, outs


def gen_octets():
    blocks, bases, consts, tmpl = oct_template()
    assert len(set(map(len, consts))) == 1 and all(len(set(c)) == len(c) for c in consts)
    lines, outs = oct_stores_lean(blocks[0])
    L = []
    L.append("/-- One octet of blocks 7..2: base address b and constants K 0..12. -/")
    L.append("def octOps (b : Nat) (K : Nat → Nat) : List Op :=")
    L.append("  [" + ",\n   ".join(", ".join(tmpl[i:i + 8]) for i in range(0, len(tmpl), 8)) + "]")
    L.append("")
    L.append("/-- Stores of one octet in program order, over the register values. -/")
    L.append("def octStores (cd : Nat → UInt8) (b : Nat) (K : Nat → Nat) (l16 mx l6 lo hi sc : Nat) :")
    L.append("    List (Nat × Nat) :=")
    L += lines
    L.append("  [" + ", ".join(f"(b + {a}, {v})" for a, v in outs) + "]")
    L.append("")
    L.append("def octBase : List Nat := [" + ", ".join(map(str, bases)) + "]")
    L.append("def octK : List (List Nat) :=")
    L.append("  [" + ",\n   ".join("[" + ", ".join(map(str, c)) + "]" for c in consts) + "]")
    return L


# ---------------------------------------------------------------------------
# Generic straight-line segments with memory.

class MSym(Sym):
    """Symbolic execution tracking memory states for MLOAD."""

    def __init__(self, names):
        self.nodes, self.stores, self.mem = [], [], 0
        self.stack = [self.node(("in", n)) for n in names]

    def run(self, seq):
        st = self.stack
        for o in seq:
            if o[0] == "mload":
                a = self.nodes[st.pop()]
                assert a[0] == "num"
                st.append(self.node(("mload", self.mem, a[1])))
            elif o[0] == "mstore":
                a = self.nodes[st.pop()]
                assert a[0] == "num"
                self.stores.append((a[1], st.pop()))
                self.mem += 1
            elif o[0] in ("shl", "shr", "xor", "or"):
                a, b = st.pop(), st.pop()
                st.append(self.node((o[0], a, b)))
            else:
                Sym.run(self, [o])


BIG = 1 << 16
COLS = (2778, 5507)
COL_BOUNDS = [2778, 3113, 3454, 3798, 4142, 4486, 4830, 5174, 5507]


def emit_segment(name, lo, hi, names):
    """Lean op list, outcome and execution theorem of code[lo:hi).

    names: input stack bottom first; "0" is a literal zero, other names are
    Lean variables. Pushes of 2^16 or more become K i (in program order)."""
    seq = ops(lo, hi)
    sym = MSym(names)
    sym.run(seq)
    kvals = []
    tm = []
    for o in seq:
        if o[0] == "push" and o[2] >= BIG:
            if o[2] not in kvals:
                kvals.append(o[2])
            tm.append(f".push {o[1]} (K {kvals.index(o[2])})")
        else:
            tm.append(lean_op(o))
    kpos = {}
    for i, v in enumerate(kvals):
        kpos.setdefault(v, i)
    names_l, lines = {}, []
    mems = ["m"]
    store_iter = iter(sym.stores)

    def nm(i):
        n = sym.nodes[i]
        if n[0] == "in":
            return n[1]
        if n[0] == "num":
            return f"(K {kpos[n[1]]})" if n[1] >= BIG else str(n[1])
        if n[0] == "cd":
            return f"(cdword cd {n[1]})"
        if i not in names_l:
            if n[0] == "mload":
                need_mem(n[1])
                expr = f"wordAt {mems[n[1]]} {n[2]}"
            else:
                f = {"add": "wadd", "mul": "wmul", "sub": "wsub", "and": "wand", "mulmod": "wmulmod",
                     "or": "wor", "xor": "wxor", "shl": "wshl", "shr": "wshr", "mod": "wmod"}[n[0]]
                expr = f + " " + " ".join(nm(a) for a in n[1:])
            names_l[i] = f"v{len(names_l)}"
            lines.append(f"  let {names_l[i]} := {expr}")
        return names_l[i]

    done = [0]

    def need_mem(k):
        while len(mems) <= k:
            a, v = sym.stores[len(mems) - 1]
            vv = nm(v)
            mems.append(f"m{len(mems)}")
            lines.append(f"  let {mems[-1]} := mstore {mems[-2]} {a} {vv}")

    outs = [nm(i) for i in sym.stack]
    need_mem(len(sym.stores))
    vars_ = sorted({n for n in names if n != "0"}, key=names.index)
    sig = " ".join(vars_)
    L = []
    L.append(f"def {name}Ops (K : Nat → Nat) : List Op :=")
    L.append("  [" + ",\n   ".join(", ".join(tm[i:i + 8]) for i in range(0, len(tm), 8)) + "]")
    L.append("")
    L.append(f"def {name}K : List Nat := [" + ", ".join(map(str, kvals)) + "]")
    L.append("")
    L.append(f"/-- Stack (top first) and memory after the segment. -/")
    L.append(f"def {name}Out (cd : Nat → UInt8) (m : Nat → Nat) (K : Nat → Nat)" +
             (f" ({sig} : Nat)" if sig else "") + " : List Nat × (Nat → Nat) :=")
    L += lines
    L.append("  ([" + ", ".join(reversed(outs)) + f"], {mems[-1]})")
    L.append("")
    instack = " :: ".join(reversed(names)) + (" :: S" if names else "S")
    outcall = f"{name}Out cd m K" + (f" {sig}" if sig else "")
    L.append("set_option maxRecDepth 100000 in")
    L.append(f"theorem {name}_run (cd : Nat → UInt8) (m : Nat → Nat) (K : Nat → Nat)" +
             (f" ({sig} : Nat)" if sig else "") + " (S : List Nat) :")
    L.append(f"    run cd ({name}Ops K) (.running ⟨{instack}, m⟩) =")
    L.append(f"      .running ⟨({outcall}).1 ++ S, ({outcall}).2⟩ := rfl")
    return L, kvals, sym


# ---------------------------------------------------------------------------
# Column specifications.

COL_SLOTS = [4, 0, 5, 7, 3, 6, 1, 2]
# Stack after blocks 1 and 0 (top first), see Blk10.lean.
STACK0 = [("+",), ("-",), ("u", 0, 0), ("u", 0, 5), ("u", 0, 7), ("u", 0, 3), ("u", 0, 6), ("u", 0, 1),
          ("u", 0, 2), ("u", 1, 2), ("z",), ("u", 1, 0), ("u", 1, 4)]
# The last column leaves blocks 3 and 5 of slot 2 on the stack, top first.
LAST_STACK = [3, 5]


def stack_lean(e):
    if e[0] == "+":
        return "(W4 (fun l => u 0 4 l + u 1 4 l))"
    if e[0] == "-":
        return "(W4 (fun l => u 0 4 l - u 1 4 l))"
    if e[0] == "z":
        return "0"
    return f"(W4 (u {e[1]} {e[2]}))"


def gen_col_specs():
    out = []
    st = list(STACK0)
    for k, (a, b) in enumerate(zip(COL_BOUNDS, COL_BOUNDS[1:])):
        c = COL_SLOTS[k]
        names = [f"s{i}" for i in range(len(st))][::-1]
        sym = MSym(names)
        sym.run(ops(a, b))
        loads = sorted({n[2] for n in sym.nodes if n[0] == "mload"})
        blocks = []
        for ad in loads:
            j, r = divmod(ad - 24 - 32 * c, 256)
            assert r == 0 and 0 <= j < 8, ad
            blocks.append(j)
        stores = []
        for ad, _ in sym.stores:
            j, r = divmod(ad - 24 - 32 * c, 256)
            assert r == 0 and 0 <= j < 8, ad
            stores.append(j)
        outs = []
        for n in sym.stack[::-1]:
            node = sym.nodes[n]
            outs.append(("in", int(node[1][1:])) if node[0] == "in" else ("new",))
        new_vals = iter(LAST_STACK)
        out_lean = []
        next_st = []
        for o in outs:
            if o[0] == "in":
                out_lean.append(stack_lean(st[o[1]]))
                next_st.append(st[o[1]])
            else:
                j = next(new_vals)
                out_lean.append(f"(colWord u {c} {j})")
                next_st.append(("w", j, c))
        args = " ".join(stack_lean(st[int(nm[1:])]) for nm in names)
        hyps = []
        for j in blocks:
            hyps.append(f"  have h{j} : wordAt m {slotAddr(j, c)} = _ := hm {j} (by decide)")
        offv = "22 * 8380417" if c == 0 else "0"
        L = []
        L.append("set_option maxRecDepth 100000 in")
        L.append("set_option maxHeartbeats 16000000 in")
        L.append(f"/-- Column of slot {c}. -/")
        L.append(f"theorem col{k}_spec (cd : Nat → UInt8) (m : Nat → Nat) (u : Nat → Nat → Nat → Int)")
        L.append(f"    (hm : ∀ j, j ∈ ({blocks} : List Nat) → wordAt m (slotAddr j {c}) = W4 (u j {c})) :")
        L.append(f"    col{k}Out cd m (fun i => col{k}K.getD i 0) {args} =")
        L.append(f"    ([{', '.join(out_lean)}],")
        L.append(f"      mstoreAll m ({stores}.map fun j => (slotAddr j {c}, colWord u {c} j))) := by")
        L += hyps
        L.append(f"  have ho : off {c} = {offv} := rfl")
        L.append(f"  unfold col{k}Out")
        hs = ", ".join(f"h{j}" for j in blocks)
        L.append(f"  simp only [col{k}K, List.getD_cons_succ, List.getD_cons_zero, {hs}, W4]")
        bigs = sorted({o[2] for o in ops(a, b) if o[0] == "push" and o[2] >= 2**64})
        if bigs:
            L.append("  rw [" + ", ".join(f"lit_ipk {v} (by decide)" for v in bigs) + "]")
        L.append("  simp only [ipk_wadd, ipk_wsub, ipk_wmul, ipk_wmul']")
        L.append("  simp only [List.map, mstoreAll, List.foldl]")
        val = ["(unfold colWord W4; apply ipk_mod)",
               "(simp only [colLane, colV, ho, outOf, Phase.factored, Phase.operands, Fin.isValue,",
               "  Fin.val_zero, Fin.val_one, Fin.val_two, fin8_3, fin8_4, fin8_5, fin8_6, fin8_7])",
               "omega"]
        L.append("  refine Prod.ext ?_ ?_")
        if any(o[0] == "new" for o in outs):
            L.append("  · simp only [List.cons.injEq, eq_self_iff_true, and_true, true_and]")
            L.append("    refine ⟨?_, ?_⟩")
            L += ["    all_goals " + val[0], "    all_goals " + val[1], "      " + val[2], "    all_goals " + val[3]]
        else:
            L.append("  · rfl")
        L.append("  · repeat' (first | rfl | apply mstore_congr)")
        L += ["    all_goals " + val[0], "    all_goals " + val[1], "      " + val[2], "    all_goals " + val[3]]
        L.append("")
        out += L
        st = next_st
    return out


def gen_col_steps():
    """Column steps over the block values uu y."""
    def lean_u(e):
        if e[0] == "+":
            return "W4 (fun l => uu y 0 4 l + uu y 1 4 l)"
        if e[0] == "-":
            return "W4 (fun l => uu y 0 4 l - uu y 1 4 l)"
        if e[0] == "z":
            return "0"
        if e[0] == "w":
            return f"colWord (uu y) {e[2]} {e[1]}"
        return f"W4 (uu y {e[1]} {e[2]})"
    L = []
    st = list(STACK0)
    for k, (a, b) in enumerate(zip(COL_BOUNDS, COL_BOUNDS[1:])):
        c = COL_SLOTS[k]
        names = [f"s{i}" for i in range(len(st))][::-1]
        sym = MSym(names)
        sym.run(ops(a, b))
        blocks = [(ad - 24 - 32 * c) // 256 for ad in sorted({n[2] for n in sym.nodes if n[0] == "mload"})]
        stores = [(ad - 24 - 32 * c) // 256 for ad, _ in sym.stores]
        new_vals = iter(LAST_STACK)
        nxt = []
        for n in sym.stack[::-1]:
            node = sym.nodes[n]
            nxt.append(st[int(node[1][1:])] if node[0] == "in" else ("w", next(new_vals), c))
        args = " ".join(f"({lean_u(st[int(nm[1:])])})" for nm in names)
        L.append(f"theorem colStep{k} (cd : Nat → UInt8) (y : Nat → Nat → Nat) (M : Nat → Nat)")
        L.append(f"    (hm : ∀ j, j ∈ ({blocks} : List Nat) → wordAt M (slotAddr j {c}) = W4 (uu y j {c})) :")
        L.append(f"    run cd (col{k}Ops (fun i => col{k}K.getD i 0)) (.running ⟨[{', '.join(lean_u(e) for e in st)}], M⟩) =")
        L.append(f"      .running ⟨[{', '.join(lean_u(e) for e in nxt)}],")
        L.append(f"        mstoreAll M (colSt (uu y) {c} {stores})⟩ := by")
        L.append(f"  have e := col{k}_run cd M (fun i => col{k}K.getD i 0) {args} []")
        L.append(f"  rw [col{k}_spec cd M (uu y) hm, List.append_nil] at e")
        L.append("  exact e")
        L.append("")
        st = nxt
    return L


def gen_run():
    L = []
    L.append("def colOpsAll : List Op :=")
    L.append("  " + " ++\n  ".join(f"col{k}Ops (fun i => col{k}K.getD i 0)" for k in range(8)))
    L.append("")
    stores, reads = [], []
    st = list(STACK0)
    for k, (a, b) in enumerate(zip(COL_BOUNDS, COL_BOUNDS[1:])):
        c = COL_SLOTS[k]
        sym = MSym([f"s{i}" for i in range(len(st))][::-1])
        sym.run(ops(a, b))
        reads.append([(ad - 24 - 32 * c) // 256 for ad in sorted({n[2] for n in sym.nodes if n[0] == "mload"})])
        stores.append([(ad - 24 - 32 * c) // 256 for ad, _ in sym.stores])
        nxt = []
        nv = iter(LAST_STACK)
        for n in sym.stack[::-1]:
            node = sym.nodes[n]
            nxt.append(st[int(node[1][1:])] if node[0] == "in" else ("w", next(nv), c))
        st = nxt
    def mem(k):
        e = "mem0 y m0"
        for i in range(k):
            e = f"mstoreAll ({e}) (colSt (uu y) {COL_SLOTS[i]} {stores[i]})"
        return e
    L.append("/-- Memory after the eight columns. -/")
    L.append(f"def memCols (y : Nat → Nat → Nat) (m0 : Nat → Nat) : Nat → Nat :=\n  {mem(8)}")
    L.append("")
    def lean_u(e):
        if e[0] == "+":
            return "W4 (fun l => uu y 0 4 l + uu y 1 4 l)"
        if e[0] == "-":
            return "W4 (fun l => uu y 0 4 l - uu y 1 4 l)"
        if e[0] == "z":
            return "0"
        if e[0] == "w":
            return f"colWord (uu y) {e[2]} {e[1]}"
        return f"W4 (uu y {e[1]} {e[2]})"
    L.append("theorem stack0 (y : Nat → Nat → Nat) :")
    L.append(f"    blk10Stack blk10Rf y = [{', '.join(lean_u(e) for e in STACK0)}] := rfl")
    L.append("")
    def skips(k, j, c):
        out = []
        for i in reversed(range(k)):
            out.append(f"col_skip _ _ {c} {COL_SLOTS[i]} {j} {stores[i]} (by decide) (by decide) (by decide) (by decide) (by decide)")
        return out
    for k in range(8):
        c = COL_SLOTS[k]
        L.append(f"theorem hm{k} (y : Nat → Nat → Nat) (m0 : Nat → Nat) : ∀ j, j ∈ ({reads[k]} : List Nat) →")
        L.append(f"    wordAt ({mem(k)}) (slotAddr j {c}) = W4 (uu y j {c}) := by")
        L.append("  intro j hj")
        L.append("  simp only [List.mem_cons, List.mem_nil_iff, or_false] at hj")
        L.append("  rcases hj with " + " | ".join(["rfl"] * len(reads[k])))
        for j in reads[k]:
            sk = skips(k, j, c)
            pre = f"rw [{', '.join(sk)}]; " if sk else ""
            fin = f"exact mem0_high y m0 {j} {c} (by decide) (by decide) (by decide)" if j >= 2 else f"exact mem0_one y m0 {c} (by decide)"
            L.append(f"  · {pre}{fin}")
        L.append("")
    L.append("theorem cols_run (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) (m0 : Nat → Nat) :")
    L.append("    run cd (preOps ++ colOpsAll) (.running ⟨[], m0⟩) =")
    L.append(f"      .running ⟨[{', '.join(lean_u(e) for e in st)}], memCols y m0⟩ := by")
    L.append("  unfold colOpsAll")
    L.append("  simp only [run_append]")
    L.append("  rw [pre_run cd y h m0, stack0, show mstoreAll (memOct y m0) (blk10Stores blk10Rf y) = mem0 y m0 from rfl]")
    for k in range(8):
        L.append(f"  rw [colStep{k} cd y _ (hm{k} y m0)]")
    L.append("  rfl")
    L.append("")
    allst = [(c, j, k) for k, c in enumerate(COL_SLOTS) for j in stores[k]]
    L.append("/-- Each stored word of the last layers can be read back at the end. -/")
    L.append("theorem memCols_read (y : Nat → Nat → Nat) (m0 : Nat → Nat) :")
    conj = []
    for (c, j, k) in allst:
        conj.append(f"wordAt (memCols y m0) (slotAddr {j} {c}) = colWord (uu y) {c} {j}")
    L.append("    " + " ∧\n    ".join(conj) + " := by")
    L.append("  unfold memCols")
    L.append("  refine ⟨" + ", ".join("?_" for _ in allst) + "⟩")
    for (c, j, k) in allst:
        later = [i for i in reversed(range(k + 1, 8))]
        sk = [f"col_skip _ _ {c} {COL_SLOTS[i]} {j} {stores[i]} (by decide) (by decide) (by decide) (by decide) (by decide)"
              for i in later]
        pre = f"rw [{', '.join(sk)}]; " if sk else ""
        L.append(f"  · {pre}exact col_read _ _ {c} {j} {stores[k]} (by decide) (by decide) (by decide) (by decide)")
    L.append("")
    L.append("/-- The same, as a function of the column and the index. -/")
    L.append("theorem memCols_get (y : Nat → Nat → Nat) (m0 : Nat → Nat) (c j : Nat) (hc : c < 8) (hj : j < 8)")
    L.append("    (hm : ¬ (c = 2 ∧ (j = 3 ∨ j = 5))) : wordAt (memCols y m0) (slotAddr j c) = colWord (uu y) c j := by")
    L.append("  obtain ⟨" + ", ".join(f"h{i}" for i in range(len(allst))) + "⟩ := memCols_read y m0")
    L.append("  match c, j, hc, hj, hm with")
    pos = {(c, j): i for i, (c, j, k) in enumerate(allst)}
    for c in range(8):
        for j in range(8):
            if (c, j) in pos:
                L.append(f"  | {c}, {j}, _, _, _ => exact h{pos[(c, j)]}")
            else:
                L.append(f"  | {c}, {j}, _, _, hm => exact absurd (by decide) hm")
    L.append("  | c + 8, _, hc, _, _ => omega")
    L.append("  | _, j + 8, _, hj, _ => omega")
    return L


def slotAddr(j, c):
    return 24 + 256 * j + 32 * c


# ---------------------------------------------------------------------------
# Whole program: header, octets, blocks 1 and 0, columns, tail (data only).

TAIL = (5507, len(CODE))
PARTS = []


def gen_program():
    L = []
    seg, hk, sym = emit_segment("hdr", 0, 188, [])
    L += seg + [""]
    tail = ops(*TAIL)
    chunks, cur, start = [], [], TAIL[0]
    pc = TAIL[0]
    for o in tail:
        n = 1 + (o[1] if o[0] == "push" else 0)
        cur.append(o)
        pc += n
        if pc - start >= 300:
            chunks.append((start, pc, cur))
            cur, start = [], pc
    if cur:
        chunks.append((start, pc, cur))
    L.append("/-! Hint extraction and packing, not yet specified. -/")
    for t, (a0, b0, ch) in enumerate(chunks):
        lo = [lean_op(o) for o in ch]
        L.append(f"def tail{t} : List Op :=")
        L.append("  [" + ",\n   ".join(", ".join(lo[i:i + 6]) for i in range(0, len(lo), 6)) + "]")
    L.append("def tailOps : List Op := " + " ++ ".join(f"tail{t}" for t in range(len(chunks))))
    L.append("")
    _, _, consts, _ = oct_template()
    L.append("def octKf (i : Nat) (k : Nat) : Nat := (octK.getD i []).getD k 0")
    L.append("def octB (i : Nat) : Nat := octBase.getD i 0")
    L.append("/-- Fixed-point roots of the octet constants (factor r = constant). -/")
    L.append("def octR : List (List Nat) :=")
    L.append("  [" + ",\n   ".join("[" + ", ".join(str(root_of(v)) for v in c) + "]" for c in consts) + "]")
    L.append("def octRf (i k : Nat) : Nat := (octR.getD i []).getD k 0")
    _, bk, _ = emit_segment("blk10", 2150, 2778, ["0"] * 7 + ["l16", "mx", "l6", "lo", "hi", "sc"])
    L.append("def blk10R : List Nat := [" + ", ".join(str(root_of(v)) for v in bk) + "]")
    L.append("def blk10Rf (k : Nat) : Nat := blk10R.getD k 0")
    L.append("")
    parts = [("hdrOps (fun i => hdrK.getD i 0)", 0, 188)]
    parts += [(f"octOps (octB {i}) (octKf {i})", OCT_STARTS[i], OCT_STARTS[i] + OCT_LEN) for i in range(6)]
    parts += [("blk10Ops (fun i => blk10K.getD i 0)", 2150, 2778)]
    parts += [(f"col{k}Ops (fun i => col{k}K.getD i 0)", a1, b1)
              for k, (a1, b1) in enumerate(zip(COL_BOUNDS, COL_BOUNDS[1:]))]
    parts += [(f"tail{t}", a0, b0) for t, (a0, b0, _) in enumerate(chunks)]
    assert [p_[1] for p_ in parts][1:] == [p_[2] for p_ in parts][:-1] and parts[-1][2] == len(CODE)
    L.append("/-- The inverse kernel as an op list. -/")
    L.append("def invProg : List Op :=")
    L.append("  " + " ++\n  ".join(p_[0] for p_ in parts[:-len(chunks)]) + " ++\n  tailOps")
    L.append("")
    for k, (e, a1, b1) in enumerate(parts):
        L.append(f"def partB{k} : List Nat := [" + ", ".join(map(str, CODE[a1:b1])) + "]")
    L.append("")
    L.append("/-- Deployed bytes of fast/inverse.hex. -/")
    L.append("def invB : List Nat := " + " ++ ".join(f"partB{k}" for k in range(len(parts))))
    L.append("")
    for k, (e, a1, b1) in enumerate(parts):
        L.append("set_option maxRecDepth 100000 in")
        L.append(f"theorem part{k} : (({e}).flatMap enc).map UInt8.toNat = partB{k} := by decide +kernel")
        L.append("set_option maxRecDepth 100000 in")
        L.append(f"theorem plain{k} : ({e}).all plainB = true := by decide +kernel")
    n = len(parts)
    L.append("")
    L.append("def invImage : List UInt8 := assemble invProg")
    L.append("")
    L.append("theorem inv_template : invImage.map UInt8.toNat = invB := by")
    L.append("  unfold invImage invProg invB tailOps assemble")
    L.append("  simp only [List.flatMap_append, List.map_append, List.append_assoc, " + ", ".join(f"part{k}" for k in range(n)) + "]")
    L.append("")
    L.append("theorem inv_plainB : invProg.all plainB = true := by")
    L.append("  unfold invProg tailOps")
    L.append("  simp only [List.all_append, " + ", ".join(f"plain{k}" for k in range(n)) + ", Bool.and_self]")
    L.append("")
    L.append("theorem inv_plain : ∀ op ∈ invProg, Plain op :=")
    L.append("  fun op h => plain_of op (List.all_eq_true.mp inv_plainB op h)")
    PARTS[:] = parts
    return L


PROG_HEADER = """/- SPDX-License-Identifier: MIT
   Generated by tools/ks_inv_gen.py from fast/inverse.hex. Do not edit. -/
import MLDSA.KS.Inv.Data
import MLDSA.KS.Inv.DataCols
import MLDSA.KS.Inv.Plain

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm
"""

STEPS_HEADER = """/- SPDX-License-Identifier: MIT
   Generated by tools/ks_inv_gen.py from fast/inverse.hex. Do not edit.
   Column steps on the values of the eight blocks. -/
import MLDSA.KS.Inv.Cols1
import MLDSA.KS.Inv.Cols2
import MLDSA.KS.Inv.Prefix

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm

/-- Lane l of slot c of block j after the octet layers. -/
def uu (y : Nat → Nat → Nat) : Nat → Nat → Nat → Int
  | 0, c, l => ow (rb0 blk10Rf) y c l
  | 1, c, l => ow blk10Rf (x1 y) c l
  | j + 2, c, l => ow (octRf (5 - j)) (xb y (j + 2)) c l
"""

RUN_HEADER = """/- SPDX-License-Identifier: MIT
   Generated by tools/ks_inv_gen.py from fast/inverse.hex. Do not edit.
   Execution of the inverse kernel up to the hint stage. -/
import MLDSA.KS.Inv.ColSteps
import MLDSA.KS.Inv.MemFacts

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm
"""

COLS_HEADER = """/- SPDX-License-Identifier: MIT
   Generated by tools/ks_inv_gen.py from fast/inverse.hex. Do not edit.
   The eight columns of the last three inverse layers. -/
import MLDSA.KS.Inv.ColBase
import MLDSA.KS.Inv.DataCols

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm
"""

HEADER = """/- SPDX-License-Identifier: MIT
   Generated by tools/ks_inv_gen.py from fast/inverse.hex. Do not edit. -/
import MLDSA.KS.Evm

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm
"""


def main():
    body = gen_octets()
    regs = ["0"] * 7 + ["l16", "mx", "l6", "lo", "hi", "sc"]
    seg, _, _ = emit_segment("blk10", 2150, 2778, regs)
    body += [""] + seg
    files = {"Data.lean": HEADER + "\n" + "\n".join(body) + "\n\nend MLDSA.KS.Inv\n"}
    cols = []
    depth = 13
    for k, (a, b) in enumerate(zip(COL_BOUNDS, COL_BOUNDS[1:])):
        seg, _, sym = emit_segment(f"col{k}", a, b, [f"s{i}" for i in range(depth)][::-1])
        cols += seg + [""]
        depth = len(sym.stack)
    specs = gen_col_specs()
    half = len(specs) // 2
    cut = next(i for i in range(half, len(specs)) if specs[i].startswith("set_option maxRecDepth"))
    files["Cols1.lean"] = COLS_HEADER + "\n" + "\n".join(specs[:cut]) + "\nend MLDSA.KS.Inv\n"
    files["Cols2.lean"] = COLS_HEADER + "\n" + "\n".join(specs[cut:]) + "\nend MLDSA.KS.Inv\n"
    files["Prog.lean"] = PROG_HEADER + "\n" + "\n".join(gen_program()) + "\n\nend MLDSA.KS.Inv\n"
    files["ColSteps.lean"] = STEPS_HEADER + "\n" + "\n".join(gen_col_steps()) + "\nend MLDSA.KS.Inv\n"
    files["Run.lean"] = RUN_HEADER + "\n" + "\n".join(gen_run()) + "\n\nend MLDSA.KS.Inv\n"
    files["DataCols.lean"] = HEADER + "\n" + "\n".join(cols) + "\nend MLDSA.KS.Inv\n"
    for name, text in files.items():
        path = OUT / name
        if "--check" in sys.argv:
            if path.read_text() != text:
                sys.exit(f"Inv/{name} is out of date")
            print(f"inverse {name}: match")
        else:
            path.write_text(text)
            print("wrote", path)


if __name__ == "__main__":
    main()
