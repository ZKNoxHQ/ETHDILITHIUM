// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_SampleInBall.sol
// Description: SampleInBall function necessary in Dilithium
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {CtxShake, shakeUpdate, shakeDigest, shakeSqueeze} from "./ZKNOX_shake.sol";
import {KeccakPrng, initPrng, nextByte} from "./ZKNOX_keccak_prng.sol";

// SampleInBall as specified in Dilithium
function sampleInBallNist(bytes memory cTilde, uint256 tau, uint256 q) pure returns (uint256[] memory c) {
    CtxShake memory ctx;
    ctx = shakeUpdate(ctx, cTilde);
    bytes memory signBytes = shakeDigest(ctx, 8);
    uint256 signInt = 0;
    for (uint256 i = 0; i < 8; i++) {
        signInt |= uint256(uint8(signBytes[i])) << (8 * i);
    }

    // Now set tau values of c to be ±1
    c = new uint256[](256);
    uint256 j;
    bytes memory bytesJ;
    for (uint256 i = 256 - tau; i < 256; i++) {
        // Rejects values until a value j <= i is found
        while (true) {
            (ctx, bytesJ) = shakeSqueeze(ctx, 1);
            j = uint256(uint8(bytesJ[0]));
            if (j <= i) {
                break;
            }
        }
        c[i] = c[j];
        if (signInt & 1 == 1) {
            c[j] = q - 1;
        } else {
            c[j] = 1;
        }
        signInt >>= 1;
    }
}

// SampleInBall with KeccakPrng
function sampleInBallKeccakPrng(bytes memory cTilde, uint256 tau, uint256 q) pure returns (uint256[] memory c) {
    KeccakPrng memory prng = initPrng(cTilde);

    // signInt: 64 bits, little-endian (matches your SHAKE version)
    uint64 signInt = 0;
    for (uint256 k = 0; k < 8; k++) {
        // casting to 'uint64' is safe because 0 <= k < 8 so 8*k < 64 has maximum 6<64 bits
        // forge-lint: disable-next-line(unsafe-typecast)
        signInt |= uint64(nextByte(prng)) << uint64(8 * k);
    }

    uint256 j;
    c = new uint256[](256);
    // i runs from 256 - tau .. 255 inclusive
    for (uint256 i = 256 - tau; i < 256; i++) {
        // Rejection sample j in [0..i] from a byte
        while (true) {
            uint8 r = nextByte(prng);
            if (r <= i) {
                j = uint256(r);
                break;
            }
        }
        // Fisher-Yates style swap/placement
        c[i] = c[j];
        if ((signInt & 1) == 1) {
            c[j] = q - 1; // -1 mod q
        } else {
            c[j] = 1;
        }
        signInt >>= 1;
    }
}

/// @notice sampleInBallKeccakPrng with its output PACKED (64 words of four
///         64-bit lanes, coefficient 4w + j in lane j of word w, the layout of
///         the verifier's kernels): the same polynomial as
///         packPoly(sampleInBallKeccakPrng(cTilde, tau, q)), the form
///         ZKNOX_ethdilithium calls. Same byte stream as the KeccakPrng
///         (state = keccak256(cTilde), block i = keccak256(state || uint64(i)),
///         its bytes consumed from the most significant one): the first eight
///         bytes are the signs (little-endian), then one byte per draw,
///         rejected while > i. The draws are made on the packed polynomial
///         itself (c[i] := c[j], c[j] := +-1: lane i is still zero when its
///         draw comes, so the first is an add, and nothing when c[j] is zero
///         or j = i): no PRNG struct, no expanded array, no packing pass.
///         tau <= 64 (the sign word has 64 bits).
function sampleInBallKeccakPacked(bytes memory cTilde, uint256 tau) pure returns (uint256[] memory c) {
    require(tau <= 64, "tau > 64");
    c = new uint256[](64);
    assembly ("memory-safe") {
        let cb := add(c, 32)
        // the 40-byte block input lives in the scratch space: state at 0, counter at 32
        mstore(0x00, keccak256(add(cTilde, 32), mload(cTilde)))
        mstore(0x20, 0)
        let pool := keccak256(0x00, 40)
        let ctr := 1
        // sign bits: the first 8 bytes, little-endian
        let signs := 0
        for { let b := 0 } lt(b, 8) { b := add(b, 1) } {
            signs := or(signs, shl(shl(3, b), byte(b, pool)))
        }
        let pos := 8
        for { let i := sub(256, tau) } lt(i, 256) {} {
            if eq(pos, 32) {
                mstore(0x20, shl(192, ctr))
                pool := keccak256(0x00, 40)
                ctr := add(ctr, 1)
                pos := 0
            }
            let j := byte(pos, pool)
            pos := add(pos, 1)
            // rejected while > i
            if gt(j, i) { continue }
            // c[i] := c[j], c[j] := 1 or q - 1
            let pj := add(cb, shl(3, and(j, 0xfc)))
            let sj := shl(6, and(j, 3))
            let wj := mload(pj)
            let v := and(shr(sj, wj), 0xffffffffffffffff)
            mstore(pj, add(sub(wj, shl(sj, v)), shl(sj, add(1, mul(and(signs, 1), 8380415)))))
            if v {
                let pi := add(cb, shl(3, and(i, 0xfc)))
                mstore(pi, add(mload(pi), shl(shl(6, and(i, 3)), v)))
            }
            signs := shr(1, signs)
            i := add(i, 1)
        }
    }
}
