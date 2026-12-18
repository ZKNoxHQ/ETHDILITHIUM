// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {_shake256Prefix64Compact} from "./ZKNOX_shake_compact.sol";
import {HelperCallFailed} from "./ZKNOX_shake_fast.sol";

/// @dev The image is a build-time constant. Check its digest before CREATE.
/// A single byte encodes a literal length (1..127), or a back-reference
/// length plus 124, followed by its absolute uint16 offset.
function _kernelImage(bytes memory packed, uint256 size, bytes32 expected) pure returns (bytes memory image) {
    image = new bytes(size);
    bool ok;
    assembly ("memory-safe") {
        let start := add(image, 32)
        let dst := start
        let src := add(packed, 32)
        let end := add(src, mload(packed))
        for {} lt(src, end) {} {
            let tag := byte(0, mload(src))
            src := add(src, 1)
            switch lt(tag, 128)
            case 1 {
                mcopy(dst, src, tag)
                src := add(src, tag)
                dst := add(dst, tag)
            }
            default {
                let n := sub(tag, 124)
                mcopy(dst, add(start, shr(240, mload(src))), n)
                src := add(src, 2)
                dst := add(dst, n)
            }
        }
        ok := and(eq(src, end), eq(sub(dst, start), mload(image)))
    }
    if (!ok || keccak256(image) != expected) revert HelperCallFailed();
}

/// @dev Reserve a 64-byte prefix for tr. Mode 0 and the one-byte context
/// length precede ctx and the message. Callers enforce ctx.length <= 255.
function _transcript(bytes calldata m, bytes calldata ctx) pure returns (bytes memory transcript) {
    assembly ("memory-safe") {
        transcript := mload(0x40)
        let ptr := add(transcript, 32)
        mstore(add(ptr, 64), shl(240, ctx.length))
        calldatacopy(add(ptr, 66), ctx.offset, ctx.length)
        calldatacopy(add(add(ptr, 66), ctx.length), m.offset, m.length)
        let len := add(66, add(ctx.length, m.length))
        mstore(transcript, len)
        mstore(0x40, add(ptr, and(add(len, 31), not(31))))
    }
}

/// @dev Same domain separation for the context-free bytes32 selector.
function _transcript(bytes32 m) pure returns (bytes memory transcript) {
    assembly ("memory-safe") {
        transcript := mload(0x40)
        mstore(transcript, 98)
        mstore(add(transcript, 96), 0)
        mstore(add(transcript, 98), m)
        mstore(0x40, add(transcript, 160))
    }
}

/// @dev w1 has a reserved word before its length field. The first call
/// destroys that field by writing 64 bytes of mu before the payload.
/// Capture the payload length first. Only the 800-byte case needs the
/// full sponge because this helper otherwise interprets it as a raw state.
function _finalChallenge(
    bytes memory transcript,
    bytes calldata tr,
    bytes memory w1,
    address helper,
    uint256 challengeSize,
    bytes32 commitment
) view returns (bool matches) {
    uint256 hashInput = w1.length + 64;
    bool ok;
    uint256 dst;
    assembly ("memory-safe") {
        dst := sub(w1, 32)
        calldatacopy(add(transcript, 32), tr.offset, 64)
    }
    if (transcript.length == 800) {
        _shake256Prefix64Compact(transcript, helper, dst);
    } else {
        assembly ("memory-safe") {
            ok := staticcall(gas(), helper, add(transcript, 32), mload(transcript), dst, 64)
            ok := and(ok, eq(returndatasize(), 136))
        }
        if (!ok) revert HelperCallFailed();
    }
    // Output fits the two scratch words. Retain the exact 32-byte
    // comparison on ML-DSA-44 and the 64-byte digest comparison on 87.
    assembly ("memory-safe") {
        ok := staticcall(gas(), helper, dst, hashInput, 0, challengeSize)
        ok := and(ok, eq(returndatasize(), 136))
        switch challengeSize
        case 32 { matches := eq(mload(0), commitment) }
        default { matches := eq(keccak256(0, 64), commitment) }
    }
    if (!ok) revert HelperCallFailed();
}
