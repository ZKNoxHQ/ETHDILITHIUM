#!/usr/bin/env python3
# gen_ntt_dot.py -- emits src/ZKNOX_NTT_dilithium_dot.sol: the forward ML-DSA
# transform whose in-word layers (t = 2, 1) are four dot products per word
# against constants read from a static table, and that table (with the
# constants the matvec kernels use for the in-word layers of the inverse
# transform).
#
#   python3 pythonref/ntt_mont/gen_ntt_dot.py > src/ZKNOX_NTT_dilithium_dot.sol \
#       && forge fmt src/ZKNOX_NTT_dilithium_dot.sol
#
# The first pass uses exact recovery from Q0.64. The second pass is based on
# nttFwMontPackedFusedTbSplit in src/ZKNOX_NTT_dilithium_mont.sol (the second
# one with its stores replaced), and the twiddles from its _TW_MONT. The
# verifier-specific inverse tail composes the last three layers with 1/256
# and passes fixed-point coefficients directly to the hint encoders.
# pythonref/ntt_mont/model_ntt_dot.py checks the constants and the bounds on a
# model. See DECISIONS.md ADR-013.
import os
import re
import sys

q = 8380417
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "..", "src", "ZKNOX_NTT_dilithium_mont.sol")
TEXT = open(SRC).read()

# ---------------------------------------------------------------------------
# twiddles, from _TW_MONT (64 words: forward half then inverse half; in each
# half words 0..7 are the composed twiddles of the second packed pass, 8..15
# the t = 2 twiddles, 16..31 the t = 1 twiddles, eight 32-bit fields per word;
# in the inverse half the two halves of each t = 2 word are swapped)
# ---------------------------------------------------------------------------
TW = re.search(r'bytes constant _TW_MONT =\s*hex"([0-9a-f]+)"', TEXT).group(1)
assert len(TW) == 64 * 64
WORDS = [int(TW[64 * i : 64 * i + 64], 16) for i in range(64)]
FWW, INVW = WORDS[:32], WORDS[32:]


def fld(w, f):
    return (w >> (32 * f)) & 0xFFFFFFFF


def fw_abc(n):
    return fld(FWW[8 + (n >> 3)], n & 7), fld(FWW[16 + (n >> 2)], 2 * (n & 3)), fld(FWW[16 + (n >> 2)], 2 * (n & 3) + 1)


def inv_abc(n):
    return fld(INVW[8 + (n >> 3)], (n & 7) ^ 4), fld(INVW[16 + (n >> 2)], 2 * (n & 3)), fld(INVW[16 + (n >> 2)], 2 * (n & 3) + 1)


def mod_key(r):
    """Solve the four equations for low-256-bit multiply followed by mod q.
    Coefficient l_i gets B^i times the low 4-i digits of K, with B = 2^64.
    Subtracting the previous equation divided by B isolates the next digit.
    """
    ib = pow(2, -64, q)
    key = []
    prev = 0
    for degree in (3, 2, 1, 0):
        weight = pow(r, degree, q)
        key.append((weight - prev*ib) * ib**3 % q)
        prev = weight
    return key


def fw_word(n):
    """Two mod-q dot product keys interleaved in the four 64-bit lanes."""
    a, b, c = fw_abc(n)
    assert (b * b) % q == a and (c * c + a) % q == 0
    K, K2 = mod_key(b), mod_key(c)
    return sum((K[i] | (K2[i] << 32)) << (64 * i) for i in range(4))


def inv_words(k):
    """the three words of body k (packed words 4k .. 4k + 3): field j (low half)
    and field 4 + j (high half) of each are t0 and t1 of packed word 4k + j"""
    P1 = P2 = P3 = 0
    for j in range(4):
        a, b, c = inv_abc(4 * k + j)
        P1 |= (c << (32 * j)) | (b << (128 + 32 * j))
        # For B=2^128 and s=s0+B*s1 reduce the truncated product directly.
        # (k0+B*k1) mod q = a and B*k0 mod q = -a.
        inv = pow(2, -128, q)
        k0 = (-a * inv) % q
        k1 = ((a - k0) * inv) % q
        assert (k0 + (k1 << 128)) % q == a and (k0 << 128) % q == q - a
        P2 |= (k0 << (32 * j)) | (k1 << (128 + 32 * j))
        P3 |= ((q - a * c) % q << (32 * j)) | ((a * b) % q << (128 + 32 * j))
    return [P1, P2, P3]


def phase_twiddles(mont_words):
    """Each octet uses two words with three and four Q0.64 multipliers."""
    words = []
    for w in mont_words[:8]:
        roots = [fld(w, i) * pow(2, -32, q) % q for i in range(7)]
        c = [(r*2**64 + q-1)//q + 2048 for r in roots]
        assert max(c) < 2**64
        words.extend(sum(x << (64*i) for i, x in enumerate(group)) for group in (c[:3], c[3:]))
    return words


TABLE = phase_twiddles(FWW) + [fw_word(n) for n in range(64)] + phase_twiddles(INVW) + sum((inv_words(k) for k in range(16)), [])
assert len(TABLE) == 144
TABLE_HEX = "".join(format(x, "064x") for x in TABLE)


def fn_asm_blocks(name):
    """the top-level { ... } blocks of the single assembly block of function `name`"""
    i = TEXT.index(f"function {name}(")
    j = TEXT.index('assembly ("memory-safe") {', i) + len('assembly ("memory-safe") {')
    blocks = []
    k = j
    while True:
        while TEXT[k] in " \n":
            k += 1
        if TEXT[k] == "}":
            break
        assert TEXT[k] == "{", TEXT[k : k + 40]
        d = 0
        s = k
        while True:
            c = TEXT[k]
            if c == "{":
                d += 1
            elif c == "}":
                d -= 1
                if d == 0:
                    break
            k += 1
        k += 1
        blocks.append(TEXT[s:k])
    return blocks


def unpack_phase(x):
    """Truncate the phase and scale by q with a cyclic multiply."""
    return f"and(mulmod(and({x}, not(_M32)), shl(192, 8380417), not(0)), _M32)"


def phase_multiplier(w):
    return ((w % q) * 2**64 + q - 1) // q


def paired_rows(rows):
    """Factor two reflected pairs of four-term Q0.64 products.
    Each pair of rounded constants must have equal parity. Halving their
    sum and difference in Python is then exact. Distributivity in Z/2^256
    proves equality for all packed inputs, including overflowing intermediates.
    """
    (a,b,c,d), (b1,na,nd,c1), row3, row4 = rows
    assert (b1,c1) == (b,c) and row3 == [c,nd,na,b] and row4 == [d,c,b,a]
    assert na+a == nd+d and (a-d)%2 == (b-c)%2 == 0
    return ((a+d)//2, (b+c)//2, (na+nd)//2, (a-d)//2, (c-b)//2)


def forward_phase_octet():
    """Evaluate the even and odd parts of a degree-seven polynomial separately."""
    scalar = open(os.path.join(HERE, "..", "..", "src", "ZKNOX_NTT_dilithium.sol")).read()
    first = re.search(r"uint256\[32\] memory psirev = \[\s*uint256\((0x[0-9a-fA-F]+)\)", scalar)
    a, b, c, *roots = [fld(int(first.group(1), 16), j) for j in range(1, 8)]
    assert a*a % q == q-1 and b*b % q == a and c*c % q == q-a
    assert [r*r % q for r in roots] == [b, q-b, c, q-c]

    def ptr(i):
        return f"add(p, {i * 256})" if i else "p"

    def recover(terms):
        # For a single term, bias the result; for longer sums, bias the
        # shared first input by 2048q. Its multiplier rounds up far enough
        # to supply >= 2^32 units of phase error for every use of that input.
        x = phase_dot(terms)
        if len(terms) == 1:
            x = f"add({x}, _FW_BIAS)"
        else:
            c = ((terms[0][0] % q) * 2**64 + q - 1) // q
            assert 2048 * ((c*q) % 2**64) >= 2**32
        assert 2*(2048+8)*q + 2**33 < 2**64//q
        return unpack_phase(x)

    lines = ["{", "let p := add(A, 32)",
             "// Cache the two lifts so the optimizer adds each once per input.",
             "mstore(0, _Q4_7)", "mstore(32, _FW_PRE)", "for { let end := add(p, 256) } 1 {} {",
             "let v0,v1,v2,v3", "{", "let x := add(mload(p), mload(0))",
             "let y := " + recover([(a, f"mload({ptr(4)})")]),
             "let s0 := add(x,y)", "let s1 := sub(x,y)",
             f"let u := add(mload({ptr(2)}), mload(32))", f"let v := mload({ptr(6)})"]
    # The even 2-by-2 block has reflected rows as well. Half-sums and
    # half-differences are integral, hence the Q0.64 products are exact.
    cb, cc = phase_multiplier(b), phase_multiplier(c)
    assert b**3 % q == c and c**3 % q == b
    assert (cb - cc) % 2 == 0
    assert all(2048 * ((k*q) % 2**64) >= 2**32 for k in (cb, cc))
    lines += [f"let yA := mul(add(u,v),{hex((cb+cc)//2)})",
              f"let yB := mul(sub(u,v),{hex((cb-cc)//2)})"]
    for i, op in [(1, "sub"), (0, "add")]:
        lines += [f"let r{i} := " + unpack_phase(f"{op}(yA,yB)"),
                  f"v{2*i} := add(s{i},r{i})", f"v{2*i+1} := sub(s{i},r{i})"]
    lines += ["}", "// Pair reflected rows before phase extraction. The halves are exact."]
    for first, last, index in [(3, 5, 1), (1, 7, 0)]:
        value = f"mload({ptr(first)})"
        if first == 1:
            value = f"add({value}, mload(32))"
        lines += [f"let x{first} := {value}", f"let x{last} := mload({ptr(last)})",
                  f"let p{index} := add(x{first}, x{last})", f"x{first} := sub(x{first}, x{last})"]
    # The reflected pairs are (0,3) and (2,1) in the forward pass.
    rows = [[phase_multiplier(r**j) for j in (1,3,5,7)] for r in roots]
    for row in rows:
        assert 2048 * ((row[0]*q) % 2**64) >= 2**32
    u,v,w,h,k = paired_rows([rows[i] for i in (0,2,1,3)])
    assert h < 0 and k > 0
    lines += [f"let y0 := add(mul(p0,{hex(u)}), mul(p1,{hex(v)}))",
              f"let y1 := add(mul(x1,{hex(-h)}), mul(x3,{hex(k)}))"]
    z = [f"let z0 := add(mul(p0,{hex(v)}), mul(p1,{hex(w)}))",
         f"let z1 := sub(mul(x1,{hex(k)}), mul(x3,{hex(-h)}))"]
    lines += z
    for i, expr in [(0, "sub(y0,y1)"), (3, "add(y0,y1)"), (1, "add(z0,z1)"), (2, "sub(z0,z1)")]:
        lines += [f"let t{i} := " + unpack_phase(expr),
                  f"mstore({ptr(2*i)}, add(v{i},t{i}))",
                  f"mstore({ptr(2*i+1)}, sub(v{i},t{i}))"]
    return "\n".join(lines + ["p := add(p, 0x20)", "if eq(p, end) { break }", "}", "}"])


def phase_dot(terms):
    """Packed fractional sum: lane i approximates (sum x*w mod q) / q in Q0.64."""
    assert len(terms) in (1, 2, 4)
    products = []
    for weight, operand in terms:
        multiplier = phase_multiplier(weight)
        products.append(f"mul({operand}, {hex(multiplier)})")
    while len(products) > 1:
        products = [f"add({products[i]}, {products[i + 1]})" for i in range(0, len(products), 2)]
    return products[0]


def inverse_phase_octet():
    # The first eight inverse roots fit in word zero of the scalar reference table.
    scalar = open(os.path.join(HERE, "..", "..", "src", "ZKNOX_NTT_dilithium.sol")).read()
    inverse = re.findall(r"uint256\[32\] memory psirev = \[(.*?)\];", scalar, re.S)[1]
    roots = int(re.search(r"0x[0-9a-fA-F]+", inverse).group(), 16)
    _, root, a, b, *t = [fld(roots, j) for j in range(8)]
    norm = pow(256, -1, q)
    scaled_root = norm * root

    def addr(i):
        return f"add(p, {hex(256 * i)})" if i else "p"

    def store(i, terms):
        return f"mstore({addr(i)}, {phase_dot(terms)})"

    # Round the second multiplier of y6 down. It multiplies a signed
    # difference, so this smaller absolute rounding error allows 80q as
    # the common lift while retaining the same one-sided phase bound.
    c6 = phase_multiplier(-scaled_root*b) - 1
    assert 0 < (-scaled_root*b % q)*2**64 - c6*q < q
    # Factor the common off-diagonal multiplier of outputs 2 and 6.
    # This identity holds modulo 2^256 before extracting any phase.
    common = phase_multiplier(norm*b)
    c2 = phase_multiplier(norm*a)
    assert common == phase_multiplier(scaled_root*a) and common < c6 < c2
    # Signed base-B digits are valid until the final phase sum: addition,
    # subtraction and multiplication respect the packed polynomial mod B^4.
    # A bias on the first input in each group suffices for one-sided error.
    # model_ntt_dot.py checks the full intervals, including signed carries.
    lines = ["{", "let p := originPtr",
             "// Lift x0 once for all differences. Remove the lift from the all-positive sum.",
             "mstore(0, _Q4_80)",
             "for { let end := add(p, 0x100) } 1 {} {",
             "let d0, d1, d2, d3", "{"]
    # Load the reflected outer pair before the inner one. This order
    # keeps s2 and s3 close to the top of the stack for the first sum.
    for j in (0, 3, 1, 2):
        x = f"mload({addr(2 * j)})" if j else "add(mload(p), mload(0))"
        lines.extend([f"let s{j}", "{", f"let x := {x}",
                      f"let y := mload({addr(2 * j + 1)})", f"s{j} := add(x, y)",
                      f"d{j} := sub(x, y)", "}"])
    lines.extend(["let ss1 := add(s2, s3)", "s2 := sub(s2, s3)",
                  "let ss0 := add(s0, s1)", "s0 := sub(s0, s1)",
                  store(0, [(norm, "sub(add(ss0, ss1), mload(0))")]),
                  store(4, [(scaled_root, "sub(ss0, ss1)")]),
                  "// Share the off-diagonal product between outputs 2 and 6.",
                  f"let sy := mul(add(s0,s2), {hex(common)})",
                  f"mstore({addr(2)}, add(sy, mul(s0, {hex(c2-common)})))",
                  f"mstore({addr(6)}, add(sy, mul(s2, {hex(c6-common)})))", "}"])
    # The four odd outputs combine the same four pair differences. Compose the
    # last three layers and the normalization in the scalar field at generation time.
    factors = [[norm]*4, [scaled_root, scaled_root, -scaled_root, -scaled_root],
               [norm*a, -norm*a, norm*b, -norm*b],
               [scaled_root*a, -scaled_root*a, -scaled_root*b, scaled_root*b]]
    rows = [[phase_multiplier(f*t[j]) for j,f in enumerate(row)] for row in factors]
    u,v,w,h,k = paired_rows(rows)
    assert h > k > 0 and u < v < w
    lines += ["// Each pair shares two products with the other pair.",
              "let p1 := add(d1,d2)", "let p0 := add(d0,d3)",
              "d0 := sub(d0,d3)", "d1 := sub(d1,d2)",
              f"let pq := mul(add(p0,p1),{hex(v)})",
              f"let y0 := sub(pq,mul(p0,{hex(v-u)}))",
              f"let dc := mul(sub(d0,d1),{hex(k)})",
              f"let y1 := add(dc,mul(d0,{hex(h-k)}))",
              f"mstore({addr(1)},add(y0,y1))", f"mstore({addr(7)},sub(y0,y1))",
              f"let z0 := add(pq,mul(p1,{hex(w-v)}))",
              f"let z1 := add(dc,mul(d1,{hex(h+k)}))",
              f"mstore({addr(5)},sub(z0,z1))", f"mstore({addr(3)},add(z0,z1))"]
    return "\n".join(lines + ["p := add(p,32)", "if eq(p,end) { leave }", "}", "}"])


FWA, FWB, _FWC = fn_asm_blocks("nttFwMontPackedFusedTbSplit")
assert "0x64f7" in FWA and "mstore(0, mload(tw))" in FWB and "mulmod" in _FWC

def stack_twiddle(block):
    """Keep the seven packed twiddles in a Yul local across the octet."""
    assert block.count("mstore(0, mload(tw))") == 1 and block.count("mload(0)") == 12
    block = block.replace("mload(0)", "twiddle")
    block = block.replace("and(shr(192, twiddle), 0xffffffff)", "shr(192, twiddle)")
    loads = ["let twiddle := mload(tw)"]
    # Decode the upper factor first, leaving base1 nearest its first use.
    for i in (2, 1):
        expr = f"and(shr({32*i}, twiddle), 0xffffffff)"
        assert block.count(expr) == 2
        block = block.replace(expr, f"base{i}")
        loads.append(f"let base{i} := {expr}")
    return block.replace("mstore(0, mload(tw))", "\n".join(loads))


FWB = FWB.replace("let end := add(p, 0x800) } lt(p, end)", "let end := add(tu, 2048) } lt(tu, end)")
def phase_middle(block):
    """Reuse the split kernel's butterfly schedule, with phase reductions."""
    block = stack_twiddle(block)
    block = block[:block.index("// the block's seven")] + block[block.index("let twiddle :="):]
    block = block.replace("let twiddle := mload(tw)", "let twiddle := mload(tw)\n let tw2 := mload(add(tw, 32))")
    block = block.replace("tw := add(tw, 32)", "tw := add(tw, 64)")
    for i in range(7):
        old = "twiddle" if i == 0 else f"shr({32*i}, twiddle)"
        if i != 6:
            old = f"and({old}, 0xffffffff)"
        name, j = ("twiddle", i) if i < 3 else ("tw2", i-3)
        new = name if j == 0 else f"shr({64*j}, {name})"
        if i not in (2, 6):
            new = f"and({new}, 0xffffffffffffffff)"
        assert old in block
        block = block.replace(old, new)
    reduce = r"(\w+) := add\(\1, mul\(and\(mul\(and\(\1, m32\), _QINV\), m32\), 8380417\)\)\s*\1 := shr\(32, \1\)"
    block, count = re.subn(reduce, lambda m: m[1] + " := " + unpack_phase(m[1]), block)
    block = block.replace("let m32 := _M32", "")
    assert count == 12
    return block


FWB = phase_middle(FWB)

# A single 7q lift puts the first pass in (4q, 12q). Each subsequent layer
# adds or subtracts a canonical value. Every input to a phase product is
# therefore in (2q,14q). Its multiplier's extra 2048 ensures phase error
# exceeds 2^32, and upper rounding, bias and incoming carry sum to < B/q.
assert 2*q*2048 > 2**32 and 14*q*(2049+1) < 2**64//q
assert 16*q < 2**27
FWB, count = re.subn(r"sub\(add\((\w+), _Q4_2\), t\)", r"sub(\1, t)", FWB)
assert count == 12

# Flip the even lanes, then subtract from [2^27-1,16q,2^27-1,16q].
# This preserves the even lanes and negates the odd lanes modulo q.
DX13 = (2**27 - 1) * (1 + 2**128)
DD13 = DX13 + 16*q * (2**64 + 2**192)
REP = sum(1 << (64*i) for i in range(4))
DM32 = 0xFFFFFFFF * REP
assert 4 * (16*q) * (q - 1) < 2**64


def dotp(w, k):
    return f"mod(mul({w}, {k}), modulus)"


def fused_b():
    """the second packed pass (t = 16, 8, 4) with each of its eight stores replaced
    by the in-word transform of the word it would store: four dot products
    against the two constants of the word (K, K2 interleaved in the table word
    read at the running pointer tu), written in the lane split of the dot
    matvec kernels (even word c0 | c2 << 64, odd word c1 | c3 << 64)"""
    import re as _re
    body = FWB
    stores = _re.findall(r"mstore\((p|add\(p, 0x[0-9a-f]+\)), ((?:add|sub)\(.*?\))\)\n", body)
    assert len(stores) == 8, len(stores)
    for (addr, expr) in stores:
        off = 0 if addr == "p" else int(addr[len("add(p, "):-1], 16)
        ldu = "mload(tu)" if off == 0 else f"mload(add(tu, {hex(off)}))"
        de = "d" if off == 0 else f"add(d, {hex(2 * off)})"
        do = f"add(d, {hex(2 * off + 32)})"
        new = "\n".join([
            "{",
            f"    let W := {expr}",
            f"    let U := {ldu}",
            "    let K := and(U, _DOT_M32)",
            "    U := and(shr(32, U), _DOT_M32)",
            f"    mstore({de}, or({dotp('W', 'K')}, shl(64, {dotp('W', 'U')})))",
            "    W := sub(_DOT_D13, xor(W, _DOT_X13))",
            f"    mstore({do}, or({dotp('W', 'K')}, shl(64, {dotp('W', 'U')})))",
            "}",
        ]) + "\n"
        old = f"mstore({addr}, {expr})\n"
        assert body.count(old) == 1
        body = body.replace(old, new)
    assert body.count("p := add(p, 0x100)") == 1
    body = body.replace("p := add(p, 0x100)", "p := add(p, 0x100)\n d := add(d, 0x200)\n tu := add(tu, 0x100)")
    assert body.count("let tw := tb") == 1
    body = body.replace("let tw := tb", "let tw := tb\n let tu := add(tb, 512)")
    # Load the mask after the root computations have freed stack slots.
    # This avoids nineteen repeated wide literals on the optimized IR path.
    # Keep q on the same stack. With the constant immediately below each
    # product, MOD needs no extra SWAP1 on the solc 0.8.30 IR pipeline.
    body = body.replace("let tu := add(tb, 512)", f"let tu := add(tb, 512)\n // Cache the lane mask and q in scratch for the in-word pass.\n mstore(0, _M32)\n mstore(32, {q})")
    start = body.index("t := mul(a1, and(tw2,")
    tail = body[start:].replace("_DOT_M32", "laneMask").replace("not(0)), _M32)", "not(0)), laneMask)")
    assert tail.count("laneMask") == 20
    body = body[:start] + "let laneMask := mload(0)\n let modulus := mload(32)\n" + tail
    return body


OUT = f"""// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// This Code may be reused including this header, license and copyright notice.
// FILE: ZKNOX_NTT_dilithium_dot.sol
// GENERATED by pythonref/ntt_mont/gen_ntt_dot.py -- do not edit by hand.
//
// The in-word layers of the ML-DSA transforms (t = 2 and t = 1, the two
// layers whose butterflies pair coefficients of the same packed word) as dot
// products, DECISIONS.md ADR-013.
//
// Forward. A packed word holds the four coefficients l0 .. l3 of a residue
// modulo X^4 - b^4, and the two layers evaluate it at the four roots
// r in {{b, -b, c, -c}} (a = b^2 = -c^2 the t = 2 twiddle of the word, b and c
// its two t = 1 twiddles):
//     out = l0 + r l1 + r^2 l2 + r^3 l3.
// With B = 2^64, choose the four base-B digits of K so that
//     B^i (K mod B^(4-i)) = r^i mod q,  i = 0..3.
// Thus (W * K mod B^4) mod q evaluates W at r directly. No lane carries:
// a partial product sums at most four terms below 16q * q. The table
// holds the keys for b and c interleaved in 32-bit fields. To evaluate
// at -b and -c, negate the odd coefficients of W modulo q.
//
// Inverse. The matvec kernels of ZKNOX_dilithium_core_dot.sol hold the four
// raw lanes x0 .. x3 of a word as sums s = [x0 + x1, x2 + x3] and differences
// dd = [x0 - x1, x2 - x3] on two 128-bit lanes; each output of the two inverse
// layers is a two-term combination of one of them,
//     y0 = s0 + s1                 y2 = a' (s0 - s1)
//     y1 = b' dd0 + c' dd1         y3 = a' b' dd0 - a' c' dd1,
// using a constant T = t0 | t1 << 128. For y1 and y3 reduce the upper
// half of the truncated product. For y2 use both halves by choosing
// T mod q = a' and 2^128*t0 mod q = -a' mod q. The
// three T that depend on the word are stored four words at a time: field j of
// the low half and of the high half of a table word are t0 and t1 of packed
// word 4k + j.
pragma solidity ^0.8.25;

import {{_M32, _Q4_2, _Q4_4, _Q4_8}} from "./ZKNOX_NTT_dilithium_mont.sol";

uint256 constant _Q4_7 = {hex(7*q*REP)};
uint256 constant _FW_PRE = {hex(2048*q*REP)};
uint256 constant _Q4_80 = {hex(80*q*REP)};
uint256 constant _FW_BIAS = {hex(2**33*REP)};
uint256 constant _DOT_M32 = {hex(DM32)};
uint256 constant _DOT_X13 = 0x{DX13:064x};
uint256 constant _DOT_D13 = {hex(DD13)};

/// @dev the table of the dot kernels, 144 words:
///        0 ..  15  forward, second packed pass: two words per octet,
///                  three then four biased Q0.64 twiddles.
///       16 ..  79  forward in-word pass, one word per packed word n:
///                  K(b) | K(c) << 32 on the four lanes,
///                  a = psirev[64 + n], b = psirev[128 + 2n], c = psirev[129 + 2n]
///       80 ..  95  inverse, second pass: two biased Q0.64 words per octet
///       96 .. 143  inverse in-word pass, three words per four packed words
///                  4k .. 4k + 3, fields j and 4 + j of each = (t0, t1) of word
///                  4k + j: (c', b'), the scaled pair for y2 described above,
///                  and (q - a'c', a'b') on the inverse twiddles
bytes constant _TW_DOT = hex"{TABLE_HEX}";

/// @notice One copy of the table: (forward pointer, inverse pointer). The
///         forward pointer is what nttFwMontPackedDotTb takes; the inverse one
///         points to the midpoint of the inverse twiddles, so that
///         the dot matvec kernels read their constants 256 bytes after it.
function _tablesDot() pure returns (uint256 tb, uint256 ti) {{
    bytes memory t = _TW_DOT;
    assembly ("memory-safe") {{
        tb := add(t, 32)
        ti := add(tb, 2816)
    }}
}}

// Every transform loop processes eight octets. Its pointer advances by
// exactly one eighth of the fixed span, so equality after the increment
// suffices to terminate without a separate entry check.
//
// Shared phase extraction in both directions. Let h_i be the upper 32
// bits of lane i and write q*h_i = 2^32*a_i + b_i. Modulo 2^256-1,
// multiplying the upper halves by q*2^192 places a_i at bit 64*i and
// b_i at bit (64*i-32) mod 256. The fields never overlap. Since a_i < q,
// the recombined word is strictly below 2^256-1, even if all b_i are
// 0xffffffff. The low mask selects exactly floor(q*h_i/2^32).

/// @dev The first three layers evaluate E(r^2) +/- O(r) with seven
///      packed Q0.64 dot products. The rounding bias of each sum lies
///      between 2^32 and 2^64/q, so truncation and scaling recover the
///      canonical value. A single 7q lift on the constant term keeps
///      outputs in (4q,12q). Each of the next three layers adds or subtracts
///      a canonical residue. Thus every multiplier takes x in (2q,14q).
///      The constants ceil(2^64*w/q)+2048 give phase error in
///      [2048*x, 2049*x + 14q), including the previous lane's carry.
///      This interval lies in (2^32, 2^64/q) as required for truncation.
/// @notice The forward transform of a packed polynomial, written in the lane
///         split of the dot matvec kernels: the 128 words at `d`, for the
///         packed word of coefficients c0 .. c3 an even word c0 | c2 << 64 and
///         an odd word c1 | c3 << 64, CANONICAL lanes. Same values as
///         nttFwMontPackedFusedTbSplit reduced modulo q (which writes the odd
///         word as c1 << 32 | c3 << 96, lazy). Two loops: the first packed
///         pass (t = 128, 64, 32) in place on `A`, then the second one
///         (t = 16, 8, 4) whose eight words per block are not stored but taken
///         straight into the dot products of the in-word pass. `A` is left in
///         the state of the first pass. Input lanes canonical or lazy below 2q.
/// @param tb forward pointer of _tablesDot
function nttFwMontPackedDotTb(uint256[] memory A, uint256 tb, uint256 d) pure {{
    assembly ("memory-safe") {{
        {forward_phase_octet()}
        {fused_b()}
    }}
}}
"""

# The inverse inputs are canonical. Before each butterfly layer the
# operands are below L*q for L = 1, 2, 4. Add 2*L*q to each difference,
# giving x in (L*q, 3*L*q). The Q0.64 bias is then sufficient even if
# the unshifted difference was zero. This also keeps outputs below 8q.
assert q * 2048 > 2**32 and 12*q*2050 < 2**64//q
MID_INV, _ = fn_asm_blocks("nttInvMontPackedTailTb")
MID_INV = phase_middle(MID_INV).replace("let tw := tb", "let tw := sub(tablePtr, 256)")
MID_INV = MID_INV.replace("let p := add(A, 32)", "let p := originPtr")
assert "originPtr" in MID_INV
for bound in (4, 2, 1):
    assert MID_INV.count(f"_Q4_{bound}") == 4
    MID_INV = MID_INV.replace(f"_Q4_{bound}", f"_Q4_{2*bound}")
# Decode the first shared factor directly after loading the first
# twiddle word. Keep the second factor local to its half-octet.
# Read the twiddles in table order and advance both pointers together.
# Exactly eight 256-byte iterations cover the 2048-byte polynomial.
assert MID_INV.count("} lt(p, end) {} {") == 1
assert MID_INV.count("tw := add(tw, 64)") == MID_INV.count("p := add(p, 0x100)") == 1
MID_INV = MID_INV.replace("} lt(p, end) {} {", "} 1 {} {")
MID_INV = MID_INV.replace("tw := add(tw, 64)", "").replace(
    "p := add(p, 0x100)", "tw := add(tw,64)\np := add(p,0x100)\nif eq(p,end) { break }")
for index in (1, 2):
    expr = next(line for line in MID_INV.splitlines() if f"let base{index} :=" in line)
    target = "let tw2 :=" if index == 1 else "w := mul(sub(add(u, _Q4_4), v), base2)"
    assert MID_INV.count(target) == 1
    MID_INV = MID_INV.replace(expr, "").replace(target, expr + "\n" + target)
OUT += f"""
/// @dev The last six inverse layers for verification. The final octet writes
///      four Q0.64 fractions per word, consumed by the phase hint encoders.
///      For each middle layer, inputs are below L*q (L = 1, 2, 4).
///      A lift of 2*L*q places every difference in (q, 12q) for exact
///      phase multiplication. The sixteen twiddle words start at tb-256.
///      With B = 2^64 the error from B*r/q is < 2^30 + 1 units modulo B.
///      Sharing one lift of 80q on the first input keeps the total
///      rounding error nonnegative for each signed sum. model_ntt_dot.py
///      checks the signed bounds on the exact constants and carries.
function nttInvPhaseTailTb(uint256[] memory A, uint256 tb) pure {{
    assembly ("memory-safe") {{
        // Keep the inverse in a single subroutine across the six row calls.
        // Each final iteration advances 32 bytes across a fixed 256-byte span.
        function inverse(originPtr, tablePtr) {{
            {MID_INV}
            {inverse_phase_octet()}
        }}
        inverse(add(A,32),tb)
    }}
}}
"""
sys.stdout.write(OUT)
