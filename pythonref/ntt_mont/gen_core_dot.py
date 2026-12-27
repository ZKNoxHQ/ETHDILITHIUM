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


def products65(kw):
    """Evaluate low lanes first so high halves replace dead stack values.
    Load columns 4..1 in reverse order to reduce stack shuffling via IR.
    Both accumulations remain in column order for arbitrary key words.
    """
    t1 = "pt" if kw == 0 else "add(pt, 32)"
    columns = (5, 0, 1, 2, 3, 4)
    lines = [f"let a5 := calldataload({t1})"]
    lines += [f"let a{j} := {kd(1056 * j + 32 * kw, True)}" for j in (0, 4, 3, 2, 1)]
    for lane in (0, 1, 3, 2):
        if lane == 3:
            lines += [f"let hi{j} := shr(128, a{j})" for j in columns]
        name = ("el", "ol", "eh", "oh")[lane]
        suffix = "O" if lane % 2 else "E"
        for j in columns:
            key = f"hi{j}" if lane >= 2 else f"a{j}"
            z = zl(0x1000 * j + 0x80 * kw + 32 * lane)
            # The high half is 128 bits. The two masks partition it,
            # so the odd challenge fields follow by XOR with the even ones.
            # Reuse the even mask to save a PUSH16 in each unrolled block.
            fields = f"and({key}, _DM{suffix})"
            if j == 5 and lane == 3:
                fields = f"xor({key}, and({key}, _DME))"
            term = f"mul({z}, {fields})"
            if j == 5:
                acc = f"sub(_DOFF{suffix}, {term})"
            elif lane < 2:
                # Swap ADD operands in the low half. This preserves even
                # wrapping sums and trims another via-IR stack rotation.
                acc = f"add({term}, {acc})"
            else:
                acc = f"add({acc}, {term})"
        lines.append(f"let {name} := {acc}")
    return lines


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


# K and K*B are used modulo B^2 by the EVM. Choose each
# effective weight to be 1 modulo q, so y0 needs no shift.
B = 1 << 128
k0 = pow(B, -1, q)
k1 = (1 - k0) * k0 % q
K65_SUM = k0 + B * k1
assert K65_SUM % q == (K65_SUM * B % (B * B)) % q == 1
# Each summand is masked to 64 bits, even for noncanonical keys.
# There is no carry out of the low half or out of the upper dot product.
assert 2**65 * (k0 + k1) < B


def ystage(e, o, word, level65=False):
    """output word `word` (0..3) of the body from its two accumulators"""
    dst = "pd" if word == 0 else f"add(pd, {hex(32 * word)})"
    modulus = "modulus" if level65 else str(q)
    y0 = f"mod(shr(128, mul(s, _DT0)), {q})"
    y2 = f"shl(128, mod(mul(s, {tsel('P2', word)}), {modulus}))"
    y1 = f"shl(64, mod(shr(128, mul(e, {tsel('P1', word)})), {modulus}))"
    y3 = f"shl(192, mod(shr(128, mul(e, {tsel('P3', word)})), {modulus}))"
    if level65:
        y0 = f"mod(mul(s, {hex(K65_SUM)}), {modulus})"
        # Reduce IR stack shuffling by regrouping the four disjoint lanes.
        y0, y1, y2, y3 = y1, y2, y0, y3
    return [
        "{",
        f"    let e := and({e}, _DLN02)",
        f"    let o := and(shr(32, {o}), _DLN02)",
        "    let s := add(e, o)",
        "    e := sub(add(e, _DBIAS), o)",
        f"    mstore({dst}, or(",
        f"        or({y0}, {y1}),",
        f"        or({y2}, {y3})",
        "    ))",
        "}",
    ]


def body(cd, L=4):
    S = ["for { let end := add(pd, 0x800) } lt(pd, end) {} {"]
    if L == 5:
        # 32 calldata words per polynomial, two per iteration.
        S = ["for { let end := add(pa, 1024) } 1 {} {"]
    S += ["    let P1 := mload(tq)", "    let P2 := mload(add(tq, 0x20))", "    let P3 := mload(add(tq, 0x40))"]
    if L == 5:
        S[1], S[2] = S[2], S[1]
    for kw in (0, 1):
        S.append("    {")
        S += ["        " + l for l in (products65(kw) if L == 5 else products(kw, cd, L))]
        low = ystage("el", "ol", 2 * kw, L == 5)
        high = ystage("eh", "oh", 2 * kw + 1, L == 5)
        # Consume the most recent pair first in the five-column kernel.
        S += ["        " + l for l in (high + low if L == 5 else low + high)]
        S.append("    }")
    S += ["    pa := add(pa, 64)", "    pz := add(pz, 256)", "    pd := add(pd, 128)", "    tq := add(tq, 0x60)", "}"]
    if L == 5:
        S.insert(-4, "    pt := add(pt, 64)")
        S.insert(-1, "    if eq(pa, end) { leave }")
        return "\n".join("            " + l for l in S)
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
function _matvecRowDotCalldata65(uint256 aRowCd, uint256 zs, uint256 t1Cd, uint256[] memory acc, uint256 td) pure {{
    assembly ("memory-safe") {{
        // A separate stack frame keeps the 16 fixed iterations independent
        // of the caller's stack. Each consumes 64 of 1024 calldata bytes.
        function row(pd, tq, pt, pz, pa) {{
            // Read the modulus once per row before the sixteen iterations.
            let modulus := mload(0)
{body(True, 5)}
        }}
        mstore(0, 8380417)
        row(add(acc, 32), td, t1Cd, zs, aRowCd)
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

def z_windows(mode, *, legacy=False):
    """Emit the full-window loop body and the final four-field tail.

    Each polynomial has 21 x 12 + 4 coefficients. A window is 27 bytes
    for ML-DSA-44 and 30 bytes for ML-DSA-65 and ML-DSA-87. The lower limit
    is beta + 1 in the unsigned encoding of a signature coefficient.
    """
    bits, minimum = {"44": (18, 79), "65": (20, 197), "87": (20, 121)}[mode]
    unit = 1 << bits
    low = "0x" + "00ff" * 16
    high = "0x" + "ff00" * 16
    rep = sum(1 << (64 * j) for j in range(4))
    hi = (unit - minimum) * (1 + unit + unit**2)
    lo = hi - unit - unit**2 + unit**3
    skip = (minimum + 1) * (unit + unit**2)

    def products(positions, start_bit, cover, widths=None):
        # Paired bytes form little-endian 16-bit chunks. Each field spans
        # two chunks and maps to its own packed slot in a 64-bit lane.
        pieces = []
        for i in range(4 * len(positions)):
            start = start_bit + bits * i
            for bit in (start, (start // 16 + 1) * 16):
                n = min(16 - bit % 16, start + bits - bit)
                assert n > 0
                src = 240 - 16 * (bit // 16) + bit % 16
                dst = 64 * (i % 4) + positions[i // 4] + bit - start
                pieces.append((src, dst, n))
        # A disjoint cover of all fragments. Rotations shared within a
        # product do not carry into kept bits, checked in model_ntt_dot.py.
        assert sorted(k for subset in cover for k in subset) == list(range(len(pieces)))
        terms = []
        for index, subset in enumerate(cover):
            width = widths[index] if widths else 256
            parts = [pieces[k] for k in subset]
            source = sum(((1 << n) - 1) << a for a, b, n in parts)
            target = sum(((1 << n) - 1) << b for a, b, n in parts)
            factor = sum(1 << d for d in {(b - a) % width for a, b, n in parts})
            # Pure left shifts need no end-around carry. The model
            # checks both cyclic and truncated products for interference.
            if not legacy and all(b >= a for a, b, _ in parts):
                terms.append(f"and(mul(and(w, {hex(source)}), {hex(factor)}), {hex(target)})")
                continue
            mod = "modulus" if width == 256 else hex((1 << width) - 1)
            terms.append(f"and(mulmod(and(w, {hex(source)}), {hex(factor)}, {mod}), {hex(target)})")
        group = terms[-1]
        for prod in reversed(terms[:-1]):
            group = f"add({prod}, {group})"
        return group

    positions = (0, 2 * bits, bits)
    if bits == 18:
        bias, mask = "_ZQG1", "_M18X4"
        if legacy:
            # ETHDilithium retains its original three-window schedule.
            group = products(positions, 0, (
                (0, 6, 11, 14, 19), (1, 2, 22, 23), (3, 8, 13, 16, 17),
                (4, 7, 9, 12, 21), (5, 10, 15, 18, 20),
            ))
            tail_offset = -1
        else:
            # ML-DSA-44 starts the 27 bytes at virtual byte five. Rotate
            # three subsets with distinct widths, shift two with MUL.
            group = products(positions, 40, (
                (0, 1, 2, 10, 11, 12), (3, 7, 16, 17), (4, 5, 8, 9, 22, 23),
                (6, 13, 14, 18), (15, 19, 20, 21),
            ), (202, 220, 240, 256, 256))
            tail_offset = 4
        # The last four 18-bit fields start at virtual byte one.
        final = products((0,), 8, ((0, 2, 4, 6), (1, 3, 5, 7)))
    else:
        bias, mask = "_ZQG1_65", "or(_Z65TE, _Z65TO)"
        # Align 15 little-endian pairs at bit 0. Two products
        # never wrap. The others rotate in 256, 244 or 252 bits.
        positions = (0, bits, 2 * bits)
        group = products(positions, 16, (
            (0, 3, 5, 16), (1, 2, 4, 11, 18), (6, 12, 13, 14, 22),
            (7, 15, 17, 23), (8, 9, 10, 19, 20, 21),
        ), (256, 244, 256, 256, 252))
        tail_offset = 1
        final = ("or(and(mulmod(and(w, _Z65R1A), _Z65K1A, modulus), _Z65TE),"
                 " and(mulmod(and(w, _Z65R1B), _Z65K1B, modulus), _Z65TO))")

    def load(offset):
        left = "sub(src, 1)" if offset == -1 else (f"add(src, {offset})" if offset else "src")
        right = f"add(src, {offset + 2})"
        return f"let w := add(and(calldataload({left}), {low}), and(calldataload({right}), {high}))"

    def check(v, bias):
        return f"bad := or(bad, xor(add({v}, {hex(bias*rep)}), sub({hex(hi*rep)}, {v})))"

    window_bytes = 12 * bits // 8
    lines = []
    for window in range(3 if legacy else 7):
        lines += ["{", load(window_bytes * window), f"let group := {group}", check("group", lo)]
        for j, d in enumerate(positions):
            offset = 32 * (3 * window + j)
            dst = f"add(dst, {offset})" if offset else "dst"
            value = f"shr({d}, group)" if d else "group"
            lines.append(f"mstore({dst}, sub({bias}, and({value}, {mask})))")
        lines.append("}")
    tail = [load(tail_offset), f"let v := {final}", check("v", lo + skip), f"mstore(dst, sub({bias}, v))"]
    return "\n".join(lines), "\n".join(tail)


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "44"

    def part(name):
        return open(os.path.join(HERE, name)).read()

    if mode not in ("44", "65", "87"):
        sys.exit("usage: gen_core_dot.py [44|65|87]")
    prefix = "core" if mode == "44" else f"core{mode}"
    kernel = {"44": CONSTS + KCD + KMEM, "65": K65, "87": K87}[mode]
    tail = part(f"{prefix}_dot_tail.sol.in")
    full, final = f"// Z{mode}_WINDOWS", f"// Z{mode}_TAIL"
    assert tail.count(full) == tail.count(final) == 1
    if mode == "44":
        eth_windows, eth_last = z_windows(mode, legacy=True)
        assert tail.count("// ZETH_WINDOWS") == tail.count("// ZETH_TAIL") == 1
        tail = tail.replace("// ZETH_WINDOWS", eth_windows).replace("// ZETH_TAIL", eth_last)
    if mode == "65":
        from pathlib import Path
        generated = Path(HERE).parents[1] / "verity" / "generated"
        for label, name in (("COUNT_CHECK", "counts"), ("ROW_DISPATCH", "rows")):
            marker = "// " + label
            assert tail.count(marker) == 1
            tail = tail.replace(marker, (generated / (name + ".yul")).read_text().rstrip())
        windows = (generated / "windows.yul").read_text().rstrip()
        last = (generated / "tail.yul").read_text().rstrip()
    else:
        windows, last = z_windows(mode)
    tail = tail.replace(full, windows).replace(final, last)
    sys.stdout.write(part(f"{prefix}_dot_head.sol.in") + kernel + tail)
