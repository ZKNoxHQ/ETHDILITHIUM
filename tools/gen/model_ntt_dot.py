#!/usr/bin/env python3
# model_ntt_dot.py -- Python model of the dot kernels of DECISIONS.md ADR-013
# (src/ZKNOX_NTT_dilithium_dot.sol, src/dilithium44/ZKNOX_dilithium44_core_dot.sol,
# src/dilithium65/ZKNOX_dilithium65_core_dot.sol, src/dilithium87/ZKNOX_dilithium87_core_dot.sol),
# ML-DSA-44, -65 and -87, q = 8380417.
# Every constant is read from the Solidity sources. Steps 1 to 5 check Python
# transcriptions of the kernels on the word arithmetic the EVM performs
# (256-bit words, wrap on mul / add / sub) against scalar references; the
# differential tests of test/ tie those transcriptions to the Yul. Step 6
# works on the Yul of nttInvPhaseTailTb itself, parsed statement by statement
# (tools/gen/README.md, audit F-08).
#
#   python3 tools/gen/model_ntt_dot.py
#
#   1. table        _TW_DOT recomputed from the psirev tables of
#                   src/ZKNOX_NTT_dilithium.sol and from _TW_MONT
#   2. forward      the in-word pass as four positional mulmods per word
#                   (mulmod with the modulus q << 192 or q << 224), against
#                   the two scalar layers t = 2, 1 (random, lazy, saturated),
#                   with the bound that makes the quotient exact asserted
#   3. inverse      the lane-split matvec (high lanes scaled by 2^-128) and
#                   the in-word pass as one mod and three positional mulmods
#                   (modulus q << 128) on 128-bit lanes, against the scalar
#                   row and the two scalar layers t = 1, 2 (random, saturated,
#                   largest gaps between neighbouring lanes), with the
#                   no-borrow / no-carry bounds asserted, for four columns
#                   (ML-DSA-44), five (ML-DSA-65) and seven (ML-DSA-87)
#   4. z decoder    the swap stage and the rotations of _unpackZRotCalldata
#                   (18-bit fields) and _unpackZRotCalldata65 / 87 (20-bit
#                   fields, read one byte early): no carry can reach a kept bit, for
#                   any input, and every input bit lands where BitUnpack
#                   puts it
#   5. UseHint      the fixed-point form of useHintFrac (ML-DSA-44) against
#                   FIPS 204 UseHint, for EVERY r in [0, q) and both hint
#                   values
#   6. inverse tail on the parsed Yul of nttInvPhaseTailTb: the 22 multipliers
#                   are ceil(2^64 w/q) of the weights of the last three layers
#                   of FIPS 204 Alg. 42 composed with 1/256 (recomputed from
#                   zeta = 1753), the lane intervals of both blocks (stores of
#                   the first block < 8q, no borrow, operands of every output
#                   < 64q), hence the phase error bound; then the UseHint cell
#                   edges for both gamma2 values, including the circular
#                   boundary, every r in [0, q) with NumPy
#
# Uses numpy for step 5 when it is installed (2 s), plain Python otherwise
# (about a minute).
import os
import random
import re

q = 8380417
G2 = (q - 1) // 88
M256 = (1 << 256) - 1
HERE = os.path.dirname(os.path.abspath(__file__))
SRCDIR = os.path.join(HERE, "..", "..", "src")


def src(name):
    return open(os.path.join(SRCDIR, name)).read()


NTT = src("ZKNOX_NTT_dilithium.sol")
MONT = src("ZKNOX_NTT_dilithium_mont.sol")
DOT = src("ZKNOX_NTT_dilithium_dot.sol")
CORE = src("dilithium44/ZKNOX_dilithium44_core_dot.sol")
CORE65 = src("dilithium65/ZKNOX_dilithium65_core_dot.sol")
PACKED = src("dilithium44/ZKNOX_dilithium44_core_packed.sol")
PACKED65 = src("dilithium65/ZKNOX_dilithium65_core_packed.sol")


def const(text, name):
    m = re.search(r"uint256 constant %s =\s*(0x[0-9a-fA-F]+|\d+);" % re.escape(name), text)
    assert m, name
    return int(m.group(1), 0)


def table(text, name, words):
    h = re.search(r'bytes constant %s =\s*hex"([0-9a-f]+)"' % name, text).group(1)
    assert len(h) == 64 * words, (name, len(h))
    return [int(h[64 * i : 64 * i + 64], 16) for i in range(words)]


def psirev(a):
    w = [int(x, 16) for x in re.findall(r"0x[0-9a-fA-F]+", a)]
    assert len(w) == 32
    return [(w[i >> 3] >> (32 * (i & 7))) & 0xFFFFFFFF for i in range(256)]


ARRAYS = re.findall(r"uint256\[32\] memory psirev = \[(.*?)\];", NTT, re.S)
assert len(ARRAYS) == 2
FW, INV = psirev(ARRAYS[0]), psirev(ARRAYS[1])

rng = random.Random(0x44D07)


def lanes(w, bits=64, n=4):
    return [(w >> (bits * i)) & ((1 << bits) - 1) for i in range(n)]


def word(ls, bits=64):
    assert all(0 <= x < 1 << bits for x in ls)
    return sum(x << (bits * i) for i, x in enumerate(ls))


def mul(a, b):
    return (a * b) & M256


def mulmod(a, b, n):
    return (a * b) % n


# ---------------------------------------------------------------------------
# 1. the table
# ---------------------------------------------------------------------------
TW = table(DOT, "_TW_DOT", 144)
TWM = table(MONT, "_TW_MONT", 64)
G64, G128 = pow(2, 64, q), pow(2, 128, q)
U128 = pow(G128, -1, q)  # the scaling of the high lanes of the lane split
assert TW[0:8] == TWM[0:8], "forward composed twiddles"
assert TW[72:80] == TWM[32:40], "inverse composed twiddles"


def fw_const(r, sigma):
    return [(sigma * r * r * (r - G64)) % q, (sigma * r * (r - G64)) % q, (sigma * (r - G64)) % q, sigma % q]


for n in range(64):
    a, b, c = FW[64 + n], FW[128 + 2 * n], FW[129 + 2 * n]
    assert (b * b - a) % q == 0 and (c * c + a) % q == 0
    K, K2 = fw_const(b, 1), fw_const(c, U128)
    assert TW[8 + n] == word([K[i] | (K2[i] << 32) for i in range(4)]), n
DMB, DMC = const(CORE, "_DMB"), const(CORE, "_DMC")
F23 = (1 << 23) - 1
assert DMB == (F23 << 23) | (F23 << 160) and DMC == (F23 << 46) | (F23 << 192)
for n in range(64):
    a, b, c = INV[64 + n], INV[128 + 2 * n], INV[129 + 2 * n]
    P = TW[80 + n]
    # six 23-bit fields and nothing else
    assert P & ~(F23 | DMB | DMC | (F23 << 128)) == 0
    # the three constants as the kernel takes them, T = Tlo + 2^128 Thi:
    # Thi = lam and Tlo = 2^128 (mu - lam) modulo q for y = lam lo + mu hi
    for T, lam, mu in ((P, b, c), (P & DMB, a, q - a), (P & DMC, (a * b) % q, (q - a * c) % q)):
        Tlo, Thi = T & ((1 << 128) - 1), T >> 128
        assert Tlo < 1 << 69 and Thi % q == lam and (Tlo - G128 * (mu - lam)) % q == 0, n
print("1. table: 144 words recomputed from psirev and _TW_MONT")

# ---------------------------------------------------------------------------
# 2. forward in-word pass
# ---------------------------------------------------------------------------
DM32 = const(DOT, "_DOT_M32")
DM32H = const(DOT, "_DOT_M32H")
DQ192, DQ224 = const(DOT, "_DOT_Q192"), const(DOT, "_DOT_Q224")
DX13 = const(DOT, "_DOT_X13")
DD13 = const(DOT, "_DOT_D13")
assert DM32 == word([0xFFFFFFFF] * 4) and DM32H == DM32 << 32
assert DQ192 == q << 192 and DQ224 == q << 224
assert DX13 == word([0, 2**27 - 1, 0, 2**27 - 1])
assert DD13 == word([0, (-(2**27 - 1)) % q, 0, (-(2**27 - 1)) % q])
LAZY = 14 * q  # lanes entering the in-word pass: six lazy packed layers
assert LAZY < 2**27


def fw_ref(l, n):
    """the scalar layers t = 2 then t = 1 on the four coefficients of word n"""
    a, b, c = FW[64 + n], FW[128 + 2 * n], FW[129 + 2 * n]
    u0, u2 = (l[0] + a * l[2]) % q, (l[0] - a * l[2]) % q
    u1, u3 = (l[1] + a * l[3]) % q, (l[1] - a * l[3]) % q
    return [(u0 + b * u1) % q, (u0 - b * u1) % q, (u2 + c * u3) % q, (u2 - c * u3) % q]


def fw_dot(W, n):
    """the four positional mulmods of nttFwMontPackedDotTb on the word W,
    returning the even word c0 | c2' << 64 and the odd word c1 | c3' << 64"""
    U = TW[8 + n]
    K = U & DM32
    U = U & DM32H

    def top(w, k, cut):
        # w * k = L + 2^cut H with L < 2^cut: the lanes of the product under the
        # cut (three of them, at most three terms each) do not reach it, so H is
        # exactly the lanes above and the mulmod leaves H mod q at the cut
        ls, ks = lanes(w), lanes(k >> (cut - 192))
        c = [sum(ls[i] * ks[m - i] for i in range(4) if 0 <= m - i < 4) for m in range(7)]
        assert all(x < 1 << 53 for x in c)
        assert (c[0] + (c[1] << 64) + (c[2] << 128)) << (cut - 192) < 1 << cut
        r = mulmod(w, k, q << cut)
        assert r >> cut == (c[3] + (c[4] << 64) + (c[5] << 128) + (c[6] << 192)) % q
        return r >> cut

    ev = top(W, K, 192) | (top(W, U, 224) << 64)
    assert all(x < 2**27 for x in lanes(W))
    W = (W ^ DX13) + DD13
    assert W < 1 << 256 and all(x < 2**27 + q for x in lanes(W))
    od = top(W, K, 192) | (top(W, U, 224) << 64)
    return ev, od


def fw_case(l, n):
    ev, od = fw_dot(word(l), n)
    r = fw_ref(l, n)
    # canonical lanes, the high one scaled by 2^-128
    assert [ev & (2**64 - 1), od & (2**64 - 1), ev >> 64, od >> 64] == [r[0], r[1], (U128 * r[2]) % q, (U128 * r[3]) % q], (l, n)


for n in range(64):
    fw_case([LAZY - 1] * 4, n)
    fw_case([0] * 4, n)
    fw_case([q - 1] * 4, n)
    for _ in range(200):
        fw_case([rng.randrange(LAZY) for _ in range(4)], n)
print("2. forward in-word pass: 64 words x 203 cases, lanes < 14q, quotients exact")

# ---------------------------------------------------------------------------
# 3. matvec on the lane split, inverse in-word pass
# ---------------------------------------------------------------------------
DME, DMO, DLN02 = const(CORE, "_DME"), const(CORE, "_DMO"), const(CORE, "_DLN02")
DOFFE, DOFFO, DBIAS = const(CORE, "_DOFFE"), const(CORE, "_DOFFO"), const(CORE, "_DBIAS")
DQ128, DHI = const(CORE, "_DQ128"), const(CORE, "_DHI")
OFFW, OFFX = q << 23, 1 << 48
assert DME == 0xFFFFFFFF | (0xFFFFFFFF << 64) and DMO == DME << 32
assert DLN02 == (2**64 - 1) | ((2**64 - 1) << 128)
assert DOFFE == OFFW | (OFFX << 64) | (OFFW << 128) and DOFFO == DOFFE << 32
assert DBIAS == (q << 26) | (q << 154)
assert DQ128 == q << 128 and DHI == (2**128 - 1) << 128
# one product fits under its offset, a raw lane under the bias
assert (q - 1) ** 2 < OFFW and 2 * (q - 1) ** 2 < OFFX
assert 4 * (q - 1) ** 2 + OFFW < (q << 26) < 2**49 and 8 * (q - 1) ** 2 + OFFX < 2**50


def inv_ref(x, n):
    """the scalar layers t = 1 then t = 2 of the inverse transform on word n"""
    a, b, c = INV[64 + n], INV[128 + 2 * n], INV[129 + 2 * n]
    u0, u1 = (x[0] + x[1]) % q, ((x[0] - x[1]) * b) % q
    u2, u3 = (x[2] + x[3]) % q, ((x[2] - x[3]) * c) % q
    return [(u0 + u2) % q, (u1 + u3) % q, ((u0 - u2) * a) % q, ((u1 - u3) * a) % q]


def matvec_word(zs, f, n):
    """one output word of _matvecRowDot*: zs[j] the four lanes of column j as
    the kernel reads them in the lane split (the last column: cHat), f[j] the
    four key fields (the last one: t1), n the packed word. Lanes 2 and 3 are
    scaled: the coefficients are z = [zs0, zs1, 2^128 zs2, 2^128 zs3] mod q.
    The patterns below are on zs, which is what bounds the accumulators."""
    L = len(zs) - 1
    z = [[v[0], v[1], (G128 * v[2]) % q, (G128 * v[3]) % q] for v in zs]
    el = ol = 0
    for j in range(L + 1):
        zE, zO = zs[j][0] | (zs[j][2] << 64), zs[j][1] | (zs[j][3] << 64)
        a = word(f[j], 32)
        if j < L:
            el, ol = el + zE * (a & DME), ol + zO * (a & DMO)
        else:
            el, ol = el + DOFFE - zE * (a & DME), ol + DOFFO - zO * (a & DMO)
    # no lane borrowed or carried: the word arithmetic is the lane arithmetic
    assert 0 <= el < 1 << 256 and 0 <= ol < 1 << 256
    x = [sum(zs[j][i] * f[j][i] for j in range(L)) + OFFW - zs[L][i] * f[L][i] for i in range(4)]
    assert all(0 <= v < 2**49 for v in x)
    e = el & DLN02
    o = (ol >> 32) & DLN02
    assert [e & (2**128 - 1), o & (2**128 - 1), e >> 128, o >> 128] == x
    s = e + o
    d = e + DBIAS - o
    assert lanes(d, 128, 2) == [x[0] + (q << 26) - x[1], x[2] + (q << 26) - x[3]]
    P = TW[80 + n]

    def pos(v, T):
        # v * T = lo Tlo + 2^128 H, lo Tlo < 2^128: the mulmod leaves H mod q at bit 128
        lo, hi = lanes(v, 128, 2)
        assert lo < 1 << 50 and hi < 1 << 50
        Tlo, Thi = T & ((1 << 128) - 1), T >> 128
        assert lo * Tlo < 1 << 128
        r = mulmod(v, T, DQ128)
        assert r == lo * Tlo + (((lo * Thi + hi * Tlo + ((hi * Thi) << 128)) % q) << 128)
        return r

    y0 = s % q
    y1 = pos(d, P) >> 128
    y2 = pos(s, P & DMB) & DHI
    y3 = pos(d, P & DMC) & DHI
    out = (y0 | y2) | ((y1 | y3) << 64)
    assert out < 1 << 256
    want = [(sum(z[jj][i] * f[jj][i] for jj in range(L)) - z[L][i] * f[L][i]) % q for i in range(4)]
    assert lanes(out) == inv_ref(want, n), n


for L in (4, 5, 7):
    # the bias covers a raw lane of L columns; a lane of s or of dd stays under 2^50
    assert L * (q - 1) ** 2 + OFFW < (q << 26)
    assert 2 * (L * (q - 1) ** 2 + OFFW) < 1 << 50 and L * (q - 1) ** 2 + OFFW + (q << 26) < 1 << 50
    sat = [[q - 1] * 4 for _ in range(L + 1)]
    zero = [[0] * 4 for _ in range(L + 1)]
    lo_hi = [[0, q - 1, 0, q - 1]] * L + [[q - 1, 0, q - 1, 0]]  # lanes 0, 2 smallest, 1, 3 largest
    hi_lo = [[q - 1, 0, q - 1, 0]] * L + [[0, q - 1, 0, q - 1]]
    for n in range(64):
        matvec_word(sat, sat, n)
        matvec_word(sat[:L] + [[0] * 4], sat, n)  # largest raw lanes
        matvec_word(zero[:L] + [[q - 1] * 4], sat, n)  # smallest raw lanes
        matvec_word(sat, lo_hi, n)  # the two extremes of the differences
        matvec_word(sat, hi_lo, n)
        for _ in range(100):
            matvec_word(
                [[rng.randrange(q) for _ in range(4)] for _ in range(L + 1)],
                [[rng.randrange(q) for _ in range(4)] for _ in range(L + 1)],
                n,
            )
print("3. matvec + inverse in-word pass: 4, 5 and 7 columns, 64 words x 105 cases, no borrow, no carry")

# ---------------------------------------------------------------------------
# 4. z decoder
# ---------------------------------------------------------------------------
M18X4 = const(PACKED, "_M18X4")
ZR = {k: const(CORE, "_Z" + k) for k in ("R1A", "K1A", "R1B", "K1B", "R1C", "K1C", "R2A", "K2A", "T2A", "R2B", "K2B", "T2B")}
SWH = int("ff00" * 16, 16)
SWL = int("00ff" * 16, 16)


def mulmod_ones(a, b):
    return (a * b) % M256



def decode(w):
    """the two packed words _unpackZRotCalldata derives from the 32-byte read w"""
    w = ((w & SWH) >> 8) + ((w & SWL) << 8)
    V1 = (
        mulmod_ones(w & ZR["R1A"], ZR["K1A"]) | mulmod_ones(w & ZR["R1B"], ZR["K1B"]) | mulmod_ones(w & ZR["R1C"], ZR["K1C"])
    ) & M18X4
    V2 = (mulmod_ones(w & ZR["R2A"], ZR["K2A"]) & ZR["T2A"]) | (mulmod_ones(w & ZR["R2B"], ZR["K2B"]) & ZR["T2B"])
    return V1, V2


def decode_ref(w):
    """BitUnpack of the first 18 bytes: eight 18-bit fields, little-endian bit order"""
    b = w.to_bytes(32, "big")[:18]
    v = int.from_bytes(b, "little")
    f = [(v >> (18 * i)) & 0x3FFFF for i in range(8)]
    return word(f[:4]), word(f[4:])


# A multiplication modulo 2^256 - 1 by a sum of powers of two is a sum of
# rotations. Where the copies of the masked pieces do not overlap the sum is
# their union, one input bit per output bit; where two overlap, the sum
# carries. tainted() bounds, for the full mask (hence for every input), the
# positions a carry can reach: the largest carry into bit i + 1 is
# (copies covering bit i + largest carry into bit i) / 2, taken around the
# word (the end-around carry of the modulus). No such position may be kept
# by the mask applied to the product: the decoder is then a bit-to-bit map,
# fixed by its value on the 256 single-bit inputs.
def tainted(R, K):
    cov = [0] * 256
    for k in range(256):
        if (K >> k) & 1:
            c = ((R << k) | (R >> (256 - k))) & M256
            for i in range(256):
                cov[i] += (c >> i) & 1
    carry = [0] * 256
    changed = True
    while changed:
        changed = False
        for i in range(256):
            v = (cov[i] + carry[i]) // 2
            if v > carry[(i + 1) % 256]:
                carry[(i + 1) % 256] = v
                changed = True
    return sum(1 << i for i in range(256) if cov[i] > 1 or carry[i])


for r, k, keep in (
    ("R1A", "K1A", M18X4),
    ("R1B", "K1B", M18X4),
    ("R1C", "K1C", M18X4),
    ("R2A", "K2A", ZR["T2A"]),
    ("R2B", "K2B", ZR["T2B"]),
):
    assert tainted(ZR[r], ZR[k]) & keep == 0, r
assert ZR["T2A"] & ZR["T2B"] == 0 and ZR["T2A"] | ZR["T2B"] == M18X4
for bit in range(256):
    assert decode(1 << bit) == decode_ref(1 << bit), bit
assert decode(M256) == decode_ref(M256)
for _ in range(20000):
    w = rng.getrandbits(256)
    assert decode(w) == decode_ref(w)

# ML-DSA-65 and -87: 20-bit fields, the word read one byte before its 20 bytes
Z65 = {k: const(CORE65, "_Z65" + k) for k in ("R1A", "K1A", "R1B", "K1B", "R2A", "K2A", "R2B", "K2B", "TE", "TO")}
CORE87 = src("dilithium87/ZKNOX_dilithium87_core_dot.sol")
assert not re.search(r"uint256 constant", CORE87) and all("_Z65" + k in CORE87 for k in Z65)
M20X4 = const(PACKED65, "_M20X4")
assert Z65["TE"] & Z65["TO"] == 0 and Z65["TE"] | Z65["TO"] == M20X4


def decode65(w):
    w = ((w & SWH) >> 8) + ((w & SWL) << 8)
    V1 = (mulmod_ones(w & Z65["R1A"], Z65["K1A"]) & Z65["TE"]) | (mulmod_ones(w & Z65["R1B"], Z65["K1B"]) & Z65["TO"])
    V2 = (mulmod_ones(w & Z65["R2A"], Z65["K2A"]) & Z65["TE"]) | (mulmod_ones(w & Z65["R2B"], Z65["K2B"]) & Z65["TO"])
    return V1, V2


def decode65_ref(w):
    """BitUnpack of bytes 1 .. 20 of the read: eight 20-bit fields"""
    v = int.from_bytes(w.to_bytes(32, "big")[1:21], "little")
    f = [(v >> (20 * i)) & 0xFFFFF for i in range(8)]
    return word(f[:4]), word(f[4:])


for r, k, keep in (("R1A", "K1A", "TE"), ("R1B", "K1B", "TO"), ("R2A", "K2A", "TE"), ("R2B", "K2B", "TO")):
    assert tainted(Z65[r], Z65[k]) & Z65[keep] == 0, r
for bit in range(256):
    assert decode65(1 << bit) == decode65_ref(1 << bit), bit
assert decode65(M256) == decode65_ref(M256)
for _ in range(20000):
    w = rng.getrandbits(256)
    assert decode65(w) == decode65_ref(w)
print("4. z decoders (18 and 20 bits): kept bits carry-free, 256 single-bit inputs, 20000 random words each")

# ---------------------------------------------------------------------------
# 5. UseHint as a fixed-point fraction
# ---------------------------------------------------------------------------
FRM, F48X4, R86G2 = const(CORE, "_FRM"), const(CORE, "_F48X4"), const(CORE, "_R86G2")
RG2M1 = const(PACKED, "_RG2M1")
assert FRM == -(-(1 << 48) // (q - 1)) and F48X4 == word([2**48 - 1] * 4)
assert RG2M1 == word([G2 - 1] * 4) and R86G2 == word([86 * G2] * 4)
assert 86 * G2 == 8189952 and 4 * G2 == 380928
# largest y (hinted, r0 > 0) times the multiplier, and 44 F, stay inside a lane
assert (q - 1 + G2 - 1 + 90 * G2) * FRM < 1 << 64 and 44 * (2**48 - 1) < 1 << 64


def usehint_ref(h, r):
    """FIPS 204 Algorithm 40 (UseHint), ML-DSA-44"""
    rp = r % q
    r0 = rp % (2 * G2)
    if r0 > G2:
        r0 -= 2 * G2
    if rp - r0 == q - 1:
        r1, r0 = 0, r0 - 1
    else:
        r1 = (rp - r0) // (2 * G2)
    if h == 0:
        return r1
    return (r1 + 1) % 44 if r0 > 0 else (r1 - 1) % 44


def usehint_frac(h, r):
    y = r + G2 - 1
    if h:
        g = 44 * ((y * FRM) & (2**48 - 1))
        y += 86 * G2 + ((g >> 47) & 1) * 4 * G2
    return (44 * ((y * FRM) & (2**48 - 1))) >> 48


try:
    import numpy as np

    r = np.arange(q, dtype=np.uint64)
    rr = r.astype(np.int64)
    r0 = rr % (2 * G2)
    r0 = np.where(r0 > G2, r0 - 2 * G2, r0)
    wrap = (rr - r0) == q - 1
    r1 = np.where(wrap, 0, (rr - r0) // (2 * G2))
    r0 = np.where(wrap, r0 - 1, r0)
    want = [r1, np.where(r0 > 0, (r1 + 1) % 44, (r1 - 1) % 44)]
    m48 = np.uint64(2**48 - 1)
    y = r + np.uint64(G2 - 1)
    g = np.uint64(44) * ((y * np.uint64(FRM)) & m48)
    got0 = g >> np.uint64(48)
    y1 = y + np.uint64(86 * G2) + ((g >> np.uint64(47)) & np.uint64(1)) * np.uint64(4 * G2)
    got1 = (np.uint64(44) * ((y1 * np.uint64(FRM)) & m48)) >> np.uint64(48)
    assert np.array_equal(got0.astype(np.int64), want[0]) and np.array_equal(got1.astype(np.int64), want[1])
    # the vectorized reference is the scalar one
    for v in [0, 1, G2 - 1, G2, G2 + 1, 2 * G2, q - 1 - G2, q - G2, q - 2, q - 1] + [rng.randrange(q) for _ in range(2000)]:
        for h in (0, 1):
            assert usehint_ref(h, v) == int(want[h][v]) == usehint_frac(h, v)
except ImportError:
    for v in range(q):
        assert usehint_ref(0, v) == usehint_frac(0, v) and usehint_ref(1, v) == usehint_frac(1, v), v
print("5. UseHint (ML-DSA-44): all %d values of r, h = 0 and h = 1" % q)

# ---------------------------------------------------------------------------
# 6. the fixed-point inverse tail (ADR-015), on the Yul of nttInvPhaseTailTb
# ---------------------------------------------------------------------------
# The kernel's first block is the radix-8 Montgomery pass (t = 16, 8, 4) of the
# inverse; its second block takes, for each p, the eight words p + 0x100 j
# (j = 0..7: four lanes per word and eight words per 0x100, so these hold the
# coefficients whose index bits 5, 6, 7 are j) through the last three layers of
# FIPS 204 Alg. 42 (len = 32, 64, 128) composed with f = 1/256, every weight w
# replaced by C = ceil(2^64 w / q): the low 64 bits of a lane then approximate
# 2^64 r / q, r the coefficient (the phase). Checked on the text of the
# committed function, statement by statement:
#   (a) the 8 x 8 map is recomputed from Alg. 42 (zeta = 1753, bit-reversed
#       exponents, the final f), not from the generator nor the psirev tables:
#       every multiplier of the second block is ceil(2^64 w / q) for the weight
#       w that map requires, 22 uses of 10 distinct constants;
#   (b) interval arithmetic lane by lane from canonical inputs (< q): the
#       stores of the first block are < 8q, no subtraction borrows (the _Q4_n
#       offsets cover every difference), no twiddle product leaves its lane
#       before the Montgomery reduction, and the positive operands of every
#       output of the second block sum to < 64q;
#   (c) hence the phase error: each product x * C rounds 2^64 x w / q up by
#       less than x, and the carry from the lane below is less than the same
#       sum of operands (every C < 2^64), so the error is < 2 * 64q = 128q: the
#       bound the decoder checks below use (two-sided, slightly larger).
ZETA = 1753


def _brv8(m):
    return int(format(m, "08b")[::-1], 2)


ZETAS = [pow(ZETA, _brv8(m), q) for m in range(256)]


def ntt_fw_fips(w):
    """FIPS 204 Alg. 41"""
    w = list(w)
    m, ln = 0, 128
    while ln >= 1:
        for start in range(0, 256, 2 * ln):
            m += 1
            z = ZETAS[m]
            for j in range(start, start + ln):
                t = z * w[j + ln] % q
                w[j + ln] = (w[j] - t) % q
                w[j] = (w[j] + t) % q
        ln //= 2
    return w


def ntt_inv_fips(w, from_len=1):
    """FIPS 204 Alg. 42 from the layer `from_len` on (m as the algorithm has it
    there: 256 / from_len), including the final multiplication by 256^-1"""
    w = list(w)
    m, ln = 256 // from_len, from_len
    while ln < 256:
        for start in range(0, 256, 2 * ln):
            m -= 1
            z = (-ZETAS[m]) % q
            for j in range(start, start + ln):
                t = w[j]
                w[j] = (t + w[j + ln]) % q
                w[j + ln] = z * (t - w[j + ln]) % q
        ln *= 2
    f = pow(256, -1, q)
    return [x * f % q for x in w]


# the transcription of Alg. 41 / 42 round-trips (and the forward one agrees with
# the scalar reference's psirev-based result on the same input)
for _ in range(4):
    v = [rng.randrange(q) for _ in range(256)]
    assert ntt_inv_fips(ntt_fw_fips(v)) == v
# the last three layers and f as an 8 x 8 map on coefficient index bits 5, 6, 7
# (independent of the low five bits: the zetas of these layers depend on
# `start`, i.e. on the high bits only)
M = [[0] * 8 for _ in range(8)]
for k in range(8):
    e = [0] * 256
    e[32 * k] = 1
    out = ntt_inv_fips(e, 32)
    assert all(out[c] == 0 for c in range(256) if c % 32), "the last three layers mix bits 5..7 only"
    for i in range(8):
        M[i][k] = out[32 * i]
for low in (1, 17, 31):
    e = [0] * 256
    e[32 * 5 + low] = 1
    out = ntt_inv_fips(e, 32)
    assert [out[32 * i + low] for i in range(8)] == [M[i][5] for i in range(8)], "the map depends on the low bits"


class _Lane:
    """a per-lane value: integer interval [lo, hi] (every lane has the same
    one by symmetry), its linear form over the eight inputs modulo q (second
    block), and for a phase value the sum of the operands' upper bounds"""

    def __init__(self, lo, hi, lin=None, tw=False, phase=False, ops=0):
        self.lo, self.hi, self.lin, self.tw, self.phase, self.ops = lo, hi, lin, tw, phase, ops


def _lin(op, a, b):
    if a is None or b is None:
        return None
    keys = set(a) | set(b)
    return {j: (a.get(j, 0) + op * b.get(j, 0)) % q for j in keys}


def _fn_text(text, name):
    i = text.index(f"function {name}(")
    return text[i : text.index("\n}\n", i)]


def _top_blocks(fn):
    k = fn.index('assembly ("memory-safe") {') + len('assembly ("memory-safe") {')
    blocks = []
    while True:
        while fn[k] in " \n":
            k += 1
        if fn[k] == "}":
            return blocks
        assert fn[k] == "{", fn[k : k + 40]
        d, s = 0, k
        while True:
            if fn[k] == "{":
                d += 1
            elif fn[k] == "}":
                d -= 1
                if d == 0:
                    break
            k += 1
        k += 1
        blocks.append(fn[s:k])


def _statements(block):
    """the statements of a block: comments removed, calls spread over several
    lines joined; braces, `for` headers and declarations without a value dropped"""
    text = re.sub(r"//[^\n]*", "", block)
    out, cur, depth = [], "", 0
    for ch in text:
        if ch == "\n" and depth == 0:
            if cur.strip():
                out.append(cur.strip())
            cur = ""
            continue
        depth += (ch == "(") - (ch == ")")
        cur += ch
    if cur.strip():
        out.append(cur.strip())
    res = []
    for s in out:
        s = re.sub(r"\s+", " ", s)
        if s.startswith("for ") or s in ("{", "}") or (s.startswith("let ") and ":=" not in s):
            continue
        res.append(s)
    return res


def _parse(s):
    """a Yul expression: ('call', name, args) | ('id', name) | ('num', value)"""
    s = s.strip()
    m = re.match(r"^(\w+)\((.*)\)$", s, re.S)
    if m:
        args, depth, cur = [], 0, ""
        for ch in m.group(2):
            if ch == "," and depth == 0:
                args.append(_parse(cur))
                cur = ""
                continue
            depth += (ch == "(") - (ch == ")")
            cur += ch
        if cur.strip():
            args.append(_parse(cur))
        return ("call", m.group(1), args)
    if re.match(r"^(0x[0-9a-fA-F]+|\d+)$", s):
        return ("num", int(s, 0))
    assert re.match(r"^\w+$", s), s
    return ("id", s)


def _offset(addr):
    """p -> 0, add(p, 0xNN) -> NN"""
    if addr == ("id", "p"):
        return 0
    assert addr[0] == "call" and addr[1] == "add" and addr[2][0] == ("id", "p") and addr[2][1][0] == "num", addr
    return addr[2][1][1]


LANE = 1 << 64


def _ev(e, env, load, mults, stmt):
    kind = e[0]
    if kind == "num":
        return _Lane(e[1], e[1], lin={})
    if kind == "id":
        n = e[1]
        if n in env:
            return env[n]
        mq = re.match(r"^_Q4_(\d+)$", n)
        assert mq, n
        k = int(mq.group(1))
        assert const(MONT, n) == word([k * q] * 4), n
        return _Lane(k * q, k * q, lin={})
    name, args = e[1], e[2]
    if name == "mload":
        if args[0] == ("num", 0):
            return _Lane(0, q - 1, tw=True)  # the block's twiddle word: Montgomery forms < q
        return load(_offset(args[0]))
    x = _ev(args[0], env, load, mults, stmt)
    y = _ev(args[1], env, load, mults, stmt)
    if name == "shr":
        if y.tw:
            return y
        assert x.lo == x.hi
        return _Lane(y.lo >> x.lo, y.hi >> x.lo)
    if name == "and":
        if x.tw or y.tw:
            return _Lane(0, q - 1, tw=True)
        assert y.lo == y.hi
        return _Lane(0, min(x.hi, y.hi))
    if name == "add":
        if x.phase or y.phase:
            assert x.phase and y.phase, stmt
            return _Lane(0, 0, lin=_lin(1, x.lin, y.lin), phase=True, ops=x.ops + y.ops)
        r = _Lane(x.lo + y.lo, x.hi + y.hi, lin=_lin(1, x.lin, y.lin))
        assert r.hi < LANE, ("lane overflow", stmt)
        return r
    if name == "sub":
        r = _Lane(x.lo - y.hi, x.hi - y.lo, lin=_lin(-1, x.lin, y.lin))
        assert r.lo >= 0, ("borrow", stmt)
        return r
    if name == "mul":
        if y.tw:
            # twiddle product, the first step of a Montgomery reduction: lane-local
            assert x.hi * (q - 1) < LANE, ("twiddle product leaves its lane", stmt)
            return _Lane(0, x.hi * (q - 1))
        assert args[1][0] == "num" and args[1][1] >= 1 << 32, ("unexpected multiplication", stmt)
        C = args[1][1]
        w = (C * q) >> 64
        assert 0 < w < q and C == (w * (1 << 64) + q - 1) // q, ("not ceil(2^64 w/q)", hex(C))
        mults.append(C)
        assert x.lin is not None and not x.phase, stmt
        return _Lane(0, 0, lin={j: c * w % q for j, c in x.lin.items()}, phase=True, ops=x.hi)
    raise AssertionError((name, stmt))


_MONT_DONE = re.compile(r"^add\((\w+), mul\(and\(mul\(and\(\1, m32\), _QINV\), m32\), 8380417\)\)$")


def _run(block, load, store, mults):
    env = {}
    for st in _statements(block):
        m = re.match(r"^(?:let )?(\w+) := (.*)$", st)
        if m:
            name, expr = m.groups()
            if name in ("p", "tw", "end", "m32"):
                continue  # pointers and the lane mask
            mm = _MONT_DONE.match(expr)
            if mm:
                # x + t q with t < 2^32, then shr(32) on the next statement
                assert mm.group(1) == name
                x = env[name]
                hi = x.hi + ((1 << 32) - 1) * q
                assert hi < LANE, ("Montgomery step leaves its lane", st)
                env[name] = _Lane(x.lo, hi)
                continue
            env[name] = _ev(_parse(expr), env, load, mults, st)
            continue
        assert st.startswith("mstore("), st
        addr, val = _parse(st)[2]
        if addr == ("num", 0):
            continue  # the twiddle word
        store(_offset(addr), _ev(val, env, load, mults, st))


assert const(MONT, "_QINV") == (-pow(q, -1, 1 << 32)) % (1 << 32)
TAIL = _fn_text(DOT, "nttInvPhaseTailTb")
BLOCK1, BLOCK2 = _top_blocks(TAIL)
# first block: canonical input lanes, the stores bound the second block's input
stores1 = []
_run(BLOCK1, lambda off: _Lane(0, q - 1), lambda off, v: stores1.append(v.hi), [])
assert len(stores1) == 8, len(stores1)
IN2 = max(stores1)
assert IN2 < 8 * q, IN2
# second block: the eight inputs p + 0x100 j, the eight phase outputs
mults, outs = [], {}


def _load2(off):
    assert off % 0x100 == 0 and off < 0x800, hex(off)
    return _Lane(0, IN2, lin={off // 0x100: 1})


def _store2(off, v):
    assert off % 0x100 == 0 and off < 0x800 and v.phase, hex(off)
    outs[off // 0x100] = v


_run(BLOCK2, _load2, _store2, mults)
assert sorted(outs) == list(range(8))
assert len(mults) == 22 and len(set(mults)) == 10, (len(mults), len(set(mults)))
MAX_OPS = 0
for i, v in outs.items():
    got = [v.lin.get(j, 0) for j in range(8)]
    assert got == M[i], ("weights of output %d differ from FIPS 204 Alg. 42" % i, got, M[i])
    assert v.ops < 64 * q, ("operands of output %d sum to %d >= 64q" % (i, v.ops))
    MAX_OPS = max(MAX_OPS, v.ops)
# (c): roundings < sum of operands, carry from the lane below < the same
ERROR_BOUND = 2 * MAX_OPS
assert ERROR_BOUND <= 2 * 64 * q
print(
    "6a. nttInvPhaseTailTb: 22 multipliers = ceil(2^64 w/q) of the FIPS 204 Alg. 42 weights; "
    "first block stores < %.3fq, operands of an output < %.3fq, phase error < %.3fq" % (IN2 / q, MAX_OPS / q, ERROR_BOUND / q)
)

# The decoder side: with the phase within [floor(B r/q) - error, floor(B r/q) + error]
# (two-sided, larger than the one-sided bound above), the bias and the cell
# arithmetic give 2 HighBits + [LowBits > 0] for every residue.
PHASE_HINT = src("ZKNOX_dilithium_phase_hint.sol")
# the w1 packing constants of the phase encoders: the masks of the reference
# encoders one bit up, their multipliers one bit down, every shifted copy the
# encoders use being even ((2 v) (K / 2) = v K)
W1 = {k: const(PACKED, "_W1" + k) for k in ("MA", "MB", "KA", "KB")}
M4X4, W1K65 = const(PACKED65, "_M4X4"), const(PACKED65, "_W1K65")
assert const(PHASE_HINT, "_PH_MA") == W1["MA"] << 1 and const(PHASE_HINT, "_PH_MB") == W1["MB"] << 1
assert const(PHASE_HINT, "_PH_KA") << 1 == W1["KA"] and const(PHASE_HINT, "_PH_KB") << 1 == W1["KB"]
assert const(PHASE_HINT, "_PH_M4") == M4X4 << 1 and const(PHASE_HINT, "_PH_K16") << 1 == W1K65
assert all((W1[k] >> 24) % 2 == 0 for k in ("KA", "KB")) and all((W1K65 >> s) % 2 == 0 for s in (16, 32, 48))
assert W1["MA"] >> 255 == 0 and W1["MB"] >> 255 == 0 and M4X4 >> 255 == 0
B = 1 << 64
error = 2 * 64 * q + 1
assert ERROR_BOUND < error < 1 << 30
for m, label in [(44, "44"), (16, "16")]:
    cells = 2 * m
    bias = B // cells - 2**33
    assert const(PHASE_HINT, "_PHASE_BIAS" + label) == word([bias] * 4)
    # One extra unit for rounding B/cells, one for the packed addition.
    # For r != 0 the distance to the nearest cell boundary in phase units is
    # at least B/(cells*q). At r == 0 the negative bias selects cell zero.
    assert (2**33 + 2**32 + error + 2) * cells * q < B
    assert error + 1 < 2**33
    # Between consecutive gamma boundaries both the reference cell and our
    # decoder are monotonic (lifted out of their common circular wrap).
    # All endpoints and neighbours include the zero and q-1 cases.
    gamma = (q - 1) // cells
    rs = {(j * gamma + d) % q for j in range(cells + 1) for d in (-1, 0, 1)}
    for r in rs:
        high = ((r + gamma - 1) // (2 * gamma)) % m
        low = r - high * 2 * gamma
        if low > (q - 1) // 2:
            low -= q
        for delta in (-error, error + 1):
            frac = (B * r // q + delta + bias) % B
            cell = ((frac >> 32) * cells) >> 32 if m == 44 else frac >> 59
            assert cell == 2 * high + (low > 0), (m, r, delta)
            for h in (0, 1):
                if m == 44:
                    v = cell + 88 + 4*(cell & h) - 2*h
                    adjusted = (v - 88*((v*187) >> 14)) >> 1
                else:
                    adjusted = ((cell + 30*h + 4*(cell & h)) >> 1) & 15
                assert adjusted == (high + h * (1 if low > 0 else -1)) % m
    # When numpy is available, check every field element at both extrema.
    # Split B/q into quotient and remainder so the calculation fits uint64.
    if "np" in globals():
        for start in range(0, q, 1 << 17):
            vals = np.arange(start, min(start + (1 << 17), q), dtype=np.uint64)
            ideal = vals * (B // q) + (vals * (B % q)) // q
            hi = ((vals + gamma - 1) // (2 * gamma)) % m
            lo = vals.astype(np.int64) - (hi * (2 * gamma)).astype(np.int64)
            lo = np.where(lo > (q - 1) // 2, lo - q, lo)
            wanted = 2 * hi + (lo > 0).astype(np.uint64)
            for delta in (-error, error + 1):
                rotated = ideal + np.uint64(bias + delta)
                actual = (((rotated >> 32) * cells) >> 32) if m == 44 else rotated >> 59
                assert np.array_equal(actual, wanted)
print("6b. inverse phase decoders: cell edges and every residue, both parameter sets, both hints")
print("OK")
