// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_dilithium_core_dot.sol
// Description: the ML-DSA-44 verification kernels of DECISIONS.md ADR-013, same
// results as the reference forms of ZKNOX_dilithium_core_packed.sol, which stay:
//
//   stage 1  dilithiumCore1DotCalldata44   hints parsed (_parseHintCalldata44), z decoded
//            from calldata without a byte reversal (_unpackZRotCalldata44)
//            ETHDilithium keeps dilithiumCore1DotCalldata and _unpackZRotCalldata
//   stage 2  dilithiumCore2DotCalldata / dilithiumCore2DotPacked
//     table  : _tablesDot                             one copy per verification
//     zHat_j : nttFwMontPackedDotTb(z_j)              canonical lanes, lane split
//     cHat   : nttFwMontPackedDotTb(c)
//     w_i    : _matvecRowDot*(row i), then nttInvPhaseTailTb
//     w1     : writePhaseHint44 on the fractional inverse output
//
// The in-word layers of both transforms are dot products
// (ZKNOX_NTT_dilithium_dot.sol); the matvec kernels below are generated
// (pythonref/ntt_mont/gen_core_dot.py).
pragma solidity ^0.8.25;

import {_parseHintCalldata44} from "./ZKNOX_hint_calldata.sol";

import {PubKey} from "./ZKNOX_dilithium_utils.sol";
import {phaseHintBuffer, writePhaseHint44} from "./ZKNOX_dilithium_phase_hint.sol";
import {nttFwMontPackedDotTb, nttInvPhaseTailTb, _tablesDot} from "./ZKNOX_NTT_dilithium_dot.sol";
import {
    BadLength,
    POLY_BYTES,
    _M18X4,
    _ZQG1,
    _RG2M1,
    _W1MA,
    _W1MB,
    _W1KA,
    _W1KB,
    _TOP48,
    _SPREADH,
    _R1
} from "./ZKNOX_dilithium_core_packed.sol";

// dot matvec kernels: even / odd key fields, the wanted lanes of the even
// accumulator, the offsets (q * 2^23 on the wanted lanes, 2^48 on the cross
// lanes), the bias of the difference branch (q * 2^26 on both 128-bit lanes),
// the constant of y0, the fields (t0, t1) of a table word
uint256 constant _DME = 0xffffffff00000000ffffffff;
uint256 constant _DMO = 0xffffffff00000000ffffffff00000000;
uint256 constant _DLN02 = 0xffffffffffffffff0000000000000000ffffffffffffffff;
uint256 constant _DOFFE = 0x000000000000000000003ff000800000000100000000000000003ff000800000;
uint256 constant _DOFFO = 0x0000000000003ff000800000000100000000000000003ff00080000000000000;
uint256 constant _DBIAS = 0x00000000000000000001ff800400000000000000000000000001ff8004000000;
uint256 constant _DT0 = 0x0100000000000000000000000000000001;
uint256 constant _DMP = 0x000000000000000000000000ffffffff000000000000000000000000ffffffff;

/// @dev Row i of A.z - c.t1 followed by the in-word pass of the inverse
///      transform, on the key left in the calldata: acc = the packed words the
///      rest of the inverse transform (nttInvMontPackedTailTb) starts from,
///      canonical lanes, the same values as _matvecRowInvCCalldata.
///      Products: as in _matvecRowSplit, two per multiply, on the second form of
///      the lane split (nttFwMontPackedDotTb: even word c0 | c2 << 64, odd
///      word c1 | c3 << 64, CANONICAL lanes). Against the key word masked to its
///      even fields (f0 at 0, f2 at 64) the even word gives c0 f0 at 0 and
///      c2 f2 at 128, against the odd fields (f1 at 32, f3 at 96) the odd word
///      gives c1 f1 at 32 and c3 f3 at 160; the cross products fall at 64 and
///      at 96. Lanes < q and fields < q: a product is < 2^46, four of them plus
///      q * 2^23 minus one stay in [0, 2^49), the cross lanes (eight products
///      plus 2^48 minus two) under 2^50, so nothing borrows or carries.
///      In-word pass: the four raw lanes x0 .. x3 of an output word are the
///      even accumulator (x0 at 0, x2 at 128) and the odd one shifted by 32
///      (x1 at 0, x3 at 128); their sum s and their difference dd (bias
///      q * 2^26) carry [x0 + x1, x2 + x3] and [x0 - x1, x2 - x3] on two
///      128-bit lanes. Each output is a two-term dot product:
///        y0 = s . [1, 1]        y1 = dd . [c', b']
///        y2 = s . [q - a', a']  y3 = dd . [q - a'c', a'b']
///      For y0, y1 and y3 reduce the top half of a 256-bit product
///      with a constant t0 | t1 << 128. For y2 reduce the entire truncated
///      product with K = k0 + B*k1 where B=2^128, K mod q = a' and
///      B*k0 mod q = -a' mod q. The masked sums are below 2^65, so the
///      upper dot product stays below 2^89 and cannot carry. The y0
///      constant is a literal. The others are loaded from _TW_DOT.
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

/// @dev _matvecRowDotCalldata on a key held in memory (readPubKeyPacked blobs,
///      ZKNOX_ethdilithium): same body, mload for calldataload. The row's four
///      polynomials are read at pa + j * 1056 and t1 at pa + dt, the layout of
///      the key blob; a row given otherwise (tests) is first copied into that
///      shape.
function _matvecRowDotMem(uint256[][] memory aRow, uint256 zs, uint256[] memory t1i, uint256[] memory acc, uint256 td)
    pure {
    assembly ("memory-safe") {
        let pa := add(mload(add(aRow, 32)), 32)
        if or(
            or(iszero(eq(mload(add(aRow, 64)), add(pa, 1024))), iszero(eq(mload(add(aRow, 96)), add(pa, 2080)))),
            iszero(eq(mload(add(aRow, 128)), add(pa, 3136)))
        ) {
            let scratch := mload(0x40)
            mstore(0x40, add(scratch, 0x1080))
            for { let j := 0 } lt(j, 4) { j := add(j, 1) } {
                mcopy(add(scratch, mul(j, 1056)), add(mload(add(aRow, add(32, shl(5, j)))), 32), 1024)
            }
            pa := scratch
        }
        let dt := sub(add(t1i, 32), pa)
        let pz := zs
        let pd := add(acc, 32)
        let tq := td
        for { let end := add(pd, 0x800) } lt(pd, end) {} {
            let P1 := mload(tq)
            let P2 := mload(add(tq, 0x20))
            let P3 := mload(add(tq, 0x40))
            {
                let a := mload(pa)
                let el := mul(mload(pz), and(a, _DME))
                let ol := mul(mload(add(pz, 0x20)), and(a, _DMO))
                a := shr(128, a)
                let eh := mul(mload(add(pz, 0x40)), and(a, _DME))
                let oh := mul(mload(add(pz, 0x60)), and(a, _DMO))
                a := mload(add(pa, 1056))
                el := add(el, mul(mload(add(pz, 0x1000)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x1020)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x1040)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x1060)), and(a, _DMO)))
                a := mload(add(pa, 2112))
                el := add(el, mul(mload(add(pz, 0x2000)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x2020)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x2040)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x2060)), and(a, _DMO)))
                a := mload(add(pa, 3168))
                el := add(el, mul(mload(add(pz, 0x3000)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x3020)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x3040)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x3060)), and(a, _DMO)))
                a := mload(add(pa, dt))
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
                let a := mload(add(pa, 32))
                let el := mul(mload(add(pz, 0x80)), and(a, _DME))
                let ol := mul(mload(add(pz, 0xa0)), and(a, _DMO))
                a := shr(128, a)
                let eh := mul(mload(add(pz, 0xc0)), and(a, _DME))
                let oh := mul(mload(add(pz, 0xe0)), and(a, _DMO))
                a := mload(add(pa, 1088))
                el := add(el, mul(mload(add(pz, 0x1080)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x10a0)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x10c0)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x10e0)), and(a, _DMO)))
                a := mload(add(pa, 2144))
                el := add(el, mul(mload(add(pz, 0x2080)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x20a0)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x20c0)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x20e0)), and(a, _DMO)))
                a := mload(add(pa, 3200))
                el := add(el, mul(mload(add(pz, 0x3080)), and(a, _DME)))
                ol := add(ol, mul(mload(add(pz, 0x30a0)), and(a, _DMO)))
                a := shr(128, a)
                eh := add(eh, mul(mload(add(pz, 0x30c0)), and(a, _DME)))
                oh := add(oh, mul(mload(add(pz, 0x30e0)), and(a, _DMO)))
                a := mload(add(add(pa, dt), 32))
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

// Legacy 18-byte decoder masks imported by test/zdecoder_diff.t.sol.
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

/// @dev _unpackZPackedLazyCalldata (ZKNOX_dilithium_core_packed.sol)
///      without the byte reversal of the 32-byte word: same four packed
///      polynomials, lazy lanes q + gamma1 - f in (0, 2q), same strict norm
///      check (f in [79, 262065] on every coefficient). Overlapping
///      loads start one byte before and after the start of each 27-byte window.
///      Five sparse products per twelve coefficients. The caller provides a
///      slice behind the selector. The masks discard all surrounding bytes.
function _unpackZRotCalldata(bytes calldata zBytes) pure returns (uint256[][] memory zp, bool normOk) {
    if (zBytes.length != 2304) revert BadLength();
    // Five 4096-byte slots follow the pointer table. Store each z in the
    // upper half of its future split slot. The fifth slot is for the challenge.
    uint256 flags;
    assembly ("memory-safe") {
        zp := mload(0x40)
        mstore(zp, 4)
        // Each call consumes 576 bytes in seven 81-byte iterations and a 9-byte tail.
        // Return the OR of failed checks in the same bit positions for
        // every row, then apply the norm mask once across all four.
        function unpack(src, ptr) -> bad {
            mstore(ptr, 64)
            let dst := add(ptr, 32)
            let modulus := mload(0)
            let end := add(dst, 2016)
            // In each 27-byte window the byte-pair swap splits every
            // 18-bit field into two pieces. Five sparse products rotate
            // all 24 pieces directly into a single norm-check word.
            // Each lane stores fields i, i+8 and i+4 at bits 0, 18 and
            // 36 respectively. Products occupy disjoint output masks.
            // Full-word stores overwrite all destination bytes.
            //
            // For f in [79, 262065], f+(2^18-79) carries and
            // (2^18-79)-f never borrows. Pack three consecutive 18-bit
            // slots in each lane. Pre-subtract the expected incoming
            // carry from the additive bias in bits 18, 36 and 54.
            // Thus both results agree in those bits iff all fields pass:
            // the first invalid field flips the next bit of the XOR.
            // In the tail, raise both unused additive biases by the
            // even value 80 so the zero placeholders also carry.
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
                                    and(w, 0xffff00000000ffc0000000000fffc000000000000000000f0000000000000000),
                                    0x400000004000000000000000000000000000000004000000000000100010000,
                                    modulus
                                ),
                                0x30000003ff0000000000000000003ffc0f00000000000000000000ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xffff0000000000000000000000000000000000000000ffc000ff00000000),
                                        0x100000001000000000000000400000000001000000000000,
                                        modulus
                                    ),
                                    0xffffc000000000000000000000000000000003fff0000000000030000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf0000ff00000000003fff0000ffff000300000000000000000000),
                                            0x40000000400000000000040001000000000000000010000000000,
                                            modulus
                                        ),
                                        0x3fff0000000000000000000003c00000000ffffffc0000
                                    ),
                                    add(
                                        and(
                                            mulmod(
                                                and(w, 0xfff0000000ff03fff00000000000000000000000003f000000000000),
                                                0x10000000100000004000000000000000000004000100,
                                                modulus
                                            ),
                                            0x3fc00000000ffc0000fff0000000000000000003ff00000000000
                                        ),
                                        and(
                                            mulmod(
                                                and(w, 0x3f0000fc0000000000ffff0000fffcfff00000000000000000),
                                                0x1000040000000000000000400000000040000000000000000001,
                                                modulus
                                            ),
                                            0x3fffc000000000000000003ffff000000003f0fffc00000000000000000000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x7ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1),
                            sub(0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1, group)
                        )
                    )
                    mstore(dst, sub(_ZQG1, and(group, _M18X4)))
                    mstore(add(dst, 32), sub(_ZQG1, and(shr(36, group), _M18X4)))
                    mstore(add(dst, 64), sub(_ZQG1, and(shr(18, group), _M18X4)))
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 27)),
                                0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
                            ),
                            and(
                                calldataload(add(src, 29)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xffff00000000ffc0000000000fffc000000000000000000f0000000000000000),
                                    0x400000004000000000000000000000000000000004000000000000100010000,
                                    modulus
                                ),
                                0x30000003ff0000000000000000003ffc0f00000000000000000000ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xffff0000000000000000000000000000000000000000ffc000ff00000000),
                                        0x100000001000000000000000400000000001000000000000,
                                        modulus
                                    ),
                                    0xffffc000000000000000000000000000000003fff0000000000030000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf0000ff00000000003fff0000ffff000300000000000000000000),
                                            0x40000000400000000000040001000000000000000010000000000,
                                            modulus
                                        ),
                                        0x3fff0000000000000000000003c00000000ffffffc0000
                                    ),
                                    add(
                                        and(
                                            mulmod(
                                                and(w, 0xfff0000000ff03fff00000000000000000000000003f000000000000),
                                                0x10000000100000004000000000000000000004000100,
                                                modulus
                                            ),
                                            0x3fc00000000ffc0000fff0000000000000000003ff00000000000
                                        ),
                                        and(
                                            mulmod(
                                                and(w, 0x3f0000fc0000000000ffff0000fffcfff00000000000000000),
                                                0x1000040000000000000000400000000040000000000000000001,
                                                modulus
                                            ),
                                            0x3fffc000000000000000003ffff000000003f0fffc00000000000000000000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x7ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1),
                            sub(0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1, group)
                        )
                    )
                    mstore(add(dst, 96), sub(_ZQG1, and(group, _M18X4)))
                    mstore(add(dst, 128), sub(_ZQG1, and(shr(36, group), _M18X4)))
                    mstore(add(dst, 160), sub(_ZQG1, and(shr(18, group), _M18X4)))
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 54)),
                                0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
                            ),
                            and(
                                calldataload(add(src, 56)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xffff00000000ffc0000000000fffc000000000000000000f0000000000000000),
                                    0x400000004000000000000000000000000000000004000000000000100010000,
                                    modulus
                                ),
                                0x30000003ff0000000000000000003ffc0f00000000000000000000ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xffff0000000000000000000000000000000000000000ffc000ff00000000),
                                        0x100000001000000000000000400000000001000000000000,
                                        modulus
                                    ),
                                    0xffffc000000000000000000000000000000003fff0000000000030000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf0000ff00000000003fff0000ffff000300000000000000000000),
                                            0x40000000400000000000040001000000000000000010000000000,
                                            modulus
                                        ),
                                        0x3fff0000000000000000000003c00000000ffffffc0000
                                    ),
                                    add(
                                        and(
                                            mulmod(
                                                and(w, 0xfff0000000ff03fff00000000000000000000000003f000000000000),
                                                0x10000000100000004000000000000000000004000100,
                                                modulus
                                            ),
                                            0x3fc00000000ffc0000fff0000000000000000003ff00000000000
                                        ),
                                        and(
                                            mulmod(
                                                and(w, 0x3f0000fc0000000000ffff0000fffcfff00000000000000000),
                                                0x1000040000000000000000400000000040000000000000000001,
                                                modulus
                                            ),
                                            0x3fffc000000000000000003ffff000000003f0fffc00000000000000000000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x7ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1),
                            sub(0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1, group)
                        )
                    )
                    mstore(add(dst, 192), sub(_ZQG1, and(group, _M18X4)))
                    mstore(add(dst, 224), sub(_ZQG1, and(shr(36, group), _M18X4)))
                    mstore(add(dst, 256), sub(_ZQG1, and(shr(18, group), _M18X4)))
                }
                src := add(src, 81)
                dst := add(dst, 288)
                if eq(dst, end) { break }
            }
            // The 9-byte tail uses a one-byte shift to align the final four fields.
            let w :=
                add(
                    and(calldataload(sub(src, 1)), 0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff),
                    and(calldataload(add(src, 1)), 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00)
                )
            let v :=
                add(
                    and(
                        mulmod(
                            and(w, 0xff00fc00f000c000000000000000000000000000000000000000000000000000),
                            0x4000000000000000000100000000000000000004000000000000000000100,
                            modulus
                        ),
                        0x3000000000000000f000000000000003f00000000000000ff
                    ),
                    and(
                        mulmod(
                            and(w, 0x3ff0fff3fffffff00000000000000000000000000000000000000000000),
                            0x10000000000000000000400000000000000000010000040000,
                            modulus
                        ),
                        0x3fffc000000000003fff0000000000003ffc0000000000003ff00
                    )
                )
            bad := or(
                bad,
                xor(
                    add(v, 0x8000100003ffb1008000100003ffb1008000100003ffb1008000100003ffb1),
                    sub(0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1, v)
                )
            )
            mstore(dst, sub(_ZQG1, v))
        }
        // Row i starts at zp + 160 + i*4096 + 2048, with its length
        // one word earlier. Keep the fifth slot reserved for the challenge.
        // Cache the rotation modulus once for all four unpack calls.
        mstore(0, not(0))
        let src0 := sub(zBytes.offset, 1)
        // Include the 5 x 1056 bytes for one public row immediately
        // after the 5 x 4096 bytes of split operands used by the matrix kernel.
        mstore(0x40, add(zp, 0x6540))
        let p0 := add(zp, 2176)
        mstore(add(zp, 32), p0)
        flags := unpack(src0, p0)
        let p1 := add(zp, 6272)
        mstore(add(zp, 64), p1)
        flags := or(flags, unpack(add(src0, 576), p1))
        let p2 := add(zp, 10368)
        mstore(add(zp, 96), p2)
        flags := or(flags, unpack(add(src0, 1152), p2))
        let p3 := add(zp, 14464)
        mstore(add(zp, 128), p3)
        flags := or(flags, unpack(add(src0, 1728), p3))
    }
    uint256 mask = 0x40001000040000004000100004000000400010000400000040001000040000;
    normOk = (flags & mask) == 0;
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
    (bool hOk, uint256[4] memory masks) = _parseHintCalldata44(signature[2336:2420]);
    if (!hOk) return (false, zp, masks);
    bool normOk;
    (zp, normOk) = _unpackZRotCalldata(signature[32:2336]);
    ok = normOk;
    hintMasks = masks;
}

/// @dev _unpackZPackedLazyCalldata (ZKNOX_dilithium_core_packed.sol)
///      without the byte reversal of the 32-byte word: same four packed
///      polynomials, lazy lanes q + gamma1 - f in (0, 2q), same strict norm
///      check (f in [79, 262065] on every coefficient). Overlapping
///      loads start six and four bytes before each 27-byte window.
///      Five sparse products per twelve coefficients. The caller provides a
///      slice after the 32-byte challenge. The masks discard all surrounding bytes.
function _unpackZRotCalldata44(bytes calldata zBytes) pure returns (uint256[][] memory zp, bool normOk) {
    if (zBytes.length != 2304) revert BadLength();
    // Five 4096-byte slots follow the pointer table. Store each z in the
    // upper half of its future split slot. The fifth slot is for the challenge.
    uint256 flags;
    assembly ("memory-safe") {
        zp := mload(0x40)
        mstore(zp, 4)
        // Each call consumes 576 bytes in three 189-byte iterations and a 9-byte tail.
        // Return the OR of failed checks in the same bit positions for
        // every row, then apply the norm mask once across all four.
        function unpack(src, ptr) -> bad {
            mstore(ptr, 64)
            let dst := add(ptr, 32)
            let modulus := not(0)
            let end := add(dst, 2016)
            // In each 27-byte window the byte-pair swap splits every
            // 18-bit field into two pieces. Five sparse products rotate
            // all 24 pieces directly into a single norm-check word.
            // Three products rotate modulo 2^k - 1 with k = 202, 220, 240.
            // Two regular multiplications discard all high copies.
            // Each lane stores fields i, i+8 and i+4 at bits 0, 18 and
            // 36 respectively. Products occupy disjoint output masks.
            // Full-word stores overwrite all destination bytes.
            //
            // For f in [79, 262065], f+(2^18-79) carries and
            // (2^18-79)-f never borrows. Pack three consecutive 18-bit
            // slots in each lane. Pre-subtract the expected incoming
            // carry from the additive bias in bits 18, 36 and 54.
            // Thus both results agree in those bits iff all fields pass:
            // the first invalid field flips the next bit of the XOR.
            // In the tail, raise both unused additive biases by the
            // even value 80 so the zero placeholders also carry.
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
                                    and(w, 0xff00ffff0000000000000000fffcffff000000000000000000000000),
                                    0x100000000000000000000000000000010000000000040000,
                                    0x3ffffffffffffffffffffffffffffffffffffffffffffffffff
                                ),
                                0xfff000000000003ffff00000003f000000000003ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xfff0000ffff0000000000000000ff0003ff000000000000),
                                        0x40000000400000000000040000000000000004000000000000,
                                        0xfffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                    ),
                                    0x3fffc0000000000000000000000000003ffc00000000ffffc0000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf0003fff0000ffff000300000000000000000000c000ffff),
                                            0x100000001000000010000000000000000000000000000000000000,
                                            0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xffffc0000000000000003ffff0000000000000000003ffff000000000
                                    ),
                                    add(
                                        and(
                                            mul(
                                                and(w, 0xc0000000000000000000ffff0000fc00000000000000),
                                                0x400000000001000000000000000001040000
                                            ),
                                            0x3ff000000003003f0000000000000000000000fc00000000000000000000
                                        ),
                                        and(
                                            mul(
                                                and(w, 0xff0000ffff3fff0000),
                                                0x40000000004000000040000000000100000000000000
                                            ),
                                            0x3fc000000000000000000ffffc00000000000fff0000000000000000000000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x7ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1),
                            sub(0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1, group)
                        )
                    )
                    mstore(dst, sub(_ZQG1, and(group, _M18X4)))
                    mstore(add(dst, 32), sub(_ZQG1, and(shr(36, group), _M18X4)))
                    mstore(add(dst, 64), sub(_ZQG1, and(shr(18, group), _M18X4)))
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 27)),
                                0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
                            ),
                            and(
                                calldataload(add(src, 29)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xff00ffff0000000000000000fffcffff000000000000000000000000),
                                    0x100000000000000000000000000000010000000000040000,
                                    0x3ffffffffffffffffffffffffffffffffffffffffffffffffff
                                ),
                                0xfff000000000003ffff00000003f000000000003ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xfff0000ffff0000000000000000ff0003ff000000000000),
                                        0x40000000400000000000040000000000000004000000000000,
                                        0xfffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                    ),
                                    0x3fffc0000000000000000000000000003ffc00000000ffffc0000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf0003fff0000ffff000300000000000000000000c000ffff),
                                            0x100000001000000010000000000000000000000000000000000000,
                                            0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xffffc0000000000000003ffff0000000000000000003ffff000000000
                                    ),
                                    add(
                                        and(
                                            mul(
                                                and(w, 0xc0000000000000000000ffff0000fc00000000000000),
                                                0x400000000001000000000000000001040000
                                            ),
                                            0x3ff000000003003f0000000000000000000000fc00000000000000000000
                                        ),
                                        and(
                                            mul(
                                                and(w, 0xff0000ffff3fff0000),
                                                0x40000000004000000040000000000100000000000000
                                            ),
                                            0x3fc000000000000000000ffffc00000000000fff0000000000000000000000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x7ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1),
                            sub(0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1, group)
                        )
                    )
                    mstore(add(dst, 96), sub(_ZQG1, and(group, _M18X4)))
                    mstore(add(dst, 128), sub(_ZQG1, and(shr(36, group), _M18X4)))
                    mstore(add(dst, 160), sub(_ZQG1, and(shr(18, group), _M18X4)))
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 54)),
                                0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
                            ),
                            and(
                                calldataload(add(src, 56)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xff00ffff0000000000000000fffcffff000000000000000000000000),
                                    0x100000000000000000000000000000010000000000040000,
                                    0x3ffffffffffffffffffffffffffffffffffffffffffffffffff
                                ),
                                0xfff000000000003ffff00000003f000000000003ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xfff0000ffff0000000000000000ff0003ff000000000000),
                                        0x40000000400000000000040000000000000004000000000000,
                                        0xfffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                    ),
                                    0x3fffc0000000000000000000000000003ffc00000000ffffc0000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf0003fff0000ffff000300000000000000000000c000ffff),
                                            0x100000001000000010000000000000000000000000000000000000,
                                            0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xffffc0000000000000003ffff0000000000000000003ffff000000000
                                    ),
                                    add(
                                        and(
                                            mul(
                                                and(w, 0xc0000000000000000000ffff0000fc00000000000000),
                                                0x400000000001000000000000000001040000
                                            ),
                                            0x3ff000000003003f0000000000000000000000fc00000000000000000000
                                        ),
                                        and(
                                            mul(
                                                and(w, 0xff0000ffff3fff0000),
                                                0x40000000004000000040000000000100000000000000
                                            ),
                                            0x3fc000000000000000000ffffc00000000000fff0000000000000000000000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x7ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1),
                            sub(0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1, group)
                        )
                    )
                    mstore(add(dst, 192), sub(_ZQG1, and(group, _M18X4)))
                    mstore(add(dst, 224), sub(_ZQG1, and(shr(36, group), _M18X4)))
                    mstore(add(dst, 256), sub(_ZQG1, and(shr(18, group), _M18X4)))
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 81)),
                                0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
                            ),
                            and(
                                calldataload(add(src, 83)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xff00ffff0000000000000000fffcffff000000000000000000000000),
                                    0x100000000000000000000000000000010000000000040000,
                                    0x3ffffffffffffffffffffffffffffffffffffffffffffffffff
                                ),
                                0xfff000000000003ffff00000003f000000000003ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xfff0000ffff0000000000000000ff0003ff000000000000),
                                        0x40000000400000000000040000000000000004000000000000,
                                        0xfffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                    ),
                                    0x3fffc0000000000000000000000000003ffc00000000ffffc0000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf0003fff0000ffff000300000000000000000000c000ffff),
                                            0x100000001000000010000000000000000000000000000000000000,
                                            0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xffffc0000000000000003ffff0000000000000000003ffff000000000
                                    ),
                                    add(
                                        and(
                                            mul(
                                                and(w, 0xc0000000000000000000ffff0000fc00000000000000),
                                                0x400000000001000000000000000001040000
                                            ),
                                            0x3ff000000003003f0000000000000000000000fc00000000000000000000
                                        ),
                                        and(
                                            mul(
                                                and(w, 0xff0000ffff3fff0000),
                                                0x40000000004000000040000000000100000000000000
                                            ),
                                            0x3fc000000000000000000ffffc00000000000fff0000000000000000000000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x7ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1),
                            sub(0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1, group)
                        )
                    )
                    mstore(add(dst, 288), sub(_ZQG1, and(group, _M18X4)))
                    mstore(add(dst, 320), sub(_ZQG1, and(shr(36, group), _M18X4)))
                    mstore(add(dst, 352), sub(_ZQG1, and(shr(18, group), _M18X4)))
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 108)),
                                0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
                            ),
                            and(
                                calldataload(add(src, 110)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xff00ffff0000000000000000fffcffff000000000000000000000000),
                                    0x100000000000000000000000000000010000000000040000,
                                    0x3ffffffffffffffffffffffffffffffffffffffffffffffffff
                                ),
                                0xfff000000000003ffff00000003f000000000003ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xfff0000ffff0000000000000000ff0003ff000000000000),
                                        0x40000000400000000000040000000000000004000000000000,
                                        0xfffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                    ),
                                    0x3fffc0000000000000000000000000003ffc00000000ffffc0000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf0003fff0000ffff000300000000000000000000c000ffff),
                                            0x100000001000000010000000000000000000000000000000000000,
                                            0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xffffc0000000000000003ffff0000000000000000003ffff000000000
                                    ),
                                    add(
                                        and(
                                            mul(
                                                and(w, 0xc0000000000000000000ffff0000fc00000000000000),
                                                0x400000000001000000000000000001040000
                                            ),
                                            0x3ff000000003003f0000000000000000000000fc00000000000000000000
                                        ),
                                        and(
                                            mul(
                                                and(w, 0xff0000ffff3fff0000),
                                                0x40000000004000000040000000000100000000000000
                                            ),
                                            0x3fc000000000000000000ffffc00000000000fff0000000000000000000000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x7ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1),
                            sub(0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1, group)
                        )
                    )
                    mstore(add(dst, 384), sub(_ZQG1, and(group, _M18X4)))
                    mstore(add(dst, 416), sub(_ZQG1, and(shr(36, group), _M18X4)))
                    mstore(add(dst, 448), sub(_ZQG1, and(shr(18, group), _M18X4)))
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 135)),
                                0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
                            ),
                            and(
                                calldataload(add(src, 137)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xff00ffff0000000000000000fffcffff000000000000000000000000),
                                    0x100000000000000000000000000000010000000000040000,
                                    0x3ffffffffffffffffffffffffffffffffffffffffffffffffff
                                ),
                                0xfff000000000003ffff00000003f000000000003ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xfff0000ffff0000000000000000ff0003ff000000000000),
                                        0x40000000400000000000040000000000000004000000000000,
                                        0xfffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                    ),
                                    0x3fffc0000000000000000000000000003ffc00000000ffffc0000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf0003fff0000ffff000300000000000000000000c000ffff),
                                            0x100000001000000010000000000000000000000000000000000000,
                                            0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xffffc0000000000000003ffff0000000000000000003ffff000000000
                                    ),
                                    add(
                                        and(
                                            mul(
                                                and(w, 0xc0000000000000000000ffff0000fc00000000000000),
                                                0x400000000001000000000000000001040000
                                            ),
                                            0x3ff000000003003f0000000000000000000000fc00000000000000000000
                                        ),
                                        and(
                                            mul(
                                                and(w, 0xff0000ffff3fff0000),
                                                0x40000000004000000040000000000100000000000000
                                            ),
                                            0x3fc000000000000000000ffffc00000000000fff0000000000000000000000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x7ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1),
                            sub(0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1, group)
                        )
                    )
                    mstore(add(dst, 480), sub(_ZQG1, and(group, _M18X4)))
                    mstore(add(dst, 512), sub(_ZQG1, and(shr(36, group), _M18X4)))
                    mstore(add(dst, 544), sub(_ZQG1, and(shr(18, group), _M18X4)))
                }
                {
                    let w :=
                        add(
                            and(
                                calldataload(add(src, 162)),
                                0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
                            ),
                            and(
                                calldataload(add(src, 164)),
                                0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
                            )
                        )
                    let group :=
                        add(
                            and(
                                mulmod(
                                    and(w, 0xff00ffff0000000000000000fffcffff000000000000000000000000),
                                    0x100000000000000000000000000000010000000000040000,
                                    0x3ffffffffffffffffffffffffffffffffffffffffffffffffff
                                ),
                                0xfff000000000003ffff00000003f000000000003ffff
                            ),
                            add(
                                and(
                                    mulmod(
                                        and(w, 0xfff0000ffff0000000000000000ff0003ff000000000000),
                                        0x40000000400000000000040000000000000004000000000000,
                                        0xfffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                    ),
                                    0x3fffc0000000000000000000000000003ffc00000000ffffc0000
                                ),
                                add(
                                    and(
                                        mulmod(
                                            and(w, 0xf0003fff0000ffff000300000000000000000000c000ffff),
                                            0x100000001000000010000000000000000000000000000000000000,
                                            0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
                                        ),
                                        0xffffc0000000000000003ffff0000000000000000003ffff000000000
                                    ),
                                    add(
                                        and(
                                            mul(
                                                and(w, 0xc0000000000000000000ffff0000fc00000000000000),
                                                0x400000000001000000000000000001040000
                                            ),
                                            0x3ff000000003003f0000000000000000000000fc00000000000000000000
                                        ),
                                        and(
                                            mul(
                                                and(w, 0xff0000ffff3fff0000),
                                                0x40000000004000000040000000000100000000000000
                                            ),
                                            0x3fc000000000000000000ffffc00000000000fff0000000000000000000000
                                        )
                                    )
                                )
                            )
                        )
                    bad := or(
                        bad,
                        xor(
                            add(group, 0x7ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1),
                            sub(0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1, group)
                        )
                    )
                    mstore(add(dst, 576), sub(_ZQG1, and(group, _M18X4)))
                    mstore(add(dst, 608), sub(_ZQG1, and(shr(36, group), _M18X4)))
                    mstore(add(dst, 640), sub(_ZQG1, and(shr(18, group), _M18X4)))
                }
                src := add(src, 189)
                dst := add(dst, 672)
                if eq(dst, end) { break }
            }
            // Tail loads at offsets -2 and 0 isolate the last nine bytes.
            let w :=
                add(
                    and(calldataload(add(src, 4)), 0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff),
                    and(calldataload(add(src, 6)), 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00)
                )
            let v :=
                add(
                    and(
                        mulmod(
                            and(w, 0xff00fc00f000c000000000000000000000000000000000000000000000000000),
                            0x4000000000000000000100000000000000000004000000000000000000100,
                            modulus
                        ),
                        0x3000000000000000f000000000000003f00000000000000ff
                    ),
                    and(
                        mulmod(
                            and(w, 0x3ff0fff3fffffff00000000000000000000000000000000000000000000),
                            0x10000000000000000000400000000000000000010000040000,
                            modulus
                        ),
                        0x3fffc000000000003fff0000000000003ffc0000000000003ff00
                    )
                )
            bad := or(
                bad,
                xor(
                    add(v, 0x8000100003ffb1008000100003ffb1008000100003ffb1008000100003ffb1),
                    sub(0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1, v)
                )
            )
            mstore(dst, sub(_ZQG1, v))
        }
        // Row i starts at zp + 160 + i*4096 + 2048, with its length
        // one word earlier. Keep the fifth slot reserved for the challenge.
        let src0 := sub(zBytes.offset, 6)
        // Include the 5 x 1056 bytes for one public row immediately
        // after the 5 x 4096 bytes of split operands used by the matrix kernel.
        mstore(0x40, add(zp, 0x6540))
        let p0 := add(zp, 2176)
        mstore(add(zp, 32), p0)
        flags := unpack(src0, p0)
        let p1 := add(zp, 6272)
        mstore(add(zp, 64), p1)
        flags := or(flags, unpack(add(src0, 576), p1))
        let p2 := add(zp, 10368)
        mstore(add(zp, 96), p2)
        flags := or(flags, unpack(add(src0, 1152), p2))
        let p3 := add(zp, 14464)
        mstore(add(zp, 128), p3)
        flags := or(flags, unpack(add(src0, 1728), p3))
    }
    uint256 mask = 0x40001000040000004000100004000000400010000400000040001000040000;
    normOk = (flags & mask) == 0;
}

/// @notice First stage of the verification on the signature left in the
///         calldata, the form of dilithiumCore1PackedCalldata with the z
///         specialized decoder above: hint encoding validated (weight <= omega) and
///         turned into four masks, z decoded packed (lazy lanes) with its norm
///         checked; false means reject.
/// @param signature the 2420-byte signature, c~ (32) || z (2304) || h (84)
function dilithiumCore1DotCalldata44(bytes calldata signature)
    pure
    returns (bool ok, uint256[][] memory zp, uint256[4] memory hintMasks)
{
    (bool hOk, uint256[4] memory masks) = _parseHintCalldata44(signature[2336:2420]);
    if (!hOk) return (false, zp, masks);
    bool normOk;
    (zp, normOk) = _unpackZRotCalldata44(signature[32:2336]);
    ok = normOk;
    hintMasks = masks;
}

/// @notice w1Encode(UseHint(h, w)), FIPS 204, ML-DSA-44: the 768 bytes of
///         useHintPacked (ZKNOX_dilithium_core_packed.sol), with HighBits read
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
///         pythonref/ntt_mont/model_ntt_dot.py); products < 2^54 per lane.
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
/// @param hintMasks the four hint masks (_parseHintCalldata44)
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
    // the four rows land in the packed z arrays, dead since the split
    wPrimeBytes = phaseHintBuffer(768);
    uint256 aRow;
    uint256 t1;
    assembly ("memory-safe") {
        aRow := add(key.offset, 32)
        t1 := add(key.offset, add(mul(16, POLY_BYTES), 32))
    }
    for (uint256 i = 0; i < 4; i++) {
        uint256[] memory row = zp[i];
        _matvecRowDotCalldata(aRow, zs, t1, row, ti + 256);
        nttInvPhaseTailTb(row, ti);
        writePhaseHint44(hintMasks[i], row, wPrimeBytes, i);
        unchecked {
            aRow += 4 * POLY_BYTES;
            t1 += POLY_BYTES;
        }
    }
}

/// @notice dilithiumCore2Packed with the dot kernels, on a decoded key
///         (readPubKeyPacked, ZKNOX_ethdilithium).
function dilithiumCore2DotPacked(
    PubKey memory pk,
    uint256[][] memory zp,
    uint256[] memory c,
    uint256[4] memory hintMasks
) pure returns (bytes memory wPrimeBytes) {
    (uint256 tb, uint256 ti) = _tablesDot();
    if (c.length != 64 || zp.length != 4) revert BadLength();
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
    wPrimeBytes = phaseHintBuffer(768);
    for (uint256 i = 0; i < 4; i++) {
        uint256[] memory row = zp[i];
        uint256[][] memory aRow = pk.aHat[i];
        if (aRow[0].length != 32 || aRow[1].length != 32 || aRow[2].length != 32 || aRow[3].length != 32) {
            revert BadLength();
        }
        if (pk.t1[i].length != 32) revert BadLength();
        _matvecRowDotMem(aRow, zs, pk.t1[i], row, ti + 256);
        nttInvPhaseTailTb(row, ti);
        writePhaseHint44(hintMasks[i], row, wPrimeBytes, i);
    }
}
