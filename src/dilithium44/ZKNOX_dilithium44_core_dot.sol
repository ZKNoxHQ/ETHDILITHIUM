// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_dilithium44_core_dot.sol
// Description: the ML-DSA-44 verification kernels of DECISIONS.md ADR-013, same
// results as the reference forms of ZKNOX_dilithium44_core_packed.sol, which stay:
//
//   stage 1  dilithiumCore1DotCalldata   hints parsed (_parseHintBytes), z decoded
//            from the calldata without a byte reversal (_unpackZRotCalldata)
//   stage 2  dilithiumCore2DotCalldata
//     table  : _tablesDot                             one copy per verification
//     zHat_j : nttFwMontPackedDotTb(z_j)              canonical lanes, lane split
//     cHat   : nttFwMontPackedDotTb(c)
//     w_i    : _matvecRowDotCalldata(row i), then nttInvPhaseTailTb
//     w1     : writePhaseHint44 on the fractional inverse output
//
// The in-word layers of both transforms are dot products
// (ZKNOX_NTT_dilithium_dot.sol); the matvec kernels below are generated
// (tools/gen/gen_core_dot.py).
pragma solidity ^0.8.25;

import {phaseHintBuffer, writePhaseHint44} from "../ZKNOX_dilithium_phase_hint.sol";
import {nttFwMontPackedDotTb, nttInvPhaseTailTb, _tablesDot} from "../ZKNOX_NTT_dilithium_dot.sol";
import {
    _parseHintBytes,
    BadLength,
    POLY_BYTES,
    _M18X4,
    _B24,
    _ZLO,
    _ZHI,
    _ZQG1,
    _RG2M1,
    _W1MA,
    _W1MB,
    _W1KA,
    _W1KB,
    _TOP48,
    _SPREADH,
    _R1
} from "./ZKNOX_dilithium44_core_packed.sol";

// dot matvec kernels: even / odd key fields, the wanted lanes of the even
// accumulator, the offsets (q * 2^23 on the wanted lanes, 2^48 on the cross
// lanes), the bias of the difference branch (q * 2^26 on both 128-bit lanes),
// the two masked constants of an inverse table word (fields at bits 23, 160
// and 46, 192), q at the cut of the positional mulmods, the high 128-bit lane
uint256 constant _DME = 0xffffffff00000000ffffffff;
uint256 constant _DMO = 0xffffffff00000000ffffffff00000000;
uint256 constant _DLN02 = 0xffffffffffffffff0000000000000000ffffffffffffffff;
uint256 constant _DOFFE = 0x000000000000000000003ff000800000000100000000000000003ff000800000;
uint256 constant _DOFFO = 0x0000000000003ff000800000000100000000000000003ff00080000000000000;
uint256 constant _DBIAS = 0x00000000000000000001ff800400000000000000000000000001ff8004000000;
uint256 constant _DMB = 0x0000000000000000007fffff00000000000000000000000000003fffff800000;
uint256 constant _DMC = 0x00000000007fffff0000000000000000000000000000001fffffc00000000000;
uint256 constant _DQ128 = 0x7fe00100000000000000000000000000000000;
uint256 constant _DHI = 0xffffffffffffffffffffffffffffffff00000000000000000000000000000000;

/// @dev Row i of A.z - c.t1 followed by the in-word pass of the inverse
///      transform, on the key left in the calldata: acc = the packed words the
///      rest of the inverse transform (nttInvMontPackedTailTb) starts from,
///      canonical lanes, the same values as _matvecRowInvCCalldata.
///      Products: as in _matvecRowSplit, two per multiply, on the lane split
///      of nttFwMontPackedDotTb: even word c0 | c2' << 64, odd word
///      c1 | c3' << 64, CANONICAL lanes, c2' = 2^-128 c2 and c3' = 2^-128 c3
///      modulo q. Against the key word masked to its even fields (f0 at 0,
///      f2 at 64) the even word gives c0 f0 at 0 and c2' f2 at 128, against
///      the odd fields (f1 at 32, f3 at 96) the odd word gives c1 f1 at 32 and
///      c3' f3 at 160; the cross products fall at 64 and at 96. Lanes < q and
///      fields < q: a product is < 2^46, four of them plus q * 2^23 minus one
///      stay in [0, 2^49), the cross lanes (eight products plus 2^48 minus
///      two) under 2^50, so nothing borrows or carries.
///      In-word pass: the four raw lanes of an output word are the even
///      accumulator (x0 at 0, x2' at 128) and the odd one shifted by 32 (x1
///      at 0, x3' at 128), x2' = 2^-128 x2 and x3' = 2^-128 x3 modulo q;
///      their sum s and their difference dd (bias q * 2^26) carry
///      [x0 + x1, x2' + x3'] and [x0 - x1, x2' - x3'] on two 128-bit lanes,
///      each lane in [0, 2^50). The outputs of the two inverse layers,
///        y0 = (x0 + x1) + (x2 + x3)           y2 = a' ((x0 + x1) - (x2 + x3))
///        y1 = b' (x0 - x1) + c' (x2 - x3)     y3 = a'b' (x0 - x1) - a'c' (x2 - x3),
///      are
///        y0 = mod(s, q): the high lane weighs 2^128 * 2^-128 = 1;
///        y1, y2, y3 = one positional mulmod each. For x = lo + 2^128 hi'
///          and T = Tlo + 2^128 Thi, x T = lo Tlo + 2^128 H with
///          H = lo Thi + hi' Tlo + 2^128 hi' Thi and lo Tlo < 2^50 * 2^69,
///          so mulmod(x, T, q << 128) = lo Tlo + 2^128 (H mod q) and
///          H = Thi lo + (Tlo + 2^128 Thi) 2^-128 hi (mod q): bits 128 and up
///          are the canonical output, bits 0 .. 118 a remainder that is
///          masked or shifted out.
///      The three T of a word are one table word (_TW_DOT, inv_word in
///      tools/gen/gen_ntt_dot.py): y1 takes it whole, y2 and y3 two masked
///      fields each.
/// @param aRowCd calldata offset of the first word of A[i][0]
/// @param zs the lane split, 5 x 128 words, cHat last
/// @param t1Cd calldata offset of the first word of t1[i]
/// @param acc the 64-word destination
/// @param td the inverse in-word constants (_tablesDot: its inverse pointer plus 256)
function _matvecRowDotCalldata(uint256 aRowCd, uint256 zs, uint256 t1Cd, uint256[] memory acc, uint256 td) pure {
    assembly ("memory-safe") {
        let pa := aRowCd
        let dt := sub(t1Cd, aRowCd)
        let pz := zs
        let pd := add(acc, 32)
        let tq := td
        for { let end := add(pd, 0x800) } lt(pd, end) {} {
            {
                let a := calldataload(pa)
                let el := mul(mload(pz), and(a, _DME))
                let ol := mul(mload(add(pz, 0x20)), and(a, _DMO))
                a := shr(128, a)
                let eh := mul(mload(add(pz, 0x40)), and(a, _DME))
                let oh := mul(mload(add(pz, 0x60)), and(a, _DMO))
                a := calldataload(add(pa, 1056))
                el := add(el, mul(mload(add(pz, 0x1000)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x1020)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x1040)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x1060)), and(a, _DMO)))
                a := calldataload(add(pa, 2112))
                el := add(el, mul(mload(add(pz, 0x2000)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x2020)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x2040)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x2060)), and(a, _DMO)))
                a := calldataload(add(pa, 3168))
                el := add(el, mul(mload(add(pz, 0x3000)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x3020)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x3040)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x3060)), and(a, _DMO)))
                a := calldataload(add(pa, dt))
                el := sub(add(el, _DOFFE), mul(mload(add(pz, 0x4000)), and(a, _DME)))
                ol := sub(add(ol, _DOFFO), mul(mload(add(pz, 0x4020)), and(a, _DMO)))
                a := shr(128, a)
                eh := sub(add(eh, _DOFFE), mul(mload(add(pz, 0x4040)), and(a, _DME)))
                oh := sub(add(oh, _DOFFO), mul(mload(add(pz, 0x4060)), and(a, _DMO)))
                {
                    let e := and(el, _DLN02)
                    let o := and(shr(32, ol), _DLN02)
                    let s := add(e, o)
                    e := sub(add(e, _DBIAS), o)
                    let P := mload(tq)
                    mstore(
                        pd,
                        or(
                            or(mod(s, 8380417), and(mulmod(s, and(P, _DMB), _DQ128), _DHI)),
                            shl(64, or(shr(128, mulmod(e, P, _DQ128)), and(mulmod(e, and(P, _DMC), _DQ128), _DHI)))
                        )
                    )
                }
                {
                    let e := and(eh, _DLN02)
                    let o := and(shr(32, oh), _DLN02)
                    let s := add(e, o)
                    e := sub(add(e, _DBIAS), o)
                    let P := mload(add(tq, 0x20))
                    mstore(
                        add(pd, 0x20),
                        or(
                            or(mod(s, 8380417), and(mulmod(s, and(P, _DMB), _DQ128), _DHI)),
                            shl(64, or(shr(128, mulmod(e, P, _DQ128)), and(mulmod(e, and(P, _DMC), _DQ128), _DHI)))
                        )
                    )
                }
            }
            {
                let a := calldataload(add(pa, 32))
                let el := mul(mload(add(pz, 0x80)), and(a, _DME))
                let ol := mul(mload(add(pz, 0xa0)), and(a, _DMO))
                a := shr(128, a)
                let eh := mul(mload(add(pz, 0xc0)), and(a, _DME))
                let oh := mul(mload(add(pz, 0xe0)), and(a, _DMO))
                a := calldataload(add(pa, 1088))
                el := add(el, mul(mload(add(pz, 0x1080)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x10a0)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x10c0)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x10e0)), and(a, _DMO)))
                a := calldataload(add(pa, 2144))
                el := add(el, mul(mload(add(pz, 0x2080)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x20a0)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x20c0)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x20e0)), and(a, _DMO)))
                a := calldataload(add(pa, 3200))
                el := add(el, mul(mload(add(pz, 0x3080)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x30a0)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x30c0)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x30e0)), and(a, _DMO)))
                a := calldataload(add(add(pa, dt), 32))
                el := sub(add(el, _DOFFE), mul(mload(add(pz, 0x4080)), and(a, _DME)))
                ol := sub(add(ol, _DOFFO), mul(mload(add(pz, 0x40a0)), and(a, _DMO)))
                a := shr(128, a)
                eh := sub(add(eh, _DOFFE), mul(mload(add(pz, 0x40c0)), and(a, _DME)))
                oh := sub(add(oh, _DOFFO), mul(mload(add(pz, 0x40e0)), and(a, _DMO)))
                {
                    let e := and(el, _DLN02)
                    let o := and(shr(32, ol), _DLN02)
                    let s := add(e, o)
                    e := sub(add(e, _DBIAS), o)
                    let P := mload(add(tq, 0x40))
                    mstore(
                        add(pd, 0x40),
                        or(
                            or(mod(s, 8380417), and(mulmod(s, and(P, _DMB), _DQ128), _DHI)),
                            shl(64, or(shr(128, mulmod(e, P, _DQ128)), and(mulmod(e, and(P, _DMC), _DQ128), _DHI)))
                        )
                    )
                }
                {
                    let e := and(eh, _DLN02)
                    let o := and(shr(32, oh), _DLN02)
                    let s := add(e, o)
                    e := sub(add(e, _DBIAS), o)
                    let P := mload(add(tq, 0x60))
                    mstore(
                        add(pd, 0x60),
                        or(
                            or(mod(s, 8380417), and(mulmod(s, and(P, _DMB), _DQ128), _DHI)),
                            shl(64, or(shr(128, mulmod(e, P, _DQ128)), and(mulmod(e, and(P, _DMC), _DQ128), _DHI)))
                        )
                    )
                }
            }
            pa := add(pa, 64)
            pz := add(pz, 256)
            pd := add(pd, 128)
            tq := add(tq, 0x80)
        }
    }
}

// _unpackZRotCalldata constants. The 18 bytes of two groups of four 18-bit
// fields are read as one word and their bytes swapped in pairs (one stage of a
// byte reversal), which makes the stream a sequence of little-endian 16-bit
// chunks; a field is then two pieces of chunks, and a piece goes to its place
// in its lane by a rotation, i.e. a multiplication by a power of two modulo
// 2^256 - 1. Pieces whose copies do not collide share a multiplication: three
// for the first group (masks _ZR1x, multipliers _ZK1x, one mask _M18X4 on the
// sum), two for the second (each product masked to its own pieces, _ZT2x).
// Checked by tools/gen/model_ntt_dot.py (no carry reaches a kept bit,
// every input bit lands where BitUnpack puts it).
uint256 constant _ZR1A = 0xffff00000000ffc0000000000000000000000000000000000000000000000000;
uint256 constant _ZK1A = 0x0400000000000000000000000000000000000000000000000000000000010000;
uint256 constant _ZR1B = 0x0000ffff0000003f000000000000000000000000000000000000000000000000;
uint256 constant _ZK1B = 0x0000000000001000000000000000000000000000400000000001000000000000;
uint256 constant _ZR1C = 0x00000000ffff000000ff00000000000000000000000000000000000000000000;
uint256 constant _ZK1C = 0x0000000000000000000010000000000040000000000000000000000004000000;
uint256 constant _ZR2A = 0x0000000000000000ff00fc00f000c00000000000000000000000000000000000;
uint256 constant _ZK2A = 0x0000001000000000000000000040000000000000000001000004000000000000;
uint256 constant _ZT2A = 0x0000000000000003000000000000000f000000000000003f00000000000000ff;
uint256 constant _ZR2B = 0x0000000000000000000003ff0fff3fffffff0000000000000000000000000000;
uint256 constant _ZK2B = 0x0000000000000000004000000000000000000100000400000000000000000010;
uint256 constant _ZT2B = 0x000000000003fffc000000000003fff0000000000003ffc0000000000003ff00;
// useHintFrac constants: ceil(2^48 / (q - 1)), 48 bits per lane, 86 gamma2 per lane
uint256 constant _FRM = 0x2008021;
uint256 constant _F48X4 = 0x0000ffffffffffff0000ffffffffffff0000ffffffffffff0000ffffffffffff;
uint256 constant _R86G2 = 0x00000000007cf80000000000007cf80000000000007cf80000000000007cf800;

/// @dev _unpackZPackedLazyCalldata (ZKNOX_dilithium44_core_packed.sol) without
///      the byte reversal of the 32-byte word: same four packed polynomials,
///      lazy lanes q + gamma1 - f in (0, 2q), same strict norm check
///      (f in [79, 262065] on every coefficient). One swap of the bytes in
///      pairs, then five rotations by multiplication modulo 2^256 - 1 for the
///      eight fields (see the constants above).
function _unpackZRotCalldata(bytes calldata zBytes) pure returns (uint256[][] memory zp, bool normOk) {
    if (zBytes.length != 2304) revert BadLength();
    zp = new uint256[][](4);
    for (uint256 i = 0; i < 4; i++) {
        zp[i] = new uint256[](64);
    }
    uint256 good;
    assembly ("memory-safe") {
        good := not(0)
        let src := zBytes.offset
        for { let i := 0 } lt(i, 4) { i := add(i, 1) } {
            let dst := add(mload(add(zp, add(32, shl(5, i)))), 32)
            // 32 pairs of groups per polynomial: 18 bytes read as one word (the
            // last read runs 14 bytes past the region, only the top 18 are used)
            for { let e := add(dst, 0x800) } lt(dst, e) { dst := add(dst, 64) } {
                let w := calldataload(src)
                src := add(src, 18)
                // bytes swapped in pairs; an add, not an or (the halves are disjoint):
                // the optimizer would distribute the five masks below over an or
                // and compute three operations per mask instead of one
                w := add(
                    shr(8, and(w, 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00)),
                    shl(8, and(w, 0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff))
                )
                let V :=
                    and(
                        or(
                            or(mulmod(and(w, _ZR1A), _ZK1A, not(0)), mulmod(and(w, _ZR1B), _ZK1B, not(0))),
                            mulmod(and(w, _ZR1C), _ZK1C, not(0))
                        ),
                        _M18X4
                    )
                // z = q + gamma1 - f, lazy (in (0, 2q))
                mstore(dst, sub(_ZQG1, V))
                let V2 :=
                    or(
                        and(mulmod(and(w, _ZR2A), _ZK2A, not(0)), _ZT2A),
                        and(mulmod(and(w, _ZR2B), _ZK2B, not(0)), _ZT2B)
                    )
                mstore(add(dst, 32), sub(_ZQG1, V2))
                // f >= 79 and f <= 262065 on the eight fields at once: the 18-bit fields
                // of the second word go to the upper halves of the lanes of the first
                // (eight 32-bit lanes, a field plus 2^24 - lo or 2^24 + hi minus a field
                // staying inside 25 bits), and bit 24 of each lane of both
                // (f + 2^24 - lo) and (2^24 + hi - f) stays set; the lanes' bits 24 are
                // checked once at the end
                V := or(V, shl(32, V2))
                good := and(good, and(add(V, or(_ZLO, shl(32, _ZLO))), sub(or(_ZHI, shl(32, _ZHI)), V)))
            }
        }
    }
    normOk = (good & (_B24 | (_B24 << 32))) == (_B24 | (_B24 << 32));
}

/// @notice First stage of the verification on the signature left in the
///         calldata, the form of dilithiumCore1PackedCalldata with the z
///         decoder above: hint encoding validated (weight <= omega) and
///         turned into four masks, z decoded packed (lazy lanes) with its norm
///         checked; false means reject.
/// @param signature the 2420-byte signature, c~ (32) || z (2304) || h (84)
function dilithiumCore1DotCalldata(bytes calldata signature)
    pure
    returns (bool ok, uint256[][] memory zp, uint256[4] memory hintMasks)
{
    (bool hOk, uint256 normH, uint256[4] memory masks) = _parseHintBytes(signature[2336:2420]);
    if (!hOk || normH > 80) return (false, zp, masks);
    bool normOk;
    (zp, normOk) = _unpackZRotCalldata(signature[32:2336]);
    ok = normOk;
    hintMasks = masks;
}

/// @notice w1Encode(UseHint(h, w)), FIPS 204, ML-DSA-44: the 768 bytes of
///         useHintPacked (ZKNOX_dilithium44_core_packed.sol), with HighBits read
///         off a fixed-point fraction. For y = r + gamma2 - 1,
///             F = (y * ceil(2^48 / (q - 1))) mod 2^48
///         is the fractional part of y / (q - 1) on 48 bits, q - 1 being
///         88 gamma2; then G = 44 F has
///             G >> 48 = floor(y / 2 gamma2) mod 44 = HighBits(r)
///         (the wrap of the last half-interval to 0 included), and bit 47 of
///         G set iff the centered remainder r0 is > 0. On a hinted lane,
///         UseHint is HighBits of the same y moved by +2 gamma2 (r0 > 0) or
///         -2 gamma2 = +86 gamma2 modulo 88 gamma2. Exact for every r < q and
///         both hint values (checked exhaustively,
///         tools/gen/model_ntt_dot.py); products < 2^54 per lane.
///         Six operations per word against nine, no separate 44 -> 0 step.
///         The 6-bit packing is that of useHintPacked.
/// @param masks hint masks, bit j of masks[i] = h[i][j]
/// @param w 4 packed polynomials, canonical lanes
function useHintFrac(uint256[4] memory masks, uint256[][] memory w) pure returns (bytes memory hint) {
    // 768 bytes of output; each pair of words' six bytes are written by one
    // 32-byte store whose 26 trailing zero bytes are overwritten by the next
    // pairs, so the buffer carries 32 spare bytes and is trimmed
    hint = new bytes(800);
    assembly ("memory-safe") {
        mstore(hint, 768)
    }
    for (uint256 i = 0; i < 4; i++) {
        uint256[] memory wi = w[i];
        if (wi.length != 64) revert BadLength();
        uint256 hm = masks[i];
        assembly ("memory-safe") {
            // UseHint on the hinted lanes of one word (at most 80 of the 1,024
            // coefficients carry a hint, so it runs only for the words that need it)
            function adj(r, hb) -> U {
                let Y := add(r, _RG2M1)
                // 1 on the hinted lanes
                hb := and(mul(hb, _SPREADH), _R1)
                // + 86 gamma2, + 4 gamma2 more where r0 > 0 (bit 47 of G)
                Y := add(Y, add(mul(hb, 8189952), mul(and(hb, shr(47, mul(and(mul(Y, _FRM), _F48X4), 44))), 380928)))
                U := shr(48, mul(and(mul(Y, _FRM), _F48X4), 44))
            }
            let p := add(wi, 32)
            let o := add(add(hint, 32), mul(i, 192))
            for { let pe := add(p, 0x800) } lt(p, pe) { p := add(p, 64) } {
                let r0 := mload(p)
                let r1 := mload(add(p, 32))
                // HighBits (44 -> 0 included) in bits 0..5 of each lane; bits 16..63
                // hold the low bits of the next lane's G, which the packing masks drop
                let T0 := shr(48, mul(and(mul(add(r0, _RG2M1), _FRM), _F48X4), 44))
                let T1 := shr(48, mul(and(mul(add(r1, _RG2M1), _FRM), _F48X4), 44))
                // hint bits of the eight coefficients (the mask is consumed 8 bits per
                // pair); only the words that carry one are adjusted
                if and(hm, 255) {
                    if and(hm, 15) { T0 := adj(r0, and(hm, 15)) }
                    if and(hm, 240) { T1 := adj(r1, and(shr(4, hm), 15)) }
                }
                hm := shr(8, hm)
                // the eight 6-bit values to six bytes at the top of the word
                mstore(
                    o,
                    and(
                        or(
                            or(mul(and(T0, _W1MA), _W1KA), mul(and(T0, _W1MB), _W1KB)),
                            or(mul(and(T1, _W1MA), shr(24, _W1KA)), mul(and(T1, _W1MB), shr(24, _W1KB)))
                        ),
                        _TOP48
                    )
                )
                o := add(o, 6)
            }
        }
    }
}

/// @notice dilithiumCore2Calldata with the dot kernels: w1 bytes of
///         UseHint(h, A.z - c.t1) from the expanded public key left in the
///         calldata (checkPubKeyCalldata first).
/// @param key the expanded public key (KEY_BYTES bytes, shape checked by the caller)
/// @param zp response vector, PACKED with lanes < 2q; used as scratch
/// @param c challenge polynomial, PACKED canonical; used as scratch likewise
/// @param hintMasks the four hint masks (_parseHintBytes)
function dilithiumCore2DotCalldata(
    bytes calldata key,
    uint256[][] memory zp,
    uint256[] memory c,
    uint256[4] memory hintMasks
) pure returns (bytes memory wPrimeBytes) {
    (uint256 tb, uint256 ti) = _tablesDot();
    if (c.length != 64 || zp.length != 4) revert BadLength();
    // the five forward transforms write the lane split (5 x 128 words, cHat last)
    uint256 zs;
    assembly ("memory-safe") {
        zs := mload(0x40)
        mstore(0x40, add(zs, 0x5000))
    }
    for (uint256 j = 0; j < 4; j++) {
        if (zp[j].length != 64) revert BadLength();
        nttFwMontPackedDotTb(zp[j], tb, zs + (j << 12));
    }
    nttFwMontPackedDotTb(c, tb, zs + 0x4000);
    // the rows land in arrays that are dead since the split: the first three
    // in zp[0..2], the last one in c. The last row is written out after the
    // loop on purpose: with two call sites the three row kernels stay
    // functions of their own instead of being inlined into the verifier
    // (solc inlines a function called once). Inlined, they share the frame
    // of the entry point and the IR pipeline moves loop pointers of the
    // kernels to memory to stay within 16 stack slots, a different set at
    // every change of the surrounding code (measured: 4 k to 16 k gas per
    // verification on such accesses); out of line each kernel keeps its
    // pointers on the stack. `i` is not a literal at the second site so that
    // the kernels are not specialized, hence duplicated, for it.
    wPrimeBytes = phaseHintBuffer(768);
    uint256 aRow;
    uint256 t1;
    assembly ("memory-safe") {
        aRow := add(key.offset, 32)
        t1 := add(key.offset, add(mul(16, POLY_BYTES), 32))
    }
    uint256 i = 0;
    for (; i < 3; i++) {
        uint256[] memory row = zp[i];
        _matvecRowDotCalldata(aRow, zs, t1, row, ti + 256);
        nttInvPhaseTailTb(row, ti);
        writePhaseHint44(hintMasks[i], row, wPrimeBytes, i);
        unchecked {
            aRow += 4 * POLY_BYTES;
            t1 += POLY_BYTES;
        }
    }
    _matvecRowDotCalldata(aRow, zs, t1, c, ti + 256);
    nttInvPhaseTailTb(c, ti);
    writePhaseHint44(hintMasks[i], c, wPrimeBytes, i);
}
