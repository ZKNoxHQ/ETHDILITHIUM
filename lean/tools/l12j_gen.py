#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L12j: the refill routine `_refillBall` of the generic ML-DSA-65 verifier (pc 4151 -> 3039), on its bytes.

Run from the root of the Lake project. Reuses the segment machinery of tools/l12_gen.py (itself tools/wire_gen.py),
loaded from its text before its scenarios, and the path pieces of tools/ks_hostg3_gen.py (KS `HostG3/PathsRf`),
restated on the generic code `VCode65`. Writes

L12j/Code.lean: the straight-line segments of [4069, 4106) (the allocation of the state) and [4151, 5233) (the
  routine, the sponge pieces and the byte reversal): `s<pc>`, `k<pc>` (`decide +kernel`), `r<pc>` (`rfl`).
L12j/Paths.lean: one theorem per piece of the routine (Evm4 `Run`): JUMPI conditions, call answers and
  RETURNDATACOPY bounds as hypotheses. A piece is followed on a stack of variables whose literal entries are
  the return addresses that the piece jumps to; its segments are the `r<pc>` lemmas instantiated by substitution.

With --check, compare instead of writing. With --explore, print the stacks of the master path at its cuts.
"""
import re
import sys
from pathlib import Path

ROOT = Path.cwd()
_src = (ROOT / "tools/l12_gen.py").read_text().split("\nDIG = ")[0]
_g = {"__name__": "l12j_head", "__file__": str(ROOT / "tools/l12_gen.py")}
exec(compile(_src, "tools/l12_gen.py (L12j)", "exec"), _g)
globals().update({k: v for k, v in _g.items() if not k.startswith("__")})

REGIONS = [(4069, 4106), (4151, 5233)]
starts = []
for a, z in REGIONS:
    i = a
    while i < z:
        assert i not in IMM, i
        o = run[i]
        if o in SINGLE:
            i += 1
            continue
        size, _, _ = segment(i)
        starts.append(i)
        i += size
assert not any(a <= p < z for p in IMM for a, z in REGIONS)


def seg_out(pc):
    """The conclusion of r<pc> on the variables x0.. and mem (swo expanded)."""
    size, nvar, ins = SEG[pc]
    vars_ = []

    def fresh():
        vars_.append(f"x{len(vars_)}")
        return (vars_[-1], None)
    st, mem = execute(ins, [], "mem", fresh)
    return [swo_expand(t) for t, _ in st], swo_expand(mem)


def subst(t, mp):
    return re.sub(r"\b(x\d+|mem)\b", lambda m: mp[m.group(0)], t)


USED = set()


class JumpVar(Exception):
    def __init__(self, var):
        self.var = var


class Piece:
    """One piece of a path, from a stack of variables and literals to a cut (KS ks_hostg3_gen.Piece on VCode65)."""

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
        self.trace = []

    def stack_term(self, st):
        return " :: ".join([t for t, _ in st] + ["S"])

    def state(self):
        return f"⟨{self.pc}, {self.stack_term(self.st)}, {self.mem}, {self.rds}⟩"

    def advance(self, decisions, stop, maxsteps=100000):
        first = True
        for _ in range(maxsteps):
            if self.abstract:
                self.st = [(t, v) if v is not None else ("?", None) for t, v in self.st]
                self.mem = "mem"
            if self.pc == stop and not first:
                return
            first = False
            pc = self.pc
            self.trace.append(pc)
            assert pc not in IMM, pc
            o = run[pc]
            if o not in SINGLE:
                size, nvar, ins = segment(pc)
                USED.add(pc)
                assert len(self.st) >= nvar, (self.name, pc, len(self.st), nvar)
                vst, _ = execute(ins, self.st, self.mem)
                outs, omem = seg_out(pc)
                mp = {f"x{i}": self.st[i][0] for i in range(nvar)}
                mp["mem"] = self.mem
                k = len(outs)
                assert len(vst) == k + len(self.st) - nvar
                self.st = [(subst(t, mp), vst[i][1]) for i, t in enumerate(outs)] + self.st[nvar:]
                self.mem = subst(omem, mp)
                holes = " ".join(["_"] * (nvar + 2))
                self.steps.append(f"run_trans s (run_segV C {pc} s{pc} {size} k{pc} {pc + size} rfl _ _ _ _ _ _ "
                                  f"(r{pc} E {holes}))")
                self.pc += size
                continue
            bf = f"(C.byte {pc} {o} (by decide +kernel))"
            if o == 0x5B:
                self.steps.append(f"run_trans s (run_jumpdest E {pc} {pc + 1} rfl _ _ _ _ {bf})")
                self.pc += 1
            elif o == 0x56:
                d = self.st.pop(0)
                if d[1] is None and re.fullmatch(r"y\d+", d[0]):
                    raise JumpVar(d[0])
                assert d[1] is not None, (self.name, pc, d)
                self.steps.append(f"run_trans s (run_jump E {pc} {d[1]} _ _ _ _ {bf} {jd_fact(d[1])})")
                self.pc = d[1]
            elif o == 0x57:
                d, c = self.st.pop(0), self.st.pop(0)
                assert d[1] is not None, (self.name, pc, d)
                if c[1] is not None:
                    take = c[1] != 0
                    proof = "(by decide +kernel)"
                else:
                    h = f"hb{pc}"
                    k = sum(1 for x in self.hyps if x[0] == h or x[0].startswith(h + "_"))
                    if pc not in decisions:
                        raise SystemExit(f"{self.name}: no decision at {pc}")
                    take = decisions[pc]
                    if isinstance(take, list):
                        take = take[k] if k < len(take) else take[-1]
                    h = h if k == 0 else f"{h}_{k}"
                    self.hyps.append((h, f"{c[0]} {'≠' if take else '='} 0"))
                    proof = h
                if take:
                    self.steps.append(f"run_trans s (run_jumpi_yes E {pc} {d[1]} _ _ _ _ _ {bf} {proof} "
                                      f"{jd_fact(d[1])})")
                    self.pc = d[1]
                else:
                    self.steps.append(f"run_trans s (run_jumpi_no E {pc} {pc + 1} rfl _ _ _ _ _ _ {bf} {proof})")
                    self.pc += 1
            elif o == 0xFA:
                g, a, ao, an, ro, rn = (self.st.pop(0) for _ in range(6))
                out = f"out{len(self.outs) + 1}"
                self.outs.append(out)
                h = f"hc{len(self.outs)}"
                self.hyps.append((h, f"E.toEnv.call {a[0]} (readMem {self.mem} {ao[0]} {an[0]}) = some {out}"))
                self.steps.append(f"run_trans s (run_call E {pc} {pc + 1} rfl _ _ _ _ _ _ _ _ _ _ {bf} {out} {h})")
                self.st.insert(0, ("1", 1))
                self.mem = f"(writeMem {self.mem} {ro[0]} (List.take {rn[0]} {out}))"
                self.rds, self.buf = f"(List.length {out})", out
                self.pc += 1
            elif o == 0x3D:
                self.steps.append(f"run_trans s (run_rdsize E {pc} {pc + 1} rfl _ _ _ _ {bf})")
                self.st.insert(0, (self.rds, None))
                self.pc += 1
            elif o == 0x3E:
                d, off, n_ = (self.st.pop(0) for _ in range(3))
                h = f"hr{pc}"
                self.hyps.append((h, f"{off[0]} + {n_[0]} ≤ List.length {self.buf}"))
                self.steps.append(f"run_trans s (run_rdcopy E {pc} {pc + 1} rfl _ _ _ _ _ _ _ {bf} {h})")
                self.mem = f"(writeMem {self.mem} {d[0]} (List.take {n_[0]} (List.drop {off[0]} {self.buf})))"
                self.pc += 1
            elif o == 0x53:
                a, v = self.st.pop(0), self.st.pop(0)
                self.steps.append(f"run_trans s (run_mstore8 E {pc} {pc + 1} rfl _ _ _ _ _ _ {bf})")
                self.mem = f"(writeMem {self.mem} {a[0]} [{v[0]} % 256])"
                self.pc += 1
            else:
                raise SystemExit(f"{self.name}: opcode {o:#x} at {pc}")
        raise SystemExit(f"{self.name}: no stop")

    def emit(self):
        vs = (" (" + " ".join(self.vars) + " : Nat)") if self.vars else ""
        os_ = (" (" + " ".join(self.outs) + " : List Nat)") if self.outs else ""
        lines = [f"/-- {self.doc} -/",
                 f"theorem {self.name} (E : Env3) (hp hh fw mx : Nat) (C : VCode65 E hp hh fw mx){vs}"
                 f" (S : List Nat)", f"    (mem : Nat → Nat) (rds : Nat) (buf : List Nat){os_}"]
        for h, t in self.hyps:
            lines.append(f"    ({h} : {t})")
        start = f"⟨{self.pc0}, {self.stack_term(self.st0)}, mem, rds⟩"
        lines[-1] += " :"
        lines.append(f"    Run E {start} buf")
        lines.append(f"      {self.state()} {self.buf} := by")
        first = self.steps[0].replace("run_trans s (", "", 1)[:-1]
        lines.append(f"  have s : Run E {start} buf _ _ := {first}")
        for s in self.steps[1:]:
            lines.append(f"  replace s := {s}")
        lines.append("  exact s")
        lines.append("")
        return lines


VARS = lambda n: [("?", None)] * n


def shape(stack, keep):
    """The stack of a cut with only the literals at the places `keep`; the others become variables."""
    return [(t, v) if (v is not None and i in keep) else ("?", None) for i, (t, v) in enumerate(stack)]


# ---------------------------------------------------------------- the master path (literals only)
# Decisions of the JUMPI whose condition is not a literal, in the order of their visits (forced-refill trace,
# tools l12jtools/trace.py): see DRF below.
DRF = {}
CUTRF = []
if "--explore" in sys.argv:
    import json
    seq = json.load(open(sys.argv[sys.argv.index("--explore") + 1]))
    pcs = [p for p, _ in seq]
    # decisions: for every JUMPI, whether the next pc is its fall-through
    dec = {}
    for k, p in enumerate(pcs[:-1]):
        if run[p] == 0x57 and 4069 <= p < 5233:
            dec.setdefault(p, []).append(pcs[k + 1] != p + 1)
    for p in sorted(dec):
        v = dec[p]
        print(p, len(v), "taken", sum(v), v[:12])
    sys.exit(0)

DRF = {4163: False, 4098: False, 4784: True, 5007: False, 5017: [False, True], 4917: False, 4810: True, 4325: False,
       4427: [True, True, True, False], 4645: [False, True, True], 4713: False, 4438: False,
       4539: [False, False, False, False, True], 5093: False}
CUTRF = [5087, 4935, 5087, 4935, 5087, 4349, 4355, 4420, 4420, 4420, 4420] + [5087, 4495] * 5 + [4355, 4420]
prf = Piece("masterRf", 4151, [("?", None), ("?", None), ("?", None), (lit(3039), 3039)], "", abstract=True)
seqrf = []
for c_ in CUTRF:
    prf.advance(DRF, c_)
    assert prf.pc == c_, (c_, prf.pc)
    seqrf.append(list(prf.st))
if "--explore-rf" in sys.argv:
    for c, st in zip(CUTRF, seqrf):
        print(c, [lit(v) if v is not None else "?" for _, v in st][:24], len(st))
    sys.exit(0)


def build(name, pc, stack, dec, stop, doc):
    """The piece from `stack` (a list of (term, value)): entries with a value stay literals only if the piece jumps
    to them (found by retrying) or if they are listed as literals in `stack` with term "keep"."""
    keep = {i for i, (t, v) in enumerate(stack) if t == "keep"}
    while True:
        stk = [(t, v) if (i in keep and v is not None) else ("?", None) for i, (t, v) in enumerate(stack)]
        q = Piece(name, pc, stk, doc)
        try:
            q.advance(dec, stop)
            return q
        except JumpVar as e:
            idx = int(e.var[1:])
            pos = [i for i, (t, v) in enumerate(stk) if v is None]
            assert stack[pos[idx]][1] is not None, (name, e.var)
            keep.add(pos[idx])


def K(stack, keep):
    return [("keep", v) if i in keep else (t, v) for i, (t, v) in enumerate(stack)]


RF = [
    ("tRf0", 4151, [(lit(16490), 16490), ("?", None), (lit(18506), 18506), (lit(3039), 3039)],
     {4163: False, 4098: False, 4784: True}, 5087,
     "From the entry of `_refillBall` (4151): the test of the length word of c~ against 800, the 25 words of the "
     "state taken at the free pointer and cleared (4069), the 48 bytes of c~ copied above it and padded (4862), to the "
     "byte reversal of the first word of the padded block."),
    ("tXor0", 4935, K(seqrf[1][:5], {1}), {5007: False, 5017: False}, 5087,
     "The four lanes of the word at 0 of the block are XORed into the state, to the byte reversal of the next word."),
    ("tRf1", 4935, K(seqrf[3], {1}), {5007: False, 5017: True, 4917: False, 4810: True, 4325: False}, 5087,
     "The second word of the padded block, the bit of lane 16, the call of the helper on the state, the call of the "
     "helper on c~ that writes the first 136 bytes of the stream again, the polynomial cleared, to the byte reversal "
     "of the word that ends with the eight sign bytes."),
    ("tRf2", 4349, K(seqrf[5], {1}), {}, 4355, "The sign register: the reversed sign bytes, shifted by three bits."),
    ("tOuter", 4355, VARS(8), {}, 4420, "The head of the loop on the blocks: the two lanes 1 and q - 1 at 0 and 8."),
    ("tInRej", 4420, VARS(9), {4427: True, 4645: False}, 4420, "A candidate above the index of the draw is skipped."),
    ("tInAcc", 4420, VARS(9), {4427: True, 4645: True, 4713: False}, 4420,
     "A draw that is not the last: the lane of the candidate moves to the lane of the draw and takes the sign."),
    ("tInLast", 4420, VARS(9), {4427: True, 4645: True, 4713: True}, 4420,
     "The last draw: the same, and the cursor moves to the end of the block."),
    ("tInDone", 4420, K(seqrf[7], {3}), {4427: False, 4438: True}, 3039,
     "The end of a block after the last draw: the routine returns to 3039."),
    ("tInMore", 4420, VARS(9), {4427: False, 4438: False, 4917: False}, 5087,
     "The end of a block with draws left: the call of the helper on the state, to the byte reversal of the four "
     "lanes at 13 of the output."),
    ("tSqN", 4495, VARS(9), {4539: False}, 5087,
     "A word of the block is stored, to the byte reversal of the four lanes of the next one."),
    ("tSqZ", 4495, VARS(9), {4539: True}, 4355, "The first word of the block is stored: back to the head of the loop."),
]
for tag, ret in (("A", 4935), ("D", 4349), ("E", 4495)):
    RF += [(f"tRev{tag}0", 5087, [("?", None), ("keep", ret)], {5093: True}, ret,
            "The byte reversal of the word 0 returns 0."),
           (f"tRev{tag}1", 5087, [("?", None), ("keep", ret)], {5093: False}, ret,
            "The byte reversal of a word that is not 0: three masked swaps.")]
PIECES = [build(*r) for r in RF]
if "--summary" in sys.argv:
    for q in PIECES:
        txt = "\n".join(q.emit())
        print(q.name, q.pc0, "->", q.pc, "vars", len(q.vars), "hyps", [h for h, _ in q.hyps], "chars", len(txt),
              "start", [t if v is not None else "?" for t, v in q.st0])
    sys.exit(0)

assert USED <= set(starts), sorted(USED - set(starts))
HDR = ("attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword "
       "writeMem readMem grow")
GEN = "   Generated by tools/l12j_gen.py from tests/generic/ZKNOX_dilithium65.bin-runtime. Do not edit."
code = ["/- SPDX-License-Identifier: MIT", GEN,
        "   The straight-line segments of the refill routine `_refillBall` of the generic ML-DSA-65 verifier",
        "   ([4069, 4106) and [4151, 5233)). -/",
        "import L12.Base65", "set_option autoImplicit false", "", "namespace L12j",
        "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire L12", "", HDR, ""]
for pc in starts:
    code += [l.replace("wireSlice", "v65Slice") for l in seg_lean(pc)]
code += ["end L12j", ""]
paths = ["/- SPDX-License-Identifier: MIT", GEN,
         "   The pieces of the refill routine `_refillBall` of the generic ML-DSA-65 verifier (pc 4151 -> 3039), as in",
         "   KS `HostG3/PathsRf.lean`. -/",
         "import L12j.Code", "set_option autoImplicit false", "", "namespace L12j",
         "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L12", "", HDR, ""]
for q in PIECES:
    paths += q.emit()
paths += ["end L12j", ""]
out = {"L12j/Code.lean": swo_expand("\n".join(code)), "L12j/Paths.lean": "\n".join(paths)}
bad = False
for f, t in out.items():
    if "--check" in sys.argv:
        if not (ROOT / f).exists() or (ROOT / f).read_text() != t:
            print("MISMATCH", f)
            bad = True
    else:
        (ROOT / f).parent.mkdir(exist_ok=True)
        (ROOT / f).write_text(t)
        print("wrote", f, len(t.splitlines()), "lines")
if "--check" in sys.argv and not bad:
    print("l12j_gen: all files match")
sys.exit(1 if bad else 0)
