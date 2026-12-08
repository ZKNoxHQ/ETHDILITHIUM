#!/usr/bin/env python3
# gen_ntt_dot.py -- emits src/ZKNOX_NTT_dilithium_dot.sol: the forward ML-DSA
# transform whose in-word layers (t = 2, 1) are four dot products per word
# against constants read from a static table, and that table (with the
# constants the matvec kernels use for the in-word layers of the inverse
# transform).
#
#   python3 pythonref/ntt_mont/gen_ntt_dot.py > src/ZKNOX_NTT_dilithium_dot.sol \
#       && forge fmt src/ZKNOX_NTT_dilithium_dot.sol
#
# The two packed passes (t = 128 .. 4) are taken from
# nttFwMontPackedFusedTbSplit in src/ZKNOX_NTT_dilithium_mont.sol (the second
# one with its stores replaced), and the twiddles from its _TW_MONT; only the
# in-word pass and the layout of its constants are new.
# pythonref/ntt_mont/model_ntt_dot.py checks the constants and the bounds on a
# model. See DECISIONS.md ADR-013.
import os
import re
import sys

q = 8380417
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "..", "src", "ZKNOX_NTT_dilithium_mont.sol")
TEXT = open(SRC).read()

# ---------------------------------------------------------------------------
# twiddles, from _TW_MONT (64 words: forward half then inverse half; in each
# half words 0..7 are the composed twiddles of the second packed pass, 8..15
# the t = 2 twiddles, 16..31 the t = 1 twiddles, eight 32-bit fields per word;
# in the inverse half the two halves of each t = 2 word are swapped)
# ---------------------------------------------------------------------------
TW = re.search(r'bytes constant _TW_MONT =\s*hex"([0-9a-f]+)"', TEXT).group(1)
assert len(TW) == 64 * 64
WORDS = [int(TW[64 * i : 64 * i + 64], 16) for i in range(64)]
FWW, INVW = WORDS[:32], WORDS[32:]


def fld(w, f):
    return (w >> (32 * f)) & 0xFFFFFFFF


def fw_abc(n):
    return fld(FWW[8 + (n >> 3)], n & 7), fld(FWW[16 + (n >> 2)], 2 * (n & 3)), fld(FWW[16 + (n >> 2)], 2 * (n & 3) + 1)


def inv_abc(n):
    return fld(INVW[8 + (n >> 3)], (n & 7) ^ 4), fld(INVW[16 + (n >> 2)], 2 * (n & 3)), fld(INVW[16 + (n >> 2)], 2 * (n & 3) + 1)


def fw_word(n):
    """the two constants of packed word n, interleaved: K = [ab, a, b, 1] in the low
    32 bits of the four lanes, K2 = [q - ac, q - a, c, 1] in their high 32 bits"""
    a, b, c = fw_abc(n)
    assert (b * b) % q == a and (c * c + a) % q == 0
    K = [(a * b) % q, a, b, 1]
    K2 = [(q - a * c) % q, q - a, c, 1]
    return sum((K[i] | (K2[i] << 32)) << (64 * i) for i in range(4))


def inv_words(k):
    """the three words of body k (packed words 4k .. 4k + 3): field j (low half)
    and field 4 + j (high half) of each are t0 and t1 of packed word 4k + j"""
    P1 = P2 = P3 = 0
    for j in range(4):
        a, b, c = inv_abc(4 * k + j)
        P1 |= (c << (32 * j)) | (b << (128 + 32 * j))
        P2 |= ((q - a) << (32 * j)) | (a << (128 + 32 * j))
        P3 |= ((q - a * c) % q << (32 * j)) | ((a * b) % q << (128 + 32 * j))
    return [P1, P2, P3]


TABLE = FWW[:8] + [fw_word(n) for n in range(64)] + INVW[:8] + sum((inv_words(k) for k in range(16)), [])
assert len(TABLE) == 128
TABLE_HEX = "".join(format(x, "064x") for x in TABLE)


def fn_asm_blocks(name):
    """the top-level { ... } blocks of the single assembly block of function `name`"""
    i = TEXT.index(f"function {name}(")
    j = TEXT.index('assembly ("memory-safe") {', i) + len('assembly ("memory-safe") {')
    blocks = []
    k = j
    while True:
        while TEXT[k] in " \n":
            k += 1
        if TEXT[k] == "}":
            break
        assert TEXT[k] == "{", TEXT[k : k + 40]
        d = 0
        s = k
        while True:
            c = TEXT[k]
            if c == "{":
                d += 1
            elif c == "}":
                d -= 1
                if d == 0:
                    break
            k += 1
        k += 1
        blocks.append(TEXT[s:k])
    return blocks


FWA, FWB, _FWC = fn_asm_blocks("nttFwMontPackedFusedTbSplit")
assert "0x64f7" in FWA and "mstore(0, mload(tw))" in FWB and "mulmod" in _FWC

# lanes 1 and 3 of a word negated modulo q: lanes < 2^27, so the xor with 2^27 - 1
# is 2^27 - 1 - l, and adding -(2^27 - 1) mod q makes it -l (mod q), < 2^27 + q
NEG = (-(2**27 - 1)) % q
DX13 = ((2**27 - 1) << 64) | ((2**27 - 1) << 192)
DD13 = (NEG << 64) | (NEG << 192)
DM32 = sum(0xFFFFFFFF << (64 * i) for i in range(4))
assert 14 * q < 2**27
# top lane of W * K: l0 + (three lanes < 2^27 + q) * (constants < q)
assert 14 * q + 3 * (2**27 + q) * (q - 1) < 2**64


def dotp(w, k):
    return f"mod(shr(192, mul({w}, {k})), {q})"


def fused_b():
    """the second packed pass (t = 16, 8, 4) with each of its eight stores replaced
    by the in-word transform of the word it would store: four dot products
    against the two constants of the word (K, K2 interleaved in the table word
    read at the running pointer tu), written in the lane split of the dot
    matvec kernels (even word c0 | c2 << 64, odd word c1 | c3 << 64)"""
    import re as _re
    body = FWB
    stores = _re.findall(r"mstore\((p|add\(p, 0x[0-9a-f]+\)), ((?:add|sub)\(.*?\))\)\n", body)
    assert len(stores) == 8, len(stores)
    for (addr, expr) in stores:
        off = 0 if addr == "p" else int(addr[len("add(p, "):-1], 16)
        ldu = "mload(tu)" if off == 0 else f"mload(add(tu, {hex(off)}))"
        de = "d" if off == 0 else f"add(d, {hex(2 * off)})"
        do = f"add(d, {hex(2 * off + 32)})"
        new = "\n".join([
            "{",
            f"    let W := {expr}",
            f"    let U := {ldu}",
            "    let K := and(U, _DOT_M32)",
            "    U := and(shr(32, U), _DOT_M32)",
            f"    mstore({de}, or({dotp('W', 'K')}, shl(64, {dotp('W', 'U')})))",
            "    W := add(xor(W, _DOT_X13), _DOT_D13)",
            f"    mstore({do}, or({dotp('W', 'K')}, shl(64, {dotp('W', 'U')})))",
            "}",
        ]) + "\n"
        old = f"mstore({addr}, {expr})\n"
        assert body.count(old) == 1
        body = body.replace(old, new)
    assert body.count("p := add(p, 0x100)") == 1
    body = body.replace("p := add(p, 0x100)", "p := add(p, 0x100)\n d := add(d, 0x200)\n tu := add(tu, 0x100)")
    assert body.count("let tw := tb") == 1
    body = body.replace("let tw := tb", "let tw := tb\n let tu := add(tb, 256)")
    return body


OUT = f"""// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_NTT_dilithium_dot.sol
// GENERATED by pythonref/ntt_mont/gen_ntt_dot.py -- do not edit by hand.
//
// The in-word layers of the ML-DSA transforms (t = 2 and t = 1, the two
// layers whose butterflies pair coefficients of the same packed word) as dot
// products, DECISIONS.md ADR-013.
//
// Forward. A packed word holds the four coefficients l0 .. l3 of a residue
// modulo X^4 - b^4, and the two layers evaluate it at the four roots
// r in {{b, -b, c, -c}} (a = b^2 = -c^2 the t = 2 twiddle of the word, b and c
// its two t = 1 twiddles):
//     out = l0 + r l1 + r^2 l2 + r^3 l3.
// With the powers of r in the lanes of a constant K = [r^3, r^2, r, 1], the top
// lane of the 256-bit product W * K is that sum (lane 3 of a product of two
// words of four 64-bit lanes is l0 K3 + l1 K2 + l2 K1 + l3 K0), so one
// coefficient is mul, shr, mod instead of a share of four mulmod, eight
// add / sub and the extraction of four lanes and three twiddles. The roots
// -b and -c take the same constants against the word with its lanes 1 and 3
// negated (one xor and one add, the lanes being under 2^27), so a word needs
// two constants, K = [ab, a, b, 1] and K2 = [q - ac, q - a, c, 1]: they are
// stored interleaved, K in the low 32 bits of the four lanes of a table word
// and K2 in the high 32 bits. Bounds: lanes < 14q on entry (six lazy packed
// layers on lanes < 2q), negated lanes < 2^27 + q, constants < q, so a lane
// sum is under 14q + 3 (2^27 + q) q < 2^52 and never carries.
//
// Inverse. The matvec kernels of ZKNOX_dilithium_core_dot.sol hold the four
// raw lanes x0 .. x3 of a word as sums s = [x0 + x1, x2 + x3] and differences
// dd = [x0 - x1, x2 - x3] on two 128-bit lanes; each output of the two inverse
// layers is a two-term combination of one of them,
//     y0 = s0 + s1                 y2 = a' (s0 - s1)
//     y1 = b' dd0 + c' dd1         y3 = a' b' dd0 - a' c' dd1,
// the top 128 bits of s * T or dd * T for a constant T = t0 | t1 << 128. The
// three T that depend on the word are stored four words at a time: field j of
// the low half and of the high half of a table word are t0 and t1 of packed
// word 4k + j.
pragma solidity ^0.8.25;

import {{_M32, _QINV, _Q4_2}} from "./ZKNOX_NTT_dilithium_mont.sol";

// the low 32 bits of the four lanes; 2^27 - 1 and -(2^27 - 1) mod q on lanes 1 and 3
uint256 constant _DOT_M32 = {hex(DM32)};
uint256 constant _DOT_X13 = {hex(DX13)};
uint256 constant _DOT_D13 = {hex(DD13)};

/// @dev the table of the dot kernels, 128 words:
///        0 ..   7  forward, second packed pass: the composed twiddles of
///                  _TW_MONT (t = 16 at bit 0, t = 8 at 32 and 64, t = 4 at 96 .. 192)
///        8 ..  71  forward in-word pass, one word per packed word n:
///                  [ab, a, b, 1] | [q - ac, q - a, c, 1] << 32 on the four lanes,
///                  a = psirev[64 + n], b = psirev[128 + 2n], c = psirev[129 + 2n]
///       72 ..  79  inverse, second pass: the composed twiddles of _TW_MONT
///       80 .. 127  inverse in-word pass, three words per four packed words
///                  4k .. 4k + 3, fields j and 4 + j of each = (t0, t1) of word
///                  4k + j: (c', b'), (q - a', a'), (q - a'c', a'b') on the
///                  inverse twiddles
bytes constant _TW_DOT = hex"{TABLE_HEX}";

/// @notice One copy of the table: (forward pointer, inverse pointer). The
///         forward pointer is what nttFwMontPackedDotTb takes; the inverse one
///         is what nttInvMontPackedTailTb takes (its eight composed words), and
///         the dot matvec kernels read their constants 256 bytes after it.
function _tablesDot() pure returns (uint256 tb, uint256 ti) {{
    bytes memory t = _TW_DOT;
    assembly ("memory-safe") {{
        tb := add(t, 32)
        ti := add(tb, 2304)
    }}
}}

/// @notice The forward transform of a packed polynomial, written in the lane
///         split of the dot matvec kernels: the 128 words at `d`, for the
///         packed word of coefficients c0 .. c3 an even word c0 | c2 << 64 and
///         an odd word c1 | c3 << 64, CANONICAL lanes. Same values as
///         nttFwMontPackedFusedTbSplit reduced modulo q (which writes the odd
///         word as c1 << 32 | c3 << 96, lazy). Two loops: the first packed
///         pass (t = 128, 64, 32) in place on `A`, then the second one
///         (t = 16, 8, 4) whose eight words per block are not stored but taken
///         straight into the dot products of the in-word pass. `A` is left in
///         the state of the first pass. Input lanes canonical or lazy below 2q.
/// @param tb forward pointer of _tablesDot
function nttFwMontPackedDotTb(uint256[] memory A, uint256 tb, uint256 d) pure {{
    assembly ("memory-safe") {{
        {FWA}
        {fused_b()}
    }}
}}
"""

sys.stdout.write(OUT)
