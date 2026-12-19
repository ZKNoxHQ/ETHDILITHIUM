// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_dilithium65_core_dot.sol
// Description: the ML-DSA-65 verification kernels of DECISIONS.md ADR-013, same
// results as the reference forms of ZKNOX_dilithium65_core_packed.sol, which
// stay:
//
//   stage 1  dilithiumCore1DotCalldata65   hints parsed (_parseHintCalldata65), z
//            decoded from the calldata without a byte reversal
//            (_unpackZRotCalldata65)
//   stage 2  dilithiumCore2DotCalldata65
//     table  : _tablesDot                             one copy per verification
//     zHat_j : nttFwMontPackedDotTb(z_j)              canonical lanes, lane split
//     cHat   : nttFwMontPackedDotTb(c)
//     w_i    : _matvecRowDotCalldata65(row i), then nttInvPhaseTailTb
//     w1     : _writePhaseHint16Overlap on the fractional inverse output
//
// The transforms and their table are those of ML-DSA-44
// (ZKNOX_NTT_dilithium_dot.sol), the constants of the matvec kernel too
// (ZKNOX_dilithium_core_dot.sol); the kernel below is generated
// (pythonref/ntt_mont/gen_core_dot.py 65).
pragma solidity ^0.8.25;

import {_writePhaseHint16Overlap} from "./ZKNOX_dilithium_phase_hint.sol";
import {nttFwMontPackedDotTb, nttInvPhaseTailTb, _tablesDot} from "./ZKNOX_NTT_dilithium_dot.sol";
import {BadLength} from "./ZKNOX_dilithium_core_packed.sol";
import {_DME, _DMO, _DLN02, _DOFFE, _DOFFO, _DBIAS, _DT0, _DMP} from "./ZKNOX_dilithium_core_dot.sol";
import {POLY_BYTES65, _ZQG1_65} from "./ZKNOX_dilithium65_core_packed.sol";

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
///
///      Let B = 2^128 and s = s0 + B*s1. The masks imply s0,s1 < 2^65
///      even for arbitrary key words. For y0 use K = k0 + B*k1 with
///      k0 = B^-1 mod q and k1 = (1 - k0)*k0 mod q. Thus K and B*k0
///      both equal 1 modulo q. The EVM discards B^2*k1*s1 and no other
///      terms, so (s*K mod B^2) mod q equals (s0 + s1) mod q.
///      For y2, the middle table word provides K such that K mod q = a'
///      and B*k0 mod q = -a' mod q. The same product bound applies.
/// @param aRowCd calldata offset of the first word of A[i][0]
/// @param zs the lane split, 6 x 128 words, cHat last
/// @param t1Cd calldata offset of the first word of t1[i]
/// @param acc the 64-word destination
/// @param td the inverse in-word constants (_tablesDot: its inverse pointer plus 256)
function _matvecRowDotCalldata65(uint256 aRowCd, uint256 zs, uint256 t1Cd, uint256[] memory acc, uint256 td) pure {
    assembly ("memory-safe") {
        // A separate stack frame keeps the 16 fixed iterations independent
        // of the caller's stack. Each consumes 64 of 1024 calldata bytes.
        function row(pd, tq, pt, pz, pa) {
            // Read the modulus once per row before the sixteen iterations.
            let modulus := mload(0)
            for { let end := add(pa, 1024) } 1 {} {
                let P2 := mload(add(tq, 0x20))
                let P1 := mload(tq)
                let P3 := mload(add(tq, 0x40))
                {
                    let a5 := calldataload(pt)
                    let a0 := calldataload(pa)
                    let a4 := calldataload(add(pa, 4224))
                    let a3 := calldataload(add(pa, 3168))
                    let a2 := calldataload(add(pa, 2112))
                    let a1 := calldataload(add(pa, 1056))
                    let el :=
                        add(
                            mul(mload(add(pz, 0x4000)), and(a4, _DME)),
                            add(
                                mul(mload(add(pz, 0x3000)), and(a3, _DME)),
                                add(
                                    mul(mload(add(pz, 0x2000)), and(a2, _DME)),
                                    add(
                                        mul(mload(add(pz, 0x1000)), and(a1, _DME)),
                                        add(
                                            mul(mload(pz), and(a0, _DME)),
                                            sub(_DOFFE, mul(mload(add(pz, 0x5000)), and(a5, _DME)))
                                        )
                                    )
                                )
                            )
                        )
                    let ol :=
                        add(
                            mul(mload(add(pz, 0x4020)), and(a4, _DMO)),
                            add(
                                mul(mload(add(pz, 0x3020)), and(a3, _DMO)),
                                add(
                                    mul(mload(add(pz, 0x2020)), and(a2, _DMO)),
                                    add(
                                        mul(mload(add(pz, 0x1020)), and(a1, _DMO)),
                                        add(
                                            mul(mload(add(pz, 0x20)), and(a0, _DMO)),
                                            sub(_DOFFO, mul(mload(add(pz, 0x5020)), and(a5, _DMO)))
                                        )
                                    )
                                )
                            )
                        )
                    let hi5 := shr(128, a5)
                    let hi0 := shr(128, a0)
                    let hi1 := shr(128, a1)
                    let hi2 := shr(128, a2)
                    let hi3 := shr(128, a3)
                    let hi4 := shr(128, a4)
                    let oh :=
                        add(
                            add(
                                add(
                                    add(
                                        add(
                                            sub(_DOFFO, mul(mload(add(pz, 0x5060)), xor(hi5, and(hi5, _DME)))),
                                            mul(mload(add(pz, 0x60)), and(hi0, _DMO))
                                        ),
                                        mul(mload(add(pz, 0x1060)), and(hi1, _DMO))
                                    ),
                                    mul(mload(add(pz, 0x2060)), and(hi2, _DMO))
                                ),
                                mul(mload(add(pz, 0x3060)), and(hi3, _DMO))
                            ),
                            mul(mload(add(pz, 0x4060)), and(hi4, _DMO))
                        )
                    let eh :=
                        add(
                            add(
                                add(
                                    add(
                                        add(
                                            sub(_DOFFE, mul(mload(add(pz, 0x5040)), and(hi5, _DME))),
                                            mul(mload(add(pz, 0x40)), and(hi0, _DME))
                                        ),
                                        mul(mload(add(pz, 0x1040)), and(hi1, _DME))
                                    ),
                                    mul(mload(add(pz, 0x2040)), and(hi2, _DME))
                                ),
                                mul(mload(add(pz, 0x3040)), and(hi3, _DME))
                            ),
                            mul(mload(add(pz, 0x4040)), and(hi4, _DME))
                        )
                    {
                        let e := and(eh, _DLN02)
                        let o := and(shr(32, oh), _DLN02)
                        let s := add(e, o)
                        e := sub(add(e, _DBIAS), o)
                        mstore(
                            add(pd, 0x20),
                            or(
                                or(
                                    shl(64, mod(shr(128, mul(e, and(shr(32, P1), _DMP))), modulus)),
                                    shl(128, mod(mul(s, and(shr(32, P2), _DMP)), modulus))
                                ),
                                or(
                                    mod(mul(s, 0x44e62f00000000000000000000000000011f13), modulus),
                                    shl(192, mod(shr(128, mul(e, and(shr(32, P3), _DMP))), modulus))
                                )
                            )
                        )
                    }
                    {
                        let e := and(el, _DLN02)
                        let o := and(shr(32, ol), _DLN02)
                        let s := add(e, o)
                        e := sub(add(e, _DBIAS), o)
                        mstore(
                            pd,
                            or(
                                or(
                                    shl(64, mod(shr(128, mul(e, and(P1, _DMP))), modulus)),
                                    shl(128, mod(mul(s, and(P2, _DMP)), modulus))
                                ),
                                or(
                                    mod(mul(s, 0x44e62f00000000000000000000000000011f13), modulus),
                                    shl(192, mod(shr(128, mul(e, and(P3, _DMP))), modulus))
                                )
                            )
                        )
                    }
                }
                {
                    let a5 := calldataload(add(pt, 32))
                    let a0 := calldataload(add(pa, 32))
                    let a4 := calldataload(add(pa, 4256))
                    let a3 := calldataload(add(pa, 3200))
                    let a2 := calldataload(add(pa, 2144))
                    let a1 := calldataload(add(pa, 1088))
                    let el :=
                        add(
                            mul(mload(add(pz, 0x4080)), and(a4, _DME)),
                            add(
                                mul(mload(add(pz, 0x3080)), and(a3, _DME)),
                                add(
                                    mul(mload(add(pz, 0x2080)), and(a2, _DME)),
                                    add(
                                        mul(mload(add(pz, 0x1080)), and(a1, _DME)),
                                        add(
                                            mul(mload(add(pz, 0x80)), and(a0, _DME)),
                                            sub(_DOFFE, mul(mload(add(pz, 0x5080)), and(a5, _DME)))
                                        )
                                    )
                                )
                            )
                        )
                    let ol :=
                        add(
                            mul(mload(add(pz, 0x40a0)), and(a4, _DMO)),
                            add(
                                mul(mload(add(pz, 0x30a0)), and(a3, _DMO)),
                                add(
                                    mul(mload(add(pz, 0x20a0)), and(a2, _DMO)),
                                    add(
                                        mul(mload(add(pz, 0x10a0)), and(a1, _DMO)),
                                        add(
                                            mul(mload(add(pz, 0xa0)), and(a0, _DMO)),
                                            sub(_DOFFO, mul(mload(add(pz, 0x50a0)), and(a5, _DMO)))
                                        )
                                    )
                                )
                            )
                        )
                    let hi5 := shr(128, a5)
                    let hi0 := shr(128, a0)
                    let hi1 := shr(128, a1)
                    let hi2 := shr(128, a2)
                    let hi3 := shr(128, a3)
                    let hi4 := shr(128, a4)
                    let oh :=
                        add(
                            add(
                                add(
                                    add(
                                        add(
                                            sub(_DOFFO, mul(mload(add(pz, 0x50e0)), xor(hi5, and(hi5, _DME)))),
                                            mul(mload(add(pz, 0xe0)), and(hi0, _DMO))
                                        ),
                                        mul(mload(add(pz, 0x10e0)), and(hi1, _DMO))
                                    ),
                                    mul(mload(add(pz, 0x20e0)), and(hi2, _DMO))
                                ),
                                mul(mload(add(pz, 0x30e0)), and(hi3, _DMO))
                            ),
                            mul(mload(add(pz, 0x40e0)), and(hi4, _DMO))
                        )
                    let eh :=
                        add(
                            add(
                                add(
                                    add(
                                        add(
                                            sub(_DOFFE, mul(mload(add(pz, 0x50c0)), and(hi5, _DME))),
                                            mul(mload(add(pz, 0xc0)), and(hi0, _DME))
                                        ),
                                        mul(mload(add(pz, 0x10c0)), and(hi1, _DME))
                                    ),
                                    mul(mload(add(pz, 0x20c0)), and(hi2, _DME))
                                ),
                                mul(mload(add(pz, 0x30c0)), and(hi3, _DME))
                            ),
                            mul(mload(add(pz, 0x40c0)), and(hi4, _DME))
                        )
                    {
                        let e := and(eh, _DLN02)
                        let o := and(shr(32, oh), _DLN02)
                        let s := add(e, o)
                        e := sub(add(e, _DBIAS), o)
                        mstore(
                            add(pd, 0x60),
                            or(
                                or(
                                    shl(64, mod(shr(128, mul(e, and(shr(96, P1), _DMP))), modulus)),
                                    shl(128, mod(mul(s, and(shr(96, P2), _DMP)), modulus))
                                ),
                                or(
                                    mod(mul(s, 0x44e62f00000000000000000000000000011f13), modulus),
                                    shl(192, mod(shr(128, mul(e, and(shr(96, P3), _DMP))), modulus))
                                )
                            )
                        )
                    }
                    {
                        let e := and(el, _DLN02)
                        let o := and(shr(32, ol), _DLN02)
                        let s := add(e, o)
                        e := sub(add(e, _DBIAS), o)
                        mstore(
                            add(pd, 0x40),
                            or(
                                or(
                                    shl(64, mod(shr(128, mul(e, and(shr(64, P1), _DMP))), modulus)),
                                    shl(128, mod(mul(s, and(shr(64, P2), _DMP)), modulus))
                                ),
                                or(
                                    mod(mul(s, 0x44e62f00000000000000000000000000011f13), modulus),
                                    shl(192, mod(shr(128, mul(e, and(shr(64, P3), _DMP))), modulus))
                                )
                            )
                        )
                    }
                }
                pa := add(pa, 64)
                pt := add(pt, 64)
                pz := add(pz, 256)
                pd := add(pd, 128)
                tq := add(tq, 0x60)
                if eq(pa, end) { leave }
            }
        }
        mstore(0, 8380417)
        row(add(acc, 32), td, t1Cd, zs, aRowCd)
    }
}
// The first pair of masks also decodes the final 10-byte window.
// ML-DSA-87 uses both pairs. Full ML-DSA-65 windows use the four-product
// Verity kernel in verity/Response65.lean, checked by model_ntt_dot.py.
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
///      check (f in [197, 1048379] on every coefficient). Overlapping
///      loads straddle each 30-byte window at offsets -4, -2 and 0.
///      The 10-byte tail keeps its original offsets of -2 and 0.
///      Four sparse products per twelve coefficients. The caller provides a
///      slice behind the selector. The masks discard all surrounding bytes.
function _unpackZRotCalldata65(bytes calldata zBytes) pure returns (uint256[][] memory zp, bool normOk) {
    if (zBytes.length != 3200) revert BadLength();
    // Six 4096-byte slots follow the pointer table. Store each z in the
    // upper half of its future split slot. The sixth slot is for the challenge.
    uint256 flags;
    assembly ("memory-safe") {
        zp := mload(0x40)
        mstore(zp, 5)
        // Each call consumes 640 bytes in three 210-byte iterations and a 10-byte tail.
        // Return the OR of failed checks in the same bit positions for
        // every row, then apply the norm mask once across all five.
        function unpack(src, ptr) -> bad {
            mstore(ptr, 64)
            let dst := add(ptr, 32)
            let modulus := not(0)
            let end := add(dst, 2016)
            // Verity transposes byte triples, then forms four lanes using
            // MUL and three MULMODs. In each lane, fields i, i+4 and i+8
            // start at bits 40, 20 and 0. The output masks are disjoint.
            //
            // For f in [197, 1048379], f+(2^20-197) carries and
            // (2^20-197)-f never borrows. Pack three consecutive 20-bit
            // slots in each lane. Pre-subtract the expected incoming
            // carry from the additive bias in bits 20, 40 and 60.
            // Thus both results agree in those bits iff all fields pass:
            // the first invalid field flips the next bit of the XOR.
            // In the tail, raise both unused additive biases by the
            // even value 198 so the zero placeholders also carry.
            for {} 1 {} {
                {
                    let w :=
                        add(
                            and(calldataload(sub(src, 2)), 0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff),
                            add(
                                and(calldataload(src), 0xff0000ff0000ff0000ff0000ff0000ff0000ff00ffffff00ff0000ff00),
                                and(
                                    calldataload(add(src, 2)),
                                    0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff0000
                                )
                            )
                        )
                    let fieldsZ :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0x0fffff00ffff00000000000000000f000000000000ff0000000000fffff0),
                                    0x100000010000000000000000000000100000000000000000,
                                    0x0fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                ),
                                0x0fffff00000000000000000ffff000000000000ffffff00000ff00
                            ),
                            add(
                                and(
                                    mul(
                                        and(w, 0xffffff0000ff0000000000000000000000ff0000ff000000),
                                        0x10000000000010000000100100
                                    ),
                                    0x0fffff00000000000fff00000000000000000000000ffff00000000000000000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf00000ff0000000000ffff00fffff00fffff000000000f0000000000000f),
                                            0x01000000000000000000000010000000000000,
                                            0xffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xffffffff000000000ffffff000000000000fffff0000
                                    ),
                                    and(
                                        mulmod(
                                            and(w, 0xf00000ffffff00f000ffff00000000),
                                            0x01000000000001000000000000000000000010,
                                            0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xfffff00000000000000000ffff000000000000000f00000000000000ff
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(fieldsZ, 0x1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b),
                            sub(0x0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b, fieldsZ)
                        )
                    )
                    mstore(
                        dst,
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(shr(40, fieldsZ), 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                    mstore(
                        add(dst, 32),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(shr(20, fieldsZ), 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                    mstore(
                        add(dst, 64),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(fieldsZ, 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                }
                {
                    let w :=
                        add(
                            and(calldataload(add(src, 28)), 0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff),
                            add(
                                and(
                                    calldataload(add(src, 30)),
                                    0xff0000ff0000ff0000ff0000ff0000ff0000ff00ffffff00ff0000ff00
                                ),
                                and(
                                    calldataload(add(src, 32)),
                                    0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff0000
                                )
                            )
                        )
                    let fieldsZ :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0x0fffff00ffff00000000000000000f000000000000ff0000000000fffff0),
                                    0x100000010000000000000000000000100000000000000000,
                                    0x0fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                ),
                                0x0fffff00000000000000000ffff000000000000ffffff00000ff00
                            ),
                            add(
                                and(
                                    mul(
                                        and(w, 0xffffff0000ff0000000000000000000000ff0000ff000000),
                                        0x10000000000010000000100100
                                    ),
                                    0x0fffff00000000000fff00000000000000000000000ffff00000000000000000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf00000ff0000000000ffff00fffff00fffff000000000f0000000000000f),
                                            0x01000000000000000000000010000000000000,
                                            0xffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xffffffff000000000ffffff000000000000fffff0000
                                    ),
                                    and(
                                        mulmod(
                                            and(w, 0xf00000ffffff00f000ffff00000000),
                                            0x01000000000001000000000000000000000010,
                                            0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xfffff00000000000000000ffff000000000000000f00000000000000ff
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(fieldsZ, 0x1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b),
                            sub(0x0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b, fieldsZ)
                        )
                    )
                    mstore(
                        add(dst, 96),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(shr(40, fieldsZ), 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                    mstore(
                        add(dst, 128),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(shr(20, fieldsZ), 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                    mstore(
                        add(dst, 160),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(fieldsZ, 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                }
                {
                    let w :=
                        add(
                            and(calldataload(add(src, 58)), 0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff),
                            add(
                                and(
                                    calldataload(add(src, 60)),
                                    0xff0000ff0000ff0000ff0000ff0000ff0000ff00ffffff00ff0000ff00
                                ),
                                and(
                                    calldataload(add(src, 62)),
                                    0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff0000
                                )
                            )
                        )
                    let fieldsZ :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0x0fffff00ffff00000000000000000f000000000000ff0000000000fffff0),
                                    0x100000010000000000000000000000100000000000000000,
                                    0x0fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                ),
                                0x0fffff00000000000000000ffff000000000000ffffff00000ff00
                            ),
                            add(
                                and(
                                    mul(
                                        and(w, 0xffffff0000ff0000000000000000000000ff0000ff000000),
                                        0x10000000000010000000100100
                                    ),
                                    0x0fffff00000000000fff00000000000000000000000ffff00000000000000000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf00000ff0000000000ffff00fffff00fffff000000000f0000000000000f),
                                            0x01000000000000000000000010000000000000,
                                            0xffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xffffffff000000000ffffff000000000000fffff0000
                                    ),
                                    and(
                                        mulmod(
                                            and(w, 0xf00000ffffff00f000ffff00000000),
                                            0x01000000000001000000000000000000000010,
                                            0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xfffff00000000000000000ffff000000000000000f00000000000000ff
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(fieldsZ, 0x1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b),
                            sub(0x0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b, fieldsZ)
                        )
                    )
                    mstore(
                        add(dst, 192),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(shr(40, fieldsZ), 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                    mstore(
                        add(dst, 224),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(shr(20, fieldsZ), 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                    mstore(
                        add(dst, 256),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(fieldsZ, 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                }
                {
                    let w :=
                        add(
                            and(calldataload(add(src, 88)), 0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff),
                            add(
                                and(
                                    calldataload(add(src, 90)),
                                    0xff0000ff0000ff0000ff0000ff0000ff0000ff00ffffff00ff0000ff00
                                ),
                                and(
                                    calldataload(add(src, 92)),
                                    0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff0000
                                )
                            )
                        )
                    let fieldsZ :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0x0fffff00ffff00000000000000000f000000000000ff0000000000fffff0),
                                    0x100000010000000000000000000000100000000000000000,
                                    0x0fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                ),
                                0x0fffff00000000000000000ffff000000000000ffffff00000ff00
                            ),
                            add(
                                and(
                                    mul(
                                        and(w, 0xffffff0000ff0000000000000000000000ff0000ff000000),
                                        0x10000000000010000000100100
                                    ),
                                    0x0fffff00000000000fff00000000000000000000000ffff00000000000000000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf00000ff0000000000ffff00fffff00fffff000000000f0000000000000f),
                                            0x01000000000000000000000010000000000000,
                                            0xffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xffffffff000000000ffffff000000000000fffff0000
                                    ),
                                    and(
                                        mulmod(
                                            and(w, 0xf00000ffffff00f000ffff00000000),
                                            0x01000000000001000000000000000000000010,
                                            0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xfffff00000000000000000ffff000000000000000f00000000000000ff
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(fieldsZ, 0x1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b),
                            sub(0x0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b, fieldsZ)
                        )
                    )
                    mstore(
                        add(dst, 288),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(shr(40, fieldsZ), 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                    mstore(
                        add(dst, 320),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(shr(20, fieldsZ), 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                    mstore(
                        add(dst, 352),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(fieldsZ, 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 118)),
                                0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff
                            ),
                            add(
                                and(
                                    calldataload(add(src, 120)),
                                    0xff0000ff0000ff0000ff0000ff0000ff0000ff00ffffff00ff0000ff00
                                ),
                                and(
                                    calldataload(add(src, 122)),
                                    0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff0000
                                )
                            )
                        )
                    let fieldsZ :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0x0fffff00ffff00000000000000000f000000000000ff0000000000fffff0),
                                    0x100000010000000000000000000000100000000000000000,
                                    0x0fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                ),
                                0x0fffff00000000000000000ffff000000000000ffffff00000ff00
                            ),
                            add(
                                and(
                                    mul(
                                        and(w, 0xffffff0000ff0000000000000000000000ff0000ff000000),
                                        0x10000000000010000000100100
                                    ),
                                    0x0fffff00000000000fff00000000000000000000000ffff00000000000000000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf00000ff0000000000ffff00fffff00fffff000000000f0000000000000f),
                                            0x01000000000000000000000010000000000000,
                                            0xffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xffffffff000000000ffffff000000000000fffff0000
                                    ),
                                    and(
                                        mulmod(
                                            and(w, 0xf00000ffffff00f000ffff00000000),
                                            0x01000000000001000000000000000000000010,
                                            0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xfffff00000000000000000ffff000000000000000f00000000000000ff
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(fieldsZ, 0x1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b),
                            sub(0x0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b, fieldsZ)
                        )
                    )
                    mstore(
                        add(dst, 384),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(shr(40, fieldsZ), 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                    mstore(
                        add(dst, 416),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(shr(20, fieldsZ), 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                    mstore(
                        add(dst, 448),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(fieldsZ, 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 148)),
                                0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff
                            ),
                            add(
                                and(
                                    calldataload(add(src, 150)),
                                    0xff0000ff0000ff0000ff0000ff0000ff0000ff00ffffff00ff0000ff00
                                ),
                                and(
                                    calldataload(add(src, 152)),
                                    0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff0000
                                )
                            )
                        )
                    let fieldsZ :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0x0fffff00ffff00000000000000000f000000000000ff0000000000fffff0),
                                    0x100000010000000000000000000000100000000000000000,
                                    0x0fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                ),
                                0x0fffff00000000000000000ffff000000000000ffffff00000ff00
                            ),
                            add(
                                and(
                                    mul(
                                        and(w, 0xffffff0000ff0000000000000000000000ff0000ff000000),
                                        0x10000000000010000000100100
                                    ),
                                    0x0fffff00000000000fff00000000000000000000000ffff00000000000000000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf00000ff0000000000ffff00fffff00fffff000000000f0000000000000f),
                                            0x01000000000000000000000010000000000000,
                                            0xffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xffffffff000000000ffffff000000000000fffff0000
                                    ),
                                    and(
                                        mulmod(
                                            and(w, 0xf00000ffffff00f000ffff00000000),
                                            0x01000000000001000000000000000000000010,
                                            0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xfffff00000000000000000ffff000000000000000f00000000000000ff
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(fieldsZ, 0x1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b),
                            sub(0x0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b, fieldsZ)
                        )
                    )
                    mstore(
                        add(dst, 480),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(shr(40, fieldsZ), 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                    mstore(
                        add(dst, 512),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(shr(20, fieldsZ), 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                    mstore(
                        add(dst, 544),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(fieldsZ, 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 178)),
                                0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff
                            ),
                            add(
                                and(
                                    calldataload(add(src, 180)),
                                    0xff0000ff0000ff0000ff0000ff0000ff0000ff00ffffff00ff0000ff00
                                ),
                                and(
                                    calldataload(add(src, 182)),
                                    0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff0000
                                )
                            )
                        )
                    let fieldsZ :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0x0fffff00ffff00000000000000000f000000000000ff0000000000fffff0),
                                    0x100000010000000000000000000000100000000000000000,
                                    0x0fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                ),
                                0x0fffff00000000000000000ffff000000000000ffffff00000ff00
                            ),
                            add(
                                and(
                                    mul(
                                        and(w, 0xffffff0000ff0000000000000000000000ff0000ff000000),
                                        0x10000000000010000000100100
                                    ),
                                    0x0fffff00000000000fff00000000000000000000000ffff00000000000000000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf00000ff0000000000ffff00fffff00fffff000000000f0000000000000f),
                                            0x01000000000000000000000010000000000000,
                                            0xffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xffffffff000000000ffffff000000000000fffff0000
                                    ),
                                    and(
                                        mulmod(
                                            and(w, 0xf00000ffffff00f000ffff00000000),
                                            0x01000000000001000000000000000000000010,
                                            0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xfffff00000000000000000ffff000000000000000f00000000000000ff
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(fieldsZ, 0x1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b),
                            sub(0x0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b, fieldsZ)
                        )
                    )
                    mstore(
                        add(dst, 576),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(shr(40, fieldsZ), 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                    mstore(
                        add(dst, 608),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(shr(20, fieldsZ), 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                    mstore(
                        add(dst, 640),
                        sub(
                            0x87e001000000000087e001000000000087e001000000000087e001,
                            and(fieldsZ, 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                        )
                    )
                }
                src := add(src, 210)
                dst := add(dst, 672)
                if eq(dst, end) { break }
            }
            // Only the first 10 bytes from the last window are selected.
            {
                let w :=
                    add(
                        and(calldataload(src), 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff),
                        and(
                            calldataload(add(src, 2)),
                            0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                        )
                    )
                let fieldsZ :=
                    or(
                        and(
                            mulmod(
                                and(w, 0xff000fff0000ffff000f00000000000000000000000000000000000000000000),
                                0x0100000001000000000000000000000000000000000000010000000100,
                                modulus
                            ),
                            0x0fffff000000000000000000000000000fffff
                        ),
                        and(
                            mulmod(
                                and(w, 0xf000ffff0000fff000ff0000000000000000000000000000000000000000),
                                0x100000001000000000100000001000,
                                modulus
                            ),
                            0x0fffff000000000000000000000000000fffff0000000000000000
                        )
                    )
                bad := or(
                    bad,
                    xor(
                        add(fieldsZ, 0x20000100000fff3b20000100000fff3b20000100000fff3b20000100000fff3b),
                        sub(0x0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b, fieldsZ)
                    )
                )
                mstore(
                    dst,
                    sub(
                        0x87e001000000000087e001000000000087e001000000000087e001,
                        and(fieldsZ, 0x0fffff00000000000fffff00000000000fffff00000000000fffff)
                    )
                )
            }
        }
        // Row i starts at zp + 192 + i*4096 + 2048, with its length
        // one word earlier. Keep the sixth slot reserved for the challenge.
        let src0 := sub(zBytes.offset, 2)
        // Include the 6 x 1056 bytes for one public row immediately
        // after the 6 x 4096 bytes of split operands used by _matrixCore65.
        mstore(0x40, add(zp, 0x7980))
        let p0 := add(zp, 2208)
        mstore(add(zp, 32), p0)
        flags := unpack(src0, p0)
        let p1 := add(zp, 6304)
        mstore(add(zp, 64), p1)
        flags := or(flags, unpack(add(src0, 640), p1))
        let p2 := add(zp, 10400)
        mstore(add(zp, 96), p2)
        flags := or(flags, unpack(add(src0, 1280), p2))
        let p3 := add(zp, 14496)
        mstore(add(zp, 128), p3)
        flags := or(flags, unpack(add(src0, 1920), p3))
        let p4 := add(zp, 18592)
        mstore(add(zp, 160), p4)
        flags := or(flags, unpack(add(src0, 2560), p4))
    }
    uint256 mask = 0x1000010000100000100001000010000010000100001000001000010000100000;
    normOk = (flags & mask) == 0;
}

/// @dev Caller always supplies the 61 bytes of signature[3248:3309].
///      Ignore the masks if validation fails.
function _parseHintCalldata65(bytes calldata hBytes) pure returns (bool ok, uint256[6] memory masks) {
    assembly ("memory-safe") {
        let start := hBytes.offset
        let counts := shr(208, calldataload(add(start, 55)))
        // Check the six cumulative counts and packed widths before dispatch.
        let d := sub(counts, shr(8, counts))
        let badCounts := and(or(counts, d), 0x808080808080)
        ok := iszero(or(badCounts, gt(byte(31, counts), 55)))
        if ok {
            // Zero padding occupies [weight,55). Check it in two overlapping
            // windows [0,32) and [23,55). Left-shift away every used byte.
            // EVM shifts >= 256 yield zero, so a fully used window vanishes.
            let weight := byte(31, counts)
            let bits := shl(3, weight)
            ok := iszero(
                or(
                    shl(bits, calldataload(start)),
                    shl(mul(gt(bits, 184), sub(bits, 184)), calldataload(add(start, 23)))
                )
            )
            // Generic rows include lengths 0 and 14..55. In a
            // strictly increasing row each one-hot bit exceeds the mask
            // of all previous indices. No first or final index is lost.
            function slow(j, end, curr) -> validSlow, maskSlow {
                let m := 0
                // The first one-hot bit is always greater than the empty mask.
                // Compare only the three adjacent pairs in the first full group.
                if lt(add(j, 3), end) {
                    {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        let x3 := shl(byte(3, w), 1)
                        curr := and(curr, and(gt(x1, x0), and(gt(x2, x1), gt(x3, x2))))
                        m := or(or(x0, x1), or(x2, x3))
                    }
                    j := add(j, 4)
                    for {} lt(add(j, 3), end) { j := add(j, 4) } {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        let x3 := shl(byte(3, w), 1)
                        curr := and(curr, and(and(gt(x0, m), gt(x1, x0)), and(gt(x2, x1), gt(x3, x2))))
                        m := or(m, or(or(x0, x1), or(x2, x3)))
                    }
                }
                if lt(add(j, 1), end) {
                    let w := calldataload(j)
                    let x0 := shl(byte(0, w), 1)
                    let x1 := shl(byte(1, w), 1)
                    curr := and(curr, and(gt(x0, m), gt(x1, x0)))
                    m := or(m, or(x0, x1))
                    j := add(j, 2)
                }
                if lt(j, end) {
                    let w := calldataload(j)
                    let x0 := shl(byte(0, w), 1)
                    curr := and(curr, gt(x0, m))
                    m := or(m, x0)
                }

                validSlow := curr
                maskSlow := m
            }
            // Common rows use a fixed number of bytes and no loop. The
            // packed order predicate is checked in verity/Order.lean.
            function row(j, n, curr) -> valid, m {
                switch and(n, 1)
                case 0 {
                    switch n
                    case 0x00000006 {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        let x3 := shl(byte(3, w), 1)
                        let x4 := shl(byte(4, w), 1)
                        let x5 := shl(byte(5, w), 1)
                        let x := shr(208, w)
                        let y := shr(8, x)
                        curr := and(
                            curr,
                            eq(0x010101010100, and(0x010101010100, xor(x, xor(y, sub(sub(x, y), 0x010101010101)))))
                        )
                        m := or(or(x0, or(x1, x2)), or(x3, or(x4, x5)))
                    }
                    case 0x00000004 {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        let x3 := shl(byte(3, w), 1)
                        curr := and(and(curr, gt(x1, x0)), and(gt(x2, x1), gt(x3, x2)))
                        m := or(or(x0, x1), or(x2, x3))
                    }
                    case 0x00000008 {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        let x3 := shl(byte(3, w), 1)
                        let x4 := shl(byte(4, w), 1)
                        let x5 := shl(byte(5, w), 1)
                        let x6 := shl(byte(6, w), 1)
                        let x7 := shl(byte(7, w), 1)
                        let x := shr(192, w)
                        let y := shr(8, x)
                        curr := and(
                            curr,
                            eq(
                                0x0101010101010100,
                                and(0x0101010101010100, xor(x, xor(y, sub(sub(x, y), 0x0101010101010101))))
                            )
                        )
                        m := or(or(or(x0, x1), or(x2, x3)), or(or(x4, x5), or(x6, x7)))
                    }
                    case 0x0000000a {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        let x3 := shl(byte(3, w), 1)
                        let x4 := shl(byte(4, w), 1)
                        let x5 := shl(byte(5, w), 1)
                        let x6 := shl(byte(6, w), 1)
                        let x7 := shl(byte(7, w), 1)
                        let x8 := shl(byte(8, w), 1)
                        let x9 := shl(byte(9, w), 1)
                        let x := shr(176, w)
                        let y := shr(8, x)
                        curr := and(
                            curr,
                            eq(
                                0x01010101010101010100,
                                and(0x01010101010101010100, xor(x, xor(y, sub(sub(x, y), 0x01010101010101010101))))
                            )
                        )
                        m := or(or(or(x0, x1), or(x2, or(x3, x4))), or(or(x5, x6), or(x7, or(x8, x9))))
                    }
                    case 0x00000002 {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        curr := and(curr, gt(x1, x0))
                        m := or(x0, x1)
                    }
                    case 0x0000000c {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        let x3 := shl(byte(3, w), 1)
                        let x4 := shl(byte(4, w), 1)
                        let x5 := shl(byte(5, w), 1)
                        let x6 := shl(byte(6, w), 1)
                        let x7 := shl(byte(7, w), 1)
                        let x8 := shl(byte(8, w), 1)
                        let x9 := shl(byte(9, w), 1)
                        let x10 := shl(byte(10, w), 1)
                        let x11 := shl(byte(11, w), 1)
                        let x := shr(160, w)
                        let y := shr(8, x)
                        curr := and(
                            curr,
                            eq(
                                0x010101010101010101010100,
                                and(
                                    0x010101010101010101010100,
                                    xor(x, xor(y, sub(sub(x, y), 0x010101010101010101010101)))
                                )
                            )
                        )
                        m := or(
                            or(or(x0, or(x1, x2)), or(x3, or(x4, x5))),
                            or(or(x6, or(x7, x8)), or(x9, or(x10, x11)))
                        )
                    }
                    default {
                        let okSlow, maskSlow := slow(j, add(j, n), curr)
                        curr := okSlow
                        m := maskSlow
                    }
                }
                default {
                    switch n
                    case 0x00000005 {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        let x3 := shl(byte(3, w), 1)
                        let x4 := shl(byte(4, w), 1)
                        let x := shr(216, w)
                        let y := shr(8, x)
                        curr := and(
                            curr,
                            eq(0x0101010100, and(0x0101010100, xor(x, xor(y, sub(sub(x, y), 0x0101010101)))))
                        )
                        m := or(or(x0, x1), or(x2, or(x3, x4)))
                    }
                    case 0x00000007 {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        let x3 := shl(byte(3, w), 1)
                        let x4 := shl(byte(4, w), 1)
                        let x5 := shl(byte(5, w), 1)
                        let x6 := shl(byte(6, w), 1)
                        let x := shr(200, w)
                        let y := shr(8, x)
                        curr := and(
                            curr,
                            eq(
                                0x01010101010100,
                                and(0x01010101010100, xor(x, xor(y, sub(sub(x, y), 0x01010101010101))))
                            )
                        )
                        m := or(or(x0, or(x1, x2)), or(or(x3, x4), or(x5, x6)))
                    }
                    case 0x00000009 {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        let x3 := shl(byte(3, w), 1)
                        let x4 := shl(byte(4, w), 1)
                        let x5 := shl(byte(5, w), 1)
                        let x6 := shl(byte(6, w), 1)
                        let x7 := shl(byte(7, w), 1)
                        let x8 := shl(byte(8, w), 1)
                        let x := shr(184, w)
                        let y := shr(8, x)
                        curr := and(
                            curr,
                            eq(
                                0x010101010101010100,
                                and(0x010101010101010100, xor(x, xor(y, sub(sub(x, y), 0x010101010101010101))))
                            )
                        )
                        m := or(or(or(x0, x1), or(x2, x3)), or(or(x4, x5), or(x6, or(x7, x8))))
                    }
                    case 0x00000003 {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        curr := and(curr, and(gt(x1, x0), gt(x2, x1)))
                        m := or(x0, or(x1, x2))
                    }
                    case 0x0000000b {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        let x3 := shl(byte(3, w), 1)
                        let x4 := shl(byte(4, w), 1)
                        let x5 := shl(byte(5, w), 1)
                        let x6 := shl(byte(6, w), 1)
                        let x7 := shl(byte(7, w), 1)
                        let x8 := shl(byte(8, w), 1)
                        let x9 := shl(byte(9, w), 1)
                        let x10 := shl(byte(10, w), 1)
                        let x := shr(168, w)
                        let y := shr(8, x)
                        curr := and(
                            curr,
                            eq(
                                0x0101010101010101010100,
                                and(0x0101010101010101010100, xor(x, xor(y, sub(sub(x, y), 0x0101010101010101010101))))
                            )
                        )
                        m := or(or(or(x0, x1), or(x2, or(x3, x4))), or(or(x5, or(x6, x7)), or(x8, or(x9, x10))))
                    }
                    case 0x00000001 {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        curr := curr
                        m := x0
                    }
                    case 0x0000000d {
                        let w := calldataload(j)
                        let x0 := shl(byte(0, w), 1)
                        let x1 := shl(byte(1, w), 1)
                        let x2 := shl(byte(2, w), 1)
                        let x3 := shl(byte(3, w), 1)
                        let x4 := shl(byte(4, w), 1)
                        let x5 := shl(byte(5, w), 1)
                        let x6 := shl(byte(6, w), 1)
                        let x7 := shl(byte(7, w), 1)
                        let x8 := shl(byte(8, w), 1)
                        let x9 := shl(byte(9, w), 1)
                        let x10 := shl(byte(10, w), 1)
                        let x11 := shl(byte(11, w), 1)
                        let x12 := shl(byte(12, w), 1)
                        let x := shr(152, w)
                        let y := shr(8, x)
                        curr := and(
                            curr,
                            eq(
                                0x01010101010101010101010100,
                                and(
                                    0x01010101010101010101010100,
                                    xor(x, xor(y, sub(sub(x, y), 0x01010101010101010101010101)))
                                )
                            )
                        )
                        m := or(
                            or(or(x0, or(x1, x2)), or(x3, or(x4, x5))),
                            or(or(x6, or(x7, x8)), or(or(x9, x10), or(x11, x12)))
                        )
                    }
                    default {
                        let okSlow, maskSlow := slow(j, add(j, n), curr)
                        curr := okSlow
                        m := maskSlow
                    }
                }
                valid := curr
            }
            // The previous end is the next start, including for empty rows.
            let m
            ok, m := row(start, byte(26, d), ok)
            mstore(masks, m)
            let e0 := add(start, byte(26, counts))
            ok, m := row(e0, byte(27, d), ok)
            mstore(add(masks, 32), m)
            let e1 := add(start, byte(27, counts))
            ok, m := row(e1, byte(28, d), ok)
            mstore(add(masks, 64), m)
            let e2 := add(start, byte(28, counts))
            ok, m := row(e2, byte(29, d), ok)
            mstore(add(masks, 96), m)
            let e3 := add(start, byte(29, counts))
            ok, m := row(e3, byte(30, d), ok)
            mstore(add(masks, 128), m)
            let e4 := add(start, byte(30, counts))
            ok, m := row(e4, byte(31, d), ok)
            mstore(add(masks, 160), m)
        }
    }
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
    (bool hOk, uint256[6] memory masks) = _parseHintCalldata65(signature[3248:3309]);
    if (!hOk) return (false, zp, masks);
    bool normOk;
    // The checked hint slice above already covers the end of z.
    bytes calldata z;
    assembly ("memory-safe") {
        z.offset := add(signature.offset, 48)
        z.length := 3200
    }
    (zp, normOk) = _unpackZRotCalldata65(z);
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
/// @param hintMasks the six hint masks (_parseHintCalldata65)
function dilithiumCore2DotCalldata65(
    bytes calldata key,
    uint256[][] memory zp,
    uint256[] memory c,
    uint256[6] memory hintMasks
) pure returns (bytes memory wPrimeBytes) {
    uint256 split;
    assembly ("memory-safe") {
        split := mload(0x40)
        mstore(0x40, add(split, 0x6000))
    }
    return _core2At65(key, zp, c, hintMasks, split);
}

/// @dev Only pass the result of _unpackZRotCalldata65 here. Other callers
///      must use dilithiumCore2DotCalldata65 with a separate split buffer.
///      For each 4 KiB slot the first pass only updates the upper 2 KiB.
///      Iteration j of the second pass reads [2048+256j, 2304+256j)
///      before writing [512j, 512j+512). The latter ends no later than
///      2304+256j for every j in 0..7, so future inputs stay intact.
///      This consumes the z rows, including their length words.
function _core2InPlace65(bytes calldata key, uint256[][] memory zp, uint256[] memory c, uint256[6] memory masks)
    pure
    returns (bytes memory)
{
    uint256 split;
    assembly ("memory-safe") { split := add(zp, 192) }
    return _core2At65(key, zp, c, masks, split);
}

function _core2At65(
    bytes calldata key,
    uint256[][] memory zp,
    uint256[] memory c,
    uint256[6] memory hintMasks,
    uint256 zs
) pure returns (bytes memory wPrimeBytes) {
    // Reserve 352 bytes before the table. After the forward transforms
    // we reuse the table length word and its first 480 bytes for w1.
    assembly ("memory-safe") {
        wPrimeBytes := add(mload(0x40), 32)
        mstore(0x40, add(wPrimeBytes, 320))
    }
    (uint256 tb, uint256 ti) = _tablesDot();
    unchecked {
        // A single checked access establishes the bounds of all five
        // row pointers. Read the other four from the same pointer table.
        uint256[] memory last = zp[4];
        uint256[] memory z;
        assembly ("memory-safe") { z := mload(add(zp, 32)) }
        nttFwMontPackedDotTb(z, tb, zs);
        assembly ("memory-safe") { z := mload(add(zp, 64)) }
        nttFwMontPackedDotTb(z, tb, zs + 0x1000);
        assembly ("memory-safe") { z := mload(add(zp, 96)) }
        nttFwMontPackedDotTb(z, tb, zs + 0x2000);
        assembly ("memory-safe") { z := mload(add(zp, 128)) }
        nttFwMontPackedDotTb(z, tb, zs + 0x3000);
        nttFwMontPackedDotTb(last, tb, zs + 0x4000);
        nttFwMontPackedDotTb(c, tb, zs + 0x5000);
    }
    // The 864-byte output area ends at tb + 480, followed by the
    // accumulator. Its length and 64 words end exactly at tb + 2560.
    assembly ("memory-safe") {
        tb := add(tb, 480)
        mstore(wPrimeBytes, 768)
        mstore(tb, 64)
    }
    // Each row consumes five consecutive polynomials from A and one
    // from t1. All offsets are relative to the first data word of A.
    unchecked {
        uint256 k;
        assembly ("memory-safe") { k := add(key.offset, 32) }
        _processRow65(k + 0 * POLY_BYTES65, zs, k + 30 * POLY_BYTES65, tb, ti, hintMasks, wPrimeBytes, 0);
        _processRow65(k + 5 * POLY_BYTES65, zs, k + 31 * POLY_BYTES65, tb, ti, hintMasks, wPrimeBytes, 1);
        _processRow65(k + 10 * POLY_BYTES65, zs, k + 32 * POLY_BYTES65, tb, ti, hintMasks, wPrimeBytes, 2);
        _processRow65(k + 15 * POLY_BYTES65, zs, k + 33 * POLY_BYTES65, tb, ti, hintMasks, wPrimeBytes, 3);
        _processRow65(k + 20 * POLY_BYTES65, zs, k + 34 * POLY_BYTES65, tb, ti, hintMasks, wPrimeBytes, 4);
        _processRow65(k + 25 * POLY_BYTES65, zs, k + 35 * POLY_BYTES65, tb, ti, hintMasks, wPrimeBytes, 5);
        // The next row overwrites each overlapping store except the last.
        assembly ("memory-safe") { calldatacopy(add(wPrimeBytes, 800), calldatasize(), 24) }
    }
}

/// @dev i is one of 0..5. The caller set the accumulator length to 64.
/// The matrix product and inverse write only its 64 data words.
function _processRow65(
    uint256 aRow,
    uint256 zs,
    uint256 t1,
    uint256 tb,
    uint256 ti,
    uint256[6] memory hintMasks,
    bytes memory wPrimeBytes,
    uint256 i
) pure {
    unchecked {
        uint256[] memory row;
        assembly ("memory-safe") { row := tb }
        _matvecRowDotCalldata65(aRow, zs, t1, row, ti + 256);
        nttInvPhaseTailTb(row, ti);
        uint256 mask;
        assembly ("memory-safe") { mask := mload(add(shl(5, i), hintMasks)) }
        _writePhaseHint16Overlap(mask, row, wPrimeBytes, i);
    }
}
