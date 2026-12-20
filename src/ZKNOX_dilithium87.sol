// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_dilithium87.sol
// Description: ML-DSA-87 verifier taking the expanded public key in the calldata
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {
    MATRIX87_BLOCK_BYTES,
    MATRIX87_SEED,
    MATRIX87_SEED_SIZE,
    MATRIX87_SEED_HASH,
    MATRIX87_SIZE,
    MATRIX87_HASH
} from "./ZKNOX_matrix87.sol";
import {_forwardFused, _createKernel65, _inflate65, _imageBuffer65} from "./ZKNOX_dilithium65.sol";
import {_equalLongChallenge} from "./ZKNOX_kernels.sol";
import {HelperCallFailed} from "./ZKNOX_shake_fast.sol";
import {_sampleChallengeInPlace87} from "./ZKNOX_sample4487.sol";
import {dilithiumCore1Packed87, dilithiumCore2Packed87, KEY_BYTES87} from "./ZKNOX_dilithium87_core_packed.sol";
import {BadLength} from "./ZKNOX_dilithium_core_packed.sol";
import {FUSED87_SEED_HASH, FUSED87_PACKED, FUSED87_SIZE, FUSED87_HASH} from "./ZKNOX_fused87.sol";
import {_prepareChallenge87} from "./ZKNOX_draw4487.sol";
import {BadPubKeyBlob} from "./ZKNOX_dilithium_core_packed.sol";
import {_shake256Prefix64Compact, shake256AnyCompact, sampleInBallCompactTau} from "./ZKNOX_shake_compact.sol";
import {PubKey, Signature} from "./ZKNOX_dilithium_utils.sol";
import {ISigVerifier} from "InterfaceVerifier/IVerifier.sol";

/**
 * @title ZKNOX_dilithium87
 * @notice ML-DSA-87 (FIPS 204, category 5) with the expanded public key passed
 *         in the calldata of every verification, the form of ZKNOX_dilithium65
 *         (DECISIONS.md ADR-007, ADR-012).
 *
 *         This contract holds no state at all. `setKey` checks the length of
 *         the 67,680-byte expanded key and returns it; the caller keeps those
 *         bytes as `pk` and commits to them with keccak256, so the binding of a
 *         key to an account stays in the account. The verifier never trusts the
 *         bytes beyond their shape (_validate).
 *
 *         The key in the calldata is the only form offered: an SSTORE2 copy of
 *         the 67,680 bytes would pay 13.5M of code deposit alone today
 *         (200 gas/byte) and 103.6M once EIP-8037 prices it at 1,530 gas/byte,
 *         over at least three contracts (EIP-170) and, after EIP-8037, at least
 *         seven transactions to stay under the EIP-7825 cap of 2^24 (ADR-012).
 *
 *         Signatures come from js/mldsa87.js (or any FIPS 204 ML-DSA-87
 *         signer); its 2592-byte public key becomes `pk` through
 *         publicKeyToBlob87.
 */
contract ZKNOX_dilithium87 is ISigVerifier {
    /// @dev Bind each instance permanently to its selected SHAKE runtime.
    bytes32 internal constant F1600_CODEHASH = 0xc81c32521076a8d972e911488f29316721043e88b33e02914caae8432b89c20b;

    bytes32 private constant ROTATED_CODEHASH87 = 0x06761ae3e9735f6f5975a80c0660d47b5c924fc0a92d922c2d23d0c8c048050b;
    bytes32 private constant V8_CODEHASH87 = 0x6ddf2ced9f45c4a38cc8f93e8a7c3c013e94a45b62c2c3896c7f269bb692b7dd;
    bytes32 private constant V9_CODEHASH87 = 0xb1b189d5daa3c09b526ca35ff5d782eed073108138a0c6188a3ebb89f47b23f9;
    bytes32 private constant V10_CODEHASH87 = 0x3e87716e13b86e854910646d73f45764704a412f184c5ed1c6156da2b0cf140e;
    bytes32 private constant V11_CODEHASH87 = 0x3887c9b449193b5816638742deb138713fa49577974539fbcc9277daf9bd7722;
    bytes32 private constant V12_CODEHASH87 = 0x0ed45f823cd9a23087461dca35288173381ed0b62915045407264162a732ed72;
    bytes32 private immutable selectedHash87;

    /// @notice the bound Keccak-f[1600] helper
    address public immutable f1600Helper;

    // Constructor-created stateless code, independent of the public key.
    address private immutable matrix87;
    address private immutable forward87;

    error BadHelper();
    error InvalidSignatureLength();
    error ContextTooLong();
    error BadKeyLength();

    constructor(address helper) {
        // Check the generated sizes against EIP-170 before constructing either image.
        if (MATRIX87_SIZE > 24576 || FUSED87_SIZE > 24576) revert BadLength();
        bytes32 runtimeHash = helper.codehash;
        if (
            runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH87 && runtimeHash != V8_CODEHASH87
                && runtimeHash != V9_CODEHASH87 && runtimeHash != V10_CODEHASH87 && runtimeHash != V11_CODEHASH87
                && runtimeHash != V12_CODEHASH87
        ) {
            revert BadHelper();
        }
        selectedHash87 = runtimeHash;
        f1600Helper = helper;
        // Each kernel is constructed in scratch after all live constructor
        // allocations. Only its deployed address escapes, so reuse the arena.
        uint256 arena;
        assembly {
            arena := mload(0x40)
        }
        matrix87 = _createKernel65(_matrixImage87(), MATRIX87_HASH);
        assembly {
            mstore(0x40, arena)
        }
        forward87 =
            _createKernel65(_forwardFused(FUSED87_PACKED, FUSED87_SEED_HASH, FUSED87_SIZE, FUSED87_HASH), FUSED87_HASH);
    }

    /**
     * @notice Normalizes a public key: here the expanded key is already its own
     *         handle, so this only checks its length and gives it back.
     * @dev Nothing is written: no storage, no deposit. The caller keeps the
     *      returned bytes and passes them as `pk` to verify; binding them to an
     *      account is the caller's keccak256.
     * @param pubkey The expanded public key, 67,680 bytes
     *        (js/mldsa87.js publicKeyToBlob87).
     * @return pk The same bytes.
     */
    function setKey(bytes calldata pubkey) external pure returns (bytes memory pk) {
        if (pubkey.length != KEY_BYTES87) revert BadKeyLength();
        // Encode the single dynamic return value directly. KEY_BYTES87 is
        // word-aligned, so no additional padding is required.
        assembly ("memory-safe") {
            let ptr := mload(0x40)
            mstore(ptr, 32)
            pk := add(ptr, 32)
            mstore(pk, KEY_BYTES87)
            calldatacopy(add(ptr, 64), pubkey.offset, KEY_BYTES87)
            return(ptr, add(64, KEY_BYTES87))
        }
    }

    /**
     * @notice Verifies an ML-DSA-87 signature with context (FIPS 204 Alg. 3,
     *         M' = 0x00 || len(ctx) || ctx || M).
     * @param pk The expanded public key, 67,680 bytes.
     * @param m The message to verify.
     * @param signature The 4627-byte ML-DSA-87 signature.
     * @param ctx Optional context bytes (max length 255).
     */
    function verify(bytes calldata pk, bytes calldata m, bytes calldata signature, bytes calldata ctx)
        external
        view
        returns (bool)
    {
        uint32 errInvalidSignatureLength = uint32(InvalidSignatureLength.selector);
        assembly ("memory-safe") {
            if xor(signature.length, 4627) {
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

        bool accepted = _verifyTranscript(pk, transcript, signature, true);
        assembly ("memory-safe") {
            // BEGIN VERITY FIPSREPLY
            mstore(0, iszero(iszero(accepted)))
            return(0, 32)
            // END VERITY FIPSREPLY
        }
    }

    /**
     * @notice Verifies an ML-DSA-87 signature (EIP-style interface).
     * @dev Implements ISigVerifier. Does not support custom context.
     * @param pk The expanded public key, 67,680 bytes.
     * @param m Message hash.
     * @param signature ML-DSA-87 signature.
     * @return Selector on success, 0xFFFFFFFF on failure.
     */
    function verify(bytes calldata pk, bytes32 m, bytes calldata signature) external view returns (bytes4) {
        assembly ("memory-safe") {
            if xor(signature.length, 4627) {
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

        bool accepted = _verifyTranscript(pk, transcript, signature, true);
        uint32 selector = uint32(ISigVerifier.verify.selector);
        assembly ("memory-safe") {
            // BEGIN VERITY WALLETREPLY
            mstore(0, shl(224, xor(0xffffffff, mul(iszero(iszero(accepted)), xor(selector, 0xffffffff)))))
            return(0, 32)
            // END VERITY WALLETREPLY
        }
    }

    /**
     * @notice Splits the 4627-byte encoding into c~ (64) || z (4480) || h (83)
     *         (reference form, for the memory path below).
     */
    function _parseSignature(bytes calldata signature) internal pure returns (Signature memory) {
        return Signature({cTilde: signature[0:64], z: signature[64:4544], h: signature[4544:4627]});
    }

    /// @dev Retain the internal interface used by inheriting contracts.
    function verifyInternal(bytes calldata pk, bytes memory mPrime, bytes calldata signature)
        internal
        view
        returns (bool)
    {
        // Both external overloads already check the exact length.
        // Preserve the original minimum slice bound for inherited calls.
        assembly ("memory-safe") {
            if lt(signature.length, 4627) { revert(0, 0) }
        }
        return _verifyTranscript(pk, abi.encodePacked(bytes32(0), bytes32(0), mPrime), signature, false);
    }

    /// @dev Preserve the helper, length and header error order for both
    /// entry points. The caller has already checked the signature length.
    function _validate(bytes calldata pk) private view {
        address helper = f1600Helper;
        bytes32 pinned = selectedHash87;
        uint32 errBadHelper = uint32(BadHelper.selector);
        assembly ("memory-safe") {
            if xor(extcodehash(helper), pinned) {
                mstore(0, errBadHelper)
                revert(28, 4)
            }
        }

        if (pk.length != KEY_BYTES87) revert BadPubKeyBlob();
        uint32 errBadPubKeyBlob = uint32(BadPubKeyBlob.selector);
        assembly ("memory-safe") {
            // BEGIN VERITY REQUIREKEY
            let p := pk.offset
            let last := add(p, 33792)
            let bad := xor(calldataload(add(p, 67584)), 64)
            for {} 1 {
                p := last
            } {
                bad := or(
                    bad,
                    or(
                        or(
                            or(
                                or(
                                    or(xor(calldataload(p), 32), xor(calldataload(add(p, 1056)), 32)),
                                    or(xor(calldataload(add(p, 2112)), 32), xor(calldataload(add(p, 3168)), 32))
                                ),
                                or(
                                    or(xor(calldataload(add(p, 4224)), 32), xor(calldataload(add(p, 5280)), 32)),
                                    or(xor(calldataload(add(p, 6336)), 32), xor(calldataload(add(p, 7392)), 32))
                                )
                            ),
                            or(
                                or(
                                    or(xor(calldataload(add(p, 8448)), 32), xor(calldataload(add(p, 9504)), 32)),
                                    or(xor(calldataload(add(p, 10560)), 32), xor(calldataload(add(p, 11616)), 32))
                                ),
                                or(
                                    or(xor(calldataload(add(p, 12672)), 32), xor(calldataload(add(p, 13728)), 32)),
                                    or(xor(calldataload(add(p, 14784)), 32), xor(calldataload(add(p, 15840)), 32))
                                )
                            )
                        ),
                        or(
                            or(
                                or(
                                    or(xor(calldataload(add(p, 16896)), 32), xor(calldataload(add(p, 17952)), 32)),
                                    or(xor(calldataload(add(p, 19008)), 32), xor(calldataload(add(p, 20064)), 32))
                                ),
                                or(
                                    or(xor(calldataload(add(p, 21120)), 32), xor(calldataload(add(p, 22176)), 32)),
                                    or(xor(calldataload(add(p, 23232)), 32), xor(calldataload(add(p, 24288)), 32))
                                )
                            ),
                            or(
                                or(
                                    or(xor(calldataload(add(p, 25344)), 32), xor(calldataload(add(p, 26400)), 32)),
                                    or(xor(calldataload(add(p, 27456)), 32), xor(calldataload(add(p, 28512)), 32))
                                ),
                                or(
                                    or(xor(calldataload(add(p, 29568)), 32), xor(calldataload(add(p, 30624)), 32)),
                                    or(xor(calldataload(add(p, 31680)), 32), xor(calldataload(add(p, 32736)), 32))
                                )
                            )
                        )
                    )
                )
                if eq(p, last) {
                    break
                }
            }
            if bad {
                mstore(0, errBadPubKeyBlob)
                revert(28, 4)
            }
            // END VERITY REQUIREKEY
        }
    }

    /// @dev The first 64 transcript bytes are scratch space for tr.
    function _verifyTranscript(bytes calldata pk, bytes memory transcript, bytes calldata signature, bool keyChecked)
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
        uint256 masks;
        uint256 slot;
        bytes memory challenge;
        bool ok;
        address helper = f1600Helper;
        address fw = forward87;
        assembly ("memory-safe") {
            preimage := mload(0x40)
            zs := add(preimage, 1088)
            masks := sub(zs, 256)
            // BEGIN VERITY SIGNATURE87
            function verifyMarker(success) {
                if and(success, eq(returndatasize(), 32)) {
                    returndatacopy(0, 0, 32)
                    if eq(mload(0), 1) {
                        leave
                    }
                }
                mstore(0, 0x914d75c0)
                revert(28, 4)
            }
            function decode(first, src, kernel) -> ptr {
                calldatacopy(sub(first, 256), add(src, 4512), 115)
                {
                    let p := sub(first, 256)
                    let success := staticcall(gas(), kernel, p, 115, p, 256)
                    if iszero(and(success, eq(returndatasize(), 256))) {
                        verifyMarker(success)
                        leave
                    }
                }
                calldatacopy(add(first, 21592), src, 4544)
                {
                    let p := first
                    let success := staticcall(gas(), kernel, add(first, 21652), 644, p, 3080)
                    if iszero(and(success, eq(returndatasize(), 3080))) {
                        verifyMarker(success)
                        leave
                    }
                }
                {
                    let p := add(first, 3080)
                    let success := staticcall(gas(), kernel, add(first, 22292), 644, p, 3080)
                    if iszero(and(success, eq(returndatasize(), 3080))) {
                        verifyMarker(success)
                        leave
                    }
                }
                {
                    let p := add(first, 6160)
                    let success := staticcall(gas(), kernel, add(first, 22932), 644, p, 3080)
                    if iszero(and(success, eq(returndatasize(), 3080))) {
                        verifyMarker(success)
                        leave
                    }
                }
                {
                    let p := add(first, 9240)
                    let success := staticcall(gas(), kernel, add(first, 23572), 644, p, 3080)
                    if iszero(and(success, eq(returndatasize(), 3080))) {
                        verifyMarker(success)
                        leave
                    }
                }
                {
                    let p := add(first, 12320)
                    let success := staticcall(gas(), kernel, add(first, 24212), 644, p, 3080)
                    if iszero(and(success, eq(returndatasize(), 3080))) {
                        verifyMarker(success)
                        leave
                    }
                }
                {
                    let p := add(first, 15400)
                    let success := staticcall(gas(), kernel, add(first, 24852), 644, p, 3080)
                    if iszero(and(success, eq(returndatasize(), 3080))) {
                        verifyMarker(success)
                        leave
                    }
                }
                {
                    let p := add(first, 18480)
                    let success := staticcall(gas(), kernel, add(first, 25492), 644, p, 3080)
                    if iszero(and(success, eq(returndatasize(), 3080))) {
                        verifyMarker(success)
                        leave
                    }
                }
                mstore(64, add(first, 33088))
                mstore(add(first, 21560), 64)
                ptr := add(first, 21560)
            }
            // END VERITY SIGNATURE87
            slot := decode(zs, signature.offset, fw)
            challenge := slot
        }
        if (slot == 0) return false;
        uint256 size = _prepareChallenge87(slot, challenge, helper);
        assembly ("memory-safe") {
            ok := staticcall(gas(), fw, add(slot, 2048), size, slot, 3080)
            if iszero(and(ok, eq(returndatasize(), 3080))) {
                mstore(0, 0x914d75c0)
                revert(28, 4)
            }
        }

        _matrixRowsAt87(pk, zs, masks, matrix87, preimage);

        // Both external overloads have validated all headers. Retain the
        // slice bound for inheriting contracts calling verifyInternal.
        assembly ("memory-safe") {
            if and(iszero(keyChecked), lt(pk.length, KEY_BYTES87)) { revert(0, 0) }
            calldatacopy(add(transcript, 32), add(pk.offset, sub(KEY_BYTES87, 64)), 64)
        }
        // The helper interprets 800 input bytes as a raw permutation.
        // Fall back to the full sponge on exactly that transcript length.
        if (transcript.length == 800) {
            _shake256Prefix64Compact(transcript, helper, preimage);
        } else {
            // Write the first 64 output bytes directly in front of w1.
            assembly ("memory-safe") {
                ok := staticcall(gas(), helper, add(transcript, 32), mload(transcript), preimage, 64)
                if iszero(and(ok, eq(returndatasize(), 136))) {
                    mstore(0, 0x914d75c0)
                    revert(28, 4)
                }
            }
        }
        bool matchHash;
        assembly ("memory-safe") {
            ok := staticcall(gas(), helper, preimage, 1088, 0, 64)
            if iszero(and(ok, eq(returndatasize(), 136))) {
                mstore(0, 0x914d75c0)
                revert(28, 4)
            }
            let tail := xor(mload(32), calldataload(add(signature.offset, 32)))
            matchHash := iszero(or(xor(mload(0), calldataload(signature.offset)), tail))
        }

        return matchHash;
    }

    /**
     * @notice Core ML-DSA-87 verification (FIPS 204 Alg. 8) on a decoded key
     *         (readPubKeyCalldata87); the calldata form above is the one the
     *         entry points use.
     */
    function verifyInternal(PubKey memory pk, bytes memory mPrime, Signature memory signature)
        internal
        view
        returns (bool)
    {
        (bool ok, uint256[][] memory z, uint256[8] memory hintMasks) = dilithiumCore1Packed87(signature);
        if (!ok) {
            return false;
        }

        uint256[] memory cNtt = sampleInBallCompactTau(signature.cTilde, 60, f1600Helper);

        bytes memory wPrimeBytes = dilithiumCore2Packed87(pk, z, cNtt, hintMasks);

        bytes memory mu = shake256AnyCompact(abi.encodePacked(pk.tr, mPrime), 64, f1600Helper);
        bytes memory finalHash = shake256AnyCompact(abi.encodePacked(mu, wPrimeBytes), 64, f1600Helper);

        return _equalLongChallenge(finalHash, signature.cTilde);
    }
}

/// @dev One ignored prefix word allows right-aligned calldata loads.
/// Reuse the output slots for the 115-byte input before STATICCALL.
function _checkHintFrame87(bytes calldata frame, uint256 dst, address kernel) view returns (bool valid) {
    assembly ("memory-safe") {
        calldatacopy(dst, frame.offset, 115)
        let success := staticcall(gas(), kernel, dst, 115, dst, 256)
        valid := and(success, eq(returndatasize(), 256))
        if iszero(valid) {
            if iszero(and(success, and(eq(returndatasize(), 32), eq(mload(dst), 1)))) {
                mstore(0, 0x914d75c0) // HelperCallFailed()
                revert(28, 4)
            }
        }
    }
}

// BEGIN gen_frames4487
/// @dev The response starts after c-tilde. Its first 4 ignored input
/// bytes are taken from the end of c-tilde. A norm failure returns a
/// single word equal to one. Any other unexpected return is a helper error.
function _responses87(bytes calldata response, uint256 zs, address forward) view returns (bool ok) {
    if (response.length != 4480) revert BadLength();
    assembly ("memory-safe") {
        function verifyMarker(success, p) {
            if iszero(and(success, and(eq(returndatasize(), 32), eq(mload(p), 1)))) {
                mstore(0, 0x914d75c0) // HelperCallFailed()
                revert(28, 4)
            }
        }
        // Place the last input at its output. Earlier writes leave unread frames intact.
        function decode(first, src, kernel) -> valid {
            calldatacopy(add(first, 14640), src, 4484)
            {
                let p := first
                let success := staticcall(gas(), kernel, add(first, 14640), 644, p, 3080)
                if iszero(and(success, eq(returndatasize(), 3080))) {
                    verifyMarker(success, p)
                    leave
                }
            }
            {
                let p := add(first, 3080)
                let success := staticcall(gas(), kernel, add(first, 15280), 644, p, 3080)
                if iszero(and(success, eq(returndatasize(), 3080))) {
                    verifyMarker(success, p)
                    leave
                }
            }
            {
                let p := add(first, 6160)
                let success := staticcall(gas(), kernel, add(first, 15920), 644, p, 3080)
                if iszero(and(success, eq(returndatasize(), 3080))) {
                    verifyMarker(success, p)
                    leave
                }
            }
            {
                let p := add(first, 9240)
                let success := staticcall(gas(), kernel, add(first, 16560), 644, p, 3080)
                if iszero(and(success, eq(returndatasize(), 3080))) {
                    verifyMarker(success, p)
                    leave
                }
            }
            {
                let p := add(first, 12320)
                let success := staticcall(gas(), kernel, add(first, 17200), 644, p, 3080)
                if iszero(and(success, eq(returndatasize(), 3080))) {
                    verifyMarker(success, p)
                    leave
                }
            }
            {
                let p := add(first, 15400)
                let success := staticcall(gas(), kernel, add(first, 17840), 644, p, 3080)
                if iszero(and(success, eq(returndatasize(), 3080))) {
                    verifyMarker(success, p)
                    leave
                }
            }
            {
                let p := add(first, 18480)
                let success := staticcall(gas(), kernel, add(first, 18480), 644, p, 3080)
                if iszero(and(success, eq(returndatasize(), 3080))) {
                    verifyMarker(success, p)
                    leave
                }
            }
            valid := 1
        }
        ok := decode(zs, sub(response.offset, 4), forward)
    }
}

/// @dev The oracle supplies 4 KiB scratch slots with untransformed rows
/// in their upper halves. Compact outputs only overwrite consumed inputs.
function _matrixCore87(
    bytes calldata key,
    uint256[][] memory zp,
    uint256[8] memory hintMasks,
    address matrix,
    address forward
) view returns (bytes memory wPrimeBytes) {
    uint256 zs;
    uint256 masks;
    bool ok;
    assembly ("memory-safe") {
        masks := hintMasks
        zs := add(zp, 256)
        ok := 1
        let dst := zs
        for { let p := add(zs, 2048) } lt(p, add(zs, 32768)) { p := add(p, 4096) } {
            ok := and(ok, staticcall(gas(), forward, p, 2048, dst, 3080))
            ok := and(ok, eq(returndatasize(), 3080))
            dst := add(dst, 3080)
        }
        wPrimeBytes := add(mload(0x40), 32)
        mstore(wPrimeBytes, 1024)
        mstore(0x40, add(wPrimeBytes, 1056))
    }
    if (!ok) revert HelperCallFailed();
    uint256 out;
    assembly ("memory-safe") { out := sub(wPrimeBytes, 32) }
    _matrixRowsAt87(key, zs, masks, matrix, out);
}

/// @dev The first header in the copied key row is available for UseHint.
/// Read mask i before writing row i. Later masks are outside this write.
/// Keep the first t1 length header and refresh only the coefficients.
function _matrixRowsAt87(bytes calldata key, uint256 zs, uint256 hintMasks, address matrix, uint256 preimage) view {
    bool ok;
    assembly ("memory-safe") {
        let k := key.offset
        let base := add(zs, 24640)
        mstore(base, mload(add(hintMasks, 0)))
        calldatacopy(add(base, 32), add(k, 32), 7360)
        calldatacopy(add(base, 7392), add(k, 59136), 1056)
        ok := staticcall(gas(), matrix, zs, 33088, add(preimage, 64), 128)
        ok := and(ok, eq(returndatasize(), 128))
        mstore(base, mload(add(hintMasks, 32)))
        calldatacopy(add(base, 32), add(k, 7424), 7360)
        calldatacopy(add(base, 7424), add(k, 60224), 1024)
        ok := and(ok, staticcall(gas(), matrix, zs, 33088, add(preimage, 192), 128))
        ok := and(ok, eq(returndatasize(), 128))
        mstore(base, mload(add(hintMasks, 64)))
        calldatacopy(add(base, 32), add(k, 14816), 7360)
        calldatacopy(add(base, 7424), add(k, 61280), 1024)
        ok := and(ok, staticcall(gas(), matrix, zs, 33088, add(preimage, 320), 128))
        ok := and(ok, eq(returndatasize(), 128))
        mstore(base, mload(add(hintMasks, 96)))
        calldatacopy(add(base, 32), add(k, 22208), 7360)
        calldatacopy(add(base, 7424), add(k, 62336), 1024)
        ok := and(ok, staticcall(gas(), matrix, zs, 33088, add(preimage, 448), 128))
        ok := and(ok, eq(returndatasize(), 128))
        mstore(base, mload(add(hintMasks, 128)))
        calldatacopy(add(base, 32), add(k, 29600), 7360)
        calldatacopy(add(base, 7424), add(k, 63392), 1024)
        ok := and(ok, staticcall(gas(), matrix, zs, 33088, add(preimage, 576), 128))
        ok := and(ok, eq(returndatasize(), 128))
        mstore(base, mload(add(hintMasks, 160)))
        calldatacopy(add(base, 32), add(k, 36992), 7360)
        calldatacopy(add(base, 7424), add(k, 64448), 1024)
        ok := and(ok, staticcall(gas(), matrix, zs, 33088, add(preimage, 704), 128))
        ok := and(ok, eq(returndatasize(), 128))
        mstore(base, mload(add(hintMasks, 192)))
        calldatacopy(add(base, 32), add(k, 44384), 7360)
        calldatacopy(add(base, 7424), add(k, 65504), 1024)
        ok := and(ok, staticcall(gas(), matrix, zs, 33088, add(preimage, 832), 128))
        ok := and(ok, eq(returndatasize(), 128))
        mstore(base, mload(add(hintMasks, 224)))
        calldatacopy(add(base, 32), add(k, 51776), 7360)
        calldatacopy(add(base, 7424), add(k, 66560), 1024)
        ok := and(ok, staticcall(gas(), matrix, zs, 33088, add(preimage, 960), 128))
        ok := and(ok, eq(returndatasize(), 128))
    }
    if (!ok) revert HelperCallFailed();
}

// END gen_frames4487

// BEGIN VERITY MATRIX CONSTRUCTOR
/// @dev Rebuild the first 62 dot-product blocks using a single template.
/// The intermediate seed and the final runtime each have a pinned digest.
function _matrixImage87() pure returns (bytes memory image) {
    bytes memory packed = MATRIX87_SEED;
    // Keep the template beyond all 62 blocks until the final
    // MCOPY moves the tail down in place.
    image = _imageBuffer65(MATRIX87_BLOCK_BYTES);
    bytes memory seed = _inflate65(packed, MATRIX87_SEED_SIZE, MATRIX87_SEED_HASH);
    assembly ("memory-safe") {
        mstore(image, MATRIX87_SIZE)
        let dst := add(image, 32)
        let src := add(seed, 32)
        let directory := sub(add(src, mload(seed)), 48)
        for {
            let low := 24
        } lt(low, 256) {
            low := add(low, 32)
            directory := add(directory, 6)
        } {
            {
                let ptr := add(src, shr(240, mload(directory)))
                mstore8(add(ptr, 2), low)
                mstore8(add(ptr, 6), low)
                mstore8(add(ptr, 10), low)
                mstore8(add(ptr, 15), low)
                mstore8(add(ptr, 19), low)
                mstore8(add(ptr, 28), low)
            }
            {
                let ptr := add(src, shr(240, mload(add(directory, 2))))
                mstore8(ptr, low)
                mstore8(add(ptr, 7), low)
            }
            {
                let ptr := add(src, shr(240, mload(add(directory, 4))))
                mstore8(sub(ptr, 69), low)
                mstore8(sub(ptr, 61), low)
                mstore8(sub(ptr, 22), low)
                mstore8(sub(ptr, 17), low)
                mstore8(sub(ptr, 7), low)
                mstore8(sub(ptr, 2), low)
            }
        }
        mcopy(dst, src, 111)
        dst := add(dst, 111)
        let templatePtr := add(src, 111)
        let recordPtr := add(src, 411)
        for {
            let i := 0
        } lt(i, 62) {
            i := add(i, 2)
            dst := add(dst, 600)
            recordPtr := add(recordPtr, 37)
        } {
            {
                let w :=
                    add(
                        sub(mload(templatePtr), mul(0x1000000000003000000000000010000000000030000000000010000000, i)),
                        mul(0, and(i, 1))
                    )
                mstore(dst, w)
                mstore(add(dst, 300), add(w, 0x0fffffffffffd00000000000000fffffffffffd0000000000010000000))
            }
            {
                let w :=
                    add(
                        sub(
                            mload(add(templatePtr, 31)),
                            mul(0x3000000000001000000000003000000000001000000000003000000000, i)
                        ),
                        mul(0, and(i, 1))
                    )
                mstore(add(dst, 31), w)
                mstore(add(dst, 331), sub(w, 0x2ffffffffffff000000000002ffffffffffff000000000003000000000))
            }
            {
                let w :=
                    add(
                        sub(
                            mload(add(templatePtr, 63)),
                            mul(0x10000000000030000000000010000000000030000000000010000000000030, i)
                        ),
                        mul(0, and(i, 1))
                    )
                mstore(add(dst, 63), w)
                mstore(add(dst, 363), add(w, 0x0fffffffffffd000000000000fffffffffffd000000000000fffffffffffd0))
            }
            {
                let w :=
                    add(
                        sub(mload(add(templatePtr, 95)), mul(0x100000000000300000000000001000000000003000000000, i)),
                        mul(0, and(i, 1))
                    )
                mstore(add(dst, 95), w)
                mstore(add(dst, 395), add(w, 0x0fffffffffffd00000000000000fffffffffffd000000000))
            }
            {
                let w :=
                    add(
                        sub(
                            mload(add(templatePtr, 127)),
                            mul(0x10000000000030000000000010000000000030000000000010000000000030, i)
                        ),
                        mul(0, and(i, 1))
                    )
                mstore(add(dst, 127), w)
                mstore(add(dst, 427), add(w, 0x0fffffffffffd000000000000fffffffffffd000000000000fffffffffffd0))
            }
            {
                let w :=
                    add(
                        sub(
                            mload(add(templatePtr, 159)),
                            mul(0x100000000000300000000000100000000000300000000000100000, i)
                        ),
                        mul(0, and(i, 1))
                    )
                mstore(add(dst, 159), w)
                mstore(add(dst, 459), add(w, 0x0fffffffffffd000000000000fffffffffffd00000000000100000))
            }
            {
                let w :=
                    add(
                        sub(
                            mload(add(templatePtr, 191)),
                            mul(0x3000000000000000000000000000000000000000200000000000000000, i)
                        ),
                        mul(0, and(i, 1))
                    )
                mstore(add(dst, 191), w)
                mstore(add(dst, 491), sub(w, 0x3000000000000000000000000000000000000000200000000000000000))
            }
            {
                let w := add(sub(mload(add(templatePtr, 219)), mul(0x20000000000000, i)), mul(0, and(i, 1)))
                mstore(
                    add(dst, 219),
                    or(w, and(mload(recordPtr), 0xffffff00000000000000000000000000ffffff00000000000000000000000000))
                )
                mstore(
                    add(dst, 519),
                    or(
                        sub(w, 0x20000000000000),
                        and(
                            mload(add(recordPtr, 9)),
                            0xffffff00000000000000000000000000ffffff00000000000000000000000000
                        )
                    )
                )
            }
            {
                let w := add(sub(mload(add(templatePtr, 247)), mul(0x200000000000000000, i)), mul(0, and(i, 1)))
                mstore(
                    add(dst, 247),
                    or(
                        w,
                        and(
                            mload(add(recordPtr, 3)),
                            0xffffff00000000000000000000000000ffffff00000000000000000000000000
                        )
                    )
                )
                mstore(
                    add(dst, 547),
                    or(
                        sub(w, 0x200000000000000000),
                        and(
                            mload(add(recordPtr, 12)),
                            0xffffff00000000000000000000000000ffffff00000000000000000000000000
                        )
                    )
                )
            }
            {
                let w :=
                    add(
                        sub(
                            mload(add(templatePtr, 268)),
                            mul(0x200000000000000000000000000000000000000000000000000000002000, i)
                        ),
                        mul(0, and(i, 1))
                    )
                mstore(
                    add(dst, 268),
                    or(w, and(mload(add(recordPtr, 1)), 0xffffff00000000000000000000000000ffffff0000000000000000))
                )
                mstore(
                    add(dst, 568),
                    or(
                        or(
                            sub(w, 0x200000000000000000000000000000000000000000000000000000002000),
                            and(mload(add(recordPtr, 26)), 0xffffff000000000000000000000000000000000000000000000000)
                        ),
                        and(mload(add(recordPtr, 13)), 0xffffff0000000000000000)
                    )
                )
            }
        }
        let prefix := shr(240, mload(recordPtr))
        recordPtr := add(recordPtr, 2)
        mcopy(dst, recordPtr, prefix)
        dst := add(dst, prefix)
        recordPtr := add(recordPtr, prefix)
        for {
            let lane := 6
        } gt(lane, 0) {
            lane := sub(lane, 1)
            dst := add(dst, 314)
            recordPtr := add(recordPtr, 56)
        } {
            mcopy(dst, sub(dst, 314), 314)
            mstore8(add(dst, 11), lane)
            mstore8(add(dst, 17), lane)
            mstore8(add(dst, 45), lane)
            mstore8(add(dst, 49), lane)
            mstore8(add(dst, 55), lane)
            mstore8(add(dst, 81), lane)
            mstore8(add(dst, 87), lane)
            mstore8(add(dst, 93), lane)
            mstore8(add(dst, 195), lane)
            mstore8(add(dst, 200), lane)
            mstore8(add(dst, 219), lane)
            mstore8(add(dst, 279), lane)
            mstore8(add(dst, 284), lane)
            mstore8(add(dst, 291), lane)
            mstore8(add(dst, 299), lane)
            mstore8(add(dst, 311), lane)
            mcopy(add(dst, 2), recordPtr, 8)
            mcopy(add(dst, 25), add(recordPtr, 8), 8)
            mcopy(add(dst, 63), add(recordPtr, 16), 8)
            mcopy(add(dst, 101), add(recordPtr, 24), 8)
            mcopy(add(dst, 121), add(recordPtr, 32), 8)
            mcopy(add(dst, 143), add(recordPtr, 40), 8)
            mcopy(add(dst, 165), add(recordPtr, 48), 8)
            mcopy(add(dst, 229), add(recordPtr, 48), 8)
            mcopy(add(dst, 249), add(recordPtr, 32), 8)
        }
        let limit := sub(add(add(image, 32), mload(image)), 43)
        let rows := sub(limit, 516)
        mcopy(dst, recordPtr, sub(rows, dst))
        recordPtr := add(recordPtr, sub(rows, dst))
        let word := mload(sub(rows, 43))
        let fixedPart := shr(16, shl(16, mload(sub(rows, 11))))
        let shifts := shl(64, 0x031b0a1c061c021c021b0b1c071c031c011b0c1c081c041c)
        for {} lt(rows, limit) {
            rows := add(rows, 43)
        } {
            word := add(word, 0x08000000800000000000800000000000008000000000008000000000000000)
            mstore(rows, word)
            mstore(add(rows, 32), or(shl(240, shr(240, shifts)), fixedPart))
            shifts := shl(16, shifts)
        }
        mcopy(limit, recordPtr, 43)
    }
    if (keccak256(image) != MATRIX87_HASH) revert HelperCallFailed();
}
