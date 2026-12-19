#!/usr/bin/env python3
# model_ntt_dot.py -- Python model of the dot kernels of DECISIONS.md ADR-013
# (src/ZKNOX_NTT_dilithium_dot.sol, src/ZKNOX_dilithium_core_dot.sol,
# src/ZKNOX_dilithium65_core_dot.sol, src/ZKNOX_dilithium87_core_dot.sol),
# ML-DSA-44, -65 and -87, q = 8380417.
# Every constant is read from the Solidity sources and every
# check is on the word arithmetic the EVM performs (256-bit words, wrap on
# mul / add / sub), against scalar references.
#
#   python3 pythonref/ntt_mont/model_ntt_dot.py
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
#                   fields, via two or three loads): no carry can reach a kept bit, for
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
CORE = src("ZKNOX_dilithium_core_dot.sol")
CORE65 = src("ZKNOX_dilithium65_core_dot.sol")
PACKED = src("ZKNOX_dilithium_core_packed.sol")
PACKED65 = src("ZKNOX_dilithium65_core_packed.sol")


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
TW = table(DOT, "_TW_DOT", 144)
TWM = table(MONT, "_TW_MONT", 64)
# Polynomial lane bias and phase multipliers. Each input is in (4q,12q)
# before the second packed pass. The three layers add/subtract canonical
# outputs, so the multiplicands remain strictly between 2q and 14q.
# With B=2^64, an incoming carry from multiplying x < 14q by c < B
# is <14q by induction. Hence the phase error e is sandwiched between
# 2048*2q and 2050*14q, i.e. B^0.5 < e < B/q. Truncating 32 bits and
# multiplying by q then gives exactly x*root mod q in the high 32 bits.
assert const(DOT, "_Q4_7") == word([7*q]*4)
assert const(DOT, "_FW_PRE") == word([2048*q]*4)
assert 2*q*2048 > 2**32 and 14*q*2050 < 2**64//q
for j in range(8):
    roots = [FW[8+j], *FW[16+2*j:18+2*j], *FW[32+4*j:36+4*j]]
    c = [(x*2**64+q-1)//q+2048 for x in roots]
    assert TW[2*j] == word(c[:3]) and TW[2*j+1] == word(c[3:])
# Inverse butterflies with initial canonical inputs. The sum after
# layer L = 1, 2, 4 is <2Lq and the product is <q. Both fit the next
# layer. Even the zero difference is lifted to a positive multiple of q.
for L in (1, 2, 4):
    assert L*q*2048 > 2**32 and 3*L*q*2050 < 2**64//q
for j in range(8):
    roots = [((TWM[32+j] >> (32*k)) & 0xFFFFFFFF)*pow(2, -32, q) % q for k in range(7)]
    c = [(x*2**64+q-1)//q+2048 for x in roots]
    assert max(c) < 2**64
    assert TW[80+2*j] == word(c[:3]) and TW[81+2*j] == word(c[3:])
for n in range(64):
    a, b, c = FW[64 + n], FW[128 + 2 * n], FW[129 + 2 * n]
    assert (b * b - a) % q == 0 and (c * c + a) % q == 0
    # Every monomial evaluated in the low 256 bits followed by mod q
    # must independently have weight r^i. Small digits ensure that the
    # four products can be summed without an extra carry out of bit 255.
    for shift, r in [(0, b), (32, c)]:
        K = word([(x >> shift) & 0xFFFFFFFF for x in lanes(TW[16+n])])
        assert max(lanes(K)) < q
        for i in range(4):
            assert mul(K, 1 << (64*i)) % q == pow(r, i, q)
for k in range(16):
    P1 = P2 = P3 = 0
    for j in range(4):
        n = 4 * k + j
        a, b, c = INV[64 + n], INV[128 + 2 * n], INV[129 + 2 * n]
        P1 |= (c << (32 * j)) | (b << (128 + 32 * j))
        # Reconstruct the two basis weights from the actual table fields.
        # All masked sums, including on arbitrary keys, are below 2^65.
        K = (TW[97+3*k] >> (32*j)) & (0xffffffff * (1 + (1 << 128)))
        k0, k1 = lanes(K, 128, 2)
        assert k0 < q and k1 < q and (k0+k1)*(1 << 65) < 1 << 128
        assert K % q == a and mul(K, 1 << 128) % q == q-a
        for u in (0,1,(1<<65)-2):
            for v in (0,1,(1<<65)-2):
                assert mul(u + (v<<128), K) % q == (a*(u-v)) % q
        P2 |= K << (32*j)
        P3 |= ((q - a * c) % q << (32 * j)) | ((a * b) % q << (128 + 32 * j))
    assert TW[96 + 3 * k : 99 + 3 * k] == [P1, P2, P3], k
print("1. table: 144 words recomputed from psirev and _TW_MONT")

# ---------------------------------------------------------------------------
# 2. forward in-word pass
# ---------------------------------------------------------------------------
DM32 = const(DOT, "_DOT_M32")
DX13 = const(DOT, "_DOT_X13")
DD13 = const(DOT, "_DOT_D13")
assert DM32 == word([0xFFFFFFFF] * 4)
assert DX13 == word([2**27 - 1, 0, 2**27 - 1, 0])
assert DD13 == word([2**27 - 1, 16*q, 2**27 - 1, 16*q])
LAZY = 16 * q
# After the second pass (1q,15q) is strictly inside the 16q bound.
assert LAZY < 2**27 and 4*LAZY*(q-1) < 2**64


def fw_ref(l, n):
    """the scalar layers t = 2 then t = 1 on the four coefficients of word n"""
    a, b, c = FW[64 + n], FW[128 + 2 * n], FW[129 + 2 * n]
    u0, u2 = (l[0] + a * l[2]) % q, (l[0] - a * l[2]) % q
    u1, u3 = (l[1] + a * l[3]) % q, (l[1] - a * l[3]) % q
    return [(u0 + b * u1) % q, (u0 - b * u1) % q, (u2 + c * u3) % q, (u2 - c * u3) % q]


def fw_dot(W, n):
    """the four dot products of nttFwMontPackedDotTb on the word W, returning
    the even word c0 | c2 << 64 and the odd word c1 | c3 << 64"""
    U = TW[16 + n]
    K = U & DM32
    U = (U >> 32) & DM32

    def dot(w, k):
        ls, ks = lanes(w), lanes(k)
        for i in range(4):
            assert sum(ls[j] * ks[i - j] for j in range(i + 1)) < 1 << 64
        return mul(w, k) % q

    ev = dot(W, K) | (dot(W, U) << 64)
    assert all(x < LAZY for x in lanes(W))
    W = DD13 - (W ^ DX13)
    assert 0 <= W < 1 << 256 and all(x <= LAZY for x in lanes(W))
    od = dot(W, K) | (dot(W, U) << 64)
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
print("2. forward in-word pass: 64 words x 203 cases, lanes < 16q, no carry")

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
    P1, P2, P3 = TW[96 + 3 * k : 99 + 3 * k]

    def top(v, T):
        lo, hi = lanes(v, 128, 2)
        t0, t1 = lanes(T, 128, 2)
        assert lo * t0 < 1 << 128 and lo * t1 + hi * t0 < 1 << 128
        return (mul(v, T) >> 128) % q

    y = [top(s, DT0), top(d, (P1 >> (32 * j)) & DMP), mul(s, (P2 >> (32 * j)) & DMP) % q, top(d, (P3 >> (32 * j)) & DMP)]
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

# The legacy masks above are still used by test/zdecoder_diff.t.sol.
# Check the original grouped 18-bit decoder retained by ETHDilithium.
decoder44 = CORE.split("function _unpackZRotCalldata(")[1].split("// Row i starts")[0]
terms44 = re.findall(
    r"and\(mulmod\(and\(w,(0x[0-9a-f]+)\),(0x[0-9a-f]+),modulus\),(0x[0-9a-f]+)\)",
    re.sub(r"\s+", "", decoder44),
)
assert len(terms44) == 17 and terms44[:15] == terms44[:5] * 3
for short in (False, True):
    terms = terms44[15:] if short else terms44[:5]
    products44 = [tuple(int(x, 16) for x in prod) for prod in terms]
    source44 = target44 = 0
    for r, k, keep in products44:
        assert not (source44 & r or target44 & keep)
        source44 |= r
        target44 |= keep
        affected = tainted(r, k)
        assert affected & keep == 0
        covered = 0
        for bit in range(256):
            if (k >> bit) & 1:
                covered |= mulmod_ones(r, 1 << bit)
        assert (covered | affected) != M256
    assert source44.bit_count() == (72 if short else 216)
    assert target44 == (M18X4 if short else (M18X4 | (M18X4 << 18) | (M18X4 << 36)))
    for w in [M256, *(1 << i for i in range(256)), *(rng.getrandbits(256) for _ in range(20000))]:
        # A full window begins at byte zero. The tail begins at byte one.
        earlier = (0xFF << 248) | (w >> 8)
        later = ((w << 8) | 0xFF) & M256
        swapped = (earlier & SWL) + (later & SWH)
        group = sum(mulmod_ones(swapped & r, k) & keep for r, k, keep in products44)
        raw = w.to_bytes(32, "big")
        encoded = int.from_bytes(raw[1:10] if short else raw[:27], "little")
        for i, d in enumerate((0, 36, 18)):
            expected = word([(encoded >> (18 * (4*i+j))) & 0x3FFFF for j in range(4)])
            assert ((group >> d) & M18X4) == expected

# For the first out-of-bounds field either the sum loses its carry or
# the difference borrows. In both cases the next XOR bit flips.
unit = 1 << 18
limit = unit - 79
hi = limit * (1 + unit + unit**2)
lo = hi - unit - unit**2 + unit**3
flags = unit + unit**2 + unit**3
rep = sum(1 << (64*j) for j in range(4))
for name in ("_unpackZRotCalldata", "_unpackZRotCalldata44"):
    fn = CORE.split(f"function {name}(")[1].split("function dilithiumCore1DotCalldata")[0]
    assert int(re.search(r"uint256 mask = (0x[0-9a-f]+);", fn)[1], 16) == rep * flags
    assert all(hex(x*rep) in fn for x in (lo, hi, lo + 80*(unit + unit**2)))
for f in range(unit):
    assert (((f + limit) >> 18) ^ (f > limit)) == (79 <= f <= limit)
from itertools import product
for short in (False, True):
    bias = lo + int(short) * 80 * (unit + unit**2)
    for a,b,c in product((0, 1, 78, 79, 80, limit-1, limit, limit+1, unit-1), repeat=3):
        triple = [a, 0, 0] if short else [a, b, c]
        v = sum(x << (18*i) for i,x in enumerate(triple))
        assert 0 <= v + bias < 2**64 and -2**63 < hi - v < 2**63
        assert (((v + bias) ^ (hi - v)) & flags == 0) == all(
            79 <= x <= limit for i,x in enumerate(triple) if not (short and i > 0))
print("4. ML-DSA-44: full and tail rotations, all 262144 encoded coefficients, 1458 boundary triples")


# ML-DSA-65 and -87: twelve 20-bit fields in each full window.
Z65 = {k: const(CORE65, "_Z65" + k) for k in ("R1A", "K1A", "R1B", "K1B", "R2A", "K2A", "R2B", "K2B", "TE", "TO")}
CORE87 = src("ZKNOX_dilithium87_core_dot.sol")
assert all("_Z65" + k in CORE87 for k in ("R1A", "K1A", "R1B", "K1B", "TE", "TO"))
M20X4 = const(PACKED65, "_M20X4")
assert Z65["TE"] & Z65["TO"] == 0 and Z65["TE"] | Z65["TO"] == M20X4


# Verify the generated covers directly. A cyclic product has an end-around
# carry over its own width. For MUL, discard all outputs above bit 255.
def check_rotation(r, k, keep, modulus):
    width = modulus.bit_length() if modulus else 256
    assert not modulus or modulus == (1 << width) - 1
    assert keep < 1 << width
    cov = [0] * width
    for bit in range(256):
        if r >> bit & 1:
            for j in range(256):
                if (k >> j) & 1 and (modulus or bit+j < width):
                    cov[(bit+j) % width] += 1
    carry = [0] * width
    while True:
        prev = carry[:]
        for j in range(width):
            if modulus or j+1 < width:
                carry[(j+1) % width] = (cov[j] + carry[j]) // 2
        if prev == carry:
            break
    # The zero carry origin converges to the largest carry needed
    # when all selected bits are set. A permanently clear position
    # excludes the all-one representation of zero for every subset.
    if modulus:
        assert any(not (a or b) for a,b in zip(cov, carry))
    for j in range(width):
        if keep >> j & 1:
            assert cov[j] == 1 and not carry[j], (width, j)


def product_terms(decoder):
    return re.findall(
        r"and\((mul(?:mod)?)\(and\(w,(0x[0-9a-f]+)\),(0x[0-9a-f]+)(,modulus|,0x[0-9a-f]+)?\),(0x[0-9a-f]+)\)",
        re.sub(r"\s+", "", decoder),
    )


def check_products(groups):
    products = []
    sources = targets = 0
    for op, mask, factor, arg, target in groups:
        assert (op == "mulmod") == bool(arg)
        modulus = M256 if arg == ",modulus" else int(arg[1:] or "0", 16)
        r, k, keep = (int(x, 16) for x in (mask, factor, target))
        assert 0 < r <= M256 and 0 < k <= M256 and 0 < keep <= M256
        assert 0 <= modulus <= M256 and bool(modulus) == bool(arg)
        assert not (sources & r or targets & keep)
        sources |= r
        targets |= keep
        check_rotation(r, k, keep, modulus)
        products.append((modulus, r, k, keep))
    return products, sources, targets


def decoder_products(source, level, windows):
    decoder = source.split(f"function _unpackZRotCalldata{level}")[1].split("// Row i starts")[0]
    groups = product_terms(decoder)
    if level == 44:
        # The final two rotations are identical to the validated
        # ETHDilithium tail and use the same -2 and 0 load offsets.
        assert [x[1:3] + x[-1:] for x in groups[-2:]] == terms44[-2:]
        assert all(x[0] == "mulmod" and x[3] == ",modulus" for x in groups[-2:])
        groups = groups[:-2]
    assert len(groups) == 5 * windows and groups == groups[:5] * windows
    products, sources, targets = check_products(groups[:5])
    bits, mask, moduli = (
        (18, M18X4, [202, 220, 240, 0, 0]) if level == 44
        else (20, M20X4, [256, 244, 0, 0, 252])
    )
    # The source mask covers exactly the swapped window with no
    # dependence on any byte loaded before or after it.
    start = 5 if level == 44 else 2
    assert sources == sum(0xFF << (8 * (31 - (i ^ 1))) for i in range(start, 32))
    assert sources.bit_count() == 12 * bits
    assert targets == (mask | (mask << bits) | (mask << (2 * bits)))
    assert [m.bit_length() for m, *_ in products] == moduli
    return products


# Every lane consumed by the forward transform is in (0, 2q), even
# before the norm check, since f spans the entire unsigned field.
for bits, packed, name in ((18, PACKED, "_ZQG1"), (20, PACKED65, "_ZQG1_65")):
    base = q + (1 << (bits - 1))
    assert const(packed, name) == base * rep
    assert 0 < base - ((1 << bits) - 1) <= base < 2 * q

products44 = decoder_products(CORE, 44, 7)
for w in [M256, *(1 << i for i in range(256)), *(rng.getrandbits(256) for _ in range(20000))]:
    raw = w.to_bytes(32, "big")
    # Full loads at -6 and -4. The selected bits must be independent
    # of the preceding six bytes and of the byte after the window.
    frame = b"\xff" * 6 + raw[:28]
    swapped = (int.from_bytes(frame[:32], "big") & SWL) + (int.from_bytes(frame[2:], "big") & SWH)
    group = sum(
        (((swapped & r) * k) % (modulus or 2**256)) & keep
        for modulus, r, k, keep in products44
    )
    encoded = int.from_bytes(raw[:27], "little")
    for i, d in enumerate((0, 36, 18)):
        expected = word([(encoded >> (18 * (4*i+j))) & 0x3FFFF for j in range(4)])
        assert ((group >> d) & M18X4) == expected

products87 = decoder_products(CORE87, 87, 7)


def nested(op, terms):
    return terms[0] if len(terms) == 1 else f"{op}({terms[0]},{nested(op, terms[1:])})"


def at(base, n):
    return base if not n else f"{'add' if n > 0 else 'sub'}({base},{abs(n)})"


def window65(block, i):
    # Read the constants from the emitted Yul. Reconstruct the entire
    # straight-line block so a changed operator, load or store cannot be
    # skipped by the operand patterns. src points two bytes before z.
    tail = i == 7
    offsets = (-2, 0) if tail else (-4, -2, 0)
    shifts = (0,) if tail else (40, 20, 0)
    masks = re.findall(r"and\(calldataload\([^)]*\)\)?,(0x[0-9a-f]+)\)", block)
    assert len(masks) == len(offsets)
    loads = [(off, int(m, 16)) for off, m in zip(offsets, masks)]
    loaded = 0
    for _, m in loads:
        assert 0 < m <= M256 and not (m & loaded)
        loaded |= m
    groups = product_terms(block)
    products, sources, targets = check_products(groups)
    assert [m.bit_length() for m, *_ in products] == ([256, 256] if tail else [244, 0, 184, 232])
    assert sources & loaded == sources and sources.bit_count() == 80 * len(shifts)
    assert targets == sum(M20X4 << d for d in shifts)
    if tail:
        assert [m for _, m in loads] == [SWL, SWH]
        assert products == [(M256, Z65["R1"+k], Z65["K1"+k], Z65[t]) for k,t in (("A","TE"),("B","TO"))]
    else:
        assert sources == loaded == (1 << 240) - 1

    gather = [f"and(calldataload({at('src', 2 + off + (0 if tail else 30*i))}),{m})"
              for off,m in zip(offsets, masks)]
    scatter = [f"and({op}(and(w,{r}),{k}{arg}),{keep})" for op,r,k,arg,keep in groups]
    expected = "letw:=" + nested("add", gather)
    expected += "letfieldsZ:=" + nested("or" if tail else "add", scatter)
    u = 1 << 20
    hi = (u - 197) * (1 + u + u*u)
    lo = hi - u - u*u + u**3 + (198 * (u + u*u) if tail else 0)
    expected += f"bad:=or(bad,xor(add(fieldsZ,{lo*rep:#x}),sub({hi*rep:#x},fieldsZ)))"
    for j,d in enumerate(shifts):
        dst = at("dst", 0 if tail else 96*i + 32*j)
        value = f"shr({d},fieldsZ)" if d else "fieldsZ"
        expected += f"mstore({dst},sub({(q + u//2)*rep:#x},and({value},{M20X4:#x})))"
    assert block == expected, ("ML-DSA-65 generated window", i)
    return loads, products, shifts


def decoder65(source):
    body = source.split("function _unpackZRotCalldata65(")[1].split("\n}")[0]
    body = re.sub(r"\s+", "", re.sub(r"//[^\n]*", "", body))
    body = re.sub(r"0x[0-9a-f]+", lambda m: hex(int(m[0], 16)), body)
    assert "letsrc0:=sub(zBytes.offset,2)" in body
    for i in range(5):
        assert f"unpack({at('src0', 640*i)},p{i})" in body
    assert "letmodulus:=not(0)letend:=add(dst,2016)for{}1{}{" in body
    assert "src:=add(src,210)dst:=add(dst,672)ifeq(dst,end){break}}" in body
    blocks = re.findall(r"\{(letw:=[^{}]+)\}", body)
    assert len(blocks) == 8
    windows = [window65(block, i) for i, block in enumerate(blocks)]
    assert windows[:7] == windows[:1] * 7
    return windows[0], windows[-1]


def apply65(frame, window):
    loads, products, shifts = window
    start = -loads[0][0]
    w = sum(int.from_bytes(frame[start+off:start+off+32], "big") & m for off,m in loads)
    group = sum((((w & r) * k) % (modulus or 2**256)) & keep for modulus,r,k,keep in products)
    return tuple((group >> d) & M20X4 for d in shifts)


full65, tail65 = decoder65(CORE65)
# Disjoint masks and check_rotation establish a bit map. Its basis
# includes every surrounding byte read by any of the overlapping loads.
for window, start, size in ((full65, 4, 30), (tail65, 2, 10)):
    for bit in range(8 * (32 + start)):
        frame = (1 << bit).to_bytes(32 + start, "little")
        raw = int.from_bytes(frame[start:start+size], "little")
        expected = tuple(word([(raw >> (20*(4*i+j))) & 0xFFFFF for j in range(4)])
                         for i in range(size // 10))
        assert apply65(frame, window) == expected, (size, bit)
print("4. Verity ML-DSA-65: 7 full windows and tail, 288 + 272 single-bit inputs including guard bytes")


def fields20(w, products, order):
    earlier = (0xFF << 248) | (w >> 8)
    later = ((w << 8) | 0xFF) & M256
    swapped = (earlier & SWL) + (later & SWH)
    assert swapped == ((w & SWH) >> 8) + ((w & SWL) << 8)
    group = sum(
        (((swapped & r) * k) % (modulus or 2**256)) & keep
        for modulus, r, k, keep in products
    )
    return tuple((group >> d) & M20X4 for d in order)


def decode65(w):
    # Both 20-bit decoders read bytes 1..30 of the reference word
    # in the low 240 bits. Surrounding bytes are discarded by the masks.
    fields = apply65(b"\xff"*3 + w.to_bytes(32, "big") + b"\xff", full65)
    assert fields == fields20((w >> 8) | (0xFF << 248), products87, (0,20,40))
    assert fields[:1] == apply65(b"\xff" + w.to_bytes(32, "big") + b"\xff", tail65)
    w = ((w & SWH) >> 8) + ((w & SWL) << 8)
    for j in (1, 2):
        v = (mulmod_ones(w & Z65[f"R{j}A"], Z65[f"K{j}A"]) & Z65["TE"])
        v |= mulmod_ones(w & Z65[f"R{j}B"], Z65[f"K{j}B"]) & Z65["TO"]
        assert fields[j - 1] == v
    return fields


def decode65_ref(w):
    """BitUnpack of bytes 1 .. 30 of the read: twelve 20-bit fields"""
    v = int.from_bytes(w.to_bytes(32, "big")[1:31], "little")
    f = [(v >> (20 * i)) & 0xFFFFF for i in range(12)]
    return word(f[:4]), word(f[4:8]), word(f[8:])


for r, k, keep in (("R1A", "K1A", "TE"), ("R1B", "K1B", "TO"), ("R2A", "K2A", "TE"), ("R2B", "K2B", "TO")):
    assert tainted(Z65[r], Z65[k]) & Z65[keep] == 0, r
for bit in range(256):
    assert decode65(1 << bit) == decode65_ref(1 << bit), bit
assert decode65(M256) == decode65_ref(M256)
for _ in range(20000):
    w = rng.getrandbits(256)
    assert decode65(w) == decode65_ref(w)
# Inputs to a valid slot have a carry of 1 in the sum (0 in slot 0)
# and no borrow in the difference. Their XOR at the next boundary is zero.
# In the first invalid slot, either the sum loses its carry or a borrow
# appears. The next XOR bit flips regardless of the following field.
unit = 1 << 20
from itertools import product
for source, minimum in ((CORE65, 197), (CORE87, 121)):
    limit = unit - minimum
    hi = limit * (1 + unit + unit**2)
    lo = hi - unit - unit**2 + unit**3
    flags = unit + unit**2 + unit**3
    rep = sum(1 << (64*j) for j in range(4))
    skip = (minimum + 1) * (unit + unit**2)
    assert int(re.search(r"uint256 mask = (0x[0-9a-f]+);", source)[1], 16) == rep * flags
    literals = {int(x, 16) for x in re.findall(r"0x[0-9a-f]+", source)}
    assert all(x*rep in literals for x in (lo, hi, lo + skip))
    for f in range(unit):
        carry = (f + limit) >> 20
        borrow = f > limit
        assert (carry ^ borrow) == (minimum <= f <= limit)
    edges = (0, 1, minimum-1, minimum, minimum+1, limit-1, limit, limit+1, unit-1)
    for short in (False, True):
        bias = lo + int(short) * skip
        for a,b,c in product(edges, repeat=3):
            triple = [a, 0, 0] if short else [a, b, c]
            v = sum(x << (20*i) for i,x in enumerate(triple))
            assert 0 <= v + bias < 2**64
            assert -2**63 < hi - v < 2**63
            assert (((v + bias) ^ (hi - v)) & flags == 0) == all(
                minimum <= x <= limit for i,x in enumerate(triple) if not (short and i > 0))
    print(f"4. norm (beta={minimum-1}): all 1048576 encoded coefficients, 1458 boundary triples and shifted targets")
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

# 6. The final inverse octet uses ceil(B*w_i/q), except that the last
# term of output 6 uses floor(B*w_i/q), where B = 2^64.
# We can use signed operands because arithmetic on their base-B polynomial
# representation commutes with reduction modulo B^4. A negative lane can
# propagate a borrow. Keep that signed carry inside the error calculation.
PHASE_HINT = src("ZKNOX_dilithium_phase_hint.sol")
B = 1 << 64
error = 2 * 64 * q + 1
assert error < 1 << 30
assert const(DOT, "_Q4_80") == word([80*q]*4)


def check_phase_sum(weights, bias, width, floor_last=False):
    """The j-th signed operand lies in q*(bias[j] +/- width)."""
    coeff = [((w % q)*B+q-1)//q for w in weights]
    if floor_last:
        coeff[-1] -= 1
        assert f"mul(add(s0, s2), {hex(coeff[0])})" in DOT
        assert f"mul(s2, {hex(coeff[1] - coeff[0])})" in DOT
    residue = [c*q - (w % q)*B for c, w in zip(coeff, weights)]
    assert all(-q < r < q for r in residue)
    lower = [x-width for x in bias]
    upper = [x+width for x in bias]

    def product(a, b):
        return sum(x*y for x, y in zip(a, b))

    # Carry starts at zero and the next carry is floor((sum + carry)/B).
    # All multipliers are nonnegative, so propagate endpoint intervals directly.
    carry_min = carry_max = 0
    for _ in range(4):
        assert sum(min(l*r, h*r) for l,h,r in zip(lower, upper, residue)) + carry_min >= 0
        assert sum(max(l*r, h*r) for l,h,r in zip(lower, upper, residue)) + carry_max < 128*q
        carry_min = (q*product(lower, coeff)+carry_min)//B
        carry_max = (q*product(upper, coeff)+carry_max)//B


norm = pow(256, -1, q)
_, root, a, b, *t = INV[:8]
scaled = norm*root
# The two-by-two even block shares its off-diagonal product.
c2, common, opposite, c6 = [((w % q)*B+q-1)//q for w in (norm*a, norm*b, scaled*a, -scaled*b)]
assert common == opposite and f"mul(s0, {hex(c2-common)})" in DOT
check_phase_sum([norm], [32], 32)
check_phase_sum([scaled], [80], 32)
check_phase_sum([norm*a, norm*b], [80, 0], 16)
check_phase_sum([scaled*a, -scaled*b], [80, 0], 16, floor_last=True)
for factors in ([norm]*4, [scaled, scaled, -scaled, -scaled],
                [norm*a, -norm*a, norm*b, -norm*b],
                [scaled*a, -scaled*a, -scaled*b, scaled*b]):
    check_phase_sum([t[j]*factors[j] for j in range(4)], [80, 0, 0, 0], 8)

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
    if m == 16:
        # The 65 and 87 kernels read the previous cell modulo 32.
        # Each packed addition contributes its own carry (0 or 1)
        # across lane boundaries. Testing both interval endpoints covers
        # all phase errors and each bias's independent incoming carry.
        fused_bias = bias + 31 * (B // 32)
        assert fused_bias == B - 2**33 and 0 <= fused_bias < B
        assert (2**33 + error + 2) * 32 * q < B
        assert error + 1 < 2**33
        assert fused_bias % (1 << 32) == 0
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
            if m == 16:
                shifted = ((B * r // q + delta + fused_bias) % B) >> 59
                assert shifted == (cell - 1) % 32
            for h in (0, 1):
                if m == 44:
                    v = cell + 88 + 4*(cell & h) - 2*h
                    adjusted = (v - 88*((v*187) >> 14)) >> 1
                else:
                    adjusted = ((cell + 30*h + 4*(cell & h)) >> 1) & 15
                    assert ((((shifted ^ h) + 1) >> 1) & 15) == adjusted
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
                if m == 16:
                    shifted = (ideal + np.uint64(fused_bias + delta)) >> 59
                    assert np.array_equal((shifted + 1) & 31, wanted)
                    for h in (0, 1):
                        corrected = (((shifted ^ h) + 1) >> 1) & 15
                        expected = ((wanted + 30*h + 4*(wanted & h)) >> 1) & 15
                        assert np.array_equal(corrected, expected)
print("6. inverse phase error and hint thresholds: both parameter sets, both hints")
print("OK")
