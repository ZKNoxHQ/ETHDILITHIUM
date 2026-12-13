// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_dilithium65_core_dot.sol
// Description: the ML-DSA-65 verification kernels of DECISIONS.md ADR-013, same
// results as the reference forms of ZKNOX_dilithium65_core_packed.sol, which
// stay:
//
//   stage 1  dilithiumCore1DotCalldata65   hints parsed (_parseHintBytes65), z
//            decoded from the calldata without a byte reversal
//            (_unpackZRotCalldata65)
//   stage 2  dilithiumCore2DotCalldata65
//     table  : _tablesDot                             one copy per verification
//     zHat_j : nttFwMontPackedDotTb(z_j)              canonical lanes, lane split
//     cHat   : nttFwMontPackedDotTb(c)
//     w_i    : _matvecRowDotCalldata65(row i), then nttInvPhaseTailTb
//     w1     : writePhaseHint16 on the fractional inverse output
//
// The transforms and their table are those of ML-DSA-44
// (ZKNOX_NTT_dilithium_dot.sol), the constants of the matvec kernel too
// (ZKNOX_dilithium_core_dot.sol); the kernel below is generated
// (pythonref/ntt_mont/gen_core_dot.py 65).
pragma solidity ^0.8.25;

import {phaseHintBuffer, writePhaseHint16} from "./ZKNOX_dilithium_phase_hint.sol";
import {nttFwMontPackedDotTb, nttInvPhaseTailTb, _tablesDot} from "./ZKNOX_NTT_dilithium_dot.sol";
import {BadLength} from "./ZKNOX_dilithium_core_packed.sol";
import {_DME, _DMO, _DLN02, _DOFFE, _DOFFO, _DBIAS, _DT0, _DMP} from "./ZKNOX_dilithium_core_dot.sol";
import {_parseHintBytes65, POLY_BYTES65, _ZQG1_65} from "./ZKNOX_dilithium65_core_packed.sol";

/// @dev _matvecRowDotCalldata (ZKNOX_dilithium_core_dot.sol) for the five
///      columns of ML-DSA-65: row i of A.z - c.t1 followed by the in-word pass
///      of the inverse transform, on the key left in the calldata; acc = the
///      packed words nttInvMontPackedTailTb starts from, canonical lanes, the
///      same values as _matvecRowInvCCalldata65. Same lane split, same
///      constants. Bounds with five columns: a wanted lane holds five products
///      plus q * 2^23 minus one, in [0, 5 (q - 1)^2 + q * 2^23] below q * 2^26;
///      a cross lane ten products plus 2^48 minus two, below 2^50; sums and
///      biased differences of two raw lanes stay below 2^51 and their
///      two-term products with fields < q below 2^75.
/// @param aRowCd calldata offset of the first word of A[i][0]
/// @param zs the lane split, 6 x 128 words, cHat last
/// @param t1Cd calldata offset of the first word of t1[i]
/// @param acc the 64-word destination
/// @param td the inverse in-word constants (_tablesDot: its inverse pointer plus 256)
function _matvecRowDotCalldata65(uint256 aRowCd, uint256 zs, uint256 t1Cd, uint256[] memory acc, uint256 td) pure {
    assembly ("memory-safe") {
        let pa := aRowCd
        let dt := sub(t1Cd, aRowCd)
        let pz := zs
        let pd := add(acc, 32)
        let tq := td
        for { let end := add(pd, 0x800) } lt(pd, end) {} {
            let P1 := mload(tq)
            let P2 := mload(add(tq, 0x20))
            let P3 := mload(add(tq, 0x40))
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
                a := calldataload(add(pa, 4224))
                el := add(el, mul(mload(add(pz, 0x4000)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x4020)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x4040)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x4060)), and(a, _DMO)))
                a := calldataload(add(pa, dt))
                el := sub(add(el, _DOFFE), mul(mload(add(pz, 0x5000)), and(a, _DME)))
                ol := sub(add(ol, _DOFFO), mul(mload(add(pz, 0x5020)), and(a, _DMO)))
                a := shr(128, a)
                eh := sub(add(eh, _DOFFE), mul(mload(add(pz, 0x5040)), and(a, _DME)))
                oh := sub(add(oh, _DOFFO), mul(mload(add(pz, 0x5060)), and(a, _DMO)))
                {
                    let e := and(el, _DLN02)
                    let o := and(shr(32, ol), _DLN02)
                    let s := add(e, o)
                    e := sub(add(e, _DBIAS), o)
                    mstore(
                        pd,
                        or(
                            or(
                                mod(shr(128, mul(s, _DT0)), 8380417),
                                shl(64, mod(shr(128, mul(e, and(P1, _DMP))), 8380417))
                            ),
                            or(
                                shl(128, mod(shr(128, mul(s, and(P2, _DMP))), 8380417)),
                                shl(192, mod(shr(128, mul(e, and(P3, _DMP))), 8380417))
                            )
                        )
                    )
                }
                {
                    let e := and(eh, _DLN02)
                    let o := and(shr(32, oh), _DLN02)
                    let s := add(e, o)
                    e := sub(add(e, _DBIAS), o)
                    mstore(
                        add(pd, 0x20),
                        or(
                            or(
                                mod(shr(128, mul(s, _DT0)), 8380417),
                                shl(64, mod(shr(128, mul(e, and(shr(32, P1), _DMP))), 8380417))
                            ),
                            or(
                                shl(128, mod(shr(128, mul(s, and(shr(32, P2), _DMP))), 8380417)),
                                shl(192, mod(shr(128, mul(e, and(shr(32, P3), _DMP))), 8380417))
                            )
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
                a := calldataload(add(pa, 4256))
                el := add(el, mul(mload(add(pz, 0x4080)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x40a0)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x40c0)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x40e0)), and(a, _DMO)))
                a := calldataload(add(add(pa, dt), 32))
                el := sub(add(el, _DOFFE), mul(mload(add(pz, 0x5080)), and(a, _DME)))
                ol := sub(add(ol, _DOFFO), mul(mload(add(pz, 0x50a0)), and(a, _DMO)))
                a := shr(128, a)
                eh := sub(add(eh, _DOFFE), mul(mload(add(pz, 0x50c0)), and(a, _DME)))
                oh := sub(add(oh, _DOFFO), mul(mload(add(pz, 0x50e0)), and(a, _DMO)))
                {
                    let e := and(el, _DLN02)
                    let o := and(shr(32, ol), _DLN02)
                    let s := add(e, o)
                    e := sub(add(e, _DBIAS), o)
                    mstore(
                        add(pd, 0x40),
                        or(
                            or(
                                mod(shr(128, mul(s, _DT0)), 8380417),
                                shl(64, mod(shr(128, mul(e, and(shr(64, P1), _DMP))), 8380417))
                            ),
                            or(
                                shl(128, mod(shr(128, mul(s, and(shr(64, P2), _DMP))), 8380417)),
                                shl(192, mod(shr(128, mul(e, and(shr(64, P3), _DMP))), 8380417))
                            )
                        )
                    )
                }
                {
                    let e := and(eh, _DLN02)
                    let o := and(shr(32, oh), _DLN02)
                    let s := add(e, o)
                    e := sub(add(e, _DBIAS), o)
                    mstore(
                        add(pd, 0x60),
                        or(
                            or(
                                mod(shr(128, mul(s, _DT0)), 8380417),
                                shl(64, mod(shr(128, mul(e, and(shr(96, P1), _DMP))), 8380417))
                            ),
                            or(
                                shl(128, mod(shr(128, mul(s, and(shr(96, P2), _DMP))), 8380417)),
                                shl(192, mod(shr(128, mul(e, and(shr(96, P3), _DMP))), 8380417))
                            )
                        )
                    )
                }
            }
            pa := add(pa, 64)
            pz := add(pz, 256)
            pd := add(pd, 128)
            tq := add(tq, 0x60)
        }
    }
}
// _unpackZRotCalldata65 constants. The 20 bytes of two groups of four 20-bit
// fields are read as one word that starts ONE BYTE BEFORE them, and the bytes
// of that word are swapped in pairs (one stage of a byte reversal): the
// stream becomes little-endian 16-bit chunks, cut at its odd bytes, so that a
// field is two pieces of 4, 8, 12 or 16 bits and each piece goes to its place
// in its lane by a rotation, i.e. a multiplication by a power of two modulo
// 2^256 - 1. The eight pieces of a group take two multiplications of four
// pieces each: fields 0 and 2 (_Z65RxA, _Z65KxA, kept by _Z65TE) and fields 1
// and 3 (_Z65RxB, _Z65KxB, kept by _Z65TO). The foreign byte lands outside
// every mask. Checked by pythonref/ntt_mont/model_ntt_dot.py (no carry reaches
// a kept bit, every input bit lands where BitUnpack puts it).
uint256 constant _Z65R1A = 0xff000fff0000ffff000f00000000000000000000000000000000000000000000;
uint256 constant _Z65K1A = 0x0000000100000001000000000000000000000000000000000000010000000100;
uint256 constant _Z65R1B = 0x0000f000ffff0000fff000ff0000000000000000000000000000000000000000;
uint256 constant _Z65K1B = 0x0000000000000000000000000000000000100000001000000000100000001000;
uint256 constant _Z65R2A = 0x00000000000000000000ff000fff0000ffff000f000000000000000000000000;
uint256 constant _Z65K2A = 0x0000000000000000000000000000000001000000010000000001000000010000;
uint256 constant _Z65R2B = 0x000000000000000000000000f000ffff0000fff000ff00000000000000000000;
uint256 constant _Z65K2B = 0x0000000000000010000000100000000010000000100000000000000000000000;
uint256 constant _Z65TE = 0x000000000000000000000000000fffff000000000000000000000000000fffff;
uint256 constant _Z65TO = 0x00000000000fffff000000000000000000000000000fffff0000000000000000;

/// @dev _unpackZPackedLazyCalldata65 (ZKNOX_dilithium65_core_packed.sol)
///      without the byte reversal of the 32-byte word: same five packed
///      polynomials, lazy lanes q + gamma1 - f in (0, 2q), same strict norm
///      check (f in [197, 1048379] on every coefficient). One swap of the bytes
///      in pairs, then four rotations by multiplication modulo 2^256 - 1 for
///      the eight fields (see the constants above). Every read starts one byte
///      before its 20 bytes: zBytes must not sit at calldata offset 0 (it never
///      does behind a selector; the verifier passes signature[48:3248]). The
///      last read runs 11 bytes past the region, where only masked bits fall.
function _unpackZRotCalldata65(bytes calldata zBytes) pure returns (uint256[][] memory zp, bool normOk) {
    if (zBytes.length != 3200) revert BadLength();
    // One allocation, fully overwritten below. A row is its length plus 64 words.
    uint256 good;
    assembly ("memory-safe") {
        zp := mload(0x40)
        mstore(zp, 5)
        let rows := add(zp, 192)
        mstore(0x40, add(rows, 10400))
        good := not(0)
        let src := sub(zBytes.offset, 1)
        for { let i := 0 } lt(i, 5) { i := add(i, 1) } {
            mstore(add(add(zp, 32), shl(5, i)), rows)
            mstore(rows, 64)
            let dst := add(rows, 32)
            rows := add(rows, 2080)
            // 32 pairs of groups per polynomial
            for { let e := add(dst, 0x800) } lt(dst, e) { dst := add(dst, 64) } {
                let w := calldataload(src)
                src := add(src, 20)
                // bytes swapped in pairs; an add, not an or (the halves are disjoint):
                // the optimizer would distribute the masks below over an or
                w := add(
                    shr(8, and(w, 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00)),
                    shl(8, and(w, 0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff))
                )
                let first
                {
                    let V :=
                        or(
                            and(mulmod(and(w, _Z65R1A), _Z65K1A, not(0)), _Z65TE),
                            and(mulmod(and(w, _Z65R1B), _Z65K1B, not(0)), _Z65TO)
                        )
                    // f >= 197 and f <= 1048379: bit 24 of each lane of both (f + 2^24 - lo) and
                    // (2^24 + hi - f) stays set; the lanes' bits 24 are checked once at the end
                    first := V
                    // z = q + gamma1 - f, lazy (in (0, 2q))
                    mstore(dst, sub(_ZQG1_65, V))
                }
                {
                    let V :=
                        or(
                            and(mulmod(and(w, _Z65R2A), _Z65K2A, not(0)), _Z65TE),
                            and(mulmod(and(w, _Z65R2B), _Z65K2B, not(0)), _Z65TO)
                        )
                    // Check both groups in eight independent 32-bit lanes. For
                    // every field f below 2^20, lo+f and hi-f fit in 25 bits.
                    let both := or(first, shl(32, V))
                    good := and(
                        good,
                        and(
                            add(both, 0xffff3b00ffff3b00ffff3b00ffff3b00ffff3b00ffff3b00ffff3b00ffff3b),
                            sub(0x10fff3b010fff3b010fff3b010fff3b010fff3b010fff3b010fff3b010fff3b, both)
                        )
                    )
                    mstore(add(dst, 32), sub(_ZQG1_65, V))
                }
            }
        }
    }
    uint256 mask = 0x100000001000000010000000100000001000000010000000100000001000000;
    normOk = (good & mask) == mask;
}

/// @notice First stage of the ML-DSA-65 verification on the signature left in
///         the calldata, the form of dilithiumCore1PackedCalldata65 with the z
///         decoder above: hint encoding validated (weight <= omega = 55,
///         enforced by the parser) and turned into six masks, z decoded packed
///         (lazy lanes) with its norm checked; false means reject.
/// @param signature the 3309-byte signature, c~ (48) || z (3200) || h (61)
function dilithiumCore1DotCalldata65(bytes calldata signature)
    pure
    returns (bool ok, uint256[][] memory zp, uint256[6] memory hintMasks)
{
    (bool hOk,, uint256[6] memory masks) = _parseHintBytes65(signature[3248:3309]);
    if (!hOk) return (false, zp, masks);
    bool normOk;
    (zp, normOk) = _unpackZRotCalldata65(signature[48:3248]);
    ok = normOk;
    hintMasks = masks;
}

/// @notice dilithiumCore2Calldata65 with the dot kernels: w1 bytes of
///         UseHint(h, A.z - c.t1) from the expanded public key left in the
///         calldata (checkPubKeyCalldata65 first). Shapes are not checked, as
///         in the reference form: five 64-word packed z and a 64-word packed c.
/// @param key the expanded public key (KEY_BYTES65 bytes, shape checked by the caller)
/// @param zp response vector, PACKED with lanes < 2q; used as scratch
/// @param c challenge polynomial, PACKED canonical; used as scratch likewise
/// @param hintMasks the six hint masks (_parseHintBytes65)
function dilithiumCore2DotCalldata65(
    bytes calldata key,
    uint256[][] memory zp,
    uint256[] memory c,
    uint256[6] memory hintMasks
) pure returns (bytes memory wPrimeBytes) {
    (uint256 tb, uint256 ti) = _tablesDot();
    // the six forward transforms write the lane split (6 x 128 words, cHat last)
    uint256 zs;
    assembly ("memory-safe") {
        zs := mload(0x40)
        mstore(0x40, add(zs, 0x6000))
    }
    for (uint256 j = 0; j < 5; j++) {
        nttFwMontPackedDotTb(zp[j], tb, zs + (j << 12));
    }
    nttFwMontPackedDotTb(c, tb, zs + 0x5000);
    // the six rows land in the packed z and c arrays, dead since the split
    wPrimeBytes = phaseHintBuffer(768);
    uint256 aRow;
    uint256 t1;
    assembly ("memory-safe") {
        aRow := add(key.offset, 32)
        t1 := add(key.offset, add(mul(30, POLY_BYTES65), 32))
    }
    for (uint256 i = 0; i < 6; i++) {
        uint256[] memory row = i < 5 ? zp[i] : c;
        _matvecRowDotCalldata65(aRow, zs, t1, row, ti + 256);
        nttInvPhaseTailTb(row, ti);
        writePhaseHint16(hintMasks[i], row, wPrimeBytes, i);
        unchecked {
            aRow += 5 * POLY_BYTES65;
            t1 += POLY_BYTES65;
        }
    }
}
