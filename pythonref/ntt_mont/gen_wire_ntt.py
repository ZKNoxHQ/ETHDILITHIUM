#!/usr/bin/env python3
# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""Forward transform of ZKNOX_mldsa_wire, derived from nttFwMontPackedDotTb.

    python3 pythonref/ntt_mont/gen_wire_ntt.py

Writes src/ZKNOX_mldsa_wire_ntt.sol from src/ZKNOX_NTT_dilithium_dot.sol:

  _TW_WIRE   the forward part of _TW_DOT, the only part the transform reads
  nttFwWire  the text of nttFwMontPackedDotTb with its two ends changed.
             Input: each of the 64 loads of the first pass reads a group of four
             10-bit coefficients of t1 in calldata and puts t1 * 2^13 on the four
             lanes, instead of reading a word prepared in memory.
             Output: the four canonical coefficients of two packed words are
             joined into one word of the expanded key (coefficient 8m + f at
             bit 32f) instead of four words of the lane split of the verifiers.

The arithmetic between the two ends is not touched. test/mldsa_wire.t.sol
compares both functions.
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "src" / "ZKNOX_NTT_dilithium_dot.sol"
OUT = ROOT / "src" / "ZKNOX_mldsa_wire_ntt.sol"
FORWARD_BYTES = 80 * 32

BLOCK = re.compile(
    r"\{\n\s*let W := (?P<w>(?:add|sub)\(c\d, t\))\n"
    r"\s*let U := mload\((?P<tu>tu|add\(tu, 0x[0-9a-f]+\))\)\n"
    r"\s*let K := and\(U, laneMask\)\n"
    r"\s*U := and\(shr\(32, U\), laneMask\)\n"
    r"\s*mstore\((?:d|add\(d, 0x[0-9a-f]+\)), or\(mod\(mul\(W, K\), modulus\), shl\(64, mod\(mul\(W, U\), modulus\)\)\)\)\n"
    r"\s*W := sub\(_DOT_D13, xor\(W, _DOT_X13\)\)\n"
    r"\s*mstore\(add\(d, 0x[0-9a-f]+\), or\(mod\(mul\(W, K\), modulus\), shl\(64, mod\(mul\(W, U\), modulus\)\)\)\)\n"
    r"\s*\}\n"
)
PAIR = "or(mod(mul(W, K), modulus), shl(64, mod(mul(W, U), modulus)))"
# One multiplication places the four fields: the sixteen copies of a 10-bit field at
# 10g + 54j are disjoint, and the copy with j = g is the lane 64g. The 2^13 of the
# transform input is part of the multiplier.
T1_COPIES = sum(1 << (54 * j + 13) for j in range(4))
T1_LANES = sum(0x3FF << (64 * j + 13) for j in range(4))
_spans = sorted((10 * g + 54 * j, 10 * g + 54 * j + 10) for g in range(4) for j in range(4))
assert all(a[1] <= b[0] for a, b in zip(_spans, _spans[1:])) and _spans[-1][1] + 13 <= 256
LOAD = f"""        // Four 10-bit coefficients of t1 from a group of 5 bytes, least significant first,
        // times 2^13 on the four 64-bit lanes. The copies of the fields that the product
        // makes are disjoint, and the mask keeps the one of each lane.
        function t1w(at) -> x {{
            x := and(
                mul(shr(216, calldataload(at)), {hex(T1_COPIES)}),
                {hex(T1_LANES)}
            )
        }}
"""


def joined(first, second, index, indent):
    """Two packed words (coefficients 0..3 and 4..7 of an expanded word) in one store."""
    where = "d" if index == 0 else f"add(d, {hex(32 * index)})"
    lines = [
        f"let W := {first['w']}",
        f"let U := mload({first['tu']})",
        "let K := and(U, laneMask)",
        "U := and(shr(32, U), laneMask)",
        f"let e := {PAIR}",
        "W := sub(_DOT_D13, xor(W, _DOT_X13))",
        f"e := or(e, shl(32, {PAIR}))",
        f"W := {second['w']}",
        f"U := mload({second['tu']})",
        "K := and(U, laneMask)",
        "U := and(shr(32, U), laneMask)",
        f"let f := {PAIR}",
        "W := sub(_DOT_D13, xor(W, _DOT_X13))",
        f"f := or(f, shl(32, {PAIR}))",
        f"mstore({where}, or(e, shl(128, f)))",
    ]
    return "{\n" + "".join(f"{indent}    {line}\n" for line in lines) + indent + "}\n"


def main():
    src = SOURCE.read_text()
    table = re.search(r'bytes constant _TW_DOT =\s*hex"([0-9a-f]+)";', src).group(1)
    assert len(table) == 144 * 64

    start = src.index("function nttFwMontPackedDotTb(")
    end = src.index("\n}\n", start) + 3
    fn = src[start:end]
    head = "function nttFwMontPackedDotTb(uint256[] memory A, uint256 tb, uint256 d) pure {"
    assert fn.count(head) == 1 and fn.count("let p := add(A, 32)") == 2
    for name in ("inp", "cd", "cp", "t1w", "at"):
        assert not re.search(rf"\b{name}\b", fn), name
    fn = fn.replace(head, "function nttFwWire(uint256 cd, uint256 inp, uint256 tb, uint256 d) pure {")
    # first pass: the eight loads of an iteration read calldata, 5 bytes per word of 32
    first, second = fn.split("let p := add(A, 32)", 2)[1:]
    opening = fn[:fn.index("let p := add(A, 32)")]
    loads = {"mload(p)": "t1w(cp)"}
    loads.update({f"mload(add(p, {256 * j}))": f"t1w(add(cp, {40 * j}))" for j in range(1, 8)})
    for old, new in loads.items():
        assert first.count(old) == 1, old
        first = first.replace(old, new)
    assert first.count("p := add(p, 0x20)") == 1 and first.count("\n") > 50
    first = first.replace("p := add(p, 0x20)", "p := add(p, 0x20)\n                cp := add(cp, 5)")
    assert opening.count('assembly ("memory-safe") {\n') == 1
    opening = opening.replace('assembly ("memory-safe") {\n', 'assembly ("memory-safe") {\n' + LOAD)
    fn = opening + "let p := inp\n            let cp := cd" + first + "let p := inp" + second

    blocks = list(BLOCK.finditer(fn))
    assert len(blocks) == 8, len(blocks)
    # the eight words of an octet come as four (sum, difference) pairs, in coefficient order
    for m in range(4):
        a, b = blocks[2 * m], blocks[2 * m + 1]
        assert a["w"].startswith("add(") and b["w"] == "sub(" + a["w"][4:]
        assert fn[a.end():b.start()].strip() == ""
    for m in reversed(range(4)):
        a, b = blocks[2 * m], blocks[2 * m + 1]
        indent = fn[fn.rindex("\n", 0, a.start()) + 1:a.start()]
        assert indent.strip() == ""
        fn = fn[:a.start()] + joined(a, b, m, indent) + fn[b.end():]
    assert fn.count("d := add(d, 0x200)") == 1
    fn = fn.replace("d := add(d, 0x200)", "d := add(d, 0x80)")
    assert "A" not in re.findall(r"\b[A-Z]\b", fn.replace("W", "").replace("U", "").replace("K", ""))

    OUT.write_text(f"""// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_mldsa_wire_ntt.sol
// GENERATED by pythonref/ntt_mont/gen_wire_ntt.py -- do not edit by hand.
pragma solidity ^0.8.25;

import {{_M32}} from "./ZKNOX_NTT_dilithium_mont.sol";
import {{_Q4_7, _FW_PRE, _FW_BIAS, _DOT_X13, _DOT_D13}} from "./ZKNOX_NTT_dilithium_dot.sol";

/// @dev The first {FORWARD_BYTES} bytes of _TW_DOT: the constants of the forward transform
///      (second packed pass and in-word pass).
uint256 constant _TW_WIRE_BYTES = {FORWARD_BYTES};
bytes constant _TW_WIRE =
    hex"{table[:2 * FORWARD_BYTES]}";

/// @notice The forward transform of nttFwMontPackedDotTb on t1 * 2^13, read from the
///         10-bit t1 of a FIPS 204 key and written as a polynomial of the expanded key:
///         32 words at `d`, the canonical coefficient 8m + f in bits 32f .. 32f + 31 of
///         word m. Same passes and same constants. The inputs are below 2^23 - 2^13 < q,
///         within the bound of the original (canonical or lazy below 2q).
/// @param cd the polynomial in calldata: 64 groups of 5 bytes, 320 bytes
/// @param inp 2,048 bytes of memory, the work area of the first pass
/// @param tb the table: _TW_WIRE in memory
{fn}""")
    print(f"wrote {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
