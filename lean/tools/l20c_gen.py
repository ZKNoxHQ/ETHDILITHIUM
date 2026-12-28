#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L20c: pieces of the accept path of the generic ML-DSA-65 verifier after the forward call on the challenge, with
the free pointer P of `_verifyTranscript` symbolic (the digest entry is P = 258, the context entry
P = 226 + |ctx| + |m|).

Run from the root of the Lake project. Reuses the symbolic pieces of tools/l12j_gen.py (themselves the segment
machinery of tools/l12_gen.py), loaded from its text before its master path: every stack entry of a piece is a
variable except the literals that the piece jumps to (found by retrying) and the entries marked to keep; JUMPI
conditions that are not literals become hypotheses with the decision given here. Nothing depends on P, on the
key offset, on the signature offset or on the return address of `_verifyTranscript`: they are variables.

Writes
L20c/Code.lean: the straight-line segments of [2452, 3014) (matrix calls, μ, the 800-byte branch, the final
  helper call and the comparison), [4069, 4106) (allocation of a 25-word state), [4767, 5233) (the compact
  absorb, the XOR of a block, the permutation call, the byte reversal): `s<pc>`, `k<pc>`, `r<pc>`.
L20c/Paths.lean: one theorem per piece (Evm4 `Run`).
With --check, compare instead of writing.
"""
import re
import sys
from pathlib import Path

ROOT = Path.cwd()
_src = (ROOT / "tools/l12j_gen.py").read_text().split("# ---------------------------------------------------------------- the master path")[0]
_g = {"__name__": "l20c_head", "__file__": str(ROOT / "tools/l12j_gen.py")}
exec(compile(_src, "tools/l12j_gen.py (L20c)", "exec"), _g)
globals().update({k: v for k, v in _g.items() if not k.startswith("__")})

REGIONS = [(2452, 3014), (4069, 4106), (4767, 5233)]
# the segment starts of the regions, skipping the immutable PUSH32 at 2469
starts = []
for a, z in REGIONS:
    i = a
    while i < z:
        if i in IMM:
            i += 33
            continue
        o = run[i]
        if o in SINGLE:
            i += 1
            continue
        size, _, _ = segment(i)
        starts.append(i)
        i += size

_adv = Piece.advance


def advance(self, decisions, stop, maxsteps=100000):
    """Piece.advance with the immutable PUSH32 (`mx` at 2469)."""
    for _ in range(maxsteps):
        if self.pc in IMM and self.pc != stop:
            nm = IMM[self.pc]
            self.steps.append(f"run_trans s (run_imm E {self.pc} {self.pc + 33} rfl {nm} {IMMLT[nm]} _ _ _ _ C.i{self.pc})")
            self.st.insert(0, (nm, None))
            self.pc += 33
            continue
        # run up to the next immutable or the stop
        nxt = [p for p in IMM if p > self.pc]
        if self.pc < 2469 and stop != 2469 and any(p == 2469 for p in nxt) and self.pc >= 2452:
            _adv(self, decisions, 2469, maxsteps)
            continue
        _adv(self, decisions, stop, maxsteps)
        return
    raise SystemExit("no stop")


Piece.advance = advance

VAR = ("?", None)


def master(pc, stack, dec, cuts):
    """The stacks of the path from `stack` (literals only) at its cuts."""
    m = Piece("master", pc, stack, "", abstract=True)
    seq = []
    for c in cuts:
        m.advance(dec, c)
        assert m.pc == c, (c, m.pc)
        seq.append(list(m.st))
    return seq


def K(stack, keep):
    return [("keep", v) if i in keep else (t, v) for i, (t, v) in enumerate(stack)]


# the tail from the forward call on the challenge: 2452 -> 2747 (matrix calls) -> 2992 (μ, length ≠ 800) -> 2950
DT = {2462: False, 2757: False, 2782: True, 3001: False, 2959: False}
CT = [2547, 2585, 2630, 2672, 2714, 2747, 2992, 2950, 2977]
st0 = [("1", 1)] + [VAR] * 8
sqt = [st0] + master(2452, st0, DT, CT)
# the branch of a transcript of 800 bytes: 2747 -> 4775 (head of the absorb loop), six blocks, the squeeze
D8 = {2462: False, 2757: False, 2782: False, 4098: False, 4784: [False] * 5 + [True], 4917: False,
      4810: [False] * 5 + [True], 5007: [False, False, False, True] * 6, 5017: False, 5093: False, 2860: [False, True],
      3001: False, 2959: False}
BLK = [5087, 4935, 5087, 4935, 5087, 4935, 5087, 4935, 5087, 5076, 4796]
C8 = [4775] + (BLK + [4775]) * 5 + BLK + [4855, 2806, 5087, 2850, 2806, 5087, 2850, 2950]
s8 = master(2747, [("1", 1), ("1", 1)] + [VAR] * 6, D8, C8)
at = lambda k: s8[k]
I0 = 0              # 4775, first block
X = [2, 4, 6, 8]    # 4935 with k = 0, 32, 64, 96
L16 = 10            # 5076
PM = 11             # 4796
LAST = 12 * 5       # 4775, last block

DOCMX = "The previous matrix call answered: the next row of the key and its hint word, the next matrix call."
PS = [
    ("tMx0", 2452, K(sqt[0], {0}), DT, 2547,
     "After the forward call on the challenge: `_matrixRowsAt65` copies row 0 of the key and its hint word into the "
     "matrix kernel's input and calls the matrix kernel."),
    ("tMx1", 2547, K(sqt[1], {0}), DT, 2585, DOCMX),
    ("tMx2", 2585, K(sqt[2], {0}), DT, 2630, DOCMX),
    ("tMx3", 2630, K(sqt[3], {0}), DT, 2672, DOCMX),
    ("tMx4", 2672, K(sqt[4], {0}), DT, 2714, DOCMX),
    ("tMx5", 2714, K(sqt[5], {0}), DT, 2747, DOCMX),
    ("tMu", 2747, K(sqt[6], {0}), DT, 2992,
     "The six matrix calls answered: `_verifyTranscript65` copies tr in front of the transcript; its length is not "
     "800: the helper on the transcript (μ, its first 64 bytes at P)."),
    ("tFin", 2992, K(sqt[7], {0}), DT, 2950,
     "The helper answered μ: the helper on μ ‖ w1 (832 bytes at P), its first 48 bytes at 0."),
    ("tCmp", 2950, K(sqt[8], {0}), DT, 2977,
     "The helper answered: compare its 48 bytes with c~ (calldata at the signature's offset), to the return jump."),
    ("tMu8", 2747, K(sqt[6], {0}), {2757: False, 2782: False, 4098: False}, 4775,
     "The six matrix calls answered: `_verifyTranscript65` copies tr in front of the transcript; its length is 800: "
     "a state of 25 words at the free pointer, cleared, and `_absorbCompact` on the transcript, to the head of its "
     "loop."),
    ("tAbF", 4775, at(I0), {4784: False}, 5087,
     "The head of the absorb loop with at least 136 bytes left: the XOR of the block at ptr, to the byte reversal "
     "of its first word."),
    ("tAbL", 4775, at(LAST), {4784: True}, 5087,
     "The head of the absorb loop with fewer than 136 bytes left: the padded block at the free pointer, its XOR, to "
     "the byte reversal of its first word."),
    ("tXw", 4935, at(X[0]), {5007: False, 5017: False}, 5087,
     "A word of the block that is not the last group: XOR into four lanes, to the byte reversal of the next word."),
    ("tX96", 4935, K(at(X[3]), {1}), {}, 5087,
     "The fourth group of the block: XOR into four lanes, to the byte reversal of the word that holds lane 16."),
    ("tL16", 5076, at(L16), {}, 4796, "Lane 16 of the block is XORed into the state."),
    ("tPermF", 4796, at(PM), {4917: False, 4810: False}, 4775,
     "The permutation call on the state after a full block; the next block."),
    ("tPermL", 4796, at(PM), {4917: False, 4810: True}, 4855,
     "The permutation call on the state after the last block."),
    ("tAbEnd", 4855, at(LAST + 12), {}, 2806,
     "The end of `_absorbCompact`: back to the squeeze of the first 64 bytes (offset 32)."),
    ("tSq", 2806, at(LAST + 13), {}, 5087,
     "The squeeze of a word of the output: the four lanes at 4·off of the state, to the byte reversal."),
    ("tSqN", 2850, at(LAST + 15), {2860: False}, 2806,
     "A word of the output is stored at preimage + off, off ≠ 0: the next offset (off - 32, rounded down)."),
    ("tSqZ", 2850, at(LAST + 18), {2860: True, 3001: False}, 2950,
     "The word at offset 0 is stored: the helper on μ ‖ w1 (832 bytes at P), its first 48 bytes at 0."),
]
for tag, ret in (("A", 4935), ("L", 5076), ("S", 2850)):
    PS += [(f"tRev{tag}0", 5087, [VAR, ("keep", ret)], {5093: True}, ret,
            "The byte reversal of the word 0 returns 0."),
           (f"tRev{tag}1", 5087, [VAR, ("keep", ret)], {5093: False}, ret,
            "The byte reversal of a word that is not 0: three masked swaps.")]


def build(name, pc, stack, dec, stop, doc):
    """The piece from `stack`: entries with a value stay literals only if they are marked "keep" or if the piece
    jumps to them (found by retrying); the others are variables (as in tools/l12j_gen.py)."""
    keep = {i for i, (t, v) in enumerate(stack) if t == "keep"}
    while True:
        stk_ = [(t, v) if (i in keep and v is not None) else ("?", None) for i, (t, v) in enumerate(stack)]
        q = Piece(name, pc, stk_, doc)
        try:
            q.advance(dec, stop)
            return q
        except JumpVar as e:
            idx = int(e.var[1:])
            pos = [i for i, (t, v) in enumerate(stk_) if v is None]
            assert stack[pos[idx]][1] is not None, (name, e.var)
            keep.add(pos[idx])


def build2(name, pc, stack, dec, stop, doc):
    try:
        return build(name, pc, stack, dec, stop, doc)
    except SystemExit as e:
        raise SystemExit(f"{name}: {e}")


if "--explore" in sys.argv:
    nm = sys.argv[sys.argv.index("--explore") + 1]
    for r in PS:
        if r[0] == nm:
            q = Piece(r[0], r[1], [(t, v) if t == "keep" else ("?", None) for t, v in r[2]], r[5])
            try:
                q.advance(r[3], r[4], maxsteps=int(sys.argv[-1]) if sys.argv[-1].isdigit() else 100000)
            except BaseException as e:
                print("stopped:", repr(e))
            print("pc", q.pc, "trace", q.trace[-40:])
            print("stack", [t for t, _ in q.st][:20])
    sys.exit(0)

PIECES = [build2(*r) for r in PS]
if "--summary" in sys.argv:
    for q in PIECES:
        print(q.name, q.pc0, "->", q.pc, "vars", len(q.vars), "hyps", [h for h, _ in q.hyps],
              "start", [t if v is not None else "?" for t, v in q.st0], "end", [t for t, _ in q.st][:14])
    sys.exit(0)

assert USED <= set(starts), sorted(USED - set(starts))
HDR = ("attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword "
       "writeMem readMem grow")
GEN = "   Generated by tools/l20c_gen.py from tests/generic/ZKNOX_dilithium65.bin-runtime. Do not edit."
code = ["/- SPDX-License-Identifier: MIT", GEN,
        "   The straight-line segments of the generic ML-DSA-65 verifier after the forward call on the challenge",
        "   ([2452, 3014), [4069, 4106), [4767, 5233)). -/",
        "import L12.Base65", "set_option autoImplicit false", "", "namespace L20c",
        "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire L12", "", HDR, ""]
for pc in starts:
    code += [l.replace("wireSlice", "v65Slice") for l in seg_lean(pc)]
code += ["end L20c", ""]
paths = ["/- SPDX-License-Identifier: MIT", GEN,
         "   The pieces of the accept path of the generic ML-DSA-65 verifier after the forward call on the challenge,",
         "   every address a variable (the free pointer P of `_verifyTranscript` symbolic). -/",
         "import L20c.Code", "set_option autoImplicit false", "", "namespace L20c",
         "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L12", "", HDR, ""]
for q in PIECES:
    paths += q.emit()
paths += ["end L20c", ""]
out = {"L20c/Code.lean": swo_expand("\n".join(code)), "L20c/Paths.lean": "\n".join(paths)}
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
    print("l20c_gen: all files match")
sys.exit(1 if bad else 0)
