#!/usr/bin/env python3
# model_ntt_dot.py -- Python model of the dot kernels of DECISIONS.md ADR-013
# (src/ZKNOX_NTT_dilithium_dot.sol, src/dilithium44/ZKNOX_dilithium44_core_dot.sol,
# src/dilithium65/ZKNOX_dilithium65_core_dot.sol, src/dilithium87/ZKNOX_dilithium87_core_dot.sol),
# ML-DSA-44, -65 and -87, q = 8380417.
# Every constant is read from the Solidity sources and every
# check is on the word arithmetic the EVM performs (256-bit words, wrap on
# mul / add / sub), against scalar references.
#
#   python3 tools/gen/model_ntt_dot.py
#
#   1. table        _TW_DOT recomputed from the psirev tables of
#                   src/ZKNOX_NTT_dilithium.sol and from _TW_MONT
#   2. forward      the in-word pass as four dot products per word, against
#                   the two scalar layers t = 2, 1 (random, lazy, saturated)
#   3. inverse      the lane-split matvec and the in-word pass as two-term
#                   products on 128-bit lanes, against the scalar row and the
#                   two scalar layers t = 1, 2 (random, saturated, largest
#                   gaps between neighbouring lanes), with the no-borrow /
#                   no-carry bounds asserted, for four columns (ML-DSA-44),
#                   five (ML-DSA-65) and seven (ML-DSA-87)
#   4. z decoder    the swap stage and the rotations of _unpackZRotCalldata
#                   (18-bit fields) and _unpackZRotCalldata65 / 87 (20-bit
#                   fields, read one byte early): no carry can reach a kept bit, for
#                   any input, and every input bit lands where BitUnpack
#                   puts it
#   5. UseHint      the fixed-point form of useHintFrac (ML-DSA-44) against
#                   FIPS 204 UseHint, for EVERY r in [0, q) and both hint
#                   values
#   6. inverse tail the packed fixed-point error bound and UseHint cell edges
#                   for both gamma2 values, including the circular boundary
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


# ---------------------------------------------------------------------------
# 1. the table
# ---------------------------------------------------------------------------
TW = table(DOT, "_TW_DOT", 128)
TWM = table(MONT, "_TW_MONT", 64)
assert TW[0:8] == TWM[0:8], "forward composed twiddles"
assert TW[72:80] == TWM[32:40], "inverse composed twiddles"
for n in range(64):
    a, b, c = FW[64 + n], FW[128 + 2 * n], FW[129 + 2 * n]
    assert (b * b - a) % q == 0 and (c * c + a) % q == 0
    K = [(a * b) % q, a, b, 1]
    K2 = [(q - a * c) % q, q - a, c, 1]
    assert TW[8 + n] == word([K[i] | (K2[i] << 32) for i in range(4)]), n
for k in range(16):
    P1 = P2 = P3 = 0
    for j in range(4):
        n = 4 * k + j
        a, b, c = INV[64 + n], INV[128 + 2 * n], INV[129 + 2 * n]
        P1 |= (c << (32 * j)) | (b << (128 + 32 * j))
        P2 |= ((q - a) << (32 * j)) | (a << (128 + 32 * j))
        P3 |= ((q - a * c) % q << (32 * j)) | ((a * b) % q << (128 + 32 * j))
    assert TW[80 + 3 * k : 83 + 3 * k] == [P1, P2, P3], k
print("1. table: 128 words recomputed from psirev and _TW_MONT")

# ---------------------------------------------------------------------------
# 2. forward in-word pass
# ---------------------------------------------------------------------------
DM32 = const(DOT, "_DOT_M32")
DX13 = const(DOT, "_DOT_X13")
DD13 = const(DOT, "_DOT_D13")
assert DM32 == word([0xFFFFFFFF] * 4)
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
    """the four dot products of nttFwMontPackedDotTb on the word W, returning
    the even word c0 | c2 << 64 and the odd word c1 | c3 << 64"""
    U = TW[8 + n]
    K = U & DM32
    U = (U >> 32) & DM32

    def top(w, k):
        ls, ks = lanes(w), lanes(k)
        # lanes of the product: no partial sum reaches 2^64, the top lane is the sum
        for i in range(4):
            assert sum(ls[j] * ks[i - j] for j in range(i + 1)) < 1 << 64
        return (mul(w, k) >> 192) % q

    ev = top(W, K) | (top(W, U) << 64)
    assert all(x < 2**27 for x in lanes(W))
    W = (W ^ DX13) + DD13
    assert W < 1 << 256 and all(x < 2**27 + q for x in lanes(W))
    od = top(W, K) | (top(W, U) << 64)
    return ev, od


def fw_case(l, n):
    ev, od = fw_dot(word(l), n)
    assert [ev & (2**64 - 1), od & (2**64 - 1), ev >> 64, od >> 64] == fw_ref(l, n), (l, n)


for n in range(64):
    fw_case([LAZY - 1] * 4, n)
    fw_case([0] * 4, n)
    fw_case([q - 1] * 4, n)
    for _ in range(200):
        fw_case([rng.randrange(LAZY) for _ in range(4)], n)
print("2. forward in-word pass: 64 words x 203 cases, lanes < 14q, no carry")

# ---------------------------------------------------------------------------
# 3. matvec on the lane split, inverse in-word pass
# ---------------------------------------------------------------------------
DME, DMO, DLN02 = const(CORE, "_DME"), const(CORE, "_DMO"), const(CORE, "_DLN02")
DOFFE, DOFFO, DBIAS = const(CORE, "_DOFFE"), const(CORE, "_DOFFO"), const(CORE, "_DBIAS")
DT0, DMP = const(CORE, "_DT0"), const(CORE, "_DMP")
OFFW, OFFX = q << 23, 1 << 48
assert DME == 0xFFFFFFFF | (0xFFFFFFFF << 64) and DMO == DME << 32
assert DLN02 == (2**64 - 1) | ((2**64 - 1) << 128)
assert DOFFE == OFFW | (OFFX << 64) | (OFFW << 128) and DOFFO == DOFFE << 32
assert DBIAS == (q << 26) | (q << 154) and DT0 == 1 | (1 << 128)
assert DMP == 0xFFFFFFFF | (0xFFFFFFFF << 128)
# one product fits under its offset, a raw lane under the bias
assert (q - 1) ** 2 < OFFW and 2 * (q - 1) ** 2 < OFFX
assert 4 * (q - 1) ** 2 + OFFW < (q << 26) < 2**49 and 8 * (q - 1) ** 2 + OFFX < 2**50


def inv_ref(x, n):
    """the scalar layers t = 1 then t = 2 of the inverse transform on word n"""
    a, b, c = INV[64 + n], INV[128 + 2 * n], INV[129 + 2 * n]
    u0, u1 = (x[0] + x[1]) % q, ((x[0] - x[1]) * b) % q
    u2, u3 = (x[2] + x[3]) % q, ((x[2] - x[3]) * c) % q
    return [(u0 + u2) % q, (u1 + u3) % q, ((u0 - u2) * a) % q, ((u1 - u3) * a) % q]


def matvec_word(z, f, n):
    """one output word of _matvecRowDot*: z[j] the four coefficients of column
    j (the last one: cHat), f[j] the four key fields (the last one: t1), n the
    packed word"""
    L = len(z) - 1
    el = ol = 0
    for j in range(L + 1):
        zE, zO = z[j][0] | (z[j][2] << 64), z[j][1] | (z[j][3] << 64)
        a = word(f[j], 32)
        if j < L:
            el, ol = el + zE * (a & DME), ol + zO * (a & DMO)
        else:
            el, ol = el + DOFFE - zE * (a & DME), ol + DOFFO - zO * (a & DMO)
    # no lane borrowed or carried: the word arithmetic is the lane arithmetic
    assert 0 <= el < 1 << 256 and 0 <= ol < 1 << 256
    x = [sum(z[j][i] * f[j][i] for j in range(L)) + OFFW - z[L][i] * f[L][i] for i in range(4)]
    assert all(0 <= v < 2**49 for v in x)
    e = el & DLN02
    o = (ol >> 32) & DLN02
    assert [e & (2**128 - 1), o & (2**128 - 1), e >> 128, o >> 128] == x
    s = e + o
    d = e + DBIAS - o
    assert lanes(d, 128, 2) == [x[0] + (q << 26) - x[1], x[2] + (q << 26) - x[3]]
    k, j = n >> 2, n & 3
    P1, P2, P3 = TW[80 + 3 * k : 83 + 3 * k]

    def top(v, T):
        lo, hi = lanes(v, 128, 2)
        t0, t1 = lanes(T, 128, 2)
        assert lo * t0 < 1 << 128 and lo * t1 + hi * t0 < 1 << 128
        return (mul(v, T) >> 128) % q

    y = [top(s, DT0), top(d, (P1 >> (32 * j)) & DMP), top(s, (P2 >> (32 * j)) & DMP), top(d, (P3 >> (32 * j)) & DMP)]
    want = [(sum(z[jj][i] * f[jj][i] for jj in range(L)) - z[L][i] * f[L][i]) % q for i in range(4)]
    assert y == inv_ref(want, n), n


for L in (4, 5, 7):
    # the bias covers a raw lane of L columns
    assert L * (q - 1) ** 2 + OFFW < (q << 26)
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

# 6. The final inverse octet computes sum(a_i * ceil(B*w_i/q)), B = 2^64.
# For one output the positive operands sum to <64q: one sum/difference
# of sums <64q, two differences <32q each, or four differences <16q.
# Each rounding error is <1 before multiplying by its operand. By induction
# on the lanes the incoming carry is at most 64q as well (all C_i < B).
# Thus even with packing the phase lies between floor(B*r/q) and that value
# plus 2^30+1, on the circle. Test a slightly larger two-sided interval.
PHASE_HINT = src("ZKNOX_dilithium_phase_hint.sol")
B = 1 << 64
error = 2 * 64 * q + 1
assert error < 1 << 30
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
print("6. inverse phase error and hint thresholds: both parameter sets, both hints")
print("OK")
