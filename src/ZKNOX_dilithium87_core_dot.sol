// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_dilithium87_core_dot.sol
// Description: the ML-DSA-87 verification kernels of DECISIONS.md ADR-013, same
// results as the reference forms of ZKNOX_dilithium87_core_packed.sol, which
// stay:
//
//   stage 1  dilithiumCore1DotCalldata87   hints parsed (_parseHintCalldata87), z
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

import {_parseHintCalldata87} from "./ZKNOX_hint_calldata.sol";

import {phaseHintBuffer, writePhaseHint16} from "./ZKNOX_dilithium_phase_hint.sol";
import {nttFwMontPackedDotTb, nttInvPhaseTailTb, _tablesDot} from "./ZKNOX_NTT_dilithium_dot.sol";
import {BadLength} from "./ZKNOX_dilithium_core_packed.sol";
import {_DME, _DMO, _DLN02, _DOFFE, _DOFFO, _DBIAS, _DT0, _DMP} from "./ZKNOX_dilithium_core_dot.sol";
import {_ZQG1_65} from "./ZKNOX_dilithium65_core_packed.sol";
import {_Z65R1A, _Z65K1A, _Z65R1B, _Z65K1B, _Z65TE, _Z65TO} from "./ZKNOX_dilithium65_core_dot.sol";
import {POLY_BYTES87} from "./ZKNOX_dilithium87_core_packed.sol";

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
                                shl(128, mod(mul(s, and(P2, _DMP)), 8380417)),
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
                                shl(128, mod(mul(s, and(shr(32, P2), _DMP)), 8380417)),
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
                                shl(128, mod(mul(s, and(shr(64, P2), _DMP)), 8380417)),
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
                                shl(128, mod(mul(s, and(shr(96, P2), _DMP)), 8380417)),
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
///      check (f in [121, 1048455] on every coefficient). Overlapping
///      loads straddle each 30-byte window at offsets -3 and -1.
///      The 10-byte tail keeps its original offsets of -2 and 0.
///      Five sparse products per twelve coefficients. The caller provides a
///      slice behind the selector. The masks discard all surrounding bytes.
function _unpackZRotCalldata87(bytes calldata zBytes) pure returns (uint256[][] memory zp, bool normOk) {
    if (zBytes.length != 4480) revert BadLength();
    // Eight 4096-byte slots follow the pointer table. Store each z in the
    // upper half of its future split slot. The eighth slot is for the challenge.
    uint256 flags;
    assembly ("memory-safe") {
        zp := mload(0x40)
        mstore(zp, 7)
        // Each call consumes 640 bytes in three 210-byte iterations and a 10-byte tail.
        // Return the OR of failed checks in the same bit positions for
        // every row, then apply the norm mask once across all seven.
        function unpack(src, ptr) -> bad {
            mstore(ptr, 64)
            let dst := add(ptr, 32)
            let modulus := mload(0)
            let end := add(dst, 2016)
            // In each 30-byte window the byte-pair swap splits every
            // 20-bit field into two pieces. Five sparse products rotate
            // all 24 pieces directly into a single norm-check word.
            // Two products only shift left. The other three rotate
            // modulo 2^k - 1 for k = 256, 244 and 252.
            // Each lane stores fields i, i+4 and i+8 at bits 0, 20 and
            // 40 respectively. Products occupy disjoint output masks.
            // Full-word stores overwrite all destination bytes.
            //
            // For f in [121, 1048455], f+(2^20-121) carries and
            // (2^20-121)-f never borrows. Pack three consecutive 20-bit
            // slots in each lane. Pre-subtract the expected incoming
            // carry from the additive bias in bits 20, 40 and 60.
            // Thus both results agree in those bits iff all fields pass:
            // the first invalid field flips the next bit of the XOR.
            // In the tail, raise both unused additive biases by the
            // even value 122 so the zero placeholders also carry.
            for {} 1 {} {
                {
                    let w :=
                        add(
                            and(calldataload(src), 0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff),
                            and(
                                calldataload(add(src, 2)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xffff000000ff0fff000000000000000000000000ffff0000000000000000),
                                    0x10001000000000000000000100000000000000000000000000100000000,
                                    modulus
                                ),
                                0xfff0000000000000ff00000ffff000000ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xffffff00000000000000000000ff000000000000fff0000000000000),
                                        0x1000000000000010000000000000000001000000000010000000000000,
                                        0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                    ),
                                    0xff000fffff00000fff00000000000f0000
                                ),
                                add(
                                    and(
                                        mul(
                                            and(w, 0xf000000000000000ff00ffff0000000000000000f0000000),
                                            0x1000000000000000000000000100000000001000000010000010
                                        ),
                                        0xf0000f0000f000000fffff0000000000000000000000000000000000000
                                    ),
                                    add(
                                        and(
                                            mul(
                                                and(w, 0xffff0000000000000000ffff0000000f00000000ffff),
                                                0x100000000000000000000000010000000000000000000000001000000100
                                            ),
                                            0xffff0ffff0ffff0000000000000000000000000000000000f00000000000000
                                        ),
                                        and(
                                            mulmod(
                                                and(w, 0xffffffff00000000000000000000ffff0fff0000),
                                                0x1000000000010000000100000000001000000000000000000000,
                                                0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                            ),
                                            0xfffff00000000000ff00000fff00000000000fffff00000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x1fff86fff86fff871fff86fff86fff871fff86fff86fff871fff86fff86fff87),
                            sub(0xfff87fff87fff870fff87fff87fff870fff87fff87fff870fff87fff87fff87, group)
                        )
                    )
                    mstore(dst, sub(_ZQG1_65, and(group, or(_Z65TE, _Z65TO))))
                    mstore(add(dst, 32), sub(_ZQG1_65, and(shr(20, group), or(_Z65TE, _Z65TO))))
                    mstore(add(dst, 64), sub(_ZQG1_65, and(shr(40, group), or(_Z65TE, _Z65TO))))
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 30)),
                                0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
                            ),
                            and(
                                calldataload(add(src, 32)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xffff000000ff0fff000000000000000000000000ffff0000000000000000),
                                    0x10001000000000000000000100000000000000000000000000100000000,
                                    modulus
                                ),
                                0xfff0000000000000ff00000ffff000000ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xffffff00000000000000000000ff000000000000fff0000000000000),
                                        0x1000000000000010000000000000000001000000000010000000000000,
                                        0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                    ),
                                    0xff000fffff00000fff00000000000f0000
                                ),
                                add(
                                    and(
                                        mul(
                                            and(w, 0xf000000000000000ff00ffff0000000000000000f0000000),
                                            0x1000000000000000000000000100000000001000000010000010
                                        ),
                                        0xf0000f0000f000000fffff0000000000000000000000000000000000000
                                    ),
                                    add(
                                        and(
                                            mul(
                                                and(w, 0xffff0000000000000000ffff0000000f00000000ffff),
                                                0x100000000000000000000000010000000000000000000000001000000100
                                            ),
                                            0xffff0ffff0ffff0000000000000000000000000000000000f00000000000000
                                        ),
                                        and(
                                            mulmod(
                                                and(w, 0xffffffff00000000000000000000ffff0fff0000),
                                                0x1000000000010000000100000000001000000000000000000000,
                                                0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                            ),
                                            0xfffff00000000000ff00000fff00000000000fffff00000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x1fff86fff86fff871fff86fff86fff871fff86fff86fff871fff86fff86fff87),
                            sub(0xfff87fff87fff870fff87fff87fff870fff87fff87fff870fff87fff87fff87, group)
                        )
                    )
                    mstore(add(dst, 96), sub(_ZQG1_65, and(group, or(_Z65TE, _Z65TO))))
                    mstore(add(dst, 128), sub(_ZQG1_65, and(shr(20, group), or(_Z65TE, _Z65TO))))
                    mstore(add(dst, 160), sub(_ZQG1_65, and(shr(40, group), or(_Z65TE, _Z65TO))))
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 60)),
                                0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
                            ),
                            and(
                                calldataload(add(src, 62)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xffff000000ff0fff000000000000000000000000ffff0000000000000000),
                                    0x10001000000000000000000100000000000000000000000000100000000,
                                    modulus
                                ),
                                0xfff0000000000000ff00000ffff000000ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xffffff00000000000000000000ff000000000000fff0000000000000),
                                        0x1000000000000010000000000000000001000000000010000000000000,
                                        0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                    ),
                                    0xff000fffff00000fff00000000000f0000
                                ),
                                add(
                                    and(
                                        mul(
                                            and(w, 0xf000000000000000ff00ffff0000000000000000f0000000),
                                            0x1000000000000000000000000100000000001000000010000010
                                        ),
                                        0xf0000f0000f000000fffff0000000000000000000000000000000000000
                                    ),
                                    add(
                                        and(
                                            mul(
                                                and(w, 0xffff0000000000000000ffff0000000f00000000ffff),
                                                0x100000000000000000000000010000000000000000000000001000000100
                                            ),
                                            0xffff0ffff0ffff0000000000000000000000000000000000f00000000000000
                                        ),
                                        and(
                                            mulmod(
                                                and(w, 0xffffffff00000000000000000000ffff0fff0000),
                                                0x1000000000010000000100000000001000000000000000000000,
                                                0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                            ),
                                            0xfffff00000000000ff00000fff00000000000fffff00000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x1fff86fff86fff871fff86fff86fff871fff86fff86fff871fff86fff86fff87),
                            sub(0xfff87fff87fff870fff87fff87fff870fff87fff87fff870fff87fff87fff87, group)
                        )
                    )
                    mstore(add(dst, 192), sub(_ZQG1_65, and(group, or(_Z65TE, _Z65TO))))
                    mstore(add(dst, 224), sub(_ZQG1_65, and(shr(20, group), or(_Z65TE, _Z65TO))))
                    mstore(add(dst, 256), sub(_ZQG1_65, and(shr(40, group), or(_Z65TE, _Z65TO))))
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 90)),
                                0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
                            ),
                            and(
                                calldataload(add(src, 92)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xffff000000ff0fff000000000000000000000000ffff0000000000000000),
                                    0x10001000000000000000000100000000000000000000000000100000000,
                                    modulus
                                ),
                                0xfff0000000000000ff00000ffff000000ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xffffff00000000000000000000ff000000000000fff0000000000000),
                                        0x1000000000000010000000000000000001000000000010000000000000,
                                        0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                    ),
                                    0xff000fffff00000fff00000000000f0000
                                ),
                                add(
                                    and(
                                        mul(
                                            and(w, 0xf000000000000000ff00ffff0000000000000000f0000000),
                                            0x1000000000000000000000000100000000001000000010000010
                                        ),
                                        0xf0000f0000f000000fffff0000000000000000000000000000000000000
                                    ),
                                    add(
                                        and(
                                            mul(
                                                and(w, 0xffff0000000000000000ffff0000000f00000000ffff),
                                                0x100000000000000000000000010000000000000000000000001000000100
                                            ),
                                            0xffff0ffff0ffff0000000000000000000000000000000000f00000000000000
                                        ),
                                        and(
                                            mulmod(
                                                and(w, 0xffffffff00000000000000000000ffff0fff0000),
                                                0x1000000000010000000100000000001000000000000000000000,
                                                0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                            ),
                                            0xfffff00000000000ff00000fff00000000000fffff00000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x1fff86fff86fff871fff86fff86fff871fff86fff86fff871fff86fff86fff87),
                            sub(0xfff87fff87fff870fff87fff87fff870fff87fff87fff870fff87fff87fff87, group)
                        )
                    )
                    mstore(add(dst, 288), sub(_ZQG1_65, and(group, or(_Z65TE, _Z65TO))))
                    mstore(add(dst, 320), sub(_ZQG1_65, and(shr(20, group), or(_Z65TE, _Z65TO))))
                    mstore(add(dst, 352), sub(_ZQG1_65, and(shr(40, group), or(_Z65TE, _Z65TO))))
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 120)),
                                0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
                            ),
                            and(
                                calldataload(add(src, 122)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xffff000000ff0fff000000000000000000000000ffff0000000000000000),
                                    0x10001000000000000000000100000000000000000000000000100000000,
                                    modulus
                                ),
                                0xfff0000000000000ff00000ffff000000ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xffffff00000000000000000000ff000000000000fff0000000000000),
                                        0x1000000000000010000000000000000001000000000010000000000000,
                                        0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                    ),
                                    0xff000fffff00000fff00000000000f0000
                                ),
                                add(
                                    and(
                                        mul(
                                            and(w, 0xf000000000000000ff00ffff0000000000000000f0000000),
                                            0x1000000000000000000000000100000000001000000010000010
                                        ),
                                        0xf0000f0000f000000fffff0000000000000000000000000000000000000
                                    ),
                                    add(
                                        and(
                                            mul(
                                                and(w, 0xffff0000000000000000ffff0000000f00000000ffff),
                                                0x100000000000000000000000010000000000000000000000001000000100
                                            ),
                                            0xffff0ffff0ffff0000000000000000000000000000000000f00000000000000
                                        ),
                                        and(
                                            mulmod(
                                                and(w, 0xffffffff00000000000000000000ffff0fff0000),
                                                0x1000000000010000000100000000001000000000000000000000,
                                                0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                            ),
                                            0xfffff00000000000ff00000fff00000000000fffff00000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x1fff86fff86fff871fff86fff86fff871fff86fff86fff871fff86fff86fff87),
                            sub(0xfff87fff87fff870fff87fff87fff870fff87fff87fff870fff87fff87fff87, group)
                        )
                    )
                    mstore(add(dst, 384), sub(_ZQG1_65, and(group, or(_Z65TE, _Z65TO))))
                    mstore(add(dst, 416), sub(_ZQG1_65, and(shr(20, group), or(_Z65TE, _Z65TO))))
                    mstore(add(dst, 448), sub(_ZQG1_65, and(shr(40, group), or(_Z65TE, _Z65TO))))
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 150)),
                                0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
                            ),
                            and(
                                calldataload(add(src, 152)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xffff000000ff0fff000000000000000000000000ffff0000000000000000),
                                    0x10001000000000000000000100000000000000000000000000100000000,
                                    modulus
                                ),
                                0xfff0000000000000ff00000ffff000000ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xffffff00000000000000000000ff000000000000fff0000000000000),
                                        0x1000000000000010000000000000000001000000000010000000000000,
                                        0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                    ),
                                    0xff000fffff00000fff00000000000f0000
                                ),
                                add(
                                    and(
                                        mul(
                                            and(w, 0xf000000000000000ff00ffff0000000000000000f0000000),
                                            0x1000000000000000000000000100000000001000000010000010
                                        ),
                                        0xf0000f0000f000000fffff0000000000000000000000000000000000000
                                    ),
                                    add(
                                        and(
                                            mul(
                                                and(w, 0xffff0000000000000000ffff0000000f00000000ffff),
                                                0x100000000000000000000000010000000000000000000000001000000100
                                            ),
                                            0xffff0ffff0ffff0000000000000000000000000000000000f00000000000000
                                        ),
                                        and(
                                            mulmod(
                                                and(w, 0xffffffff00000000000000000000ffff0fff0000),
                                                0x1000000000010000000100000000001000000000000000000000,
                                                0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                            ),
                                            0xfffff00000000000ff00000fff00000000000fffff00000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x1fff86fff86fff871fff86fff86fff871fff86fff86fff871fff86fff86fff87),
                            sub(0xfff87fff87fff870fff87fff87fff870fff87fff87fff870fff87fff87fff87, group)
                        )
                    )
                    mstore(add(dst, 480), sub(_ZQG1_65, and(group, or(_Z65TE, _Z65TO))))
                    mstore(add(dst, 512), sub(_ZQG1_65, and(shr(20, group), or(_Z65TE, _Z65TO))))
                    mstore(add(dst, 544), sub(_ZQG1_65, and(shr(40, group), or(_Z65TE, _Z65TO))))
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 180)),
                                0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
                            ),
                            and(
                                calldataload(add(src, 182)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xffff000000ff0fff000000000000000000000000ffff0000000000000000),
                                    0x10001000000000000000000100000000000000000000000000100000000,
                                    modulus
                                ),
                                0xfff0000000000000ff00000ffff000000ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xffffff00000000000000000000ff000000000000fff0000000000000),
                                        0x1000000000000010000000000000000001000000000010000000000000,
                                        0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                    ),
                                    0xff000fffff00000fff00000000000f0000
                                ),
                                add(
                                    and(
                                        mul(
                                            and(w, 0xf000000000000000ff00ffff0000000000000000f0000000),
                                            0x1000000000000000000000000100000000001000000010000010
                                        ),
                                        0xf0000f0000f000000fffff0000000000000000000000000000000000000
                                    ),
                                    add(
                                        and(
                                            mul(
                                                and(w, 0xffff0000000000000000ffff0000000f00000000ffff),
                                                0x100000000000000000000000010000000000000000000000001000000100
                                            ),
                                            0xffff0ffff0ffff0000000000000000000000000000000000f00000000000000
                                        ),
                                        and(
                                            mulmod(
                                                and(w, 0xffffffff00000000000000000000ffff0fff0000),
                                                0x1000000000010000000100000000001000000000000000000000,
                                                0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                            ),
                                            0xfffff00000000000ff00000fff00000000000fffff00000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x1fff86fff86fff871fff86fff86fff871fff86fff86fff871fff86fff86fff87),
                            sub(0xfff87fff87fff870fff87fff87fff870fff87fff87fff870fff87fff87fff87, group)
                        )
                    )
                    mstore(add(dst, 576), sub(_ZQG1_65, and(group, or(_Z65TE, _Z65TO))))
                    mstore(add(dst, 608), sub(_ZQG1_65, and(shr(20, group), or(_Z65TE, _Z65TO))))
                    mstore(add(dst, 640), sub(_ZQG1_65, and(shr(40, group), or(_Z65TE, _Z65TO))))
                }
                src := add(src, 210)
                dst := add(dst, 672)
                if eq(dst, end) { break }
            }
            // Only the first 10 bytes from the last window are selected.
            let w :=
                add(
                    and(calldataload(add(src, 1)), 0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff),
                    and(calldataload(add(src, 3)), 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00)
                )
            let v :=
                or(
                    and(mulmod(and(w, _Z65R1A), _Z65K1A, modulus), _Z65TE),
                    and(mulmod(and(w, _Z65R1B), _Z65K1B, modulus), _Z65TO)
                )
            bad := or(
                bad,
                xor(
                    add(v, 0x20000100000fff8720000100000fff8720000100000fff8720000100000fff87),
                    sub(0xfff87fff87fff870fff87fff87fff870fff87fff87fff870fff87fff87fff87, v)
                )
            )
            mstore(dst, sub(_ZQG1_65, v))
        }
        // Row i starts at zp + 256 + i*4096 + 2048, with its length
        // one word earlier. Keep the eighth slot reserved for the challenge.
        mstore(0, not(0))
        let src0 := sub(zBytes.offset, 3)
        // The scratch area ends with 8 x 1056 bytes for one public row.
        mstore(0x40, add(zp, 0xa200))
        let p0 := add(zp, 2272)
        mstore(add(zp, 32), p0)
        flags := unpack(src0, p0)
        let p1 := add(zp, 6368)
        mstore(add(zp, 64), p1)
        flags := or(flags, unpack(add(src0, 640), p1))
        let p2 := add(zp, 10464)
        mstore(add(zp, 96), p2)
        flags := or(flags, unpack(add(src0, 1280), p2))
        let p3 := add(zp, 14560)
        mstore(add(zp, 128), p3)
        flags := or(flags, unpack(add(src0, 1920), p3))
        let p4 := add(zp, 18656)
        mstore(add(zp, 160), p4)
        flags := or(flags, unpack(add(src0, 2560), p4))
        let p5 := add(zp, 22752)
        mstore(add(zp, 192), p5)
        flags := or(flags, unpack(add(src0, 3200), p5))
        let p6 := add(zp, 26848)
        mstore(add(zp, 224), p6)
        flags := or(flags, unpack(add(src0, 3840), p6))
    }
    uint256 mask = 0x1000010000100000100001000010000010000100001000001000010000100000;
    normOk = (flags & mask) == 0;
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
    (bool hOk, uint256[8] memory masks) = _parseHintCalldata87(signature[4544:4627]);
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
/// @param hintMasks the eight hint masks (_parseHintCalldata87)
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
