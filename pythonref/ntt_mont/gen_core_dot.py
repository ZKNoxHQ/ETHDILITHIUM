#!/usr/bin/env python3
# gen_core_dot.py -- emits the kernel files of DECISIONS.md ADR-013:
#
#   python3 pythonref/ntt_mont/gen_core_dot.py > src/ZKNOX_dilithium_core_dot.sol \
#       && forge fmt src/ZKNOX_dilithium_core_dot.sol
#   python3 pythonref/ntt_mont/gen_core_dot.py 65 > src/ZKNOX_dilithium65_core_dot.sol \
#       && forge fmt src/ZKNOX_dilithium65_core_dot.sol
#   python3 pythonref/ntt_mont/gen_core_dot.py 87 > src/ZKNOX_dilithium87_core_dot.sol \
#       && forge fmt src/ZKNOX_dilithium87_core_dot.sol
#
# Each file is the generated matvec kernels (one unrolled body: the columns of
# A and the c.t1 term per key word, then the in-word pass of the inverse
# transform) between two hand-written parts kept beside this script:
#   ML-DSA-44  core_dot_head.sol.in, core_dot_tail.sol.in     (4 columns,
#              calldata key and memory key)
#   ML-DSA-65  core65_dot_head.sol.in, core65_dot_tail.sol.in (5 columns,
#              calldata key)
#   ML-DSA-87  core87_dot_head.sol.in, core87_dot_tail.sol.in (7 columns,
#              calldata key)
# The head holds the header and the imports, the tail the z decoder and the
# two stages. pythonref/ntt_mont/model_ntt_dot.py checks the constants and the
# bounds of what is emitted here.
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))

q = 8380417


def hx(v, n=64):
    return "0x" + format(v, "0%dx" % n)


ME = 0xFFFFFFFF | (0xFFFFFFFF << 64)
MO = (0xFFFFFFFF << 32) | (0xFFFFFFFF << 96)
LN02 = (2**64 - 1) | ((2**64 - 1) << 128)
OFFW = q << 23          # >= one product (q - 1)^2, multiple of q
OFFX = 1 << 48          # cross lanes: >= two products
OFFE = OFFW | (OFFX << 64) | (OFFW << 128)
OFFO = (OFFW << 32) | (OFFX << 96) | (OFFW << 160)
BIAS = (q << 26) | ((q << 26) << 128)   # >= a raw lane (4 products + OFFW), multiple of q
T0 = 1 | (1 << 128)
# up to seven columns: a raw lane (L products + OFFW) stays under the bias, a
# cross lane (2L products + OFFX) inside its 64 bits, and c.t1 never borrows
assert 7 * (q - 1) ** 2 + OFFW < (q << 26) < 2**49
assert 14 * (q - 1) ** 2 + OFFX < 2**51 and 2 * (q - 1) ** 2 < OFFX and (q - 1) ** 2 < OFFW


def kd(off, cd):
    """load of the key word at byte offset off from the running pointer pa"""
    ld = "calldataload" if cd else "mload"
    return f"{ld}(pa)" if off == 0 else f"{ld}(add(pa, {off}))"


def zl(off):
    return "mload(pz)" if off == 0 else f"mload(add(pz, {hex(off)}))"


def products(kw, cd, L):
    """the four accumulators of key word kw (0, 1) of the body: el, ol (output word
    2kw) and eh, oh (output word 2kw + 1)"""
    B = 0x80 * kw
    S = []
    S.append(f"let a := {kd(32 * kw, cd)}")
    S.append(f"let el := mul({zl(B)}, and(a, _DME))")
    S.append(f"let ol := mul({zl(B + 0x20)}, and(a, _DMO))")
    S.append("a := shr(128, a)")
    S.append(f"let eh := mul({zl(B + 0x40)}, and(a, _DME))")
    S.append(f"let oh := mul({zl(B + 0x60)}, and(a, _DMO))")
    for j in range(1, L):
        S.append(f"a := {kd(1056 * j + 32 * kw, cd)}")
        S.append(f"el := add(el, mul({zl(0x1000 * j + B)}, and(a, _DME)))")
        S.append(f"ol := add(ol, mul({zl(0x1000 * j + B + 0x20)}, and(a, _DMO)))")
        S.append("a := shr(128, a)")
        S.append(f"eh := add(eh, mul({zl(0x1000 * j + B + 0x40)}, and(a, _DME)))")
        S.append(f"oh := add(oh, mul({zl(0x1000 * j + B + 0x60)}, and(a, _DMO)))")
    ld = "calldataload" if cd else "mload"
    S.append(f"a := {ld}(add(pa, dt))" if kw == 0 else f"a := {ld}(add(add(pa, dt), {32 * kw}))")
    C = 0x1000 * L + B
    S.append(f"el := sub(add(el, _DOFFE), mul({zl(C)}, and(a, _DME)))")
    S.append(f"ol := sub(add(ol, _DOFFO), mul({zl(C + 0x20)}, and(a, _DMO)))")
    S.append("a := shr(128, a)")
    S.append(f"eh := sub(add(eh, _DOFFE), mul({zl(C + 0x40)}, and(a, _DME)))")
    S.append(f"oh := sub(add(oh, _DOFFO), mul({zl(C + 0x60)}, and(a, _DMO)))")
    return S


def tsel(P, j):
    return f"and({P}, _DMP)" if j == 0 else f"and(shr({32 * j}, {P}), _DMP)"


def ystage(e, o, word):
    """output word `word` (0..3) of the body from its two accumulators"""
    dst = "pd" if word == 0 else f"add(pd, {hex(32 * word)})"
    return [
        "{",
        f"    let e := and({e}, _DLN02)",
        f"    let o := and(shr(32, {o}), _DLN02)",
        "    let s := add(e, o)",
        "    e := sub(add(e, _DBIAS), o)",
        f"    mstore({dst}, or(",
        f"        or(mod(shr(128, mul(s, _DT0)), {q}), shl(64, mod(shr(128, mul(e, {tsel('P1', word)})), {q}))),",
        f"        or(shl(128, mod(shr(128, mul(s, {tsel('P2', word)})), {q})), shl(192, mod(shr(128, mul(e, {tsel('P3', word)})), {q})))",
        "    ))",
        "}",
    ]


def body(cd, L=4):
    S = ["for { let end := add(pd, 0x800) } lt(pd, end) {} {"]
    S += ["    let P1 := mload(tq)", "    let P2 := mload(add(tq, 0x20))", "    let P3 := mload(add(tq, 0x40))"]
    for kw in (0, 1):
        S.append("    {")
        S += ["        " + l for l in products(kw, cd, L)]
        S += ["        " + l for l in ystage("el", "ol", 2 * kw)]
        S += ["        " + l for l in ystage("eh", "oh", 2 * kw + 1)]
        S.append("    }")
    S += ["    pa := add(pa, 64)", "    pz := add(pz, 256)", "    pd := add(pd, 128)", "    tq := add(tq, 0x60)", "}"]
    return "\n".join("        " + l for l in S)


CONSTS = f"""// dot matvec kernels: even / odd key fields, the wanted lanes of the even
// accumulator, the offsets (q * 2^23 on the wanted lanes, 2^48 on the cross
// lanes), the bias of the difference branch (q * 2^26 on both 128-bit lanes),
// the constant of y0, the fields (t0, t1) of a table word
uint256 constant _DME = {hx(ME, 24)};
uint256 constant _DMO = {hx(MO, 32)};
uint256 constant _DLN02 = {hx(LN02, 48)};
uint256 constant _DOFFE = {hx(OFFE)};
uint256 constant _DOFFO = {hx(OFFO)};
uint256 constant _DBIAS = {hx(BIAS)};
uint256 constant _DT0 = {hx(T0, 34)};
uint256 constant _DMP = {hx(0xFFFFFFFF | (0xFFFFFFFF << 128), 64)};
"""

KCD = f"""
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
///      128-bit lanes, and each output coefficient is the top half of one
///      256-bit product with a constant t0 | t1 << 128 (lo * t1 + hi * t0, at
///      most 2^74), reduced:
///        y0 = s . [1, 1]        y1 = dd . [c', b']
///        y2 = s . [q - a', a']  y3 = dd . [q - a'c', a'b']
///      (y0's constant is a literal; the three others are fields j and 4 + j
///      of the three table words of the body, _TW_DOT).
/// @param aRowCd calldata offset of the first word of A[i][0]
/// @param zs the lane split, 5 x 128 words, cHat last
/// @param t1Cd calldata offset of the first word of t1[i]
/// @param acc the 64-word destination
/// @param td the inverse in-word constants (_tablesDot: its inverse pointer plus 256)
function _matvecRowDotCalldata(uint256 aRowCd, uint256 zs, uint256 t1Cd, uint256[] memory acc, uint256 td) pure {{
    assembly ("memory-safe") {{
        let pa := aRowCd
        let dt := sub(t1Cd, aRowCd)
        let pz := zs
        let pd := add(acc, 32)
        let tq := td
{body(True)}
    }}
}}
"""

KMEM = f"""
/// @dev _matvecRowDotCalldata on a key held in memory (readPubKeyPacked blobs,
///      ZKNOX_ethdilithium): same body, mload for calldataload. The row's four
///      polynomials are read at pa + j * 1056 and t1 at pa + dt, the layout of
///      the key blob; a row given otherwise (tests) is first copied into that
///      shape.
function _matvecRowDotMem(uint256[][] memory aRow, uint256 zs, uint256[] memory t1i, uint256[] memory acc, uint256 td)
    pure
{{
    assembly ("memory-safe") {{
        let pa := add(mload(add(aRow, 32)), 32)
        if or(
            or(iszero(eq(mload(add(aRow, 64)), add(pa, 1024))), iszero(eq(mload(add(aRow, 96)), add(pa, 2080)))),
            iszero(eq(mload(add(aRow, 128)), add(pa, 3136)))
        ) {{
            let scratch := mload(0x40)
            mstore(0x40, add(scratch, 0x1080))
            for {{ let j := 0 }} lt(j, 4) {{ j := add(j, 1) }} {{
                mcopy(add(scratch, mul(j, 1056)), add(mload(add(aRow, add(32, shl(5, j)))), 32), 1024)
            }}
            pa := scratch
        }}
        let dt := sub(add(t1i, 32), pa)
        let pz := zs
        let pd := add(acc, 32)
        let tq := td
{body(False)}
    }}
}}
"""

K65 = f"""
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
function _matvecRowDotCalldata65(uint256 aRowCd, uint256 zs, uint256 t1Cd, uint256[] memory acc, uint256 td) pure {{
    assembly ("memory-safe") {{
        let pa := aRowCd
        let dt := sub(t1Cd, aRowCd)
        let pz := zs
        let pd := add(acc, 32)
        let tq := td
{body(True, 5)}
    }}
}}
"""

K87 = f"""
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
function _matvecRowDotCalldata87(uint256 aRowCd, uint256 zs, uint256 t1Cd, uint256[] memory acc, uint256 td) pure {{
    assembly ("memory-safe") {{
        let pa := aRowCd
        let dt := sub(t1Cd, aRowCd)
        let pz := zs
        let pd := add(acc, 32)
        let tq := td
{body(True, 7)}
    }}
}}
"""

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "44"

    def part(name):
        return open(os.path.join(HERE, name)).read()

    if mode == "44":
        sys.stdout.write(part("core_dot_head.sol.in") + CONSTS + KCD + KMEM + part("core_dot_tail.sol.in"))
    elif mode == "65":
        sys.stdout.write(part("core65_dot_head.sol.in") + K65 + part("core65_dot_tail.sol.in"))
    elif mode == "87":
        sys.stdout.write(part("core87_dot_head.sol.in") + K87 + part("core87_dot_tail.sol.in"))
    else:
        sys.exit("usage: gen_core_dot.py [44|65|87]")
