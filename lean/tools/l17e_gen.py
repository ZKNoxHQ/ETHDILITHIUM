#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L17e: pieces of the accept path of verify(bytes,bytes32,bytes) of the generic ML-DSA-44 verifier
(the ML-DSA-44 instance of tools/l12g_gen.py, l12h_gen.py, l12i_gen.py and l12j_gen.py).

Run from the root of the Lake project. Reuses the machinery of tools/l17a_gen.py (itself tools/wire_gen.py of L6,
configured for tests/generic/ZKNOX_dilithium.bin-runtime: immutables hp hh fw mx, EXTCODEHASH), loaded from its
text before its scenarios, and adds the three instructions of the call protocol to the piece runner (as L12g):
STATICCALL (answer `outK` with `hcPC : E.toEnv.call a (readMem mem ao an) = some outK`), RETURNDATASIZE,
RETURNDATACOPY (`hrPC : off + n ≤ buf.length`).

Writes
  L17e/CodeG.lean, L17e/PathsG.lean: pc 0 -> 1969 (decode: hint call, four forward calls, the helper call on c~);
  L17e/CodeH.lean, L17e/PathsH.lean: pc 2004 -> RETURN (four matrix calls, mu, the final hash, the comparison);
  L17e/CodeI.lean: the straight-line segments of the challenge stage (pc 1969 -> 2004 and the filters);
  L17e/CodeJ.lean, L17e/PathsJ.lean: the refill routine `_refillBall` (pc 3537 -> 2425).
Each path is followed on a concrete calldata and concrete call answers only to choose the branches; the
statements are symbolic. With --check, compare instead of writing.
"""
import re
import sys
from pathlib import Path

ROOT = Path.cwd()
_src = (ROOT / "tools/l17a_gen.py").read_text().split("\nDIG = ")[0]
_g = {"__name__": "l17e_head", "__file__": str(ROOT / "tools/l17a_gen.py")}
exec(compile(_src, "tools/l17a_gen.py (L17e)", "exec"), _g)
globals().update({k: v for k, v in _g.items() if not k.startswith("__")})


def closed(t):
    """A term without variables (the base test, plus the return data `rds`/`buf` and the call answers)."""
    return not re.search(r"\b(y\d+|x\d+|out\d+|mem|S|rds|buf)\b|E\.|\b(hp|hh|fw|mx)\b|wordAt|cdword|List", t)


_g["g"]["closed"] = closed  # the machinery of wire_gen lives in the inner namespace of l17a_gen


class Conc3(Conc2):
    """Concrete state with the answers of the calls, in order."""

    def __init__(self, cd, imms, calls):
        super().__init__(cd, imms)
        self.calls = list(calls)
        self.buf = b""


class GPiece(Piece):
    """A piece that also runs STATICCALL, RETURNDATASIZE and RETURNDATACOPY."""

    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.outs = []
        self.callhyps = []

    def advance(self, stop, maxsteps=100000):
        first = True
        for _ in range(maxsteps):
            if self.pc == stop and not first:
                return
            first = False
            pc = self.pc
            o = run[pc] if pc not in IMM else None
            if o == 0xFA:
                g, a, ao, an, ro, rn = (self.st.pop(0) for _ in range(6))
                name = f"out{len(self.outs) + 1}"
                self.outs.append(name)
                h = f"hc{pc}"
                self.callhyps.append((h, f"E.toEnv.call {a[0]} (readMem {self.mem} {ao[0]} {an[0]}) = some {name}"))
                self.steps.append(f"run_trans s (run_call E {pc} {pc + 1} rfl _ _ _ _ _ _ _ _ _ _ "
                                  f"{byte_fact(pc, o)} {name} {h})")
                out = self.conc.calls.pop(0)
                self.conc.mem[ro[1]:ro[1] + min(rn[1], len(out))] = out[:rn[1]]
                self.conc.buf = out
                self.st.insert(0, ("1", 1))
                self.mem = f"(writeMem {self.mem} {ro[0]} ({name}.take {rn[0]}))"
                self.ctx.memlog.append(("wm", ro[0], ro[1], None, False))
                self.rds = f"{name}.length"
                self.rdsv = len(out)
                self.buf = name
                self.pc += 1
                continue
            if o == 0x3D:
                self.steps.append(f"run_trans s (run_rdsize E {pc} {pc + 1} rfl _ _ _ _ {byte_fact(pc, o)})")
                self.st.insert(0, (self.rds, getattr(self, "rdsv", None)))
                self.pc += 1
                continue
            if o == 0x3E:
                d, off, n_ = (self.st.pop(0) for _ in range(3))
                h = f"hr{pc}"
                self.callhyps.append((h, f"{off[0]} + {n_[0]} ≤ {self.buf}.length"))
                self.steps.append(f"run_trans s (run_rdcopy E {pc} {pc + 1} rfl _ _ _ _ _ _ _ {byte_fact(pc, o)} {h})")
                self.conc.mem[d[1]:d[1] + n_[1]] = self.conc.buf[off[1]:off[1] + n_[1]]
                self.mem = f"(writeMem {self.mem} {d[0]} (({self.buf}.drop {off[0]}).take {n_[0]}))"
                self.ctx.memlog.append(("wm", d[0], d[1], None, False))
                self.pc += 1
                continue
            self._one()
            if self.end:
                return
        raise SystemExit(f"{self.name}: no stop")

    def _one(self):
        try:
            Piece.advance(self, -3, maxsteps=1)
        except SystemExit as e:
            if "no stop" not in str(e):
                raise

    def emit(self):
        lines = Piece.emit(self)
        for i, l in enumerate(lines):
            if l.startswith(f"theorem {self.name} "):
                if self.outs:
                    lines[i] = l + f" ({' '.join(self.outs)} : List Nat)"
                j = i + 1
                while not lines[j].startswith("    (S : List Nat)"):
                    j += 1
                k = j + 1
                while lines[k].startswith("    (") and not lines[k].startswith("    (S :"):
                    k += 1
                extra = [f"    ({h} : {t})" for h, t in self.callhyps]
                if lines[k - 1].endswith(" :"):
                    lines[k - 1] = lines[k - 1][:-2]
                    extra[-1:] = [extra[-1] + " :"] if extra else []
                    if not extra:
                        lines[k - 1] += " :"
                lines[k:k] = extra
                break
        return lines


def gfollow(name, cd, calls, cuts, final=False, trace=False):
    conc = Conc3(cd, IMMS, calls)
    p = GPiece(f"{name}0", 0, [], "", conc)
    pieces = []
    for k, c in enumerate(cuts + [None]):
        if c is None and final:
            break
        p.advance(c if c is not None else -1)
        if trace:
            print(name, k, "stop", c, "pc", p.pc, "end", p.end, [v for _, v in p.st])
        pieces.append(p)
        if p.end:
            break
        stk = [(t, v, v is not None and t == lit(v)) for t, v in p.st]
        nxt = GPiece(f"{name}{k + 1}", p.pc, stk, "", conc)
        nxt.st0 = list(nxt.st)
        nxt.rdsv = getattr(p, "rdsv", None)
        p = nxt
    return pieces


HDR = ("attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword "
       "writeMem readMem grow")
GEN = "   Generated by tools/l17e_gen.py from tests/generic/ZKNOX_dilithium.bin-runtime. Do not edit."
OPENS = "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire L17a"
OPENS4 = "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L17a"
OUT = {}


def code_file(rel, doc, pcs, ns="L17e"):
    code = ["/- SPDX-License-Identifier: MIT", GEN, f"   {doc} -/",
            "import L17a.Base44", "set_option autoImplicit false", "", f"namespace {ns}", OPENS, "", HDR, ""]
    for pc in pcs:
        code += seg_lean(pc)
    code += [f"end {ns}", ""]
    OUT[rel] = swo_expand("\n".join(code))


def paths_file(rel, doc, imp, pieces, ns="L17e"):
    paths = ["/- SPDX-License-Identifier: MIT", GEN, f"   {doc} -/",
             f"import {imp}", "set_option autoImplicit false", "", f"namespace {ns}", OPENS4, "", HDR, ""]
    for p in pieces:
        paths += p.emit()
    paths += [f"end {ns}", ""]
    OUT[rel] = "\n".join(paths)


# ------------------------------------------------------------------ G: pc 0 -> 1969
DIG = bytes(range(32))
CD = verify_input(blob_ok(), DIG, bytes(2420))
W1 = (1).to_bytes(32, "big")
H128 = bytes(range(128))
Z3080 = bytes(3080)
CUTS = [722, 865, 947, 749, 1647, 1683, 1712, 1743, 1776]
DOC = {
    "gHdrOk": "The header check passes (all 20 length words are 32, the word of tr is 64): back to `verify` at 749.",
    "gHint": "`verify` builds the transcript (98 bytes: tr scratch, 0, 0, the digest) and enters `_verifyTranscript`; "
             "`decode` copies the 116 bytes of the signature from 2304 on (the last 32 bytes of z and the hints) at "
             "the mask slot and calls the forward kernel on them (hint mode).",
    "gHintBad": "The answer of the hint call is not 128 bytes: it is the 32-byte word 1 (`verifyMarker`), so `decode` "
                "returns 0 and `verify` returns the failure word 0xffffffff‖0^28.",
    "gZBad": "The answer of the forward call on a response polynomial is not 3080 bytes: it is the 32-byte word 1 "
             "(`verifyMarker`), so `decode` returns 0 and `verify` returns the failure word 0xffffffff‖0^28.",
    "gZ1": "The hint call answered 128 bytes: `decode` copies c~ and z (2336 bytes) and calls the forward kernel on "
           "the 582 bytes of response polynomial 0.",
    "gZ": "The previous forward call answered 3080 bytes: the forward call on the next response polynomial.",
    "gDec": "The fourth forward call answered 3080 bytes: `decode` reserves the arena, writes the length 32 of the "
            "challenge, returns its slot; `_prepareChallenge44` calls the helper on c~ (32 bytes).",
}
PIECES_G = []


def keep(ps, names, into):
    for p, nm in zip(ps, names):
        if nm is None:
            continue
        p.name = nm
        p.doc = DOC[nm.rstrip("0123456789")] if nm.rstrip("0123456789") in DOC else DOC[nm]
        into.append(p)


SEG.clear()
ps = gfollow("a", CD, [W1], CUTS[:5])
keep(ps, [None, None, None, "gHdrOk", "gHint", "gHintBad"], PIECES_G)
for k in range(1, 5):
    ps = gfollow("b", CD, [H128] + [Z3080] * (k - 1) + [W1], CUTS[:5 + k])
    names = [None] * (5 + k) + [f"gZBad{k}"]
    names[4 + k] = f"gZ{k}"
    keep(ps, names, PIECES_G)
ps = gfollow("c", CD, [H128] + [Z3080] * 4 + [bytes(136)], CUTS + [1969], final=True)
keep(ps, [None] * 9 + ["gDec"], PIECES_G)
code_file("L17e/CodeG.lean", "The straight-line segments of the generic ML-DSA-44 verifier on the paths of "
          "L17e/PathsG.lean.", sorted(SEG))
paths_file("L17e/PathsG.lean", "Pieces of the accept path of verify(bytes,bytes32,bytes) of the generic ML-DSA-44 "
           "verifier up to the helper call on c~, with the calls of the frame.", "L17e.CodeG", PIECES_G)



# ------------------------------------------------------------------ H: pc 2004 -> RETURN
CALLS = ([H128] + [Z3080] * 4 + [bytes(136), bytes(3080)] + [bytes(192)] * 4 + [bytes(136), bytes(136)])
PRE = CUTS + [1969, 2004]
CUTS_H = [2096, 2135, 2177, 2216, 2449, 2419]
NAMES_H = ["tMx0", "tMx1", "tMx2", "tMx3", "tMu", "tFin", "tEnd"]
DOC.update({
    "tMx0": "After the forward call on the challenge (3080 bytes): `_matrixRowsAt44` copies row 0 of the key and its "
            "hint mask into the matrix kernel's input and calls the matrix kernel (20680 bytes at 1090).",
    "tMx": "The previous matrix call answered: the next row of the key and its hint mask, the next matrix call.",
    "tMu": "The four matrix calls answered 192 bytes: `_verifyTranscript` copies tr and calls the helper on the "
           "98-byte transcript (mu).",
    "tFin": "The helper answered mu: the helper on mu ‖ w1 (832 bytes), its first 32 bytes at 0.",
    "tEnd": "The helper answered: compare its 32 bytes with c~ and return the wallet word.",
})
SEG.clear()
conc = Conc3(CD, IMMS, CALLS)
p = GPiece("pre0", 0, [], "", conc)
for c in PRE:
    p.advance(c)
    stk = [(t, v, v is not None and t == lit(v)) for t, v in p.st]
    q = GPiece("pre", p.pc, stk, "", conc)
    q.rdsv = getattr(p, "rdsv", None)
    p = q
SEG.clear()
# at 2004 every stack entry but the helper's address is a constant of the path
p = GPiece("x", p.pc, [(t, v, v != IMMS["hp"]) for t, v in p.st], "", conc)
p.st = [("hp", v) if v == IMMS["hp"] else e for e, (_, v) in zip(p.st, p.st)]
p.vars = [x for x in p.vars if x != "y0"]
p.st0 = list(p.st)
p.rdsv = 3080
PIECES_H = []
for k, (c, nm) in enumerate(zip(CUTS_H + [None], NAMES_H)):
    p.name = nm
    p.doc = DOC.get(nm, DOC["tMx"])
    p.advance(c if c is not None else -1)
    PIECES_H.append(p)
    if p.end:
        break
    stk = [(t, v, v is not None and t == lit(v)) for t, v in p.st]
    q = GPiece("x", p.pc, stk, "", conc)
    q.rdsv = getattr(p, "rdsv", None)
    p = q
code_file("L17e/CodeH.lean", "The straight-line segments of the generic ML-DSA-44 verifier on the paths of "
          "L17e/PathsH.lean.", sorted(SEG), ns="L17e.H")
paths_file("L17e/PathsH.lean", "Pieces of the accept path of the generic ML-DSA-44 verifier after the forward call "
           "on the challenge.", "L17e.CodeH", PIECES_H, ns="L17e.H")


# ------------------------------------------------------------------ I: the segments of the challenge stage
def seg_starts(regions):
    out = []
    for a, z in regions:
        i = a
        while i < z:
            assert i not in IMM, i
            o = run[i]
            if o in SINGLE:
                i += 1
                continue
            size, _, _ = segment(i)
            out.append(i)
            i += size
    return out


SEG.clear()
code_file("L17e/CodeI.lean", "The straight-line segments of the challenge stage of the generic ML-DSA-44 verifier "
          "(pc 1969 -> 2004 and [2471, 3537)).", seg_starts([(1969, 2004), (2471, 3537)]), ns="L17e.I")



# ------------------------------------------------------------------ J: the refill routine (pc 3537 -> 2496)
# The routine is the one of the generic ML-DSA-65 verifier (tools/l12j_gen.py, [4151, 5233)) moved by -614 bytes;
# its return address is 2496 (3039 for 65) and its tau constant 217 (207).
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


class JumpVar2(Exception):
    def __init__(self, var):
        self.var = var


class RPiece:
    """One piece of a path, from a stack of variables and literals to a cut (KS ks_hostg3_gen.Piece on VCode44)."""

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
                self.steps.append(f"run_trans s (run_segV44 C {pc} s{pc} {size} k{pc} {pc + size} rfl _ _ _ _ _ _ "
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
                    raise JumpVar2(d[0])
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
                 f"theorem {self.name} (E : Env3) (hp hh fw mx : Nat) (C : VCode44 E hp hh fw mx){vs}"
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




def build(name, pc, stack, dec, stop, doc):
    """The piece from `stack` (a list of (term, value)): entries with a value stay literals only if the piece jumps
    to them (found by retrying) or if they are listed as literals in `stack` with term "keep"."""
    keep = {i for i, (t, v) in enumerate(stack) if t == "keep"}
    while True:
        stk = [(t, v) if (i in keep and v is not None) else ("?", None) for i, (t, v) in enumerate(stack)]
        q = RPiece(name, pc, stk, doc)
        try:
            q.advance(dec, stop)
            return q
        except JumpVar2 as e:
            idx = int(e.var[1:])
            pos = [i for i, (t, v) in enumerate(stk) if v is None]
            assert stack[pos[idx]][1] is not None, (name, e.var)
            keep.add(pos[idx])



def K(stack, keep):
    return [("keep", v) if i in keep else (t, v) for i, (t, v) in enumerate(stack)]


O = 614
DRF = {4163: False, 4098: False, 4784: True, 5007: False, 5017: [False, True], 4917: False, 4810: True, 4325: False,
       4427: [True, True, True, False], 4645: [False, True, True], 4713: False, 4438: False,
       4539: [False, False, False, False, True], 5093: False}


def D(d):
    return {k - O: v for k, v in d.items()}


SEG.clear()
USED = set()
RA = 2496
CUTRF = [x - O for x in [5087, 4935, 5087, 4935, 5087, 4349, 4355, 4420, 4420, 4420, 4420] + [5087, 4495] * 5
         + [4355, 4420]]
prf = RPiece("masterRf", 4151 - O, [("?", None), ("?", None), ("?", None), (lit(RA), RA)], "", abstract=True)
seqrf = []
for c_ in CUTRF:
    prf.advance(D(DRF), c_)
    assert prf.pc == c_, (c_, prf.pc)
    seqrf.append(list(prf.st))
RF = [
    ("tRf0", 4151 - O, [(lit(13410), 13410), ("?", None), (lit(15426), 15426), (lit(RA), RA)],
     D({4163: False, 4098: False, 4784: True}), 5087 - O,
     "From the entry of `_refillBall` (3537): the test of the length word of c~ against 800, the 25 words of the "
     "state taken at the free pointer and cleared (3455), the 32 bytes of c~ copied above it and padded (4248), to the "
     "byte reversal of the first word of the padded block."),
    ("tXor0", 4935 - O, K(seqrf[1][:5], {1}), D({5007: False, 5017: False}), 5087 - O,
     "The four lanes of the word at 0 of the block are XORed into the state, to the byte reversal of the next word."),
    ("tRf1", 4935 - O, K(seqrf[3], {1}), D({5007: False, 5017: True, 4917: False, 4810: True, 4325: False}), 5087 - O,
     "The second word of the padded block, the bit of lane 16, the call of the helper on the state, the call of the "
     "helper on c~ that writes the first 136 bytes of the stream again, the polynomial cleared, to the byte reversal "
     "of the word that ends with the eight sign bytes."),
    ("tRf2", 4349 - O, K(seqrf[5], {1}), {}, 4355 - O, "The sign register: the reversed sign bytes, shifted by three bits."),
    ("tOuter", 4355 - O, VARS(8), {}, 4420 - O, "The head of the loop on the blocks: the two lanes 1 and q - 1 at 0 and 8."),
    ("tInRej", 4420 - O, VARS(9), D({4427: True, 4645: False}), 4420 - O, "A candidate above the index of the draw is skipped."),
    ("tInAcc", 4420 - O, VARS(9), D({4427: True, 4645: True, 4713: False}), 4420 - O,
     "A draw that is not the last: the lane of the candidate moves to the lane of the draw and takes the sign."),
    ("tInLast", 4420 - O, VARS(9), D({4427: True, 4645: True, 4713: True}), 4420 - O,
     "The last draw: the same, and the cursor moves to the end of the block."),
    ("tInDone", 4420 - O, K(seqrf[7], {3}), D({4427: False, 4438: True}), RA,
     "The end of a block after the last draw: the routine returns to 2496."),
    ("tInMore", 4420 - O, VARS(9), D({4427: False, 4438: False, 4917: False}), 5087 - O,
     "The end of a block with draws left: the call of the helper on the state, to the byte reversal of the four "
     "lanes at 13 of the output."),
    ("tSqN", 4495 - O, VARS(9), D({4539: False}), 5087 - O,
     "A word of the block is stored, to the byte reversal of the four lanes of the next one."),
    ("tSqZ", 4495 - O, VARS(9), D({4539: True}), 4355 - O, "The first word of the block is stored: back to the head of the loop."),
]
for tag, ret in (("A", 4935 - O), ("D", 4349 - O), ("E", 4495 - O)):
    RF += [(f"tRev{tag}0", 5087 - O, [("?", None), ("keep", ret)], D({5093: True}), ret,
            "The byte reversal of the word 0 returns 0."),
           (f"tRev{tag}1", 5087 - O, [("?", None), ("keep", ret)], D({5093: False}), ret,
            "The byte reversal of a word that is not 0: three masked swaps.")]
PIECES_J = [build(*r) for r in RF]
startsJ = seg_starts([(4069 - O, 4106 - O), (4151 - O, 5233 - O)])
assert USED <= set(startsJ), sorted(USED - set(startsJ))
code_file("L17e/CodeJ.lean", "The straight-line segments of the refill routine `_refillBall` of the generic ML-DSA-44 "
          "verifier ([3455, 3492) and [3537, 4619)).", startsJ, ns="L17e.J")
OUT["L17e/PathsJ.lean"] = "\n".join(["/- SPDX-License-Identifier: MIT", GEN,
    "   The pieces of the refill routine `_refillBall` of the generic ML-DSA-44 verifier (pc 3537 -> 2496), as in",
    "   L12j/Paths.lean. -/", "import L17e.CodeJ", "set_option autoImplicit false", "", "namespace L17e.J",
    "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L17a", "", HDR, ""]
    + [l for q in PIECES_J for l in q.emit()] + ["end L17e.J", ""])


# ------------------------------------------------------------------ write / check
def finish():
    bad = 0
    for rel, text in OUT.items():
        dst = ROOT / rel
        if "--check" in sys.argv:
            if not dst.exists() or dst.read_text() != text:
                print(f"{rel}: differs")
                bad = 1
        else:
            dst.parent.mkdir(exist_ok=True)
            dst.write_text(text)
    if "--check" in sys.argv:
        print("l17e_gen: " + ("DIFFERENT" if bad else "all files match"))
        sys.exit(bad)
    print(f"wrote {len(OUT)} files")


finish()
