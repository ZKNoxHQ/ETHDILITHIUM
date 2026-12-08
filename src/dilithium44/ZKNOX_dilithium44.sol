// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_dilithium44.sol
// Description: ML-DSA-44 verifier following the NIST specification, the
// expanded public key passed in the calldata of every verification
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {
    dilithiumCore1Packed,
    dilithiumCore2Packed,
    checkPubKeyCalldata,
    checkKeyFieldsCalldata,
    BadPubKeyBlob,
    BadKeyField,
    KEY_BYTES,
    KEY_POLYS,
    POLY_BYTES
} from "./ZKNOX_dilithium44_core_packed.sol";
import {dilithiumCore1DotCalldata, dilithiumCore2DotCalldata} from "./ZKNOX_dilithium44_core_dot.sol";
import {shake256AnyCompact, sampleInBallCompact} from "../ZKNOX_shake_compact.sol";
import {PubKey, Signature} from "../ZKNOX_dilithium_utils.sol";
import {ISigVerifier} from "InterfaceVerifier/IVerifier.sol";

/**
 * @title ZKNOX_dilithium44
 * @notice ML-DSA-44 (FIPS 204, category 2) with the expanded public key passed
 *         in the calldata of every verification, the form of ZKNOX_dilithium65
 *         (DECISIONS.md ADR-007, ADR-010).
 *
 *         This contract holds no state at all. `setKey` validates the
 *         21,216-byte expanded key (shape, every field < q) and returns it; the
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
 *         The key layout is the flat one of the ML-DSA-65 verifier: 20
 *         polynomials [32][32 words] (A[i][j] at (4i + j) * 1056, t1[i] at
 *         (16 + i) * 1056) then tr as [64][64 bytes];
 *         js/mldsa44.js (`publicKeyToBlob44`) builds it from a 1312-byte
 *         FIPS 204 public key, encodePubKeyFlat from the three arrays.
 */
contract ZKNOX_dilithium44 is ISigVerifier {
    /// @notice keccak256 of the expected Keccak-f[1600] helper RUNTIME
    ///         (test/f1600_170.hex, 21,622 bytes, fireblocks-labs/evm-ml-dsa-verifier
    ///         at commit cca262b, as in ZKNoxHQ/ETHFALCON). The binding is by code hash,
    ///         not by address: whoever deploys the verifier cannot pick what
    ///         SHAKE256 means, and the check is repeated on every verify.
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
     *         the 20 length words of 32 and tr's of 64) plus one `verify` does
     *         not run: every 32-bit field of the 20 polynomials is < q, so that
     *         the key has a single encoding and keccak256(pk) identifies it.
     * @dev Reverts BadKeyLength, BadPubKeyBlob (shape), BadKeyField (a field
     *      >= q). The caller stores keccak256 of the returned bytes and passes
     *      them unchanged as `pk` to verify. A key that did not go through this
     *      function may be refused by verify (shape) or be a non-canonical
     *      encoding of a key (fields), see the contract notice.
     * @param pubkey The expanded public key, 21,216 bytes.
     * @return pk The same bytes.
     */
    function setKey(bytes calldata pubkey) external pure returns (bytes memory pk) {
        if (pubkey.length != KEY_BYTES) revert BadKeyLength();
        if (!checkPubKeyCalldata(pubkey)) revert BadPubKeyBlob();
        if (!checkKeyFieldsCalldata(pubkey, KEY_POLYS)) revert BadKeyField();
        pk = pubkey;
    }

    /**
     * @notice Verifies an ML-DSA-44 signature with context (FIPS 204 Alg. 3,
     *         M' = 0x00 || len(ctx) || ctx || M).
     * @dev Malformed inputs revert rather than return false:
     *      InvalidSignatureLength, BadPubKeyBlob (key of the wrong shape),
     *      ContextTooLong, and BadHelper / HelperCallFailed when the
     *      Keccak-f[1600] helper is not the expected code or its call fails
     *      (including out of gas: too little gas gives a revert, never a wrong
     *      verdict). A caller that must not revert on a bad signature (ERC-4337
     *      validateUserOp) wraps the call in try/catch or uses the bytes32
     *      entry below, which returns 0xFFFFFFFF in those cases.
     * @param pk The expanded public key, 21,216 bytes.
     * @param m The message to verify.
     * @param signature The 2420-byte ML-DSA-44 signature.
     * @param ctx Optional context bytes (max length 255).
     * @return True if the signature is valid, false if it is not (hint encoding,
     *         norm of z, commitment mismatch).
     */
    function verify(bytes calldata pk, bytes calldata m, bytes calldata signature, bytes calldata ctx)
        external
        view
        returns (bool)
    {
        if (signature.length != 2420) revert InvalidSignatureLength();
        if (f1600Helper.codehash != F1600_CODEHASH) revert BadHelper();

        if (!checkPubKeyCalldata(pk)) revert BadPubKeyBlob();

        if (ctx.length > 255) revert ContextTooLong();
        bytes memory mPrime = abi.encodePacked(bytes1(0), bytes1(uint8(ctx.length)), ctx, m);

        return verifyInternal(pk, mPrime, signature);
    }

    /**
     * @notice Verifies an ML-DSA-44 signature (EIP-style interface).
     * @dev Implements ISigVerifier. Does not support custom context. Every
     *      malformed or invalid input returns 0xFFFFFFFF (wrong signature
     *      length, key of the wrong shape, invalid signature); only a problem
     *      with the Keccak-f[1600] helper reverts (BadHelper, HelperCallFailed,
     *      out of gas).
     * @param pk The expanded public key, 21,216 bytes.
     * @param m Message hash.
     * @param signature ML-DSA-44 signature.
     * @return Selector on success, 0xFFFFFFFF on failure.
     */
    function verify(bytes calldata pk, bytes32 m, bytes calldata signature) external view returns (bytes4) {
        if (signature.length != 2420) {
            return 0xFFFFFFFF;
        }
        if (f1600Helper.codehash != F1600_CODEHASH) revert BadHelper();

        if (!checkPubKeyCalldata(pk)) {
            return 0xFFFFFFFF;
        }

        bytes memory mPrime = abi.encodePacked(bytes1(0), bytes1(0), m);

        if (verifyInternal(pk, mPrime, signature)) {
            return ISigVerifier.verify.selector;
        }
        return 0xFFFFFFFF;
    }

    /**
     * @notice Splits the 2420-byte encoding into c~ (32) || z (2304) || h (84)
     *         (reference form, for the memory path below).
     */
    function _parseSignature(bytes calldata signature) internal pure returns (Signature memory) {
        return Signature({cTilde: signature[0:32], z: signature[32:2336], h: signature[2336:2420]});
    }

    /**
     * @notice Core ML-DSA-44 verification (FIPS 204 Alg. 8) on the key and the
     *         signature left in the calldata (key shape checked by
     *         checkPubKeyCalldata, signature length by the caller): the 21,216
     *         bytes of the key are never copied, the matvec reads A and t1 in
     *         place and tr is sliced for mu; z is decoded in place too
     *         (dilithiumCore1DotCalldata), only c~ and h are copied.
     */
    function verifyInternal(bytes calldata pk, bytes memory mPrime, bytes calldata signature)
        internal
        view
        returns (bool)
    {
        // FIRST CORE STEP: hint encoding validated (weight <= omega), z decoded
        // packed with its norm checked (ZKNOX_dilithium44_core_dot.sol)
        (bool ok, uint256[][] memory z, uint256[4] memory hintMasks) = dilithiumCore1DotCalldata(signature);
        if (!ok) {
            return false;
        }

        // C_NTT
        uint256[] memory cNtt = sampleInBallCompact(signature[0:32], f1600Helper);

        // SECOND CORE STEP: NTT(c), A.z - c.t1 on the packed layout from the
        // calldata key, inverse NTT, hints, w1 encoding (dot kernels, ADR-013)
        bytes memory wPrimeBytes = dilithiumCore2DotCalldata(pk, z, cNtt, hintMasks);

        // FINAL HASH: mu = SHAKE256(tr || m', 64), c~ = SHAKE256(mu || w1, 32)
        bytes memory mu =
            shake256AnyCompact(abi.encodePacked(pk[KEY_POLYS * POLY_BYTES + 32:KEY_BYTES], mPrime), 64, f1600Helper);
        bytes32 finalHash = bytes32(shake256AnyCompact(abi.encodePacked(mu, wPrimeBytes), 32, f1600Helper));

        return finalHash == bytes32(signature[0:32]);
    }

    /**
     * @notice Core ML-DSA-44 verification (FIPS 204 Alg. 8) on a decoded key
     *         (readPubKeyCalldata, reference form used by the tests); the calldata form above is the one the entry points use.
     */
    function verifyInternal(PubKey memory pk, bytes memory mPrime, Signature memory signature)
        internal
        view
        returns (bool)
    {
        (bool ok, uint256[][] memory z, uint256[4] memory hintMasks) = dilithiumCore1Packed(signature);
        if (!ok) {
            return false;
        }

        uint256[] memory cNtt = sampleInBallCompact(signature.cTilde, f1600Helper);

        bytes memory wPrimeBytes = dilithiumCore2Packed(pk, z, cNtt, hintMasks);

        bytes memory mu = shake256AnyCompact(abi.encodePacked(pk.tr, mPrime), 64, f1600Helper);
        bytes32 finalHash = bytes32(shake256AnyCompact(abi.encodePacked(mu, wPrimeBytes), 32, f1600Helper));

        return finalHash == bytes32(signature.cTilde);
    }
}
