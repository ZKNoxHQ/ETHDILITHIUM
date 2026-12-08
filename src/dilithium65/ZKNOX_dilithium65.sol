// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_dilithium65.sol
// Description: ML-DSA-65 verifier taking the expanded public key in the calldata
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {
    dilithiumCore1Packed65,
    dilithiumCore2Packed65,
    checkPubKeyCalldata65,
    KEY_BYTES65,
    KEY_POLYS65,
    POLY_BYTES65
} from "./ZKNOX_dilithium65_core_packed.sol";
import {dilithiumCore1DotCalldata65, dilithiumCore2DotCalldata65} from "./ZKNOX_dilithium65_core_dot.sol";
import {BadPubKeyBlob, BadKeyField, checkKeyFieldsCalldata} from "../dilithium44/ZKNOX_dilithium44_core_packed.sol";
import {shake256AnyCompact, sampleInBallCompactTau} from "../ZKNOX_shake_compact.sol";
import {PubKey, Signature} from "../ZKNOX_dilithium_utils.sol";
import {ISigVerifier} from "InterfaceVerifier/IVerifier.sol";

/**
 * @title ZKNOX_dilithium65
 * @notice ML-DSA-65 (FIPS 204, category 3) with the expanded public key passed
 *         in the calldata of every verification (DECISIONS.md ADR-007).
 *
 *         This contract holds no state at all. `setKey` validates the
 *         38,112-byte expanded key (shape, every field < q) and returns it; the
 *         caller keeps those bytes as `pk` and commits to them with keccak256,
 *         so the binding of a key to an account stays in the account.
 *
 *         WHAT A VERDICT MEANS. The key is untrusted input to this verifier and
 *         trusted input to its caller. `verify` checks the shape of `pk` and
 *         nothing else about it: not that aHat is ExpandA(rho), not that t1
 *         came from a FIPS 204 public key, not that tr is its hash. There are
 *         blobs (A = 0, t1 = 0, any tr) for which anyone produces a valid
 *         signature of any message with two hashes and no secret. A `true`
 *         verdict means "this signature matches these bytes of key"; it is a
 *         statement about a key holder only if the caller has compared
 *         keccak256(pk), of exactly these bytes, with a commitment that key
 *         holder made (DECISIONS.md ADR-016). Never accept the key from the
 *         party being verified or let it be chosen in the same call as the
 *         signature; and to tell two keys apart use the keccak256 of what
 *         `setKey` returned: `verify` does not reduce the fields modulo q, so
 *         a blob with q added to some fields is another byte string for the
 *         same key (`setKey` refuses it).
 *
 *         A verification costs about 1.55M of execution plus some 538k of
 *         calldata for the key and the signature, and there is nothing to
 *         install per key. An SSTORE2 key would cost 8.5M to deposit today and
 *         about 59.2M once EIP-8037 prices code deposit at 1,530 gas/byte, for
 *         a break-even near 17 verifications per key today and 122 after
 *         (ADR-007, test/dilithium65/dilithium65_key.t.sol).
 *
 *         The ECML-Signer Ledger app (ZKNoxHQ/ecml-signer) signs a 32-byte hash
 *         in pure mode with an empty context, which is what
 *         verify(pk, bytes32, sig) checks; its 1952-byte public key becomes `pk`
 *         through js/mldsa65.js publicKeyToBlob65 (test/ecml_signer_compat.t.sol).
 */
contract ZKNOX_dilithium65 is ISigVerifier {
    /// @notice keccak256 of the expected Keccak-f[1600] helper RUNTIME, as in
    ///         ZKNOX_dilithium44 (test/f1600_170.hex, fireblocks-labs at cca262b).
    bytes32 internal constant F1600_CODEHASH = 0x4afb4435879cdf8e50474c7aab2bc3a679caed432550ad6dba64f509309a817b;

    /// @notice the bound Keccak-f[1600] helper
    address public immutable f1600Helper;

    error BadHelper();
    error InvalidSignatureLength();
    error ContextTooLong();
    error BadKeyLength();

    constructor(address helper) {
        if (helper.codehash != F1600_CODEHASH) revert BadHelper();
        f1600Helper = helper;
    }

    /**
     * @notice Validates a public key and returns it: here the expanded key is
     *         already its own handle, so nothing is written (no storage, no
     *         deposit). The checks are the ones `verify` runs on `pk` (length,
     *         the 36 length words of 32 and tr's of 64) plus one `verify` does
     *         not run: every 32-bit field of the 36 polynomials is < q, so that
     *         the key has a single encoding and keccak256(pk) identifies it.
     * @dev Reverts BadKeyLength, BadPubKeyBlob (shape), BadKeyField (a field
     *      >= q). The caller stores keccak256 of the returned bytes and passes
     *      them unchanged as `pk` to verify. A key that did not go through this
     *      function may be refused by verify (shape) or be a non-canonical
     *      encoding of a key (fields), see the contract notice.
     * @param pubkey The expanded public key, 38,112 bytes
     *        (js/mldsa65.js publicKeyToBlob65).
     * @return pk The same bytes.
     */
    function setKey(bytes calldata pubkey) external pure returns (bytes memory pk) {
        if (pubkey.length != KEY_BYTES65) revert BadKeyLength();
        if (!checkPubKeyCalldata65(pubkey)) revert BadPubKeyBlob();
        if (!checkKeyFieldsCalldata(pubkey, KEY_POLYS65)) revert BadKeyField();
        pk = pubkey;
    }

    /**
     * @notice Verifies an ML-DSA-65 signature with context (FIPS 204 Alg. 3,
     *         M' = 0x00 || len(ctx) || ctx || M).
     * @dev Malformed inputs revert rather than return false:
     *      InvalidSignatureLength, BadPubKeyBlob (key of the wrong shape),
     *      ContextTooLong, and BadHelper / HelperCallFailed when the
     *      Keccak-f[1600] helper is not the expected code or its call fails
     *      (including out of gas: too little gas gives a revert, never a wrong
     *      verdict). A caller that must not revert on a bad signature (ERC-4337
     *      validateUserOp) wraps the call in try/catch or uses the bytes32
     *      entry below, which returns 0xFFFFFFFF in those cases.
     * @param pk The expanded public key, 38,112 bytes.
     * @param m The message to verify.
     * @param signature The 3309-byte ML-DSA-65 signature.
     * @param ctx Optional context bytes (max length 255).
     * @return True if the signature is valid, false if it is not (hint encoding,
     *         norm of z, commitment mismatch).
     */
    function verify(bytes calldata pk, bytes calldata m, bytes calldata signature, bytes calldata ctx)
        external
        view
        returns (bool)
    {
        if (signature.length != 3309) revert InvalidSignatureLength();
        if (f1600Helper.codehash != F1600_CODEHASH) revert BadHelper();

        if (!checkPubKeyCalldata65(pk)) revert BadPubKeyBlob();

        if (ctx.length > 255) revert ContextTooLong();
        bytes memory mPrime = abi.encodePacked(bytes1(0), bytes1(uint8(ctx.length)), ctx, m);

        return verifyInternal(pk, mPrime, signature);
    }

    /**
     * @notice Verifies an ML-DSA-65 signature (EIP-style interface).
     * @dev Implements ISigVerifier. Does not support custom context. Every
     *      malformed or invalid input returns 0xFFFFFFFF (wrong signature
     *      length, key of the wrong shape, invalid signature); only a problem
     *      with the Keccak-f[1600] helper reverts (BadHelper, HelperCallFailed,
     *      out of gas).
     * @param pk The expanded public key, 38,112 bytes.
     * @param m Message hash.
     * @param signature ML-DSA-65 signature.
     * @return Selector on success, 0xFFFFFFFF on failure.
     */
    function verify(bytes calldata pk, bytes32 m, bytes calldata signature) external view returns (bytes4) {
        if (signature.length != 3309) {
            return 0xFFFFFFFF;
        }
        if (f1600Helper.codehash != F1600_CODEHASH) revert BadHelper();

        if (!checkPubKeyCalldata65(pk)) {
            return 0xFFFFFFFF;
        }

        bytes memory mPrime = abi.encodePacked(bytes1(0), bytes1(0), m);

        if (verifyInternal(pk, mPrime, signature)) {
            return ISigVerifier.verify.selector;
        }
        return 0xFFFFFFFF;
    }

    /**
     * @notice Splits the 3309-byte encoding into c~ (48) || z (3200) || h (61)
     *         (reference form, for the memory path below).
     */
    function _parseSignature(bytes calldata signature) internal pure returns (Signature memory) {
        return Signature({cTilde: signature[0:48], z: signature[48:3248], h: signature[3248:3309]});
    }

    /**
     * @notice Core ML-DSA-65 verification (FIPS 204 Alg. 8) on the key and the
     *         signature left in the calldata (key shape checked by
     *         checkPubKeyCalldata65, signature length by the caller): the
     *         38,112 bytes of the key are never copied, the matvec reads A and
     *         t1 in place and tr is sliced for mu; z is decoded in place too
     *         (dilithiumCore1DotCalldata65), only c~ and h are copied. Dot
     *         kernels of DECISIONS.md ADR-013 (ZKNOX_dilithium65_core_dot.sol).
     */
    function verifyInternal(bytes calldata pk, bytes memory mPrime, bytes calldata signature)
        internal
        view
        returns (bool)
    {
        (bool ok, uint256[][] memory z, uint256[6] memory hintMasks) = dilithiumCore1DotCalldata65(signature);
        if (!ok) {
            return false;
        }

        uint256[] memory cNtt = sampleInBallCompactTau(signature[0:48], 49, f1600Helper);

        bytes memory wPrimeBytes = dilithiumCore2DotCalldata65(pk, z, cNtt, hintMasks);

        bytes memory mu = shake256AnyCompact(
            abi.encodePacked(pk[KEY_POLYS65 * POLY_BYTES65 + 32:KEY_BYTES65], mPrime), 64, f1600Helper
        );
        bytes memory finalHash = shake256AnyCompact(abi.encodePacked(mu, wPrimeBytes), 48, f1600Helper);

        return keccak256(finalHash) == keccak256(signature[0:48]);
    }

    /**
     * @notice Core ML-DSA-65 verification (FIPS 204 Alg. 8) on a decoded key
     *         (readPubKeyCalldata65); the calldata form above is the one the
     *         entry points use.
     */
    function verifyInternal(PubKey memory pk, bytes memory mPrime, Signature memory signature)
        internal
        view
        returns (bool)
    {
        (bool ok, uint256[][] memory z, uint256[6] memory hintMasks) = dilithiumCore1Packed65(signature);
        if (!ok) {
            return false;
        }

        uint256[] memory cNtt = sampleInBallCompactTau(signature.cTilde, 49, f1600Helper);

        bytes memory wPrimeBytes = dilithiumCore2Packed65(pk, z, cNtt, hintMasks);

        bytes memory mu = shake256AnyCompact(abi.encodePacked(pk.tr, mPrime), 64, f1600Helper);
        bytes memory finalHash = shake256AnyCompact(abi.encodePacked(mu, wPrimeBytes), 48, f1600Helper);

        return keccak256(finalHash) == keccak256(signature.cTilde);
    }
}
