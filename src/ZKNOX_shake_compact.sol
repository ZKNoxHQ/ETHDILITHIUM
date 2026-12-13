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
// The loops below are the same sponge in about 0.6 kB, a few percent slower
// per block; test/shake_compact.t.sol holds them to shake256Fast and to the
// reference SHAKE256. DECISIONS.md ADR-013.
pragma solidity ^0.8.25;

import {BatchUnsupported, shake256Batch, f1600Fast170} from "./ZKNOX_shake_fast.sol";

uint256 constant _SC_M64 = 0xffffffffffffffff;

/// @dev XOR one 136-byte rate block at memory `ptr` into the sponge state
///      (lanes 0..16, little-endian). Four lanes per word read; lane 16 comes
///      from the word at ptr + 104, whose first three lanes are 13..15 again
///      and are skipped.
function _xorBlockCompact(uint256[25] memory st, uint256 ptr) pure {
    assembly ("memory-safe") {
        for { let k := 0 } lt(k, 5) { k := add(k, 1) } {
            let off := shl(5, k)
            if eq(k, 4) { off := 104 }
            let w := mload(add(ptr, off))
            // byte reversal inside each 64-bit lane: lane j of the chunk at bits 192 - 64 j
            w := or(
                shr(8, and(w, 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00)),
                shl(8, and(w, 0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff))
            )
            w := or(
                shr(16, and(w, 0xffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000)),
                shl(16, and(w, 0x0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff))
            )
            w := or(
                shr(32, and(w, 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000)),
                shl(32, and(w, 0x00000000ffffffff00000000ffffffff00000000ffffffff00000000ffffffff))
            )
            // state word of the chunk's first lane: st + 32 * (off / 8); the last
            // chunk only carries lane 16 (its lowest lane)
            let p := add(st, shl(2, off))
            let j := mul(3, eq(k, 4))
            for {} lt(j, 4) { j := add(j, 1) } {
                let s := add(p, shl(5, j))
                mstore(s, xor(mload(s), and(shr(sub(192, shl(6, j)), w), _SC_M64)))
            }
        }
    }
}

/// @dev Write one full 136-byte squeeze block from the state to memory at
///      `outPtr`: five words in ascending order, the last one at outPtr + 104
///      (lanes 13..16), so nothing is written past the block.
function _squeezeBlockCompact(uint256[25] memory st, uint256 outPtr) pure {
    assembly ("memory-safe") {
        for { let k := 0 } lt(k, 5) { k := add(k, 1) } {
            let b := shl(2, k)
            if eq(k, 4) { b := 13 }
            let s := add(st, shl(5, b))
            let w :=
                or(
                    or(shl(192, mload(s)), shl(128, mload(add(s, 32)))),
                    or(shl(64, mload(add(s, 64))), mload(add(s, 96)))
                )
            w := or(
                shr(8, and(w, 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00)),
                shl(8, and(w, 0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff))
            )
            w := or(
                shr(16, and(w, 0xffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000)),
                shl(16, and(w, 0x0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff))
            )
            w := or(
                shr(32, and(w, 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000)),
                shl(32, and(w, 0x00000000ffffffff00000000ffffffff00000000ffffffff00000000ffffffff))
            )
            mstore(add(outPtr, shl(3, b)), w)
        }
    }
}

/// @dev Absorb `input` with FIPS 202 1111 + pad10*1 padding and run the final
///      permutation; leaves `st` ready for the first squeeze block.
function _absorbCompact(uint256[25] memory st, bytes memory input, address helper) view {
    uint256 ptr;
    uint256 len = input.length;
    assembly ("memory-safe") {
        ptr := add(input, 32)
    }
    unchecked {
        for (; len >= 136; len -= 136) {
            _xorBlockCompact(st, ptr);
            f1600Fast170(st, helper);
            ptr += 136;
        }
        bytes memory last = new bytes(136);
        assembly ("memory-safe") {
            let dst := add(last, 32)
            mcopy(dst, ptr, len)
            mstore8(add(dst, len), 0x1f)
            mstore(add(dst, 104), xor(mload(add(dst, 104)), 0x80))
            ptr := dst
        }
        _xorBlockCompact(st, ptr);
        f1600Fast170(st, helper);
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

/// @dev one draw of SampleInBall on the packed polynomial at `cb` (64 words,
///      coefficient 4w + k in lane k of word w): c[i] := c[j], c[j] := +-1
///      (1 or q - 1 from the low bit of `signs`). Lane i is still zero when the
///      draw reaches it (the draws only ever wrote lanes <= their own i), so
///      c[i] := c[j] is an add, and nothing when c[j] is zero or j = i.
function _ballDraw(uint256 cb, uint256 i, uint256 j, uint256 signs) pure {
    assembly ("memory-safe") {
        let pj := add(cb, shl(3, and(j, 0xfc)))
        let sj := shl(6, and(j, 3))
        let wj := mload(pj)
        let v := and(shr(sj, wj), 0xffffffffffffffff)
        mstore(pj, add(sub(wj, shl(sj, v)), shl(sj, add(1, mul(and(signs, 1), 8380415)))))
        if v {
            let pi := add(cb, shl(3, and(i, 0xfc)))
            mstore(pi, add(mload(pi), shl(shl(6, and(i, 3)), v)))
        }
    }
}

/// @notice sampleInBallFastTau (ZKNOX_shake_fast.sol) with the draws made on
///         the packed polynomial itself and the compact sponge on the path
///         where the first squeezed block is exhausted: same byte stream, same
///         polynomial. The first 136 squeezed bytes come from one batched
///         call; their first 8 are the signs (little-endian), then one byte
///         per draw, rejected while > i. A draw reads lane j of its word and
///         rewrites it (one load, one store), and touches lane i only when
///         c[j] was already set: no scratch of coefficient codes, no packing
///         pass. tau <= 64.
function sampleInBallCompactTau(bytes memory cTilde, uint256 tau, address helper) view returns (uint256[] memory c) {
    if (tau > 64) revert BatchUnsupported();
    bytes memory blk = shake256Batch(cTilde, 136, helper);
    c = new uint256[](64);
    uint256 i;
    uint256 pos;
    uint256 signs;
    assembly ("memory-safe") {
        let cb := add(c, 32)
        let blkPtr := add(blk, 32)
        // sign bits: the first 8 bytes, little-endian
        let w := mload(blkPtr)
        // Reverse the first 64 bits once instead of iterating over sign bytes.
        w := shr(192, w)
        w := or(shl(8, and(w, 0x00ff00ff00ff00ff)), and(shr(8, w), 0x00ff00ff00ff00ff))
        w := or(shl(16, and(w, 0x0000ffff0000ffff)), and(shr(16, w), 0x0000ffff0000ffff))
        signs := or(shl(32, and(w, 0xffffffff)), shr(32, w))
        // the draws of the first block: one loop over its bytes
        i := sub(256, tau)
        pos := 8
        for {} lt(pos, 136) {} {
            let j := byte(0, mload(add(blkPtr, pos)))
            pos := add(pos, 1)
            // rejected while > i
            if gt(j, i) { continue }
            // c[i] := c[j], c[j] := +-1 (see _ballDraw)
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
            if eq(i, 256) { break }
        }
    }
    if (i < 256) {
        // first block exhausted: rebuild the sponge state and continue with the next blocks
        uint256[25] memory st;
        _absorbCompact(st, cTilde, helper);
        uint256 blkPtr;
        uint256 cb;
        assembly ("memory-safe") {
            blkPtr := add(blk, 32)
            cb := add(c, 32)
        }
        for (; i < 256; i++) {
            uint256 j;
            while (true) {
                if (pos == 136) {
                    f1600Fast170(st, helper);
                    _squeezeBlockCompact(st, blkPtr);
                    pos = 0;
                }
                assembly ("memory-safe") {
                    j := byte(0, mload(add(blkPtr, pos)))
                }
                pos++;
                if (j <= i) break;
            }
            _ballDraw(cb, i, j, signs);
            signs >>= 1;
        }
    }
}
