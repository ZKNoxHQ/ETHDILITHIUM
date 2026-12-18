// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

/// @dev Decode ML-DSA-44 and ML-DSA-87 hint indices directly from calldata.
///      Only called with a checked length and the corresponding output shape.
///      Ignore masks on failure.
function _parseHintRows(uint256 start, uint256 masks, uint256 omega) pure returns (bool ok) {
    assembly ("memory-safe") {
        // Eight cumulative counts for omega=75 and four for omega=80.
        // Zero-extend four counts to eight. All counts must fit in seven bits.
        let counts := shr(add(192, shl(5, eq(omega, 80))), calldataload(add(start, omega)))
        let high := 0x8080808080808080
        // Guard bits prevent inter-byte borrows. Any cleared guard in the
        // differences signals a decreasing pair. The last count is the weight.
        let diff := sub(or(counts, high), shr(8, counts))
        let weight := byte(31, counts)
        ok := iszero(or(and(or(counts, not(diff)), high), gt(weight, omega)))
        if ok {
            // Cover [0,omega) with three 32-byte windows at 0, 32, omega-32.
            // Shift away exactly the used prefix in each, saturating at 256.
            // No count or byte after the hint enters the padding check.
            let last := sub(omega, 32)
            let firstWord := shl(shl(3, weight), calldataload(start))
            let middleWord := shl(shl(3, mul(gt(weight, 32), sub(weight, 32))), calldataload(add(start, 32)))
            let lastWord := shl(shl(3, mul(gt(weight, last), sub(weight, last))), calldataload(add(start, last)))
            ok := iszero(or(firstWord, or(middleWord, lastWord)))
            // A new one-hot bit must exceed the OR of the preceding bits
            // in the same row. Process groups of four, then a pair and a tail.
            function row(p, j, end, curr) -> valid {
                let m := 0
                // The first one-hot bit is always greater than the empty mask.
                // Compare only the three adjacent pairs in the first full group.
                if lt(add(j, 3), end) {
                    {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        let x3 := shl(byte(3, w), 1)
                        curr := and(curr, and(gt(x1, x0), and(gt(x2, x1), gt(x3, x2))))
                        m := or(or(x0, x1), or(x2, x3))
                    }
                    j := add(j, 4)
                    for {} lt(add(j, 3), end) { j := add(j, 4) } {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        let x3 := shl(byte(3, w), 1)
                        curr := and(curr, and(and(gt(x0, m), gt(x1, x0)), and(gt(x2, x1), gt(x3, x2))))
                        m := or(m, or(or(x0, x1), or(x2, x3)))
                    }
                }
                if lt(add(j, 1), end) {
                    let w := calldataload(j)
                    let x0 := shl(byte(0, w), 1)
                    let x1 := shl(byte(1, w), 1)
                    curr := and(curr, and(gt(x0, m), gt(x1, x0)))
                    m := or(m, or(x0, x1))
                    j := add(j, 2)
                }
                if lt(j, end) {
                    let w := calldataload(j)
                    let x0 := shl(byte(0, w), 1)
                    curr := and(curr, gt(x0, m))
                    m := or(m, x0)
                }

                mstore(p, m)
                valid := curr
            }
            // Each previous end is the next start, including for empty rows.
            let j := start
            if eq(omega, 75) {
                let e0 := add(start, byte(24, counts))
                ok := row(masks, start, e0, ok)
                let e1 := add(start, byte(25, counts))
                ok := row(add(masks, 32), e0, e1, ok)
                let e2 := add(start, byte(26, counts))
                ok := row(add(masks, 64), e1, e2, ok)
                j := add(start, byte(27, counts))
                ok := row(add(masks, 96), e2, j, ok)
                masks := add(masks, 128)
            }
            let e4 := add(start, byte(28, counts))
            ok := row(masks, j, e4, ok)
            let e5 := add(start, byte(29, counts))
            ok := row(add(masks, 32), e4, e5, ok)
            let e6 := add(start, byte(30, counts))
            ok := row(add(masks, 64), e5, e6, ok)
            ok := row(add(masks, 96), e6, add(start, weight), ok)
        }
    }
}

function _parseHintCalldata44(bytes calldata hBytes) pure returns (bool ok, uint256[4] memory masks) {
    if (hBytes.length != 84) return (false, masks);
    uint256 start;
    uint256 dst;
    assembly ("memory-safe") {
        start := hBytes.offset
        dst := masks
    }
    ok = _parseHintRows(start, dst, 80);
}

function _parseHintCalldata87(bytes calldata hBytes) pure returns (bool ok, uint256[8] memory masks) {
    if (hBytes.length != 83) return (false, masks);
    uint256 start;
    uint256 dst;
    assembly ("memory-safe") {
        start := hBytes.offset
        dst := masks
    }
    ok = _parseHintRows(start, dst, 75);
}
