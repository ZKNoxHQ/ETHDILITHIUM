// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {_sampleInBallCompactInto} from "./ZKNOX_shake_compact.sol";
import {HelperCallFailed} from "./ZKNOX_shake_fast.sol";

/// @dev Requires z from _unpackZRotCalldata44 and a 32-byte challenge.
/// Write the 64 packed words in the upper half of the fifth split slot.
function _sampleChallengeInPlace44(uint256[][] memory z, bytes memory challenge, address helper)
    view
    returns (uint256[] memory cNtt)
{
    assembly ("memory-safe") { cNtt := add(z, 0x4880) }
    _sampleTwenty(challenge, 39, helper, cNtt);
}

/// @dev Requires z from _unpackZRotCalldata87 and a 64-byte challenge.
/// Write the 64 packed words in the upper half of the eighth split slot.
function _sampleChallengeInPlace87(uint256[][] memory z, bytes memory challenge, address helper)
    view
    returns (uint256[] memory cNtt)
{
    assembly ("memory-safe") { cNtt := add(z, 0x78e0) }
    _sampleTwenty(challenge, 60, helper, cNtt);
}

/// @dev FIPS 204 SampleInBall for tau = 39 or 60. Each pass consumes 20
/// accepted draws. ML-DSA-44 prepends one zero draw to its 39 real draws.
/// The first SHAKE block supplies eight sign bytes and 128 candidate bytes.
function _sampleTwenty(bytes memory challenge, uint256 tau, address helper, uint256[] memory cNtt) view {
    bool ok;
    bool refill;
    assembly ("memory-safe") {
        let cb := add(cNtt, 32)
        mstore(cNtt, 64)
        calldatacopy(cb, calldatasize(), 2048)
        let p := mload(0x40)
        ok := staticcall(gas(), helper, add(challenge, 32), mload(challenge), p, 136)
        ok := and(ok, eq(returndatasize(), 136))
        if ok {
            // The low sign bit is consumed first. Reverse the eight bytes
            // once, then shift the sign stream by 20 bits per batch.
            let bits := shr(192, mload(p))
            bits := or(shl(8, and(bits, 0x00ff00ff00ff00ff)), and(shr(8, bits), 0x00ff00ff00ff00ff))
            bits := or(shl(16, and(bits, 0x0000ffff0000ffff)), and(shr(16, bits), 0x0000ffff0000ffff))
            bits := or(shl(32, and(bits, 0xffffffff)), shr(32, bits))

            mstore(0, shl(192, 1))
            mstore(32, shl(192, 8380416))
            // Guard bytes guarantee termination if all 128 candidates
            // fail. Speculative loads use scratch above the free pointer.
            mstore(add(p, 136), 0)
            mstore(add(p, 168), 0)

            let pad := eq(tau, 39)
            let count := add(tau, pad)
            let dst := add(cb, sub(2048, shl(3, count)))
            let pos := sub(add(p, 8), pad)
            // The dummy draw at i=216 reads j=0 and leaves both zero lanes
            // unchanged. Read eight zero bytes at scratch offset 8 for it.
            mstore8(add(p, 7), 0)
            bits := shl(pad, bits)
            let dummy := shl(3, pad)
            let step := 0x1414141414141414141414141414141414141414000000000000000000000000
            let carry := sub(0x3b3a393837363534333231302f2e2d2c2b2a2928000000000000000000000000, mul(pad, step))
            for {} lt(dst, add(cb, 2048)) { dst := add(dst, 160) } {
                let samples := mload(pos)
                for {} 1 {} {
                    // A candidate above i wraps when adding 255 - i.
                    // Accepted lanes cannot generate a carry, so the
                    // rightmost rejection is exact. Moving this candidate
                    // left can only lower its bound. Remove it immediately.
                    let rejected :=
                        and(
                            and(samples, 0x8080808080808080808080808080808080808080000000000000000000000000),
                            not(add(samples, carry))
                        )
                    if iszero(rejected) { break }
                    let mask := xor(rejected, sub(rejected, 1))
                    pos := add(pos, 1)
                    samples := xor(samples, and(xor(samples, or(shl(8, samples), byte(31, mload(pos)))), mask))
                }
                // Place each sign at bit 5 of its own byte to select a
                // scratch offset of 0 or 32. Only the low nibble of the
                // third input byte contributes to this batch.
                let signs :=
                    and(
                        or(
                            or(
                                mul(byte(31, bits), 0x2010080402010080400000000000000000000000000000000000000000000000),
                                mul(byte(30, bits), 0x201008040201008040000000000000000000000000000000)
                            ),
                            mul(byte(29, bits), 0x20100804000000000000000000000000)
                        ),
                        0x2020202020202020202020202020202020202020000000000000000000000000
                    )
                bits := shr(20, bits)
                carry := sub(carry, step)
                // Physical lane i starts at offset 8 * (i XOR 3).
                // Move c[j] to c[i] before writing the sign, even for i=j.
                samples := xor(samples, 0x0303030303030303030303030303030303030303000000000000000000000000)
                {
                    let pj := add(cb, shl(3, byte(0, samples)))
                    mcopy(add(dst, 24), pj, 8)
                    mcopy(pj, or(dummy, byte(0, signs)), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(1, samples)))
                    mcopy(add(dst, 16), pj, 8)
                    mcopy(pj, byte(1, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(2, samples)))
                    mcopy(add(dst, 8), pj, 8)
                    mcopy(pj, byte(2, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(3, samples)))
                    mcopy(dst, pj, 8)
                    mcopy(pj, byte(3, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(4, samples)))
                    mcopy(add(dst, 56), pj, 8)
                    mcopy(pj, byte(4, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(5, samples)))
                    mcopy(add(dst, 48), pj, 8)
                    mcopy(pj, byte(5, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(6, samples)))
                    mcopy(add(dst, 40), pj, 8)
                    mcopy(pj, byte(6, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(7, samples)))
                    mcopy(add(dst, 32), pj, 8)
                    mcopy(pj, byte(7, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(8, samples)))
                    mcopy(add(dst, 88), pj, 8)
                    mcopy(pj, byte(8, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(9, samples)))
                    mcopy(add(dst, 80), pj, 8)
                    mcopy(pj, byte(9, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(10, samples)))
                    mcopy(add(dst, 72), pj, 8)
                    mcopy(pj, byte(10, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(11, samples)))
                    mcopy(add(dst, 64), pj, 8)
                    mcopy(pj, byte(11, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(12, samples)))
                    mcopy(add(dst, 120), pj, 8)
                    mcopy(pj, byte(12, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(13, samples)))
                    mcopy(add(dst, 112), pj, 8)
                    mcopy(pj, byte(13, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(14, samples)))
                    mcopy(add(dst, 104), pj, 8)
                    mcopy(pj, byte(14, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(15, samples)))
                    mcopy(add(dst, 96), pj, 8)
                    mcopy(pj, byte(15, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(16, samples)))
                    mcopy(add(dst, 152), pj, 8)
                    mcopy(pj, byte(16, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(17, samples)))
                    mcopy(add(dst, 144), pj, 8)
                    mcopy(pj, byte(17, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(18, samples)))
                    mcopy(add(dst, 136), pj, 8)
                    mcopy(pj, byte(18, signs), 8)
                }
                {
                    let pj := add(cb, shl(3, byte(19, samples)))
                    mcopy(add(dst, 128), pj, 8)
                    mcopy(pj, byte(19, signs), 8)
                }
                dummy := 0
                pos := add(pos, 20)
            }
            refill := gt(pos, add(p, 136))
        }
    }
    if (!ok) revert HelperCallFailed();
    if (refill) {
        // Discard the speculative polynomial, then restart with the
        // streaming SHAKE sampler, including all necessary refills.
        assembly ("memory-safe") { calldatacopy(add(cNtt, 32), calldatasize(), 2048) }
        _sampleInBallCompactInto(challenge, tau, helper, cNtt);
    }
}
