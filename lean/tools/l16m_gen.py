#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L16m generator: the context entry `verify(bytes,bytes,bytes,bytes)` of DFS44G3 / DFS44G3C on its bytes, and the
host paths of L16d / L16j restated with the entry-specific bottom of the stack left generic.

Writes
  L16m/HPaths4.lean  on L16d's `HCode` (the segments of L16d/HCode.lean):
                     * the entry of verify(bytes,bytes,bytes,bytes) (selector 0x067874cf): solc's ABI decoder of the
                       four `bytes` arguments, the three checks of the function (signature length 2420, empty key
                       argument, context of at most 255 bytes), the transcript header (64 bytes of room for tr, the
                       byte 0, the context length, the context, the message at 13730 + |ctx|), the reply words 1 / 0
                       at 2272 / 2304, to the decoder at 48511 with the return label 482;
                     * the rejection of the hints on that entry (back to 482: the word 0);
                     * the decoder, the root check, the call for µ, the stage of the challenge, with the stack below
                       the registers of `_verifyTranscript` generic (`S`): verify3 leaves `0xfdb52ce7 :: sel :: impl`
                       there, verify4 `sel :: impl`;
                     * the sponge of the host on a transcript of 800 bytes (`_shake256Prefix64Compact`): the state at
                       the free pointer, five full blocks and the padded block (`_absorbCompact` / `_xorBlockCompact`,
                       raw permutation calls of the helper), the two output words at 2432 (`_squeezePrefixCompact`);
                     * the walk of the ABI checks of verify4 (`q4Walk`, for `abi4_of_ok`).
  L16m/HPathsR4.lean the pieces of `_refillBallM` of tools/l16j_gen.py with the same generic bottom.

usage: l16m_gen.py [--check]"""
import sys, io, contextlib
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
ROOT = HERE.parent
OUT = ROOT / 'L16m'
with contextlib.redirect_stdout(io.StringIO()):
    import l16d_host as H
lit = H.lit
VARS = lambda n: [("?", None)] * n


def shape(stack, keep):
    return [(t, v) if (v is not None and i in keep) else ("?", None) for i, (t, v) in enumerate(stack)]


def trim(stack, k):
    """The stack without its k bottom entries (they go to `S`)."""
    return list(stack[:len(stack) - k])


def const_keep(seqs):
    """The indices whose literal is the same in every visit of a cut."""
    n = min(len(s) for s in seqs)
    return {i for i in range(n) if all(s[i][1] is not None and s[i][1] == seqs[0][i][1] for s in seqs)}


# ---------------------------------------------------------------- verify(bytes,bytes,bytes,bytes)
M4 = {39: True, 54: True, 85: True, 48577: False, 48721: False, 48758: True, 49583: True}
at = H.scenario(M4, [40, 409, 48511, 48701, 48716])
assert [v for _, v in at[48511]][5] == 482 and len(at[48511]) == 8
BOT = 2              # sel :: impl at the bottom of the stack of verify4
s409 = shape(at[409], {3})
s48511 = trim(shape(at[48511], {2, 5}), BOT)          # y0 :: y1 :: 0xbe3d :: y2 :: y3 :: 482 :: S
g48511 = trim(shape(at[48511], {2}), BOT)             # the label as a variable
g48701 = trim(shape(at[48701], {0}), BOT)             # 0x2cc0 :: sg :: helper :: label :: S
g48717 = [("?", None)] + trim(shape(at[48716], {5}), BOT)[1:]
P4 = [
    ("q4Enter", 40, at[40], M4, 409,
     "From the entry of the host to the checks of verify(bytes,bytes,bytes,bytes): selector 0x067874cf, ABI decoding "
     "of its four `bytes` arguments."),
    ("q4Len", 409, s409, {417: True}, None,
     "verify with a context, a signature whose length is not 2,420: revert with InvalidSignatureLength()."),
    ("q4Key", 409, s409, {421: True}, None,
     "verify with a context, a key argument that is not empty: revert with BadPubKeyBlob()."),
    ("q4Ctx", 409, s409, {429: True}, None,
     "verify with a context of more than 255 bytes: revert with ContextTooLong()."),
    ("q4Setup", 409, s409, {}, 48511,
     "Length 2,420, an empty key argument and a context of at most 255 bytes: the transcript header (mode 0, the "
     "context length, the context, the message), its length, the free pointer, the reply words 1 and 0, to the "
     "decoder with the return label 482."),
    ("q4Reject", 48511, s48511, {48577: True, 48480: True, 48508: False}, None,
     "The hint parser returns the 32-byte word 1 (hints rejected): `_verifyTranscript` returns false to the context "
     "entry, which returns the word 0."),
    ("qDecode", 48511, g48511, M4, 48701,
     "The call of the hint parser returns 128 bytes: the responses and c̃ are copied, to the root check (any return "
     "label)."),
    ("qMu0", 48701, g48701, M4, 48716, "slot 0, to the EXTCODESIZE of the root key contract (any return label)."),
    ("qMu1", 48717, g48717, M4, 48910,
     "The size of the root key contract is ksz: tr is copied in front of the transcript, which is not 800 bytes "
     "long, and the helper is called for µ."),
    ("qMuBad", 48717, g48717, {48721: True}, None, "The code size of the root key contract is not ksz: revert."),
]

# ---------------------------------------------------------------- the sponge on 800 bytes
D8 = dict(M4)
D8.update({48758: False, 49632: False, 48788: [False] * 5 + [True], 48814: [False] * 5 + [True],
           50789: [False, False, False, True] * 6, 50799: [False] * 18, 50889: [False] * 6, 48893: [False, True]})
CUT8 = [48717, 48779]
for blk in range(6):
    CUT8 += [50891, 50717, 50891, 50717, 50891, 50717, 50891, 50717, 50891, 50859] + ([48779] if blk < 5 else [])
CUT8 += [50891, 48881, 50891, 48881, 48910]
_q = H.Piece("master8", 48717, g48717, "", abstract=True)
seq8 = []
for c_ in CUT8[1:]:
    _q.advance(D8, c_)
    assert _q.end is None and _q.pc == c_, (c_, _q.pc)
    seq8.append(list(_q.st))
seq8 = [g48717] + seq8
idx = lambda pc: [i for i, c in enumerate(CUT8) if c == pc]
heads = [seq8[i] for i in idx(48779)]
s48779 = shape(heads[0], const_keep(heads))
x50717 = [seq8[i] for i in idx(50717)]
s50859 = shape(seq8[idx(50859)[0]], const_keep([seq8[i] for i in idx(50859)]))
SP = [
    ("qSpInit", 48717, g48717, D8, 48779,
     "A transcript of 800 bytes, after the EXTCODESIZE test: tr in front of the transcript, the 25 words of the "
     "state taken at the free pointer and cleared, to the head of the block loop of `_absorbCompact`."),
    ("qBlkFull", 48779, s48779, {48788: False}, 50891,
     "A full block: from the head of the loop to the byte reversal of its first word."),
    ("qBlkLast", 48779, s48779, {48788: True}, 50891,
     "The last block: its bytes are copied above the free pointer, followed by 0x1f, zeros and the bit 0x80 of "
     "byte 135, to the byte reversal of its first word."),
]
for k, j in ((32, 1), (64, 2), (96, 3)):
    st_ = x50717[j]
    assert st_[1][1] == k, (k, st_[1])
    SP.append((f"qXor{k}", 50717, shape(st_[:5], {1}), {}, 50891,
               f"The four lanes of the word at {k} are XORed into the state"
               + (", to the byte reversal of the next word." if k < 96 else
                  ", to the byte reversal of the word at 104, which holds the last lane.")))
SP += [
    ("qBlkNext", 50859, s50859, {48814: False}, 48779,
     "The last lane, the raw call of the helper on the 800 bytes of the state, back to the head of the loop."),
    ("qBlkDone", 50859, s50859, {48814: True}, 50891,
     "After the last block: the last lane, the raw call of the helper, to the byte reversal of the output word at 32."),
    ("qSq1", 48881, seq8[idx(48881)[0]], {48893: False}, 50891,
     "The output word at 32 is stored at 2464, to the byte reversal of the word at 0."),
    ("qSq0", 48881, seq8[idx(48881)[1]], {48893: True}, 48910,
     "The output word at 0 is stored at 2432: the challenge stage is entered."),
]
for tag, ret in (("F", 50859), ("G", 48881)):
    SP += [(f"qRev{tag}0", 50891, [("?", None), (lit(ret), ret)], {50897: True}, ret,
            "The byte reversal of the word 0 returns 0."),
           (f"qRev{tag}1", 50891, [("?", None), (lit(ret), ret)], {50897: False}, ret,
            "The byte reversal of a word that is not 0: three masked swaps.")]

# ---------------------------------------------------------------- the stage, generic bottom
DST = dict(M4)
DST.update({48984: True, 49770: True, 49977: True})
g48910 = [("0x2cc0", 0x2cc0)] + VARS(2)
_s = H.Piece("masterS", 48910, g48910, "", abstract=True)
seqst = {}
for c_ in [49692, 49889, 49144, 49899, 49889, 49335]:
    _s.advance(DST, c_)
    seqst.setdefault(c_, list(_s.st))
ST = [
    ("qSt0", 48910, g48910, {48984: True}, 49692,
     "The challenge stage: SHAKE256 of c̃ by the helper, the guard, the word of signs, to the head of the first "
     "filter (any stack below helper and sg)."),
    ("qStFail", 48910, g48910, {48984: False, 48991: True}, None,
     "The call of the helper on c̃ fails: revert with HelperCallFailed()."),
    ("qStA", 49144, shape(seqst[49144], {2, 3, 4, 6, 7, 9, 10}), {}, 49899,
     "After the first filter: the record of 24 draws and their signs, to the head of the second filter."),
    ("qStB", 49335, shape(seqst[49335], {3, 4, 6, 7}), {48995: False}, 19049,
     "After the second filter: the record of 15 draws and their signs; no refill: the size 128, the helper, the "
     "first word of the signature, to the tail."),
    ("qStRf", 49335, shape(seqst[49335], {3, 4, 6, 7}), {48995: True}, 49016,
     "After the second filter, more than 128 candidates were needed: to the refill."),
]

# ---------------------------------------------------------------- the refill (tools/l16j_gen.py), generic bottom
DRF = {49632: False, 50109: False, 50139: True, 50789: [False, False], 50799: [False, True], 50889: [False, False],
       50165: True, 50344: False, 50416: [True, True, True, False], 50543: [False, True, True], 50611: [False, False],
       50427: False, 50498: [False] * 4 + [True]}
CUT = [50891, 50717, 50891, 50717, 50891, 50368, 50374, 50409, 50409, 50409, 50409] + [50891, 50484] * 5 + [50374, 50409]
ENTRY = [("0x2cc0", 0x2cc0), ("128", 128)] + VARS(2)
_m = H.Piece("masterRf", 49016, ENTRY, "", abstract=True)
seq = []
for c_ in CUT:
    _m.advance(DRF, c_)
    assert _m.end is None and _m.pc == c_, (c_, _m.pc)
    seq.append(list(_m.st))
assert [v for _, v in seq[1][:2]] == [None, 0] and seq[1][5][1] == 0xc3e7
assert seq[5][3][1] == 0xbf8f and seq[6][2][1] == 0xbf8f and seq[7][3][1] == 0xbf8f
NJ = len(seq[7])          # the depth at 50409 (12: three less than in L16j)
RF = [
    ("qJRf0", 49016, ENTRY, {49632: False, 50109: False, 50139: True}, 50891,
     "From the refill branch of the challenge stage into `_refillBallM`, to the byte reversal of the first word of "
     "the padded block (generic bottom)."),
    ("qJRf1", 50717, shape(seq[3], {1, 5, 9, 10, 13}), {50789: False, 50799: True, 50889: False, 50165: True,
                                                       50344: False}, 50891,
     "The second word of the padded block, the bit of lane 16, the raw call, the marked SHAKE256 call on c̃, the "
     "polynomial cleared, to the byte reversal of the word that ends with the eight sign bytes."),
    ("qJRf2", 50368, shape(seq[5], {1, 2, 3}), {}, 50374, "The sign register: the reversed sign bytes, shifted by three bits."),
    ("qJOuter", 50374, VARS(NJ - 1), {}, 50409, "The head of the loop on the blocks: the two lanes 1 and q - 1 at 0 and 8."),
    ("qJInRej", 50409, VARS(NJ), {50416: True, 50543: False}, 50409, "A candidate above the index of the draw is skipped."),
    ("qJInAcc", 50409, VARS(NJ), {50416: True, 50543: True, 50611: False}, 50409,
     "A draw that is not the last: the lane of the candidate moves to the lane of the draw and takes the sign."),
    ("qJInLast", 50409, VARS(NJ), {50416: True, 50543: True, 50611: True}, 50409,
     "The last draw: the same, and the cursor moves to the end of the block."),
    ("qJInDone", 50409, shape(seq[7], {3}), {50416: False, 50427: True}, 19049,
     "The end of a block after the last draw: the size 2048, the helper, the first word of the signature, to the "
     "tail."),
    ("qJInMore", 50409, VARS(NJ), {50416: False, 50427: False, 50889: False}, 50891,
     "The end of a block with draws left: the raw call of the helper on the state, to the byte reversal of the four "
     "lanes at 13 of the output."),
    ("qJSqN", 50484, VARS(NJ), {50498: False}, 50891,
     "A word of the block is stored, to the byte reversal of the four lanes of the next one."),
    ("qJSqZ", 50484, VARS(NJ), {50498: True}, 50374, "The first word of the block is stored: back to the head of the loop."),
]

HEAD = ["set_option autoImplicit false", "", "namespace L16d.H",
        "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L16d", "",
        "attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr wslt mstore wordAt cdword writeMem "
        "readMem grow", ""]


def emit(lst):
    out = []
    for name, pc, stack, dec, stop, doc in lst:
        p = H.Piece(name, pc, stack, doc)
        p.advance(dec, stop)
        assert (p.end is None) == (stop is not None), name
        if stop is not None:
            assert p.pc == stop, (name, p.pc)
        out += p.emit()
    return out


HP = ["/- SPDX-License-Identifier: MIT",
      "   Generated by tools/l16m_gen.py (with tools/l16d_host.py) from tests/deploy/DFS44G3.bin. Do not edit.",
      "   The pieces of verify(bytes,bytes,bytes,bytes) and of the host paths with a generic stack bottom in the host",
      "   of DFS44G3 / DFS44G3C. -/", "import L16d.HPaths", ""] + HEAD
HP += emit(P4 + SP + ST)
HP += ["end L16d.H", ""]
HR = ["/- SPDX-License-Identifier: MIT",
      "   Generated by tools/l16m_gen.py (with tools/l16d_host.py) from tests/deploy/DFS44G3.bin. Do not edit.",
      "   The pieces of the refill of the challenge (`_refillBallM`) with a generic stack bottom. -/",
      "import L16d.HPaths", ""] + HEAD
HR += emit(RF)
HR += ["end L16d.H", ""]
FILES = {"HPaths4.lean": "\n".join(HP), "HPathsR4.lean": "\n".join(HR)}

if __name__ == "__main__":
    if "--check" in sys.argv:
        bad = 0
        for n, t in FILES.items():
            p = OUT / n
            if not p.exists() or p.read_text() != t:
                print("DIFF", n); bad = 1
        print("l16m_gen: OK (%d files)" % len(FILES) if not bad else "l16m_gen: FAIL")
        sys.exit(bad)
    OUT.mkdir(exist_ok=True)
    for n, t in FILES.items():
        (OUT / n).write_text(t)
    print("wrote", ", ".join(FILES))
