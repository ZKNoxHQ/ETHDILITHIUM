// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_shake_compact.sol
//
// SHAKE256 for the ML-DSA-44 verifier (ZKNOX_dilithium.sol): the batched entry
// point of the Keccak-f[1600] helper on the path every verification takes
// (shake256Batch, ZKNOX_shake_fast.sol), and a block-by-block sponge written
// for size on the two paths that almost never run:
//   - an input of exactly 800 bytes, which the helper would take for a raw
//     permutation (a 734-byte message with an empty context);
//   - SampleInBall running out of its first squeezed block (probability about
//     2^-40 for tau = 39).
// The sponge of ZKNOX_shake_fast.sol (shake256Fast, from
// fireblocks-labs/evm-ml-dsa-verifier) unrolls the 17 lanes of the rate; its
// two block functions weigh 3.1 kB of runtime that those paths do not justify.
// The loops below favour code size on these paths. test/shake_compact.t.sol
// compares them with shake256Fast and with the reference SHAKE256. DECISIONS.md ADR-013.
pragma solidity ^0.8.25;

import {HelperCallFailed, BatchUnsupported, shake256Batch, f1600Fast170} from "./ZKNOX_shake_fast.sol";

uint256 constant _SC_M64 = 0xffffffffffffffff;

/// @dev Reverse bytes within a 64-bit lane; ignores the top 192 bits.
function _reverseLaneCompact(uint256 w) pure returns (uint256 v) {
    return _reverseFourCompact(w) & _SC_M64;
}

/// @dev Swap bytes within four 64-bit lanes in parallel.
function _reverseFourCompact(uint256 w) pure returns (uint256 v) {
    if (w == 0) return 0;
    assembly ("memory-safe") {
        // Replicate the masked differences in the adjacent fields.
        // The shifted and unshifted copies have no set bits in common.
        let a := and(xor(shr(8, w), w), 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff)
        w := xor(w, mul(a, 0x101))
        a := and(xor(shr(16, w), w), 0xffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff)
        w := xor(w, mul(a, 0x10001))
        a := and(xor(shr(32, w), w), 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff)
        v := xor(w, mul(a, 0x100000001))
    }
}

/// @dev Four groups of four lanes followed by the last lane at offset 128.
function _xorBlockCompact(uint256[25] memory st, uint256 ptr, uint256 remaining) pure {
    uint256 w;
    unchecked {
        for (uint256 k;; k += 32) {
            assembly ("memory-safe") { w := mload(add(ptr, k)) }
            w = _reverseFourCompact(w);
            assembly ("memory-safe") {
                let p := add(st, shl(2, k))
                mstore(p, xor(mload(p), shr(192, w)))
                mstore(add(p, 32), xor(mload(add(p, 32)), and(shr(128, w), _SC_M64)))
                mstore(add(p, 64), xor(mload(add(p, 64)), and(shr(64, w), _SC_M64)))
                mstore(add(p, 96), xor(mload(add(p, 96)), and(w, _SC_M64)))
            }
            if (k == 96) break;
            // In a short final block the marker is in this group.
            // The remaining rate bytes are zero except the high bit of lane 16.
            if (k + 32 > remaining) {
                st[16] ^= 0x8000000000000000;
                return;
            }
        }
        assembly ("memory-safe") { w := mload(add(ptr, 104)) }
        st[16] ^= _reverseLaneCompact(w);
    }
}

/// @dev The last word overlaps the preceding three lanes, so the final
///      store ends exactly at the 136-byte boundary.
function _squeezeBlockCompact(uint256[25] memory st, uint256 outPtr) pure {
    _squeezePrefixCompact(st, outPtr, 104);
}

/// @dev Write only the first 64 bytes directly to a caller-supplied prefix.
///      Used for ML-DSA-65 transcripts of exactly 800 bytes, which cannot
///      use the helper's batch interface.
function _shake256Prefix64Compact(bytes memory input, address helper, uint256 dst) view {
    uint256[25] memory st;
    _absorbCompact(st, input, helper);
    _squeezePrefixCompact(st, dst, 32);
}

/// @dev The last word starts at offset 32 for 64 output bytes, or 104
///      for the whole 136-byte block. Overlapping bytes agree.
function _squeezePrefixCompact(uint256[25] memory st, uint256 outPtr, uint256 off) pure {
    unchecked {
        for (;; off = (off - 1) & ~uint256(31)) {
            uint256 w;
            assembly ("memory-safe") {
                let s := add(st, shl(2, off))
                w := or(
                    or(shl(192, mload(s)), shl(128, mload(add(s, 32)))),
                    or(shl(64, mload(add(s, 64))), mload(add(s, 96)))
                )
            }
            w = _reverseFourCompact(w);
            assembly ("memory-safe") { mstore(add(outPtr, off), w) }
            if (off == 0) break;
        }
    }
}

/// @dev Absorb `input` with FIPS 202 1111 + pad10*1 padding and run the final
///      permutation; leaves `st` ready for the first squeeze block.
function _absorbCompact(uint256[25] memory st, bytes memory input, address helper) view {
    // Process all complete rate blocks, including the final padded one,
    // with the same permutation call. No write beyond the caller's input.
    uint256 ptr;
    uint256 len = input.length;
    assembly ("memory-safe") {
        ptr := add(input, 32)
    }
    unchecked {
        while (true) {
            if (len < 136) {
                assembly ("memory-safe") {
                    let dst := mload(0x40)
                    calldatacopy(dst, calldatasize(), 136)
                    mcopy(dst, ptr, len)
                    mstore8(add(dst, len), 0x1f)
                    mstore(add(dst, 104), xor(mload(add(dst, 104)), 0x80))
                    ptr := dst
                }
            }
            _xorBlockCompact(st, ptr, len);
            f1600Fast170(st, helper);
            if (len < 136) break;
            ptr += 136;
            len -= 136;
        }
    }
}

/// @notice SHAKE256 over the external helper, one STATICCALL per block: same
///         output as shake256Fast (ZKNOX_shake_fast.sol).
function shake256Compact(bytes memory input, uint256 outLen, address helper) view returns (bytes memory output) {
    uint256[25] memory st;
    _absorbCompact(st, input, helper);
    unchecked {
        uint256 nOut = outLen == 0 ? 1 : (outLen + 135) / 136;
        output = new bytes(nOut * 136);
        uint256 outPtr;
        assembly ("memory-safe") {
            outPtr := add(output, 32)
            mstore(output, outLen)
        }
        uint256 done = 0;
        while (true) {
            _squeezeBlockCompact(st, outPtr + done);
            done += 136;
            if (done >= outLen) break;
            f1600Fast170(st, helper);
        }
    }
}

/// @notice SHAKE256 of any input: the batched entry point of the helper when
///         the input length allows it (always, but for 800 bytes), the compact
///         sponge otherwise. Same output as shake256Any.
function shake256AnyCompact(bytes memory input, uint256 outLen, address helper) view returns (bytes memory) {
    if (input.length != 800 && outLen <= 136) return shake256Batch(input, outLen, helper);
    return shake256Compact(input, outLen, helper);
}

/// @notice SampleInBall (FIPS 204 Alg. 29, tau = 39), output PACKED: the
///         polynomial of sampleInBallFast (ZKNOX_shake_fast.sol).
function sampleInBallCompact(bytes memory cTilde, address helper) view returns (uint256[] memory c) {
    return sampleInBallCompactTau(cTilde, 39, helper);
}

/// @notice sampleInBallFastTau (ZKNOX_shake_fast.sol) with the draws made on
///         the packed polynomial itself and the compact sponge on the path
///         where the first squeezed block is exhausted: same byte stream, same
///         polynomial. The first 136 squeezed bytes come from one batched
///         call; their first 8 are the signs (little-endian), then one byte
///         per draw, rejected while > i. A draw replaces lane j, moving its
///         old coefficient into the empty lane i only on collision. tau <= 64.
function sampleInBallCompactTau(bytes memory cTilde, uint256 tau, address helper) view returns (uint256[] memory c) {
    c = new uint256[](64);
    _sampleInBallCompactInto(cTilde, tau, helper, c);
}

/// @dev The caller supplies 64 zeroed words. The sampler fills them in place.
function _sampleInBallCompactInto(bytes memory cTilde, uint256 tau, address helper, uint256[] memory c) view {
    if (tau > 64) revert BatchUnsupported();
    bytes memory blk = shake256Batch(cTilde, 136, helper);
    // Reserve room to retain up to 63 undrawn bytes on the rare refill path.
    assembly ("memory-safe") { mstore(0x40, add(mload(0x40), 64)) }
    if (tau == 0) return;
    uint256 i;
    uint256 pos;
    uint256 signs;
    assembly ("memory-safe") { signs := mload(add(blk, 8)) }
    signs = _reverseLaneCompact(signs) << 5;
    i = 256 - tau;
    pos = 8;
    uint256 stPtr;
    while (true) {
        assembly ("memory-safe") {
            // The low sign bit is at position 5. Select +1 or q-1
            // by reading scratch word 0 or 32. Refresh them after a refill.
            mstore(0, shl(192, 1))
            mstore(32, shl(192, 8380416))
            let cb := add(c, 32)
            let blkPtr := add(blk, 32)
            // The next byte is at pos + i. Acceptance increments i and
            // leaves the surplus of available bytes over draws unchanged.
            // Rejection increments pos and decreases that surplus by one.
            // Refill when the surplus reaches -1, i.e. pos = blockEnd - 255.
            // The biased counters may wrap modulo 2^256, so compare for
            // equality. Only pos + i is ever used as a memory pointer.
            let end := sub(add(blkPtr, mload(blk)), 255)
            pos := sub(add(blkPtr, pos), i)
            // Consume up to 8 draws from one load. On rejection only
            // the accepted prefix advances i and the sign stream.
            // A word load tests its first 8 bytes only. For the last
            // lane, the ignored 24 bytes lie in already allocated memory
            // (the squeeze buffer was allocated after c). Each MCOPY
            // touches exactly one lane. Move any incumbent before writing
            // the new sign, even if both lanes share a packed word.
            for {} 1 {} {
                let samples := mload(add(pos, i))
                {
                    let j := byte(0, samples)
                    if gt(j, i) {
                        pos := add(pos, 1)
                        if eq(pos, end) { break }
                        continue
                    }
                    let pj := add(cb, shl(3, xor(j, 3)))
                    if shr(192, mload(pj)) { mcopy(add(cb, shl(3, xor(i, 3))), pj, 8) }
                    mcopy(pj, and(signs, 32), 8)
                }
                if gt(i, 248) {
                    i := add(i, 1)
                    signs := shr(1, signs)
                    if eq(i, 256) { break }
                    continue
                }
                {
                    let j := byte(1, samples)
                    if gt(j, add(i, 1)) {
                        i := add(i, 1)
                        signs := shr(1, signs)
                        pos := add(pos, 1)
                        if eq(pos, end) { break }
                        continue
                    }
                    let pj := add(cb, shl(3, xor(j, 3)))
                    if shr(192, mload(pj)) { mcopy(add(cb, shl(3, xor(add(i, 1), 3))), pj, 8) }
                    mcopy(pj, and(shr(1, signs), 32), 8)
                }
                {
                    let j := byte(2, samples)
                    if gt(j, add(i, 2)) {
                        i := add(i, 2)
                        signs := shr(2, signs)
                        pos := add(pos, 1)
                        if eq(pos, end) { break }
                        continue
                    }
                    let pj := add(cb, shl(3, xor(j, 3)))
                    if shr(192, mload(pj)) { mcopy(add(cb, shl(3, xor(add(i, 2), 3))), pj, 8) }
                    mcopy(pj, and(shr(2, signs), 32), 8)
                }
                {
                    let j := byte(3, samples)
                    if gt(j, add(i, 3)) {
                        i := add(i, 3)
                        signs := shr(3, signs)
                        pos := add(pos, 1)
                        if eq(pos, end) { break }
                        continue
                    }
                    let pj := add(cb, shl(3, xor(j, 3)))
                    if shr(192, mload(pj)) { mcopy(add(cb, shl(3, xor(add(i, 3), 3))), pj, 8) }
                    mcopy(pj, and(shr(3, signs), 32), 8)
                }
                {
                    let j := byte(4, samples)
                    if gt(j, add(i, 4)) {
                        i := add(i, 4)
                        signs := shr(4, signs)
                        pos := add(pos, 1)
                        if eq(pos, end) { break }
                        continue
                    }
                    let pj := add(cb, shl(3, xor(j, 3)))
                    if shr(192, mload(pj)) { mcopy(add(cb, shl(3, xor(add(i, 4), 3))), pj, 8) }
                    mcopy(pj, and(shr(4, signs), 32), 8)
                }
                {
                    let j := byte(5, samples)
                    if gt(j, add(i, 5)) {
                        i := add(i, 5)
                        signs := shr(5, signs)
                        pos := add(pos, 1)
                        if eq(pos, end) { break }
                        continue
                    }
                    let pj := add(cb, shl(3, xor(j, 3)))
                    if shr(192, mload(pj)) { mcopy(add(cb, shl(3, xor(add(i, 5), 3))), pj, 8) }
                    mcopy(pj, and(shr(5, signs), 32), 8)
                }
                {
                    let j := byte(6, samples)
                    if gt(j, add(i, 6)) {
                        i := add(i, 6)
                        signs := shr(6, signs)
                        pos := add(pos, 1)
                        if eq(pos, end) { break }
                        continue
                    }
                    let pj := add(cb, shl(3, xor(j, 3)))
                    if shr(192, mload(pj)) { mcopy(add(cb, shl(3, xor(add(i, 6), 3))), pj, 8) }
                    mcopy(pj, and(shr(6, signs), 32), 8)
                }
                {
                    let j := byte(7, samples)
                    if gt(j, add(i, 7)) {
                        i := add(i, 7)
                        signs := shr(7, signs)
                        pos := add(pos, 1)
                        if eq(pos, end) { break }
                        continue
                    }
                    let pj := add(cb, shl(3, xor(j, 3)))
                    if shr(192, mload(pj)) { mcopy(add(cb, shl(3, xor(add(i, 7), 3))), pj, 8) }
                    mcopy(pj, and(shr(7, signs), 32), 8)
                }
                signs := shr(8, signs)
                i := add(i, 8)
                if eq(i, 256) { break }
            }
        }
        if (i == 256) return;
        // Recreate the first sponge state only on the first refill.
        uint256[25] memory st;
        if (stPtr == 0) {
            _absorbCompact(st, cTilde, helper);
            assembly ("memory-safe") { stPtr := st }
        } else {
            assembly ("memory-safe") { st := stPtr }
        }
        uint256 dest;
        assembly ("memory-safe") {
            // The old block has one fewer unread byte than the number of
            // draws left. Preserve them in order before appending 136 bytes.
            let rest := sub(255, i)
            mcopy(add(blk, 32), add(pos, i), rest)
            mstore(blk, add(136, rest))
            dest := add(add(blk, 32), rest)
        }
        f1600Fast170(st, helper);
        _squeezeBlockCompact(st, dest);
        pos = 0;
    }
}

/// @dev The verifier owns a 136-byte rate buffer at poly - 168, with a
/// 32-byte guard before the length word. Filtering may have overwritten it.
/// Replay the first squeeze then advance the raw state once per extra block.
/// This fallback is reached only when the first 128 candidates do not suffice.
function _refillBall(bytes memory seed, uint256 weight, address helper, uint256[] memory poly) view {
    if (weight > 64 || seed.length == 800) revert BatchUnsupported();
    uint256[25] memory st;
    _absorbCompact(st, seed, helper);
    uint256 i;
    uint256 signs;
    uint256 pos;
    uint256 rate;
    bool ok;
    assembly ("memory-safe") {
        rate := sub(poly, 168)
        ok := staticcall(gas(), helper, add(seed, 32), mload(seed), rate, 136)
        ok := and(ok, eq(returndatasize(), 136))
        calldatacopy(add(poly, 32), calldatasize(), 2048)
        i := sub(256, weight)
        signs := mload(sub(rate, 24))
        pos := add(rate, 8)
    }
    uint32 err = uint32(HelperCallFailed.selector);
    assembly ("memory-safe") {
        if iszero(ok) {
            mstore(0, err)
            revert(28, 4)
        }
    }
    signs = _reverseLaneCompact(signs) << 3;
    while (true) {
        assembly ("memory-safe") {
            // BEGIN VERITY REFILL
            let base := add(poly, 32)
            let endRate := add(rate, 136)
            mstore(0, 0x0100000000007fe00000000000000000000000000000000000)
            for {} lt(pos, endRate) {
                pos := add(pos, 1)
            } {
                let j := byte(0, mload(pos))
                if iszero(gt(j, i)) {
                    let pj := add(base, shl(3, xor(j, 3)))
                    mcopy(add(base, shl(3, xor(i, 3))), pj, 8)
                    mcopy(pj, and(signs, 8), 8)
                    signs := shr(1, signs)
                    i := add(i, 1)
                    if eq(i, 256) {
                        pos := endRate
                    }
                }
            }
            // END VERITY REFILL
        }
        if (i == 256) return;
        f1600Fast170(st, helper);
        _squeezeBlockCompact(st, rate);
        pos = rate;
    }
}
