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

        // For seven-bit counts the first decreasing pair, read from
        // the low byte, sets its high bit in d. Otherwise d holds the
        // exact widths. The final count bounds all preceding counts.
        let d := sub(counts, shr(8, counts))
        let weight := byte(31, counts)
        ok := iszero(or(and(or(counts, d), high), gt(weight, omega)))
        if ok {
            // Check [weight, omega) in windows at 0, 32 and omega-32.
            // Any padding or order error sets a bit in bad.
            let b := shl(3, weight)
            let first := shl(b, calldataload(start))
            let middle := shl(shl(3, mul(gt(weight, 32), sub(weight, 32))), calldataload(add(start, 32)))
            let last := and(not(shl(sub(shl(3, omega), b), not(0))), calldataload(add(start, sub(omega, 32))))
            let bad := or(first, or(middle, last))

            // Empty and unusually wide rows. Each new bit must be
            // strictly larger than the OR of all preceding bits.
            function slow(j, n, prior) -> err, m {
                let end := add(j, 32)
                for { let a := sub(end, n) } lt(a, end) { a := add(a, 1) } {
                    let one := shl(byte(0, calldataload(a)), 1)
                    prior := or(prior, iszero(gt(one, m)))
                    m := or(m, one)
                }
                err := prior
            }

            // The low n bytes of x are exactly the row. For each adjacent
            // pair subtract the preceding index plus one. The first failed
            // comparison from the right borrows into the next byte. XOR
            // recovers that borrow at its low bit (Order.lean predicate).
            // Ignore the pair crossing the row boundary.
            function row(j, n, prior, hi) -> err, m {
                if or(iszero(n), gt(n, hi)) {
                    err, m := slow(j, n, prior)
                    leave
                }

                let x := calldataload(j)
                let y := shr(8, x)
                let len := shl(3, n)
                let mask := not(shl(len, not(0)))
                let ones := 0x0101010101010101010101010101010101010101010101010101010101010101
                let borrows := not(xor(x, xor(y, sub(sub(x, y), ones))))
                err := or(
                    prior,
                    and(and(borrows, mask), 0x0101010101010101010101010101010101010101010101010101010101010100)
                )

                // Repeat the last live index to fill unused bytes.
                // Its duplicates disappear under bitwise OR. For n=32,
                // SHL by 256 yields zero and all input bytes survive.
                x := or(and(x, mask), shl(len, mul(and(255, x), ones)))
                switch hi
                case 32 {
                    m := or(
                        or(
                            or(
                                or(shl(byte(15, x), 1), shl(byte(16, x), 1)),
                                or(shl(byte(17, x), 1), shl(byte(18, x), 1))
                            ),
                            or(
                                or(shl(byte(19, x), 1), shl(byte(20, x), 1)),
                                or(shl(byte(21, x), 1), shl(byte(22, x), 1))
                            )
                        ),
                        or(
                            or(
                                or(shl(byte(23, x), 1), shl(byte(24, x), 1)),
                                or(shl(byte(25, x), 1), shl(byte(26, x), 1))
                            ),
                            or(
                                or(shl(byte(27, x), 1), shl(byte(28, x), 1)),
                                or(shl(byte(29, x), 1), or(shl(byte(30, x), 1), shl(byte(31, x), 1)))
                            )
                        )
                    )
                    if gt(n, 17) {
                        m := or(
                            m,
                            or(
                                or(shl(byte(8, x), 1), or(shl(byte(9, x), 1), shl(byte(10, x), 1))),
                                or(
                                    or(shl(byte(11, x), 1), shl(byte(12, x), 1)),
                                    or(shl(byte(13, x), 1), shl(byte(14, x), 1))
                                )
                            )
                        )
                        if gt(n, 24) {
                            m := or(
                                m,
                                or(
                                    or(
                                        or(shl(byte(0, x), 1), shl(byte(1, x), 1)),
                                        or(shl(byte(2, x), 1), shl(byte(3, x), 1))
                                    ),
                                    or(
                                        or(shl(byte(4, x), 1), shl(byte(5, x), 1)),
                                        or(shl(byte(6, x), 1), shl(byte(7, x), 1))
                                    )
                                )
                            )
                        }
                    }
                }
                default {
                    m := or(
                        or(or(shl(byte(24, x), 1), shl(byte(25, x), 1)), or(shl(byte(26, x), 1), shl(byte(27, x), 1))),
                        or(or(shl(byte(28, x), 1), shl(byte(29, x), 1)), or(shl(byte(30, x), 1), shl(byte(31, x), 1)))
                    )
                    if gt(n, 8) {
                        m := or(
                            m,
                            or(
                                or(
                                    or(shl(byte(16, x), 1), shl(byte(17, x), 1)),
                                    or(shl(byte(18, x), 1), shl(byte(19, x), 1))
                                ),
                                or(
                                    or(shl(byte(20, x), 1), shl(byte(21, x), 1)),
                                    or(shl(byte(22, x), 1), shl(byte(23, x), 1))
                                )
                            )
                        )
                    }
                }
            }
            // Right-align each row using the cumulative end count.
            // The preceding bytes are masked, even for the first row.
            let limit := add(16, mul(eq(omega, 80), 16))
            let m
            let a := sub(start, 32)
            if eq(omega, 75) {
                bad, m := row(add(a, byte(24, counts)), byte(24, d), bad, limit)
                mstore(add(masks, 0), m)
                bad, m := row(add(a, byte(25, counts)), byte(25, d), bad, limit)
                mstore(add(masks, 32), m)
                bad, m := row(add(a, byte(26, counts)), byte(26, d), bad, limit)
                mstore(add(masks, 64), m)
                bad, m := row(add(a, byte(27, counts)), byte(27, d), bad, limit)
                mstore(add(masks, 96), m)
                masks := add(masks, 128)
            }
            bad, m := row(add(a, byte(28, counts)), byte(28, d), bad, limit)
            mstore(add(masks, 0), m)
            bad, m := row(add(a, byte(29, counts)), byte(29, d), bad, limit)
            mstore(add(masks, 32), m)
            bad, m := row(add(a, byte(30, counts)), byte(30, d), bad, limit)
            mstore(add(masks, 64), m)
            bad, m := row(add(a, byte(31, counts)), byte(31, d), bad, limit)
            mstore(add(masks, 96), m)
            ok := iszero(bad)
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
