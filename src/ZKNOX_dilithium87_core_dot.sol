// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_dilithium87_core_dot.sol
// Description: the ML-DSA-87 verification kernels of DECISIONS.md ADR-013, same
// results as the reference forms of ZKNOX_dilithium87_core_packed.sol, which
// stay:
//
//   stage 1  dilithiumCore1DotCalldata87   hints parsed (_parseHintBytes87), z
//            decoded from the calldata without a byte reversal
//            (_unpackZRotCalldata87, the decoder of ML-DSA-65 on seven
//            polynomials with the bounds of beta = 120)
//   stage 2  dilithiumCore2DotCalldata87
//     table  : _tablesDot                             one copy per verification
//     zHat_j : nttFwMontPackedDotTb(z_j)              canonical lanes, lane split
//     cHat   : nttFwMontPackedDotTb(c)
//     w_i    : _matvecRowDotCalldata87(row i), then nttInvPhaseTailTb
//     w1     : writePhaseHint16 on the fractional inverse output
//
// The transforms and their table are those of ML-DSA-44
// (ZKNOX_NTT_dilithium_dot.sol), the constants of the matvec kernel too
// (ZKNOX_dilithium_core_dot.sol), the constants of the z decoder those of
// ML-DSA-65 (ZKNOX_dilithium65_core_dot.sol); the kernel below is generated
// (pythonref/ntt_mont/gen_core_dot.py 87).
pragma solidity ^0.8.25;

import {phaseHintBuffer, writePhaseHint16} from "./ZKNOX_dilithium_phase_hint.sol";
import {nttFwMontPackedDotTb, nttInvPhaseTailTb, _tablesDot} from "./ZKNOX_NTT_dilithium_dot.sol";
import {BadLength} from "./ZKNOX_dilithium_core_packed.sol";
import {_DME, _DMO, _DLN02, _DOFFE, _DOFFO, _DBIAS, _DT0, _DMP} from "./ZKNOX_dilithium_core_dot.sol";
import {_ZQG1_65} from "./ZKNOX_dilithium65_core_packed.sol";
import {
    _Z65R1A,
    _Z65K1A,
    _Z65R1B,
    _Z65K1B,
    _Z65R2A,
    _Z65K2A,
    _Z65R2B,
    _Z65K2B,
    _Z65TE,
    _Z65TO
} from "./ZKNOX_dilithium65_core_dot.sol";
import {_parseHintBytes87, POLY_BYTES87} from "./ZKNOX_dilithium87_core_packed.sol";

/// @dev _matvecRowDotCalldata (ZKNOX_dilithium_core_dot.sol) for the seven
///      columns of ML-DSA-87: row i of A.z - c.t1 followed by the in-word pass
///      of the inverse transform, on the key left in the calldata; acc = the
///      packed words nttInvMontPackedTailTb starts from, canonical lanes, the
///      same values as _matvecRowInvCCalldata87. Same lane split, same
///      constants. Bounds with seven columns: a wanted lane holds seven
///      products plus q * 2^23 minus one, at most 7 (q - 1)^2 + q * 2^23 =
///      561,919,639,420,928, below the bias q * 2^26 = 562,400,264,716,288 of
///      the difference branch (0.09 % of room: an eighth column would need
///      q * 2^27); a cross lane fourteen products plus 2^48 minus two, below
///      2^51 in its 64 bits; sums and biased differences of two raw lanes stay
///      below 2^51 and their two-term products with fields < q below 2^75.
/// @param aRowCd calldata offset of the first word of A[i][0]
/// @param zs the lane split, 8 x 128 words, cHat last
/// @param t1Cd calldata offset of the first word of t1[i]
/// @param acc the 64-word destination
/// @param td the inverse in-word constants (_tablesDot: its inverse pointer plus 256)
function _matvecRowDotCalldata87(uint256 aRowCd, uint256 zs, uint256 t1Cd, uint256[] memory acc, uint256 td) pure {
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
                a := calldataload(add(pa, 5280))
                el := add(el, mul(mload(add(pz, 0x5000)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x5020)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x5040)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x5060)), and(a, _DMO)))
                a := calldataload(add(pa, 6336))
                el := add(el, mul(mload(add(pz, 0x6000)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x6020)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x6040)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x6060)), and(a, _DMO)))
                a := calldataload(add(pa, dt))
                el := sub(add(el, _DOFFE), mul(mload(add(pz, 0x7000)), and(a, _DME)))
                ol := sub(add(ol, _DOFFO), mul(mload(add(pz, 0x7020)), and(a, _DMO)))
                a := shr(128, a)
                eh := sub(add(eh, _DOFFE), mul(mload(add(pz, 0x7040)), and(a, _DME)))
                oh := sub(add(oh, _DOFFO), mul(mload(add(pz, 0x7060)), and(a, _DMO)))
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
                a := calldataload(add(pa, 5312))
                el := add(el, mul(mload(add(pz, 0x5080)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x50a0)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x50c0)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x50e0)), and(a, _DMO)))
                a := calldataload(add(pa, 6368))
                el := add(el, mul(mload(add(pz, 0x6080)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x60a0)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x60c0)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x60e0)), and(a, _DMO)))
                a := calldataload(add(add(pa, dt), 32))
                el := sub(add(el, _DOFFE), mul(mload(add(pz, 0x7080)), and(a, _DME)))
                ol := sub(add(ol, _DOFFO), mul(mload(add(pz, 0x70a0)), and(a, _DMO)))
                a := shr(128, a)
                eh := sub(add(eh, _DOFFE), mul(mload(add(pz, 0x70c0)), and(a, _DME)))
                oh := sub(add(oh, _DOFFO), mul(mload(add(pz, 0x70e0)), and(a, _DMO)))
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

/// @dev _unpackZPackedLazyCalldata87 (ZKNOX_dilithium87_core_packed.sol)
///      without the byte reversal of the 32-byte word: same seven packed
///      polynomials, lazy lanes q + gamma1 - f in (0, 2q), same strict norm
///      check (f in [121, 1048455] on every coefficient). The decoder of
///      _unpackZRotCalldata65 (same 20-bit fields, same constants): one swap of
///      the bytes in pairs, then four rotations by multiplication modulo
///      2^256 - 1 for the eight fields. Every read starts one byte before its
///      20 bytes: zBytes must not sit at calldata offset 0 (it never does
///      behind a selector; the verifier passes signature[64:4544]). The last
///      read runs 11 bytes past the region, where only masked bits fall.
function _unpackZRotCalldata87(bytes calldata zBytes) pure returns (uint256[][] memory zp, bool normOk) {
    if (zBytes.length != 4480) revert BadLength();
    // One allocation, fully overwritten below. A row is its length plus 64 words.
    uint256 good;
    assembly ("memory-safe") {
        zp := mload(0x40)
        mstore(zp, 7)
        let rows := add(zp, 256)
        mstore(0x40, add(rows, 14560))
        good := not(0)
        let src := sub(zBytes.offset, 1)
        for { let i := 0 } lt(i, 7) { i := add(i, 1) } {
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
                    // f >= 121 and f <= 1048455: bit 24 of each lane of both (f + 2^24 - lo) and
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
                            add(both, 0xffff8700ffff8700ffff8700ffff8700ffff8700ffff8700ffff8700ffff87),
                            sub(0x10fff87010fff87010fff87010fff87010fff87010fff87010fff87010fff87, both)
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

/// @notice First stage of the ML-DSA-87 verification on the signature left in
///         the calldata, the form of dilithiumCore1PackedCalldata87 with the z
///         decoder above: hint encoding validated (weight <= omega = 75,
///         enforced by the parser) and turned into eight masks, z decoded
///         packed (lazy lanes) with its norm checked; false means reject.
/// @param signature the 4627-byte signature, c~ (64) || z (4480) || h (83)
function dilithiumCore1DotCalldata87(bytes calldata signature)
    pure
    returns (bool ok, uint256[][] memory zp, uint256[8] memory hintMasks)
{
    (bool hOk,, uint256[8] memory masks) = _parseHintBytes87(signature[4544:4627]);
    if (!hOk) return (false, zp, masks);
    bool normOk;
    (zp, normOk) = _unpackZRotCalldata87(signature[64:4544]);
    ok = normOk;
    hintMasks = masks;
}

/// @notice dilithiumCore2Calldata87 with the dot kernels: w1 bytes of
///         UseHint(h, A.z - c.t1) from the expanded public key left in the
///         calldata (checkPubKeyCalldata87 first). Shapes are not checked, as
///         in the reference form: seven 64-word packed z and a 64-word packed c.
/// @param key the expanded public key (KEY_BYTES87 bytes, shape checked by the caller)
/// @param zp response vector, PACKED with lanes < 2q; used as scratch
/// @param c challenge polynomial, PACKED canonical; used as scratch likewise
/// @param hintMasks the eight hint masks (_parseHintBytes87)
function dilithiumCore2DotCalldata87(
    bytes calldata key,
    uint256[][] memory zp,
    uint256[] memory c,
    uint256[8] memory hintMasks
) pure returns (bytes memory wPrimeBytes) {
    (uint256 tb, uint256 ti) = _tablesDot();
    // the eight forward transforms write the lane split (8 x 128 words, cHat last)
    uint256 zs;
    assembly ("memory-safe") {
        zs := mload(0x40)
        mstore(0x40, add(zs, 0x8000))
    }
    for (uint256 j = 0; j < 7; j++) {
        nttFwMontPackedDotTb(zp[j], tb, zs + (j << 12));
    }
    nttFwMontPackedDotTb(c, tb, zs + 0x7000);
    // the eight rows land in the seven packed z arrays and the c array, dead
    // since the split (l + 1 = k = 8)
    wPrimeBytes = phaseHintBuffer(1024);
    uint256 aRow;
    uint256 t1;
    assembly ("memory-safe") {
        aRow := add(key.offset, 32)
        t1 := add(key.offset, add(mul(56, POLY_BYTES87), 32))
    }
    for (uint256 i = 0; i < 8; i++) {
        uint256[] memory row = i < 7 ? zp[i] : c;
        _matvecRowDotCalldata87(aRow, zs, t1, row, ti + 256);
        nttInvPhaseTailTb(row, ti);
        writePhaseHint16(hintMasks[i], row, wPrimeBytes, i);
        unchecked {
            aRow += 7 * POLY_BYTES87;
            t1 += POLY_BYTES87;
        }
    }
}
