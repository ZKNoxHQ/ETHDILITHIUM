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

/// @dev ML-DSA-65 and ML-DSA-87. Sixteen coefficients per eight output bytes.
function writePhaseHint16(uint256 hm, uint256[] memory row, bytes memory out, uint256 i) pure {
    if (row.length != 64) revert BadLength();
    assembly ("memory-safe") {
        function code(r) -> f { f := shr(59, add(r, _PHASE_BIAS16)) }
        function adjust(f, bits) -> v {
            let h := and(mul(bits, _SPREADH), _R1)
            f := and(f, _LANE31)
            // +30 or +34 becomes -2 or +2 modulo 32 before dropping bit 0.
            v := add(f, add(mul(h, 30), shl(2, and(f, h))))
        }
        let p := add(row, 32)
        let o := add(add(out, 32), shl(7, i))
        for { let end := add(p, 0x800) } lt(p, end) { p := add(p, 128) } {
            let a := code(mload(p))
            let b := code(mload(add(p, 32)))
            let c := code(mload(add(p, 64)))
            let d := code(mload(add(p, 96)))
            if and(hm, 0xffff) {
                if and(hm, 15) { a := adjust(a, and(hm, 15)) }
                if and(hm, 240) { b := adjust(b, and(shr(4, hm), 15)) }
                if and(hm, 0xf00) { c := adjust(c, and(shr(8, hm), 15)) }
                if and(hm, 0xf000) { d := adjust(d, and(shr(12, hm), 15)) }
            }
            hm := shr(16, hm)
            // Shift the masks left and the even multipliers right. The low bit is discarded for free.
            mstore(
                o,
                and(
                    or(
                        or(mul(and(a, shl(1, _M4X4)), shr(1, _W1K65)), mul(and(b, shl(1, _M4X4)), shr(17, _W1K65))),
                        or(mul(and(c, shl(1, _M4X4)), shr(33, _W1K65)), mul(and(d, shl(1, _M4X4)), shr(49, _W1K65)))
                    ),
                    _TOP64
                )
            )
            o := add(o, 8)
        }
    }
}
