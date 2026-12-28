// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_mldsa_wire4x.sol
// Description: compact transport of an ML-DSA public key in front of the
// ZKNOX_dilithium verifiers (DECISIONS.md ADR-019), with the SHAKE128 blocks of
// the matrix derived four at a time by a 4-way Keccak-f[1600] helper.
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {nttFwWire, _TW_WIRE} from "./ZKNOX_mldsa_wire_ntt.sol";

interface IZKNOXMLDSAHost4x {
    function f1600Helper() external view returns (address);
}

/**
 * @title ZKNOX_mldsa_wire4x
 * @notice Rebuilds the expanded public key of a ZKNOX_dilithium verifier from a
 *         shorter wire key, then calls the verifier with it. One deployment
 *         serves ML-DSA-44, ML-DSA-65 and ML-DSA-87.
 *
 *         A transaction pays its calldata at 64 gas per byte once the floor of
 *         EIP-7976 binds, and the expanded key is nine tenths of the calldata
 *         of a verification. The wire key carries the same polynomials in
 *         fewer bytes, and lets the sender choose between bytes and execution:
 *
 *           wire key = mode (1) | mask (M) | [rho (32)] | tr (64) | t1 | counts | A
 *
 *           mode  bits 6-7: 1 for ML-DSA-44, 2 for ML-DSA-65, 3 for ML-DSA-87
 *                 bit 0: t1 is the 10-bit t1 of the FIPS 204 key, 320 bytes per
 *                        polynomial, transformed here. Otherwise t1 is
 *                        NTT(t1 * 2^13) in 23-bit fields, 736 bytes.
 *                 bits 1-5: zero
 *           mask  M = ceil(k*l/8) bytes, big-endian integer, one bit per
 *                 polynomial f = i*l + j of A-hat
 *           rho   present if and only if some bit of the mask is clear
 *           t1    the k polynomials of t1, in the form the mode gives
 *           counts one byte b >= 1 per clear bit of the mask, in increasing f:
 *                 the number of SHAKE128 blocks of RejNTTPoly(rho, j, i)
 *                 (FIPS 204 Alg. 30) that polynomial f is derived from
 *           A     the polynomials of A-hat in increasing f.
 *                 Bit f set: 32 words of eight 23-bit fields, 736 bytes.
 *                 Bit f clear: the words that its b blocks do not fill. If
 *                 these blocks give n coefficients, 256 at most, words
 *                 0 .. floor(n / 8) - 1 are theirs and the others follow as
 *                 23-bit fields.
 *
 *         This is the wire key of ZKNOX_mldsa_wire with the block counts
 *         moved in front of A, so that the polynomials to derive are known
 *         before any of them is. They are taken four at a time, in increasing
 *         f: four SHAKE128 instances share one call of the 4-way helper per
 *         block. A last group of one or two polynomials uses the Keccak-f
 *         helper of the verifier, one block at a time. A key without a clear
 *         bit is the same as for ZKNOX_mldsa_wire.
 *
 *         Whatever the transport, the result is the expanded key that
 *         js/mldsa65.js publicKeyToBlob65 writes (the `pk` of the verifier),
 *         and `verify` returns its keccak256. An account that committed to the
 *         expanded key with keccak256 keeps its commitment: it compares the
 *         returned hash, and each transaction is free to choose its transport.
 *
 *         Fields are packed in big-endian groups, least significant field first:
 *           23 bits: group m of 23 bytes holds coefficients 8m .. 8m+7
 *           10 bits: group n of 5 bytes holds coefficients 4n .. 4n+3
 *
 *         This contract holds no state. It does not check that explicit fields
 *         are below q: like the verifier, it trusts a key only as far as the
 *         caller's commitment goes.
 */
contract ZKNOX_mldsa_wire4x {
    /// @notice the three verifiers; the zero address disables a level
    address public immutable verifier44;
    address public immutable verifier65;
    address public immutable verifier87;
    /// @dev their Keccak-f[1600] helpers, used here for SHAKE128
    address private immutable helper44;
    address private immutable helper65;
    address private immutable helper87;
    /// @notice the 4-way Keccak-f[1600] helper (bench/key-specific/keccak4x); zero: one block at a time
    address public immutable keccak4x;

    error BadWireKey();
    error HelperCallFailed();
    error VerifierCallFailed();

    uint256 private constant _ERR_KEY = 0xf2208b09; // BadWireKey()
    uint256 private constant _ERR_HELPER = 0x914d75c0; // HelperCallFailed()

    constructor(address v44, address v65, address v87, address k4) {
        keccak4x = k4;
        verifier44 = v44;
        verifier65 = v65;
        verifier87 = v87;
        helper44 = v44 == address(0) ? address(0) : IZKNOXMLDSAHost4x(v44).f1600Helper();
        helper65 = v65 == address(0) ? address(0) : IZKNOXMLDSAHost4x(v65).f1600Helper();
        helper87 = v87 == address(0) ? address(0) : IZKNOXMLDSAHost4x(v87).f1600Helper();
    }

    /**
     * @notice The expanded key of a wire key.
     * @return the `pk` argument of the verifier of its level
     */
    function expandKey(bytes calldata key) external view returns (bytes memory) {
        (uint256 pk, uint256 n,) = _expand(key, uint32(msg.sig), key.length);
        assembly ("memory-safe") {
            let ptr := sub(pk, 64)
            mstore(ptr, 32)
            mstore(add(ptr, 32), n)
            return(ptr, add(64, n))
        }
    }

    /**
     * @notice Checks that a wire key decodes, and gives it back.
     * @dev Same role as setKey of the verifiers: nothing is stored.
     */
    function setKey(bytes calldata key) external view returns (bytes memory) {
        _expand(key, uint32(msg.sig), key.length);
        return key;
    }

    /**
     * @notice Verifies an ML-DSA signature of a 32-byte message under a wire key.
     * @dev The selector and the first return word are those of ISigVerifier.verify.
     * @param key the wire key
     * @param hash the 32-byte message (pure ML-DSA, empty context)
     * @param signature the FIPS 204 signature
     * @return the selector of this function if the signature is valid, 0xffffffff otherwise
     * @return keccak256 of the expanded key the signature was checked against
     */
    function verify(bytes calldata key, bytes32 hash, bytes calldata signature)
        external
        view
        returns (bytes4, bytes32)
    {
        // Call frame of verify(bytes,bytes32,bytes): selector word, three head words and
        // the length of the key in front of it, length and bytes of the signature behind.
        (uint256 pk, uint256 n, address target) = _expand(key, uint32(msg.sig), signature.length);
        uint32 errVerifier = uint32(VerifierCallFailed.selector);
        assembly ("memory-safe") {
            let padded := and(add(signature.length, 31), not(31))
            let buf := sub(pk, 160)
            mstore(buf, 0x024ad318)
            mstore(add(buf, 32), 96)
            mstore(add(buf, 64), hash)
            mstore(add(buf, 96), add(128, n))
            mstore(add(buf, 128), n)
            let sig := add(pk, n)
            mstore(sig, signature.length)
            // clear the padding of the last word before the copy
            mstore(add(sig, padded), 0)
            calldatacopy(add(sig, 32), signature.offset, signature.length)
            let keyHash := keccak256(pk, n)
            let ok := staticcall(gas(), target, add(buf, 28), add(add(164, n), padded), 0, 32)
            if iszero(ok) {
                returndatacopy(0, 0, returndatasize())
                revert(0, returndatasize())
            }
            if xor(returndatasize(), 32) {
                mstore(0, errVerifier)
                revert(28, 4)
            }
            mstore(32, keyHash)
            return(0, 64)
        }
    }

    /// @dev Expanded key of `key` in fresh memory, behind 160 free bytes. For `verify`
    ///      the room of a signature of `extra` bytes follows it.
    ///      The entry point is read from `selector` and no call passes a literal: solc
    ///      would otherwise keep one specialized copy of this function per call.
    /// @return pk its first byte
    /// @return n its length
    /// @return target the verifier of its level
    function _expand(bytes calldata key, uint256 selector, uint256 extra)
        private
        view
        returns (uint256 pk, uint256 n, address target)
    {
        address[3] memory targets = [verifier44, verifier65, verifier87];
        address[3] memory helpers = [helper44, helper65, helper87];
        uint256 k;
        uint256 l;
        uint256 mode;
        uint256 helper;
        assembly ("memory-safe") {
            mode := byte(0, calldataload(key.offset))
            let level := mul(shr(6, mode), iszero(iszero(key.length)))
            mode := and(mode, 0x3f)
            switch level
            case 1 {
                k := 4
                l := 4
            }
            case 2 {
                k := 6
                l := 5
            }
            case 3 {
                k := 8
                l := 7
            }
            default {
                mstore(0, _ERR_KEY)
                revert(28, 4)
            }
            target := mload(add(targets, shl(5, sub(level, 1))))
            helper := mload(add(helpers, shl(5, sub(level, 1))))
            if or(iszero(target), gt(mode, 1)) {
                mstore(0, _ERR_KEY)
                revert(28, 4)
            }
        }
        // the constants of the transform, only for the 10-bit t1
        bytes memory table;
        if (mode != 0) table = _TW_WIRE;

        uint256 nA = k * l;
        address k4 = keccak4x;
        uint256 mask;
        uint256 src;
        assembly ("memory-safe") {
            // 4-way state and rate (1,472 bytes, then 32 free), four lane records of 256 bytes,
            // the fill counts (64), rho for the 4-way state (128), the SHAKE128 state and its
            // template, 160 free bytes, the expanded key
            let tpl := add(mload(0x40), 3520)
            pk := add(tpl, 960)
            n := add(mul(add(nA, k), 1056), 96)
            mstore(0x40, add(add(pk, n), mul(eq(selector, 0x024ad318), add(32, and(add(extra, 31), not(31))))))

            src := key.offset
            let h := shr(3, add(nA, 7))
            mask := shr(sub(256, shl(3, h)), shl(8, calldataload(src)))
            let full := sub(shl(nA, 1), 1)
            src := add(src, add(h, 1))
            if xor(mask, full) {
                // lanes 0..3 are rho, little-endian; the domain byte and the last rate byte are constant
                calldatacopy(tpl, calldatasize(), 800)
                let v := calldataload(src)
                v := or(
                    and(shl(8, v), 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00),
                    and(shr(8, v), 0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff)
                )
                v := or(
                    and(shl(16, v), 0xffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000),
                    and(shr(16, v), 0x0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff)
                )
                v := or(
                    and(shl(32, v), 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000),
                    and(shr(32, v), 0x00000000ffffffff00000000ffffffff00000000ffffffff00000000ffffffff)
                )
                mstore(tpl, shr(192, v))
                mstore(add(tpl, 32), and(shr(128, v), 0xffffffffffffffff))
                mstore(add(tpl, 64), and(shr(64, v), 0xffffffffffffffff))
                mstore(add(tpl, 96), and(v, 0xffffffffffffffff))
                mstore(add(tpl, 640), shl(63, 1))
                src := add(src, 32)
            }
            {
                let tail := add(pk, sub(n, 96))
                mstore(tail, 64)
                calldatacopy(add(tail, 32), src, 64)
                src := add(src, 64)
            }
            // The mask names polynomials of A only, and the header and t1 lie within the
            // key: nothing is computed from bytes that are not its own.
            if or(gt(mask, full), gt(add(src, mul(k, add(320, mul(iszero(mode), 416)))), add(key.offset, key.length))) {
                mstore(0, _ERR_KEY)
                revert(28, 4)
            }
        }
        if (mode != 0) {
            // The transform reads the 10-bit t1 in calldata and writes expanded words. Its
            // work area is the start of A, filled later.
            uint256 tb;
            uint256 buf;
            uint256 dst;
            assembly ("memory-safe") {
                tb := add(table, 32)
                buf := add(pk, 32)
                dst := add(pk, mul(nA, 1056))
            }
            for (uint256 i = 0; i < k; ++i) {
                assembly ("memory-safe") {
                    mstore(dst, 32)
                    dst := add(dst, 32)
                }
                nttFwWire(src, buf, tb, dst);
                assembly ("memory-safe") {
                    dst := add(dst, 1024)
                    src := add(src, 320)
                }
            }
        }
        assembly ("memory-safe") {
            function fail(code) {
                mstore(0, code)
                revert(28, 4)
            }
            // Words of eight 23-bit fields from calldata to expanded words, from `dst` up to
            // `end`. A group of 23 bytes holds eight fields; each round moves half of them
            // up: by 36, 18 and 9 bits.
            function unpack23(ptr, dst, end) -> next {
                let x
                for { let e := sub(end, 224) } lt(dst, e) {
                    dst := add(dst, 256)
                    ptr := add(ptr, 184)
                } {
                    x := shr(72, calldataload(ptr))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        dst,
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 23)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 32),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 46)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 64),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 69)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 96),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 92)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 128),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 115)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 160),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 138)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 192),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 161)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 224),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                }
                for {} lt(dst, end) {
                    dst := add(dst, 32)
                    ptr := add(ptr, 23)
                } {
                    x := shr(72, calldataload(ptr))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        dst,
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                }
                next := ptr
            }
            // The first `blocks` SHAKE128 blocks of RejNTTPoly on the state template, as
            // expanded words from `dst`. Returns the end of the last word they fill.
            // `acc` holds the accepted fields that do not fill a word yet, `s` their bits.
            function derive(st, tpl, helper_, lane4, dst, blocks) -> filled {
                mcopy(st, tpl, 800)
                mstore(add(st, 128), lane4)
                let end := add(dst, 1024)
                let acc := 0
                let s := 0
                for {} 1 {} {
                    // two statements: Yul evaluates the arguments of `and` from the right
                    let ok := staticcall(gas(), helper_, st, 800, st, 800)
                    if iszero(and(ok, eq(returndatasize(), 800))) { fail(_ERR_HELPER) }
                    // a rate block is 56 candidates of three bytes: seven groups of three lanes
                    let p := st
                    let pe := add(st, 672)
                    if and(iszero(s), gt(sub(end, dst), 224)) {
                        // No field is pending and more than seven words are free: a block
                        // without a rejection is seven words, one per group, and does not end
                        // the polynomial. They are written first and the 56 comparisons with q
                        // are read once, in bit 23 of each field of `over`. A block with a
                        // rejection is taken again by the loop below, which writes over them.
                        let x
                        let over := 0
                        x := and(
                            or(or(mload(st), shl(64, mload(add(st, 32)))), shl(128, mload(add(st, 64)))),
                            0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                        )
                        over := or(over, add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff))
                        x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                        x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                        mstore(
                            dst,
                            add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                        )
                        x := and(
                            or(or(mload(add(st, 96)), shl(64, mload(add(st, 128)))), shl(128, mload(add(st, 160)))),
                            0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                        )
                        over := or(over, add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff))
                        x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                        x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                        mstore(
                            add(dst, 32),
                            add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                        )
                        x := and(
                            or(or(mload(add(st, 192)), shl(64, mload(add(st, 224)))), shl(128, mload(add(st, 256)))),
                            0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                        )
                        over := or(over, add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff))
                        x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                        x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                        mstore(
                            add(dst, 64),
                            add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                        )
                        x := and(
                            or(or(mload(add(st, 288)), shl(64, mload(add(st, 320)))), shl(128, mload(add(st, 352)))),
                            0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                        )
                        over := or(over, add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff))
                        x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                        x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                        mstore(
                            add(dst, 96),
                            add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                        )
                        x := and(
                            or(or(mload(add(st, 384)), shl(64, mload(add(st, 416)))), shl(128, mload(add(st, 448)))),
                            0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                        )
                        over := or(over, add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff))
                        x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                        x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                        mstore(
                            add(dst, 128),
                            add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                        )
                        x := and(
                            or(or(mload(add(st, 480)), shl(64, mload(add(st, 512)))), shl(128, mload(add(st, 544)))),
                            0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                        )
                        over := or(over, add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff))
                        x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                        x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                        mstore(
                            add(dst, 160),
                            add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                        )
                        x := and(
                            or(or(mload(add(st, 576)), shl(64, mload(add(st, 608)))), shl(128, mload(add(st, 640)))),
                            0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                        )
                        over := or(over, add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff))
                        x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                        x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                        mstore(
                            add(dst, 192),
                            add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                        )
                        if iszero(and(over, 0x800000800000800000800000800000800000800000800000)) {
                            p := pe
                            dst := add(dst, 224)
                        }
                    }
                    for {} lt(p, pe) { p := add(p, 96) } {
                        let x :=
                            and(
                                or(or(mload(p), shl(64, mload(add(p, 32)))), shl(128, mload(add(p, 64)))),
                                0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                            )
                        switch and(
                            add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff),
                            0x800000800000800000800000800000800000800000800000
                        )
                        case 0 {
                            x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                            x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                            x := add(
                                x,
                                mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff)
                            )
                            mstore(dst, or(acc, shl(s, x)))
                            acc := shr(sub(256, s), x)
                            dst := add(dst, 32)
                            if eq(dst, end) {
                                filled := dst
                                leave
                            }
                        }
                        default {
                            for { let t := 0 } lt(t, 192) { t := add(t, 24) } {
                                let f := and(shr(t, x), 0x7fffff)
                                if lt(f, 8380417) {
                                    acc := or(acc, shl(s, f))
                                    s := add(s, 32)
                                    if eq(s, 256) {
                                        mstore(dst, acc)
                                        acc := 0
                                        s := 0
                                        dst := add(dst, 32)
                                        if eq(dst, end) {
                                            filled := dst
                                            leave
                                        }
                                    }
                                }
                            }
                        }
                    }
                    blocks := sub(blocks, 1)
                    if iszero(blocks) {
                        filled := dst
                        leave
                    }
                }
            }

            // One SHAKE128 block of lane `sh / 64` of the 4-way helper: the rate is at `rate`
            // in 64-bit fields. The record `r` holds the progress of its polynomial: next
            // word, end, pending fields and their bits. Same rules as `derive`.
            function parseLane(rate, sh, r) {
                let dst := mload(r)
                let end := mload(add(r, 32))
                if eq(dst, end) { leave }
                let acc := mload(add(r, 64))
                let s := mload(add(r, 96))
                let p := rate
                let pe := add(rate, 672)
                if and(iszero(s), gt(sub(end, dst), 224)) {
                    let x
                    let over := 0
                    x := and(
                        or(
                            or(
                                and(shr(sh, mload(rate)), 0xffffffffffffffff),
                                shl(64, and(shr(sh, mload(add(rate, 32))), 0xffffffffffffffff))
                            ),
                            shl(128, shr(sh, mload(add(rate, 64))))
                        ),
                        0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                    )
                    over := or(over, add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff))
                    x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                    x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                    mstore(
                        dst,
                        add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                    )
                    x := and(
                        or(
                            or(
                                and(shr(sh, mload(add(rate, 96))), 0xffffffffffffffff),
                                shl(64, and(shr(sh, mload(add(add(rate, 96), 32))), 0xffffffffffffffff))
                            ),
                            shl(128, shr(sh, mload(add(add(rate, 96), 64))))
                        ),
                        0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                    )
                    over := or(over, add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff))
                    x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                    x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                    mstore(
                        add(dst, 32),
                        add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                    )
                    x := and(
                        or(
                            or(
                                and(shr(sh, mload(add(rate, 192))), 0xffffffffffffffff),
                                shl(64, and(shr(sh, mload(add(add(rate, 192), 32))), 0xffffffffffffffff))
                            ),
                            shl(128, shr(sh, mload(add(add(rate, 192), 64))))
                        ),
                        0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                    )
                    over := or(over, add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff))
                    x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                    x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                    mstore(
                        add(dst, 64),
                        add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                    )
                    x := and(
                        or(
                            or(
                                and(shr(sh, mload(add(rate, 288))), 0xffffffffffffffff),
                                shl(64, and(shr(sh, mload(add(add(rate, 288), 32))), 0xffffffffffffffff))
                            ),
                            shl(128, shr(sh, mload(add(add(rate, 288), 64))))
                        ),
                        0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                    )
                    over := or(over, add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff))
                    x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                    x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                    mstore(
                        add(dst, 96),
                        add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                    )
                    x := and(
                        or(
                            or(
                                and(shr(sh, mload(add(rate, 384))), 0xffffffffffffffff),
                                shl(64, and(shr(sh, mload(add(add(rate, 384), 32))), 0xffffffffffffffff))
                            ),
                            shl(128, shr(sh, mload(add(add(rate, 384), 64))))
                        ),
                        0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                    )
                    over := or(over, add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff))
                    x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                    x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                    mstore(
                        add(dst, 128),
                        add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                    )
                    x := and(
                        or(
                            or(
                                and(shr(sh, mload(add(rate, 480))), 0xffffffffffffffff),
                                shl(64, and(shr(sh, mload(add(add(rate, 480), 32))), 0xffffffffffffffff))
                            ),
                            shl(128, shr(sh, mload(add(add(rate, 480), 64))))
                        ),
                        0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                    )
                    over := or(over, add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff))
                    x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                    x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                    mstore(
                        add(dst, 160),
                        add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                    )
                    x := and(
                        or(
                            or(
                                and(shr(sh, mload(add(rate, 576))), 0xffffffffffffffff),
                                shl(64, and(shr(sh, mload(add(add(rate, 576), 32))), 0xffffffffffffffff))
                            ),
                            shl(128, shr(sh, mload(add(add(rate, 576), 64))))
                        ),
                        0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                    )
                    over := or(over, add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff))
                    x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                    x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                    mstore(
                        add(dst, 192),
                        add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                    )
                    if iszero(and(over, 0x800000800000800000800000800000800000800000800000)) {
                        p := pe
                        dst := add(dst, 224)
                    }
                }
                for {} lt(p, pe) { p := add(p, 96) } {
                    let x :=
                        and(
                            or(
                                or(
                                    and(shr(sh, mload(p)), 0xffffffffffffffff),
                                    shl(64, and(shr(sh, mload(add(p, 32))), 0xffffffffffffffff))
                                ),
                                shl(128, shr(sh, mload(add(p, 64))))
                            ),
                            0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff
                        )
                    switch and(
                        add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff),
                        0x800000800000800000800000800000800000800000800000
                    )
                    case 0 {
                        x := add(x, mul(and(x, 0xffffffffffffffffffffffff000000000000000000000000), 0xffffffff))
                        x := add(x, mul(and(x, 0xffffffffffff00000000000000000000ffffffffffff000000000000), 0xffff))
                        x := add(x, mul(and(x, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff))
                        mstore(dst, or(acc, shl(s, x)))
                        acc := shr(sub(256, s), x)
                        dst := add(dst, 32)
                        if eq(dst, end) {
                            mstore(r, dst)
                            leave
                        }
                    }
                    default {
                        for { let t := 0 } lt(t, 192) { t := add(t, 24) } {
                            let f := and(shr(t, x), 0x7fffff)
                            if lt(f, 8380417) {
                                acc := or(acc, shl(s, f))
                                s := add(s, 32)
                                if eq(s, 256) {
                                    mstore(dst, acc)
                                    acc := 0
                                    s := 0
                                    dst := add(dst, 32)
                                    if eq(dst, end) {
                                        mstore(r, dst)
                                        leave
                                    }
                                }
                            }
                        }
                    }
                }
                mstore(r, dst)
                mstore(add(r, 64), acc)
                mstore(add(r, 96), s)
            }
            // bit z of a 64-bit value to bit 4z
            function spread(x) -> y {
                x := and(or(x, shl(96, x)), 0xffffffff000000000000000000000000ffffffff)
                x := and(or(x, shl(48, x)), 0xffff000000000000ffff000000000000ffff000000000000ffff)
                x := and(or(x, shl(24, x)), 0xff000000ff000000ff000000ff000000ff000000ff000000ff000000ff)
                x := and(or(x, shl(12, x)), 0xf000f000f000f000f000f000f000f000f000f000f000f000f000f000f000f)
                x := and(or(x, shl(6, x)), 0x303030303030303030303030303030303030303030303030303030303030303)
                y := and(or(x, shl(3, x)), 0x1111111111111111111111111111111111111111111111111111111111111111)
            }

            if iszero(mode) {
                let t1 := add(pk, mul(nA, 1056))
                for { let e := add(t1, mul(k, 1056)) } lt(t1, e) {} {
                    mstore(t1, 32)
                    let d := add(t1, 32)
                    t1 := add(t1, 1056)
                    src := unpack23(src, d, t1)
                }
            }
            let tpl := sub(pk, 960)
            let ptr := src
            if xor(mask, sub(shl(nA, 1), 1)) {
                let st4 := sub(tpl, 3520)
                let rec := add(st4, 1504)
                let fills := add(rec, 1024)
                let rho4 := add(fills, 64)
                // rho in the interleaved layout of the helper: bit z of state q at 4z + q
                mstore(rho4, mul(spread(mload(tpl)), 15))
                mstore(add(rho4, 32), mul(spread(mload(add(tpl, 32))), 15))
                mstore(add(rho4, 64), mul(spread(mload(add(tpl, 64))), 15))
                mstore(add(rho4, 96), mul(spread(mload(add(tpl, 96))), 15))
                // Derived polynomials, four at a time in increasing f. Their counts come first.
                let f := 0
                for {} lt(f, nA) {} {
                    let g := 0
                    let maxb := 0
                    let w4 := 0
                    for {} and(lt(f, nA), lt(g, 4)) { f := add(f, 1) } {
                        if iszero(and(shr(f, mask), 1)) {
                            let b := byte(0, calldataload(ptr))
                            if iszero(b) { fail(_ERR_KEY) }
                            ptr := add(ptr, 1)
                            let r := add(rec, shl(8, g))
                            let d := add(add(pk, mul(f, 1056)), 32)
                            mstore(r, d)
                            mstore(add(r, 32), add(d, 1024))
                            mstore(add(r, 64), 0)
                            mstore(add(r, 96), 0)
                            mstore(add(r, 128), f)
                            mstore(add(r, 160), b)
                            mstore(add(r, 192), d)
                            // seed bytes 32, 33 and 34: column, row, SHAKE domain
                            w4 := or(w4, shl(g, spread(or(or(mod(f, l), shl(8, div(f, l))), 0x1f0000))))
                            if gt(b, maxb) { maxb := b }
                            g := add(g, 1)
                        }
                    }
                    if iszero(g) { break }
                    switch or(lt(g, 3), iszero(k4))
                    case 1 {
                        for { let q := 0 } lt(q, g) { q := add(q, 1) } {
                            let r := add(rec, shl(8, q))
                            let ff := mload(add(r, 128))
                            let d := mload(add(r, 192))
                            let e :=
                                derive(
                                    sub(tpl, 800),
                                    tpl,
                                    helper,
                                    or(or(mod(ff, l), shl(8, div(ff, l))), 0x1f0000),
                                    d,
                                    mload(add(r, 160))
                                )
                            mstore8(add(fills, ff), shr(5, sub(e, d)))
                        }
                    }
                    default {
                        // rho in lanes 0..3, the seeds in lane 4, the last rate bit in lane 20
                        calldatacopy(st4, calldatasize(), 800)
                        mcopy(st4, rho4, 128)
                        mstore(add(st4, 128), w4)
                        mstore(add(st4, 640), shl(252, 15))
                        for { let step := 1 } iszero(gt(step, maxb)) { step := add(step, 1) } {
                            // the helper returns the permuted state, then the rate in 64-bit fields
                            let ok := staticcall(gas(), k4, st4, 800, st4, 1472)
                            if iszero(and(ok, eq(returndatasize(), 1472))) { fail(_ERR_HELPER) }
                            // stop once no polynomial of the group takes another block
                            let more := 0
                            for { let q := 0 } lt(q, g) { q := add(q, 1) } {
                                let r := add(rec, shl(8, q))
                                if iszero(gt(step, mload(add(r, 160)))) {
                                    parseLane(add(st4, 800), shl(6, q), r)
                                    if and(lt(step, mload(add(r, 160))), iszero(eq(mload(r), mload(add(r, 32))))) {
                                        more := 1
                                    }
                                }
                            }
                            if iszero(more) { break }
                        }
                        for { let q := 0 } lt(q, g) { q := add(q, 1) } {
                            let r := add(rec, shl(8, q))
                            mstore8(add(fills, mload(add(r, 128))), shr(5, sub(mload(r), mload(add(r, 192)))))
                        }
                    }
                }
            }
            let fills := sub(tpl, 992)
            let dst := pk
            for { let f := 0 } lt(f, nA) { f := add(f, 1) } {
                mstore(dst, 32)
                if and(shr(f, mask), 1) {
                    // 32 words of 23-bit fields, as in unpack23, without its loop
                    let x
                    x := shr(72, calldataload(ptr))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 32),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 23)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 64),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 46)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 96),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 69)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 128),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 92)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 160),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 115)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 192),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 138)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 224),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 161)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 256),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 184)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 288),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 207)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 320),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 230)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 352),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 253)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 384),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 276)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 416),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 299)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 448),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 322)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 480),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 345)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 512),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 368)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 544),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 391)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 576),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 414)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 608),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 437)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 640),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 460)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 672),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 483)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 704),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 506)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 736),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 529)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 768),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 552)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 800),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 575)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 832),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 598)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 864),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 621)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 896),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 644)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 928),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 667)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 960),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 690)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 992),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    x := shr(72, calldataload(add(ptr, 713)))
                    x := add(x, mul(and(x, 0xfffffffffffffffffffffff00000000000000000000000), 0xfffffffff))
                    x := add(x, mul(and(x, 0xfffffffffffc00000000000000000000fffffffffffc00000000000), 0x3ffff))
                    mstore(
                        add(dst, 1024),
                        add(x, mul(and(x, 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff))
                    )
                    ptr := add(ptr, 736)
                    dst := add(dst, 1056)
                    continue
                }
                // the words that its blocks did not fill
                let filled := add(add(dst, 32), shl(5, byte(0, mload(add(fills, f)))))
                dst := add(dst, 1056)
                ptr := unpack23(ptr, filled, dst)
            }
            // the key ends with its last polynomial
            if xor(ptr, add(key.offset, key.length)) { fail(_ERR_KEY) }
        }
    }
}
