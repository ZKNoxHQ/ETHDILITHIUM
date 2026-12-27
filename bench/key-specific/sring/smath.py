# SPDX-License-Identifier: MIT
"""Arithmetic of the S layout of ML-DSA-44 on integers.

Word v of a polynomial holds coefficients v, v + 64, v + 128 and v + 192 in
four lanes of 56 bits (seven bytes). With Z = X^64 the four lanes are an
element of S = Z_q[Z]/(Z^4 + 1), the same ring for every word, and a product
in S is one MULMOD modulo 2^224 + 1. The polynomial ring is S[X]/(X^64 - Z).
With rho in S such that rho^64 = Z, and Y = rho^8, the 64 points rho Y^n are
the roots of X^64 - Z:

    E_n = P(rho Y^n) = sum over v of P_v rho^v Y^(n v)

and the 64 elements E_n multiply componentwise. Y^8 = Z is an eighth root of
unity of S and a product by Z rotates the lanes: with n = n0 + 8 n1 and
v = v0 + 8 v1,

    Y^(n v) = Y^(n0 v0) Z^(n0 v1) Z^(n1 v0)

so the transform is a twist by rho^v, a transform of length eight whose roots
are powers of Z, a twiddle by Y^(n0 v0) and a second transform of length eight
in Z. Only the twist and the twiddle are products by elements of S; the two
transforms are additions and lane rotations (MULMOD by 2^56, 2^112, 2^168) of
sums that are not reduced. The values of E_n at the four roots of Z^4 + 1 are
the NTT values of FIPS 204 at the indices POINT[n].

Reduction is Plantard's on the four lanes at once. A multiplier of w is
c = b q^-1 mod 2^56 with b = -w 2^56 mod q. For a lane U congruent to a sum of
x c, with F the same sum of x b, d the units carried between lanes and added
as a bias, and t = U mod 2^23,

    phase(U) = (U - t) q >> 56 = (sum of x w) mod q
    exactly when 0 <= F + (d - t) q < 2^56.

`Sum` keeps the interval of F and of d for every lane of a deferred sum, with
what a rotation needs (the size of the lane sums and the sign of the integer),
and `bias` returns the lane constant that makes the condition hold.
"""
Q, PSI = 8380417, 1753
GAMMA1, GAMMA2, BETA, TAU = 1 << 17, (Q - 1) // 88, 78, 39
L = 56
B = 1 << L
NP = B ** 4 + 1
CUT = 23
ONES = sum(B ** k for k in range(4))
HIGH = (B - (1 << CUT)) * ONES
LOW = ((1 << CUT) - 1) * ONES
QINV = pow(Q, -1, B)
R = [pow(PSI, 2 * j + 1, Q) for j in range(256)]            # roots of X^256 + 1
EPS = [pow(R[k], 64, Q) for k in range(4)]                  # values of Z


def brv8(i):
    return int(f'{i:08b}'[::-1], 2)


# --- S ------------------------------------------------------------------------

def _solve(mat, vec):
    n = len(vec)
    a = [row[:] + [v] for row, v in zip(mat, vec)]
    for c in range(n):
        p = next(r for r in range(c, n) if a[r][c] % Q)
        a[c], a[p] = a[p], a[c]
        inv = pow(a[c][c], -1, Q)
        a[c] = [x * inv % Q for x in a[c]]
        for r in range(n):
            if r != c:
                f = a[r][c]
                a[r] = [(x - f * y) % Q for x, y in zip(a[r], a[c])]
    return [a[r][n] for r in range(n)]


VAND = [[pow(EPS[k], u, Q) for u in range(4)] for k in range(4)]
VINV = [_solve(VAND, [int(i == k) for i in range(4)]) for k in range(4)]   # VINV[k] = element with value 1 at k


def from_values(v):
    """Element of S taking the values v at Z = EPS[k]."""
    return [sum(v[k] * VINV[k][u] for k in range(4)) % Q for u in range(4)]


def values(a):
    return [sum(a[u] * VAND[k][u] for u in range(4)) % Q for k in range(4)]


def smul(a, b):
    out = [0] * 4
    for u in range(4):
        for v in range(4):
            if u + v < 4:
                out[u + v] += a[u] * b[v]
            else:
                out[u + v - 4] -= a[u] * b[v]
    return [x % Q for x in out]


def sscale(a, w):
    return [x * w % Q for x in a]


def spow(a, e):
    return from_values([pow(x, e, Q) for x in values(a)])


RHO = from_values(R[:4])
assert spow(RHO, 64) == [0, 1, 0, 0]


_RHO = {}


def rho(e):
    e %= 512
    if e not in _RHO:
        _RHO[e] = spow(RHO, e)
    return _RHO[e]


# Point n is rho^(8 n + 1); its value at EPS[k] is psi^((2 k + 1)(8 n + 1)), the root of the
# FIPS 204 NTT of index POINT[n][k].
POINT = [[brv8(((2 * k + 1) * (8 * n + 1) % 512 - 1) // 2) for k in range(4)] for n in range(64)]
assert sorted(i for row in POINT for i in row) == list(range(256))


# --- reference transforms -------------------------------------------------------

def words(p):
    return [[p[v + 64 * u] for u in range(4)] for v in range(64)]


def unwords(s):
    p = [0] * 256
    for v in range(64):
        for u in range(4):
            p[v + 64 * u] = s[v][u]
    return p


def ssum(items):
    out = [0] * 4
    for a in items:
        out = [x + y for x, y in zip(out, a)]
    return [x % Q for x in out]


def forward(p):
    """The 64 elements of S of a polynomial: E_n = P(rho^(8 n + 1))."""
    w = words(p)
    return [ssum(smul(w[v], rho((8 * n + 1) * v)) for v in range(64)) for n in range(64)]


def inverse(e):
    inv64 = pow(64, -1, Q)
    return unwords([sscale(ssum(smul(e[n], rho(-(8 * n + 1) * v)) for n in range(64)), inv64) for v in range(64)])


def junction(e):
    """D_(n0,u) = sum over n1 of E_(n0 + 8 n1) Z^(-n1 u): what the key contract
    returns for a row (index n0 + 8 u)."""
    return [ssum(smul(e[n0 + 8 * n1], rho(-64 * n1 * u)) for n1 in range(8)) for u in range(8) for n0 in range(8)]


ZETAS = [pow(PSI, brv8(k), Q) for k in range(256)]


def ntt(a):
    a = list(a); k = 0; ln = 128
    while ln >= 1:
        for s in range(0, 256, 2 * ln):
            k += 1; z = ZETAS[k]
            for j in range(s, s + ln):
                t = z * a[j + ln] % Q
                a[j + ln] = (a[j] - t) % Q
                a[j] = (a[j] + t) % Q
        ln >>= 1
    return a


def intt(a):
    a = list(a); k = 256; ln = 1
    while ln < 256:
        for s in range(0, 256, 2 * ln):
            k -= 1; z = Q - ZETAS[k]
            for j in range(s, s + ln):
                t = a[j]
                a[j] = (t + a[j + ln]) % Q
                a[j + ln] = (t - a[j + ln]) * z % Q
        ln <<= 1
    f = pow(256, -1, Q)
    return [x * f % Q for x in a]


def from_ntt(v):
    """The 64 elements of S of a polynomial given by its NTT of FIPS 204."""
    return [from_values([v[i] for i in POINT[n]]) for n in range(64)]


# --- FIPS 204, ML-DSA-44 ---------------------------------------------------------

def blob_polys(blob):
    """The 20 polynomials of an expanded key (bench/mldsa/blob44.mjs) in the NTT
    domain: the matrix by rows, then t1 2^13. Returns (polys, tr)."""
    b = bytes.fromhex(blob[2:]) if isinstance(blob, str) else blob
    assert len(b) == 20 * 1056 + 96
    read = lambda p, i: int.from_bytes(b[1056 * p + 32 + 4 * (i ^ 7):1056 * p + 36 + 4 * (i ^ 7)], 'big')
    return [[read(p, i) for i in range(256)] for p in range(20)], b[-64:]


def decompose(r):
    r0 = r % (2 * GAMMA2)
    if r0 > GAMMA2:
        r0 -= 2 * GAMMA2
    if r - r0 == Q - 1:
        return 0, r0 - 1
    return (r - r0) // (2 * GAMMA2), r0


def use_hint(h, r):
    r1, r0 = decompose(r)
    if h:
        return (r1 + 1) % 44 if r0 > 0 else (r1 - 1) % 44
    return r1


def w1_bytes(w, hints):
    """w1Encode(UseHint(h, w)) for one polynomial; hints: 256 bits."""
    return sum(use_hint(hints[i], w[i]) << (6 * i) for i in range(256)).to_bytes(192, 'little')


# --- words and reduction ----------------------------------------------------------

def word(a):
    assert all(0 <= x < B for x in a), a
    return sum(x << (L * k) for k, x in enumerate(a))


def unword(w):
    return [(w >> (L * k)) & (B - 1) for k in range(4)]


def plant(w, s=0):
    """(b, c): c = b q^-1 mod 2^56 with b = (-w 2^56 mod q) + s q."""
    b = (-(w % Q) << L) % Q
    return b + s * Q, (b * QINV + s) % B


def plant_word(a, s=0):
    """(lanes b, word of the multipliers) of an element of S."""
    pc = [plant(x, s) for x in a]
    return [b for b, _ in pc], word([c for _, c in pc])


def phase(u):
    """The four residues of a word of lanes (the reference of the phase of the kernels)."""
    return ((u & HIGH) * Q >> L) & LOW


class Sum:
    """Deferred sum of products, per lane: the interval of F (lo, hi), of the
    carried units d (dlo, dhi) and of the lane sum itself in units of 2^56
    (llo, lhi), and the interval of the integer in units of 2^224 + 1
    (ilo, ihi). A product by a power of Z (MULMOD) needs a nonnegative integer
    and returns a reduced one, whose carries follow from the lane sums."""

    def __init__(self, lo=(0,) * 4, hi=(0,) * 4, dlo=(0,) * 4, dhi=(0,) * 4, llo=(0,) * 4, lhi=(0,) * 4, ilo=0, ihi=0):
        self.lo, self.hi, self.dlo, self.dhi = tuple(lo), tuple(hi), tuple(dlo), tuple(dhi)
        self.llo, self.lhi, self.ilo, self.ihi = tuple(llo), tuple(lhi), ilo, ihi

    @staticmethod
    def element(xhi, bl, xlo=0):
        """x * c modulo 2^224 + 1 for lanes x in [xlo, xhi] and the four
        fractions bl of the element (MULMOD): lane t takes the pairs a + b = t
        with a plus sign and the pairs a + b = t + 4 with a minus sign."""
        pos = [sum(bl[t - a] for a in range(t + 1)) for t in range(4)]
        neg = [sum(bl[4 + t - a] for a in range(t + 1, 4)) for t in range(4)]
        lo = tuple(xlo * p - xhi * n for p, n in zip(pos, neg))
        hi = tuple(xhi * p - xlo * n for p, n in zip(pos, neg))
        # A multiplier lane is below 2^56: lane t sums t + 1 products with a plus sign
        # and 3 - t with a minus sign, each below xhi 2^56.
        llo, lhi = tuple(-(3 - t) * xhi for t in range(4)), tuple((t + 1) * xhi for t in range(4))
        return Sum(lo, hi, *Sum._carries(llo, lhi), llo, lhi, 0, 1)

    @staticmethod
    def _carries(llo, lhi):
        """Carried units of a reduced integer: lane t takes the high part of
        lane t - 1, lane 0 minus the high part of lane 3 (2^224 = -1)."""
        dlo = (-lhi[3] - 2,) + tuple(llo[t - 1] - 2 for t in range(1, 4))
        dhi = (-llo[3] + 2,) + tuple(lhi[t - 1] + 2 for t in range(1, 4))
        return dlo, dhi

    def __add__(self, o):
        f = lambda a, b: tuple(x + y for x, y in zip(a, b))
        return Sum(f(self.lo, o.lo), f(self.hi, o.hi), f(self.dlo, o.dlo), f(tuple(x + 1 for x in self.dhi), o.dhi),
                   f(self.llo, o.llo), f(self.lhi, o.lhi), self.ilo + o.ilo, self.ihi + o.ihi)

    def __neg__(self):
        n = lambda a: tuple(-x for x in a)
        return Sum(n(self.hi), n(self.lo), tuple(-x - 1 for x in self.dhi), n(self.dlo), n(self.lhi), n(self.llo), -self.ihi, -self.ilo)

    def __sub__(self, o):
        return self + (-o)

    def lift(self, c):
        """Plus c (2^224 + 1): c units in lane 0, the same element of S."""
        return Sum(self.lo, self.hi, (self.dlo[0] + c,) + self.dlo[1:], (self.dhi[0] + c,) + self.dhi[1:],
                   self.llo, self.lhi, self.ilo + c, self.ihi + c)

    def rot(self, j):
        """Times Z^j by a MULMOD: the lanes move up by j and change sign as they wrap."""
        assert self.ilo >= 0 and self.ihi < 1 << 30, (self.ilo, self.ihi)

        def move(a, b):
            lo = tuple(a[t - j] if t >= j else -b[t - j + 4] for t in range(4))
            hi = tuple(b[t - j] if t >= j else -a[t - j + 4] for t in range(4))
            return lo, hi
        lo, hi = move(self.lo, self.hi)
        llo, lhi = move(self.llo, self.lhi)
        return Sum(lo, hi, *Sum._carries(llo, lhi), llo, lhi, 0, 1)

    def need(self):
        """Smallest bias (units of a lane) that keeps the low end exact."""
        return max(-((lo + (dlo - (1 << CUT)) * Q) // Q) for lo, dlo in zip(self.lo, self.dlo))

    def top(self, k):
        """Largest F + d q with the bias k, as a fraction of 2^56."""
        return max(hi + (dhi + k) * Q for hi, dhi in zip(self.hi, self.dhi)) / B

    def window(self):
        """(low, high) of F + d q over the four lanes, per lane."""
        return [(lo + dlo * Q, hi + dhi * Q) for lo, hi, dlo, dhi in zip(self.lo, self.hi, self.dlo, self.dhi)]


def bias(sums):
    """Lane constant for a set of deferred sums and the largest fraction used."""
    k = max(s.need() for s in sums)
    use = max(s.top(k) for s in sums)
    assert use < 1, use
    return k, use
