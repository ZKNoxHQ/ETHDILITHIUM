#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L16j generator: the refill of the challenge of DFS44G3 / DFS44G3C on its bytes.

Writes
  L16j/HPathsR.lean  the pieces of `_refillBallM` (tail/ShakeM.sol, entry 0xc3b0 = 50096) from the refill branch of
                     the challenge stage (49016) to the jump into the tail (19049), on L16d's `HCode` (region hN,
                     the segments of L16d/HCode.lean): the state of 25 words at the free pointer, the padded block of
                     c̃, its XOR into the state, the raw permutation calls, the marked SHAKE256 call on c̃, the draws,
                     the squeezes, the byte reversal (`swar`) at its three call sites;
  L16j/TPathsR.lean  the pieces of the raw mode of the tail on L16g's `TCode`: at 21192 a size word other than 128
                     sends the 2048-byte polynomial through the loop at 23225 (the 256 coefficients q - c, 3 bytes in
                     the 7-byte slots at 256 + 7 i), and the loop joins the loads at 22229.
Port of tools/ks_host_gen.py's refill pieces (DFQ65X2) to the Solidity host of DFS44G3 (tools/l16d_host.py) and of
tools/l16g_gen.py's pieces to the raw path. The decisions of the JUMPIs were checked against a concrete run of the
runtime from 48910 with a forced refill (the 128 candidates of the first block all rejected).

usage: l16j_gen.py [--check]"""
import sys, io, contextlib
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
ROOT = HERE.parent
OUT = ROOT / 'L16j'
with contextlib.redirect_stdout(io.StringIO()):
    import l16d_host as H
    import l16g_gen as G
lit = H.lit
VARS = lambda n: [("?", None)] * n


def shape(stack, keep):
    return [(t, v) if (v is not None and i in keep) else ("?", None) for i, (t, v) in enumerate(stack)]


# ---------------------------------------------------------------- host: _refillBallM
# The refill followed once on literals from 49016 (the stack that L16d's pStRf leaves: 0x2cc0, 128, helper, sg, ...).
DRF = {49632: False, 50109: False, 50139: True, 50789: [False, False], 50799: [False, True], 50889: [False, False],
       50165: True, 50344: False, 50416: [True, True, True, False], 50543: [False, True, True], 50611: [False, False],
       50427: False, 50498: [False] * 4 + [True]}
CUT = [50891, 50717, 50891, 50717, 50891, 50368, 50374, 50409, 50409, 50409, 50409] + [50891, 50484] * 5 + [50374, 50409]
ENTRY = [("0x2cc0", 0x2cc0), ("128", 128)] + VARS(5)
_m = H.Piece("masterRf", 49016, ENTRY, "", abstract=True)
seq = []
for c_ in CUT:
    _m.advance(DRF, c_)
    assert _m.end is None and _m.pc == c_, (c_, _m.pc)
    seq.append(list(_m.st))
assert [v for _, v in seq[1][:2]] == [None, 0] and seq[1][5][1] == 0xc3e7
assert [v for _, v in seq[3][:2]] == [None, 32]
assert seq[5][3][1] == 0xbf8f and seq[6][2][1] == 0xbf8f and seq[7][3][1] == 0xbf8f

RF = [
    ("pJRf0", 49016, ENTRY, {49632: False, 50109: False, 50139: True}, 50891,
     "From the refill branch of the challenge stage into `_refillBallM`: the length word 64 of the polynomial, the "
     "25 words of the state taken at the free pointer and cleared, the 32 bytes of c̃ copied above it and padded, to "
     "the byte reversal of the first word of the padded block."),
    ("pJXor0", 50717, shape(seq[1][:5], {1}), {50789: False, 50799: False}, 50891,
     "The four lanes of the word at 0 of the padded block are XORed into the state, to the byte reversal of the next "
     "word."),
    ("pJRf1", 50717, shape(seq[3], {1, 5, 9, 10, 13}), {50789: False, 50799: True, 50889: False, 50165: True,
                                                       50344: False}, 50891,
     "The second word of the padded block, the bit of lane 16, the raw call of the helper on the state, the marked "
     "SHAKE256 call of the helper on c̃ that writes the first 136 bytes of the stream again, the polynomial cleared, "
     "to the byte reversal of the word that ends with the eight sign bytes."),
    ("pJRf2", 50368, shape(seq[5], {1, 2, 3}), {}, 50374,
     "The sign register: the reversed sign bytes, shifted by three bits."),
    ("pJOuter", 50374, VARS(14), {}, 50409, "The head of the loop on the blocks: the two lanes 1 and q - 1 at 0 and 8."),
    ("pJInRej", 50409, VARS(15), {50416: True, 50543: False}, 50409,
     "A candidate above the index of the draw is skipped."),
    ("pJInAcc", 50409, VARS(15), {50416: True, 50543: True, 50611: False}, 50409,
     "A draw that is not the last: the lane of the candidate moves to the lane of the draw and takes the sign."),
    ("pJInLast", 50409, VARS(15), {50416: True, 50543: True, 50611: True}, 50409,
     "The last draw: the same, and the cursor moves to the end of the block."),
    ("pJInDone", 50409, shape(seq[7], {3}), {50416: False, 50427: True}, 19049,
     "The end of a block after the last draw: back to the challenge stage, the size 2048, the helper, the first word "
     "of the signature, to the tail."),
    ("pJInMore", 50409, VARS(15), {50416: False, 50427: False, 50889: False}, 50891,
     "The end of a block with draws left: the raw call of the helper on the state, to the byte reversal of the four "
     "lanes at 13 of the output."),
    ("pJSqN", 50484, VARS(15), {50498: False}, 50891,
     "A word of the block is stored, to the byte reversal of the four lanes of the next one."),
    ("pJSqZ", 50484, VARS(15), {50498: True}, 50374, "The first word of the block is stored: back to the head of the loop."),
]
for tag, ret in (("A", 50717), ("D", 50368), ("E", 50484)):
    RF += [(f"pJRev{tag}0", 50891, [("?", None), (lit(ret), ret)], {50897: True}, ret,
            "The byte reversal of the word 0 returns 0."),
           (f"pJRev{tag}1", 50891, [("?", None), (lit(ret), ret)], {50897: False}, ret,
            "The byte reversal of a word that is not 0: three masked swaps.")]

HP = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l16j_gen.py (with tools/l16d_host.py) from tests/deploy/DFS44G3.bin.",
      "   Do not edit. The pieces of the refill of the challenge (`_refillBallM`) in the host of DFS44G3 / DFS44G3C. -/",
      "import L16d.HPaths", "", "set_option autoImplicit false", "", "namespace L16d.H",
      "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L16d", "",
      "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
      "readMem grow", ""]
for name, pc, stack, dec, stop, doc in RF:
    pc_ = H.Piece(name, pc, stack, doc)
    pc_.advance(dec, stop)
    assert pc_.end is None and pc_.pc == stop, name
    HP += pc_.emit()
HP += ["end L16d.H", ""]

# ---------------------------------------------------------------- tail: the raw mode
TR = [
    ("pJRaw0", 21192, [], {21202: True}, 23225,
     "A size word other than 128: the raw mode of the challenge, to the head of the conversion loop with index 0."),
    ("pJRawL", 23225, VARS(1), {23296: True}, 23225,
     "One coefficient of the 2048-byte polynomial (index i xor 3 of the slot order) as q - c in the slot of i; not "
     "the last."),
    ("pJRawE", 23225, VARS(1), {23296: False}, 22229, "The last coefficient: to the loads of the challenge words."),
]
TP = ["/- SPDX-License-Identifier: MIT", "   Generated by tools/l16j_gen.py (with tools/l16g_gen.py) from tests/deploy/DFS44G3.bin.",
      "   Do not edit. The pieces of the raw mode of the challenge in the tail of DFS44G3 / DFS44G3C. -/",
      "import L16g.TPaths", "", "set_option autoImplicit false", "", "namespace L16g.T",
      "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "",
      "attribute [local irreducible] wadd wmul wsub wmod wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
      "readMem grow mcopyM", ""]
for name, pc, stack, dec, stop, doc in TR:
    pc_ = G.Piece(name, pc, stack, doc)
    pc_.advance(dec, stop)
    assert pc_.end is None and pc_.pc == stop, name
    TP += pc_.emit()
TP += ["end L16g.T", ""]

FILES = {"HPathsR.lean": "\n".join(HP), "TPathsR.lean": "\n".join(TP)}

if __name__ == "__main__":
    if "--check" in sys.argv:
        bad = 0
        for n, t in FILES.items():
            p = OUT / n
            if not p.exists() or p.read_text() != t:
                print("DIFF", n); bad = 1
        print("l16j_gen: OK (%d files)" % len(FILES) if not bad else "l16j_gen: FAIL")
        sys.exit(bad)
    OUT.mkdir(exist_ok=True)
    for n, t in FILES.items():
        (OUT / n).write_text(t)
    print("wrote", ", ".join(FILES))
