// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {BadLength, _W1MA, _W1MB, _W1KA, _W1KB, _TOP48, _SPREADH, _R1} from "./ZKNOX_dilithium_core_packed.sol";
import {_W1K65, _M4X4, _TOP64} from "./ZKNOX_dilithium65_core_packed.sol";
import {_M32} from "./ZKNOX_NTT_dilithium_mont.sol";

// For m possible HighBits, rotate the fraction by half a HighBits interval,
// less 2^33 units. Its cell among 2m is then 2*HighBits + (LowBits > 0).
// The negative offset assigns r=0 to cell zero. At other r the nearest
// boundary is at least 2^64/(2m*q) units away since gcd(q,2m)=1.
// This exceeds the offset, the < 2^30+1 phase error and the < 2^32 units
// discarded by the m=44 decoder, combined. The model checks both endpoints.
uint256 constant _PHASE_BIAS44 = 0x02e8ba2c8ba2e8ba02e8ba2c8ba2e8ba02e8ba2c8ba2e8ba02e8ba2c8ba2e8ba;
uint256 constant _PHASE_BIAS16 = 0x07fffffe0000000007fffffe0000000007fffffe0000000007fffffe00000000;
uint256 constant _LANE88 = 0x0000000000000058000000000000005800000000000000580000000000000058;
uint256 constant _LANE3 = 0x0000000000000003000000000000000300000000000000030000000000000003;
uint256 constant _LANE127 = 0x000000000000007f000000000000007f000000000000007f000000000000007f;
uint256 constant _LANE31 = 0x000000000000001f000000000000001f000000000000001f000000000000001f;

/// @dev The row writers use overlapping full-word stores. Reserve room for
///      the last store and expose only the encoded bytes to the caller.
function phaseHintBuffer(uint256 length) pure returns (bytes memory out) {
    out = new bytes(length + 32);
    assembly ("memory-safe") { mstore(out, length) }
}

/// @dev ML-DSA-44 and ETH. Eight coefficients per six output bytes.
function writePhaseHint44(uint256 hm, uint256[] memory row, bytes memory out, uint256 i) pure {
    if (row.length != 64) revert BadLength();
    assembly ("memory-safe") {
        function code(r) -> f {
            f := shr(32, mul(and(shr(32, add(r, _PHASE_BIAS44)), _M32), 88))
        }
        function adjust(f, bits) -> v {
            let h := and(mul(bits, _SPREADH), _R1)
            f := and(f, _LANE127)
            // Twice the correction is +2 on a positive hinted lane, -2 otherwise.
            v := sub(add(add(f, _LANE88), shl(2, and(f, h))), shl(1, h))
            // v in [86,177]; floor(v/88) = (187*v)>>14 on this interval.
            v := sub(v, mul(and(shr(14, mul(v, 187)), _LANE3), 88))
        }
        let p := add(row, 32)
        let o := add(add(out, 32), mul(i, 192))
        for { let end := add(p, 0x800) } lt(p, end) { p := add(p, 64) } {
            let a := code(mload(p))
            let b := code(mload(add(p, 32)))
            if and(hm, 255) {
                if and(hm, 15) { a := adjust(a, and(hm, 15)) }
                if and(hm, 240) { b := adjust(b, and(shr(4, hm), 15)) }
            }
            hm := shr(8, hm)
            // Absorb the one-bit drop into the fixed masks and packing multipliers.
            mstore(
                o,
                and(
                    or(
                        or(mul(and(a, shl(1, _W1MA)), shr(1, _W1KA)), mul(and(a, shl(1, _W1MB)), shr(1, _W1KB))),
                        or(mul(and(b, shl(1, _W1MA)), shr(25, _W1KA)), mul(and(b, shl(1, _W1MB)), shr(25, _W1KB)))
                    ),
                    _TOP48
                )
            )
            o := add(o, 6)
        }
    }
}

// Slot of coefficient i = 64*(i%4) + 16*(3-i/4). One column per
// source word, 16 bits per slot. See check_hint16.py for the mapping.
uint256 constant _PHASE16_A = 0x000000000000001f000000000000001f000000000000001f000000000000001f;
uint256 constant _PHASE16_B = 0x00000000001f000000000000001f000000000000001f000000000000001f0000;
uint256 constant _PHASE16_C = 0x0000001f000000000000001f000000000000001f000000000000001f00000000;
uint256 constant _PHASE16_D = 0x001f000000000000001f000000000000001f000000000000001f000000000000;
uint256 constant _PHASE16_S = 0x0000200002000000000040000400000000008000080000000001000010000000;
uint256 constant _PHASE16_HI = 0x0001000100000000000100010000000000010001000000000001000100000000;
uint256 constant _PHASE16_LO = 0x0000000000010001000000000001000100000000000100010000000000010001;
uint256 constant _PHASE16_KEEP = 0x001e001e001e001e001e001e001e001e001e001e001e001e001e001e001e001e;

/// @dev ML-DSA-65 and ML-DSA-87. Sixteen coefficients per eight output bytes.
///      Two loads start 2 and 4 bytes before their source word. For
///      n = 16,32, the bias is divisible by 2^n, so shifting both operands
///      right before adding preserves the retained bits of the sum. The
///      high n bits read from the previous word never enter the mask.
///      This aligns columns B, C and D at bit offsets 27, 43 and 59.
///      Column A is shifted separately. Keep every five-bit code
///      at bit 11 of its 16-bit cell through the hint correction. Place
///      the two hint bytes at offsets 32 and 0, and use S >> 21 to
///      align each flag with its phase code. The third pair's low byte
///      is already at bit 32. See check_hint16.py for the mapping.
///      In unshifted units the correction is f + (32 + f - (f XOR h)).
///      With h = 0 this adds 32. With h = 1 it adds 31 for even f,
///      33 for odd f. After dropping the low bit, this subtracts or adds
///      one modulo 16. The sum is below 65 per 16-bit cell. Performing
///      this calculation shifted by 11 is exact modulo 2^256, since
///      all operands, including the flag, share that shift. Only the
///      unused top guard bits can wrap. One multiply packs the nibbles.
function writePhaseHint16(uint256 hm, uint256[] memory row, bytes memory out, uint256 i) pure {
    if (row.length != 64) revert BadLength();
    _writePhaseHint16Unchecked(hm, row, out, i);
}

/// @dev The integrating kernel guarantees that the accumulator holds 64 words.
function _writePhaseHint16Unchecked(uint256 hm, uint256[] memory row, bytes memory out, uint256 i) pure {
    _writePhaseHint16Overlap(hm, row, out, i);
    assembly ("memory-safe") {
        calldatacopy(add(add(out, 160), shl(7, i)), calldatasize(), 24)
    }
}

/// @dev The last store overwrites 24 scratch bytes after the row.
///      Callers writing consecutive rows need only clear the final tail.
function _writePhaseHint16Overlap(uint256 hm, uint256[] memory row, bytes memory out, uint256 i) pure {
    assembly ("memory-safe") {
        let p := add(row, 32)
        let o := add(add(out, 32), shl(7, i))
        // A fixed row holds four groups of 64 coefficients. The local
        // function keeps the loop stack separate from the caller.
        function writeRow(dst, src, bits) {
            for { let end := add(dst, 128) } 1 {} {
                // Load the fourth group’s column D early. This keeps both
                // packing constants on the stack across the unrolled groups.
                let lastD := and(add(mload(add(src, 384)), _PHASE_BIAS16), shl(11, _PHASE16_D))
                {
                    let f :=
                        or(
                            or(
                                and(shr(48, add(mload(add(src, 96)), _PHASE_BIAS16)), shl(11, _PHASE16_A)),
                                and(add(mload(add(src, 60)), shr(32, _PHASE_BIAS16)), shl(11, _PHASE16_B))
                            ),
                            or(
                                and(add(mload(add(src, 30)), shr(16, _PHASE_BIAS16)), shl(11, _PHASE16_C)),
                                and(add(mload(src), _PHASE_BIAS16), shl(11, _PHASE16_D))
                            )
                        )
                    if shl(240, bits) {
                        let h :=
                            and(
                                mul(or(shl(32, byte(31, bits)), byte(30, bits)), shr(21, _PHASE16_S)),
                                shl(11, or(_PHASE16_HI, _PHASE16_LO))
                            )
                        f := add(f, sub(add(shl(16, or(_PHASE16_HI, _PHASE16_LO)), f), xor(f, h)))
                    }

                    mstore(dst, mul(and(shr(11, f), _PHASE16_KEEP), shr(49, _W1K65)))
                    dst := add(dst, 8)
                }
                {
                    let f :=
                        or(
                            or(
                                and(shr(48, add(mload(add(src, 224)), _PHASE_BIAS16)), shl(11, _PHASE16_A)),
                                and(add(mload(add(src, 188)), shr(32, _PHASE_BIAS16)), shl(11, _PHASE16_B))
                            ),
                            or(
                                and(add(mload(add(src, 158)), shr(16, _PHASE_BIAS16)), shl(11, _PHASE16_C)),
                                and(add(mload(add(src, 128)), _PHASE_BIAS16), shl(11, _PHASE16_D))
                            )
                        )
                    if and(bits, 0xffff0000) {
                        let h :=
                            and(
                                mul(shr(21, _PHASE16_S), or(shl(32, byte(29, bits)), byte(28, bits))),
                                shl(11, or(_PHASE16_HI, _PHASE16_LO))
                            )
                        f := add(f, sub(add(shl(16, or(_PHASE16_HI, _PHASE16_LO)), f), xor(f, h)))
                    }

                    mstore(dst, mul(and(shr(11, f), _PHASE16_KEEP), shr(49, _W1K65)))
                    dst := add(dst, 8)
                }
                {
                    let f :=
                        or(
                            or(
                                and(shr(48, add(mload(add(src, 352)), _PHASE_BIAS16)), shl(11, _PHASE16_A)),
                                and(add(mload(add(src, 316)), shr(32, _PHASE_BIAS16)), shl(11, _PHASE16_B))
                            ),
                            or(
                                and(add(mload(add(src, 286)), shr(16, _PHASE_BIAS16)), shl(11, _PHASE16_C)),
                                and(add(mload(add(src, 256)), _PHASE_BIAS16), shl(11, _PHASE16_D))
                            )
                        )
                    if and(bits, 0xffff00000000) {
                        let h :=
                            and(
                                mul(or(and(bits, 0xff00000000), byte(26, bits)), shr(21, _PHASE16_S)),
                                shl(11, or(_PHASE16_HI, _PHASE16_LO))
                            )
                        f := add(f, sub(add(shl(16, or(_PHASE16_HI, _PHASE16_LO)), f), xor(f, h)))
                    }

                    mstore(dst, mul(and(shr(11, f), _PHASE16_KEEP), shr(49, _W1K65)))
                    dst := add(dst, 8)
                }
                {
                    let f :=
                        or(
                            or(
                                and(shr(48, add(mload(add(src, 480)), _PHASE_BIAS16)), shl(11, _PHASE16_A)),
                                and(add(mload(add(src, 444)), shr(32, _PHASE_BIAS16)), shl(11, _PHASE16_B))
                            ),
                            or(and(add(mload(add(src, 414)), shr(16, _PHASE_BIAS16)), shl(11, _PHASE16_C)), lastD)
                        )
                    if and(bits, 0xffff000000000000) {
                        let h :=
                            and(
                                mul(or(shl(32, byte(25, bits)), byte(24, bits)), shr(21, _PHASE16_S)),
                                shl(11, or(_PHASE16_HI, _PHASE16_LO))
                            )
                        f := add(f, sub(add(shl(16, or(_PHASE16_HI, _PHASE16_LO)), f), xor(f, h)))
                    }

                    mstore(dst, mul(and(shr(11, f), _PHASE16_KEEP), shr(49, _W1K65)))
                    dst := add(dst, 8)
                }
                if eq(dst, end) { leave }
                bits := shr(64, bits)
                src := add(src, 512)
            }
        }
        writeRow(o, p, hm)
    }
}
