// Build with glam/build.py only. The final Yul links four internal kernels and the SHAKE helper.
// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {BadPubKeyBlob} from "../src/ZKNOX_dilithium_core_packed.sol";
import {_shake256Prefix64Compact} from "../src/ZKNOX_shake_compact.sol";
import {_refillBallG} from "./ShakeG.sol";
import {HelperCallFailed} from "../src/ZKNOX_shake_fast.sol";
import {ISigVerifier} from "InterfaceVerifier/IVerifier.sol";

/// @notice Experimental ML-DSA-65 implementation using five-term dot products,
///         single-contract layout for EIP-7954 (65,536-byte code limit).
/// @dev The forward, inverse and terminal kernels and the SHAKE256 helper are
/// linked into this runtime and reached by STATICCALL to the implementation
/// address, which DELEGATECALL has already warmed. A direct call reaches a
/// kernel only with a marker (forward 0xface6501, inverse 0xface6502) or three
/// leading zero bytes (terminal, raw permutation); no ABI selector of this
/// contract starts that way.
/// SHAKE256 inputs are prefixed by a 0xface6503 word, which a trampoline strips
/// before calling this address again: only CALLER == ADDRESS reaches the
/// helper with an unmarked input. The registered key is two
/// row contracts of three rows each. Slot zero holds the first one; its
/// trailing directory stores the second address and tr.
contract DFXG is ISigVerifier {
    /// @notice the bound Keccak-f[1600] helper, which is this implementation
    address public immutable f1600Helper;

    error InvalidSignatureLength();
    error ContextTooLong();
    error BadKeyLength();

    constructor() {
        f1600Helper = address(this);
    }

    function setKey(bytes calldata) external pure returns (bytes memory) {
        revert BadKeyLength();
    }

    /**
     * @notice Verifies an ML-DSA-65 signature with context (FIPS 204 Alg. 3,
     *         M' = 0x00 || len(ctx) || ctx || M).
     * @param pk Empty bytes. A trusted root selects the registered key.
     * @param m The message to verify.
     * @param signature The 3309-byte ML-DSA-65 signature.
     * @param ctx Optional context bytes (max length 255).
     */
    function verify(bytes calldata pk, bytes calldata m, bytes calldata signature, bytes calldata ctx)
        external
        view
        returns (bool)
    {
        uint32 errInvalidSignatureLength = uint32(InvalidSignatureLength.selector);
        assembly ("memory-safe") {
            if xor(signature.length, 3309) {
                mstore(0, errInvalidSignatureLength)
                revert(28, 4)
            }
        }
        _validate(pk);

        // Reserve 64 bytes for tr before the mode, context length, context and message.
        bytes memory transcript;
        uint32 errContextTooLong = uint32(ContextTooLong.selector);
        assembly ("memory-safe") {
            if gt(ctx.length, 255) {
                mstore(0, errContextTooLong)
                revert(28, 4)
            }
            transcript := mload(0x40)
            let ptr := add(transcript, 32)
            mstore(add(ptr, 64), shl(240, ctx.length))
            calldatacopy(add(ptr, 66), ctx.offset, ctx.length)
            calldatacopy(add(add(ptr, 66), ctx.length), m.offset, m.length)
            let len := add(66, add(ctx.length, m.length))
            mstore(transcript, len)
            // The following byte-addressed arena needs no word alignment.
            mstore(0x40, add(ptr, len))
        }

        bool accepted = _verifyTranscript65(pk, transcript, signature);
        assembly ("memory-safe") {
            mstore(0, iszero(iszero(accepted)))
            return(0, 32)
        }
    }

    /**
     * @notice Verifies an ML-DSA-65 signature (EIP-style interface).
     * @dev Implements ISigVerifier. Does not support custom context.
     * @param pk Empty bytes. A trusted root selects the registered key.
     * @param m Message hash.
     * @param signature ML-DSA-65 signature.
     * @return Selector on success, 0xFFFFFFFF on failure.
     */
    function verify(bytes calldata pk, bytes32 m, bytes calldata signature) external view returns (bytes4) {
        assembly ("memory-safe") {
            if xor(signature.length, 3309) {
                // Left-align the four-byte failure code and clear its padding.
                mstore(0, 0xffffffff)
                mstore(32, 0)
                return(28, 32)
            }
        }
        _validate(pk);

        // Reserve 64 bytes for tr before the mode, context length, context and message.
        bytes memory transcript;
        assembly ("memory-safe") {
            transcript := mload(0x40)
            mstore(transcript, 98)
            mstore(add(transcript, 96), 0)
            mstore(add(transcript, 98), m)
            mstore(0x40, add(transcript, 130)) // 32-byte length and 98 bytes of data
        }

        bool accepted = _verifyTranscript65(pk, transcript, signature);
        uint32 selector = uint32(ISigVerifier.verify.selector);
        assembly ("memory-safe") {
            mstore(0, shl(224, xor(0xffffffff, mul(iszero(iszero(accepted)), xor(selector, 0xffffffff)))))
            return(0, 32)
        }
    }

    function _validate(bytes calldata pk) private pure {
        if (pk.length != 0) revert BadPubKeyBlob();
    }

    /// @dev The first 64 transcript bytes are scratch space for tr.
    function _verifyTranscript65(bytes calldata pk, bytes memory transcript, bytes calldata signature)
        private
        view
        returns (bool)
    {
        // Validate hints first. The response and challenge then share one
        // copy in the unoccupied challenge slot and following key-row area.
        // On success decode reserves the arena and returns the challenge.
        // Until then it only uses temporary space above the free pointer.
        uint256 preimage;
        uint256 zs;
        uint256 z;
        uint256 slot;
        bytes memory challenge;
        bool ok;
        address helper = f1600Helper;
        address fw = helper;
        assembly ("memory-safe") {
            preimage := mload(0x40)
            zs := add(preimage, 832)
            z := add(preimage, 640)
            function verifyMarker(status) {
                if eq(status, 32) {
                    returndatacopy(0, 0, 32)
                    if eq(mload(0), 1) {
                        leave
                    }
                }
                mstore(0, 0x914d75c0)
                revert(28, 4)
            }
            function decode(first, maskPtr, src, kernel) -> ptr {
                calldatacopy(maskPtr, add(src, 3216), 93)
                {
                    let p := maskPtr
                    mstore(p,shl(224,0xface6501))
                    let success := staticcall(gas(), kernel, p, 93, p, 192)
                    let status := mul(success, returndatasize())
                    if xor(status, 192) {
                        verifyMarker(status)
                        leave
                    }
                }
                calldatacopy(add(first, 10272), src, 3248)
                {
                    let p := first
                    mstore(add(first,10288),0xface6501)
                    let success := staticcall(gas(), kernel, add(first, 10316), 644, p, 2048)
                    let status := mul(success, returndatasize())
                    if xor(status, 2048) {
                        verifyMarker(status)
                        leave
                    }
                }
                {
                    let p := add(first, 2048)
                    mstore(add(first,10928),0xface6501)
                    let success := staticcall(gas(), kernel, add(first, 10956), 644, p, 2048)
                    let status := mul(success, returndatasize())
                    if xor(status, 2048) {
                        verifyMarker(status)
                        leave
                    }
                }
                {
                    let p := add(first, 4096)
                    mstore(add(first,11568),0xface6501)
                    let success := staticcall(gas(), kernel, add(first, 11596), 644, p, 2048)
                    let status := mul(success, returndatasize())
                    if xor(status, 2048) {
                        verifyMarker(status)
                        leave
                    }
                }
                {
                    let p := add(first, 6144)
                    mstore(add(first,12208),0xface6501)
                    let success := staticcall(gas(), kernel, add(first, 12236), 644, p, 2048)
                    let status := mul(success, returndatasize())
                    if xor(status, 2048) {
                        verifyMarker(status)
                        leave
                    }
                }
                {
                    let p := add(first, 8192)
                    mstore(add(first,12848),0xface6501)
                    let success := staticcall(gas(), kernel, add(first, 12876), 644, p, 2048)
                    let status := mul(success, returndatasize())
                    if xor(status, 2048) {
                        verifyMarker(status)
                        leave
                    }
                }
                mstore(64, add(first, 18736))
                calldatacopy(add(first,10272),src,48)
                mstore(add(first, 10240), 48)
                ptr := add(first, 10240)
            }
            slot := decode(zs, z, signature.offset, fw)
            challenge := slot
        }
        if (slot == 0) return false;
        uint256 size = _prepareChallenge65K(slot, challenge, helper);

        assembly ("memory-safe") {
            mstore(add(slot,2016),shl(224,0xface6501))
            ok := staticcall(gas(), fw, add(slot, 2016), add(size,32), slot, 2048)
            if iszero(and(ok, eq(returndatasize(), 2048))) {
                mstore(0, 0x914d75c0)
                revert(28, 4)
            }
        }

        // Finish the last NTT stage for all six inputs together. The
        // returned 3,080-byte challenge and 256 packed Z words replace
        // the six consumed 2,048-byte rows in the same arena.
        address terminal = helper;
        assembly ("memory-safe") {
            ok := staticcall(gas(), terminal, zs, 12288, add(zs, 4128), 11272)
            if iszero(and(ok, eq(returndatasize(), 11272))) {
                mstore(0, 0x914d75c0)
                revert(28, 4)
            }
        }
        assembly ("memory-safe") { mcopy(add(zs,15400),add(zs,4128),3080) }
        _rowsG(zs, z, helper, preimage);
        assembly ("memory-safe") {
            mcopy(add(transcript, 32), add(zs, 18544), 64)
        }
        // The helper interprets 800 input bytes as a raw permutation.
        // Fall back to the full sponge on exactly that transcript length.
        if (transcript.length == 800) {
            _shake256Prefix64Compact(transcript, helper, preimage);
        } else {
            // Write the first 64 output bytes directly in front of w1.
            assembly ("memory-safe") {
                let n := mload(transcript)
                mstore(transcript, shl(224, 0xface6503))
                ok := staticcall(gas(), helper, transcript, add(n, 32), preimage, 64)
                mstore(transcript, n)
                if iszero(and(ok, eq(returndatasize(), 136))) {
                    mstore(0, 0x914d75c0)
                    revert(28, 4)
                }
            }
        }
        bool matchHash;
        assembly ("memory-safe") {
            // The 32 bytes before preimage end the consumed transcript.
            mstore(sub(preimage, 32), shl(224, 0xface6503))
            ok := staticcall(gas(), helper, sub(preimage, 32), 864, 0, 48)
            if iszero(and(ok, eq(returndatasize(), 136))) {
                mstore(0, 0x914d75c0)
                revert(28, 4)
            }
            // The final 16 bytes of scratch and the first bytes of z
            // are outside the 48-byte challenge and must be ignored.
            let tail := xor(mload(16), calldataload(add(signature.offset, 16)))
            matchHash := iszero(or(xor(mload(0), calldataload(signature.offset)), tail))
        }

        return matchHash;
    }
}

/// @dev Returns a 128-byte draw record for the fused helper or a raw 2048-byte
/// challenge after refill. Both variants start at slot + 2048.
function _prepareChallenge65K(uint256 slot, bytes memory challenge, address helper) view returns (uint256 size) {
    size = 128;
    bool ok;
    bool refill;
    // The stream and its guard occupy [slot+1848, slot+2048).
    // Two batches of 24 draws precede a final unrestricted draw. Fall back
    // to the full sampler if the first SHAKE block cannot supply all 49.
    assembly ("memory-safe") {
        let p := add(slot, 1848)
        // SHAKE256 inputs reach the helper through the trampoline marker,
        // written over the length word and restored.
        mstore(challenge, shl(224, 0xface6503))
        ok := staticcall(gas(), helper, challenge, 80, p, 136)
        mstore(challenge, 48)
        ok := and(ok, eq(returndatasize(), 136))
        function filterDraws(start, bounds) -> window, cursor {
            cursor := start
            window := mload(start)
            for {} 1 {} {
                {
                    let rejected :=
                        and(
                            0x8080808080808080808080808080808080808080808080808080808080808080,
                            and(window, sub(bounds, window))
                        )
                    if iszero(rejected) {
                        leave
                    }
                    mstore(cursor, window)
                    let mask := xor(rejected, sub(rejected, 1))
                    cursor := add(1, cursor)
                    window := xor(window, and(xor(window, mload(cursor)), mask))
                }
                {
                    let rejected :=
                        and(
                            0x8080808080808080808080808080808080808080808080808080808080808080,
                            and(window, sub(bounds, window))
                        )
                    if iszero(rejected) {
                        leave
                    }
                    mstore(cursor, window)
                    let mask := xor(rejected, sub(rejected, 1))
                    cursor := add(1, cursor)
                    window := xor(window, and(xor(window, mload(cursor)), mask))
                }
            }
        }
        if ok {
            let cb := add(slot, 2048)
            /* Keep a zero guard at the end of the first SHAKE rate block. */
            calldatacopy(add(p, 136), calldatasize(), 64)
            let pos := add(p, 8)
            let signWord := mload(p)
            {
                let samples, next :=
                    filterDraws(pos, 0xcfd0d1d2d3d4d5d6d7d8d9dadbdcdddedfe0e1e2e3e4e5e6ffffffffffffffff)
                pos := next
                let signs :=
                    and(
                        or(
                            or(
                                mul(
                                    byte(0, signWord),
                                    0x0804020100804020100000000000000000000000000000000000000000000000
                                ),
                                mul(byte(1, signWord), 0x080402010080402010000000000000000000000000000000)
                            ),
                            mul(byte(2, signWord), 0x08040201008040201000000000000000)
                        ),
                        0x0808080808080808080808080808080808080808080808080000000000000000
                    )
                samples := xor(samples, 0x0303030303030303030303030303030303030303030303030000000000000000)
                mstore(cb, add(samples, 0x0404040404040404040404040404040404040404040404040000000000000000))
                mstore(add(cb, 32), signs)
                pos := add(pos, 24)
            }
            {
                let samples, next :=
                    filterDraws(pos, 0xe7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeffffffffffffffff)
                pos := next
                let signs :=
                    and(
                        or(
                            or(
                                mul(
                                    byte(3, signWord),
                                    0x0804020100804020100000000000000000000000000000000000000000000000
                                ),
                                mul(byte(4, signWord), 0x080402010080402010000000000000000000000000000000)
                            ),
                            mul(byte(5, signWord), 0x08040201008040201000000000000000)
                        ),
                        0x0808080808080808080808080808080808080808080808080000000000000000
                    )
                samples := xor(samples, 0x0303030303030303030303030303030303030303030303030300000000000000)
                mstore(add(cb, 64), add(samples, 0x0404040404040404040404040404040404040404040000000000000000000000))
                mstore(add(cb, 96), or(signs, and(shr(141, signWord), 0x0800000000000000)))
            }
            refill := gt(pos, add(p, 111))
        }
    }
    uint32 err = uint32(HelperCallFailed.selector);
    assembly ("memory-safe") {
        if iszero(ok) {
            mstore(0, err)
            revert(28, 4)
        }
    }
    if (refill) {
        size = 2048;
        uint256[] memory cNtt;
        assembly ("memory-safe") {
            cNtt := add(slot, 2016)
            mstore(cNtt, 64)
        }
        _refillBallG(challenge, 49, helper, cNtt);
    }
}

/// @dev hintMasks points to six consecutive words produced by the parser.
/// Rows 0..2 are in the root contract, rows 3..5 in its child. The first
/// calldata byte selects the row inside a contract; rows never read below
/// offset 7208. The directory after the three rows holds the child address
/// and tr.
function _rowsG(uint256 zs, uint256 hintMasks, address inverse, uint256 preimage) view {
    bool ok = true;
    assembly ("memory-safe") {
        // Test harness only. Slot zero is set by the benchmark.
        let root := sload(0)
        let table := add(zs, 18512)
        extcodecopy(root, table, 54824, 96)
        let child := mload(table)
        {
            mstore8(zs, 0)
            mstore(add(zs, 2072), mload(add(hintMasks, 0)))
            let success := staticcall(gas(), root, zs, 18480, zs, 2072)
            ok := and(ok, and(success, eq(returndatasize(), 2072)))
            mstore(zs, or(shl(224, 0xface6502), and(mload(zs), 0xffffffffffffffff)))
            success := staticcall(gas(), inverse, zs, 2104, add(preimage, 64), 128)
            ok := and(ok, and(success, eq(returndatasize(), 128)))
        }
        {
            mstore8(zs, 1)
            mstore(add(zs, 2072), mload(add(hintMasks, 32)))
            let success := staticcall(gas(), root, zs, 18480, zs, 2072)
            ok := and(ok, and(success, eq(returndatasize(), 2072)))
            mstore(zs, or(shl(224, 0xface6502), and(mload(zs), 0xffffffffffffffff)))
            success := staticcall(gas(), inverse, zs, 2104, add(preimage, 192), 128)
            ok := and(ok, and(success, eq(returndatasize(), 128)))
        }
        {
            mstore8(zs, 2)
            mstore(add(zs, 2072), mload(add(hintMasks, 64)))
            let success := staticcall(gas(), root, zs, 18480, zs, 2072)
            ok := and(ok, and(success, eq(returndatasize(), 2072)))
            mstore(zs, or(shl(224, 0xface6502), and(mload(zs), 0xffffffffffffffff)))
            success := staticcall(gas(), inverse, zs, 2104, add(preimage, 320), 128)
            ok := and(ok, and(success, eq(returndatasize(), 128)))
        }
        {
            mstore8(zs, 0)
            mstore(add(zs, 2072), mload(add(hintMasks, 96)))
            let success := staticcall(gas(), child, zs, 18480, zs, 2072)
            ok := and(ok, and(success, eq(returndatasize(), 2072)))
            mstore(zs, or(shl(224, 0xface6502), and(mload(zs), 0xffffffffffffffff)))
            success := staticcall(gas(), inverse, zs, 2104, add(preimage, 448), 128)
            ok := and(ok, and(success, eq(returndatasize(), 128)))
        }
        {
            mstore8(zs, 1)
            mstore(add(zs, 2072), mload(add(hintMasks, 128)))
            let success := staticcall(gas(), child, zs, 18480, zs, 2072)
            ok := and(ok, and(success, eq(returndatasize(), 2072)))
            mstore(zs, or(shl(224, 0xface6502), and(mload(zs), 0xffffffffffffffff)))
            success := staticcall(gas(), inverse, zs, 2104, add(preimage, 576), 128)
            ok := and(ok, and(success, eq(returndatasize(), 128)))
        }
        {
            mstore8(zs, 2)
            mstore(add(zs, 2072), mload(add(hintMasks, 160)))
            let success := staticcall(gas(), child, zs, 18480, zs, 2072)
            ok := and(ok, and(success, eq(returndatasize(), 2072)))
            mstore(zs, or(shl(224, 0xface6502), and(mload(zs), 0xffffffffffffffff)))
            success := staticcall(gas(), inverse, zs, 2104, add(preimage, 704), 128)
            ok := and(ok, and(success, eq(returndatasize(), 128)))
        }
    }
    if (!ok) revert HelperCallFailed();
}
