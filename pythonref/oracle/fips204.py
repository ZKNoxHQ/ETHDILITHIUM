"""Independent ML-DSA reference for the three FIPS 204 parameter sets.

Written from the standard, not from the repository's Solidity or JS code, and
used as an oracle by the tests of test/oracle_*.t.sol. Standard library only:
NTT / NTT^-1 (Alg. 41/42), ExpandA (Alg. 32/30), SampleInBall (Alg. 29),
BitUnpack of z (Alg. 19), HintBitUnpack (Alg. 21), Decompose / UseHint
(Alg. 36/40), w1Encode (Alg. 28), Verify_internal (Alg. 8) and the verifiers'
flat key blob: polynomials of a length word of 32 then 32 big-endian words of
eight 32-bit fields (coefficient 8m+f in bits [32f, 32f+32) of word m), then a
length word of 64 and tr.
"""

import hashlib

Q = 8380417
ZETA = 1753

PARAMS = {
    44: dict(k=4, l=4, tau=39, gamma1=1 << 17, gamma2=(Q - 1) // 88, beta=78, omega=80, ctilde=32, zbits=18, w1bits=6),
    65: dict(k=6, l=5, tau=49, gamma1=1 << 19, gamma2=(Q - 1) // 32, beta=196, omega=55, ctilde=48, zbits=20, w1bits=4),
    87: dict(k=8, l=7, tau=60, gamma1=1 << 19, gamma2=(Q - 1) // 32, beta=120, omega=75, ctilde=64, zbits=20, w1bits=4),
}


def sig_bytes(level):
    p = PARAMS[level]
    return p["ctilde"] + p["l"] * 32 * p["zbits"] + p["omega"] + p["k"]


def brv8(x):
    return int(f"{x:08b}"[::-1], 2)


ZETAS = [pow(ZETA, brv8(k), Q) for k in range(256)]
F_INV = pow(256, -1, Q)


def ntt(w):
    w = [x % Q for x in w]
    m, ln = 0, 128
    while ln >= 1:
        start = 0
        while start < 256:
            m += 1
            z = ZETAS[m]
            for j in range(start, start + ln):
                t = z * w[j + ln] % Q
                w[j + ln] = (w[j] - t) % Q
                w[j] = (w[j] + t) % Q
            start += 2 * ln
        ln //= 2
    return w


def intt(w):
    w = [x % Q for x in w]
    m, ln = 256, 1
    while ln < 256:
        start = 0
        while start < 256:
            m -= 1
            z = (-ZETAS[m]) % Q
            for j in range(start, start + ln):
                t = w[j]
                w[j] = (t + w[j + ln]) % Q
                w[j + ln] = z * ((t - w[j + ln]) % Q) % Q
            start += 2 * ln
        ln *= 2
    return [F_INV * x % Q for x in w]


def rej_ntt_poly(seed):
    stream = hashlib.shake_128(seed).digest(3 * 256 * 4)
    out, pos = [], 0
    while len(out) < 256:
        b0, b1, b2 = stream[pos], stream[pos + 1], stream[pos + 2] & 0x7F
        pos += 3
        v = (b2 << 16) | (b1 << 8) | b0
        if v < Q:
            out.append(v)
    return out


def expand_a(rho, k, l):
    return [[rej_ntt_poly(rho + bytes([s, r])) for s in range(l)] for r in range(k)]


def pk_expand(pk, level):
    """FIPS public key -> (a_hat, t1_hat = NTT(t1 * 2^13), tr)."""
    p = PARAMS[level]
    k, l = p["k"], p["l"]
    assert len(pk) == 32 + 320 * k
    rho = pk[:32]
    t1 = []
    for i in range(k):
        v = int.from_bytes(pk[32 + 320 * i : 32 + 320 * (i + 1)], "little")
        t1.append([(v >> (10 * j)) & 0x3FF for j in range(256)])
    t1_hat = [ntt([c << 13 for c in poly]) for poly in t1]
    return expand_a(rho, k, l), t1_hat, hashlib.shake_256(pk).digest(64)


def sample_in_ball(ctilde, tau):
    """Returns c (entries 0, 1, q-1) and the number of SHAKE256 bytes read."""
    return sample_in_ball_stream(hashlib.shake_256(ctilde).digest(8 + 4096), tau)


def sample_in_ball_stream(stream, tau):
    """SampleInBall (Alg. 29) on an explicit byte stream: eight sign bytes,
    then one byte per draw. Used with crafted streams by the tests."""
    signs = int.from_bytes(stream[:8], "little")
    c = [0] * 256
    pos = 8
    for i in range(256 - tau, 256):
        while True:
            j = stream[pos]
            pos += 1
            if j <= i:
                break
        c[i] = c[j]
        c[j] = 1 if (signs >> (i + tau - 256)) & 1 == 0 else Q - 1
    return c, pos


def unpack_z(raw, level):
    """BitUnpack(z, gamma1 - 1, gamma1): fields f of zbits bits, z = gamma1 - f."""
    p = PARAMS[level]
    b, g1 = p["zbits"], p["gamma1"]
    v = int.from_bytes(raw, "little")
    fs = [(v >> (b * i)) & ((1 << b) - 1) for i in range(len(raw) * 8 // b)]
    return [(g1 - f) % Q for f in fs], fs


def norm_ok(fs, level):
    """||z||_inf < gamma1 - beta, on the encoded fields f = gamma1 - z."""
    p = PARAMS[level]
    return all(p["beta"] < f < 2 * p["gamma1"] - p["beta"] for f in fs)


def hint_unpack(y, level):
    """HintBitUnpack (Alg. 21). Returns k row masks (bit t = h_i[t]) or None."""
    p = PARAMS[level]
    omega, k = p["omega"], p["k"]
    assert len(y) == omega + k
    h = [0] * k
    index = 0
    for i in range(k):
        if y[omega + i] < index or y[omega + i] > omega:
            return None
        first = index
        while index < y[omega + i]:
            if index > first and y[index - 1] >= y[index]:
                return None
            h[i] |= 1 << y[index]
            index += 1
    for i in range(index, omega):
        if y[i] != 0:
            return None
    return h


def decompose(r, g2):
    rp = r % Q
    r0 = rp % (2 * g2)
    if r0 > g2:
        r0 -= 2 * g2
    if rp - r0 == Q - 1:
        return 0, r0 - 1
    return (rp - r0) // (2 * g2), r0


def use_hint(h, r, g2):
    m = (Q - 1) // (2 * g2)
    r1, r0 = decompose(r, g2)
    if h == 1 and r0 > 0:
        return (r1 + 1) % m
    if h == 1 and r0 <= 0:
        return (r1 - 1) % m
    return r1


def w1_encode_row(w1, bits):
    v = 0
    for j, x in enumerate(w1):
        v |= x << (bits * j)
    return v.to_bytes(32 * bits, "little")


def blob_poly(coeffs):
    out = (32).to_bytes(32, "big")
    for m in range(32):
        w = 0
        for f in range(8):
            v = coeffs[8 * m + f]
            assert 0 <= v < 2**32
            w |= v << (32 * f)
        out += w.to_bytes(32, "big")
    return out


def blob(a_hat, t1_hat, tr):
    out = b"".join(blob_poly(p) for row in a_hat for p in row)
    out += b"".join(blob_poly(p) for p in t1_hat)
    return out + (64).to_bytes(32, "big") + tr


def blob_polys(blob_bytes, level):
    p = PARAMS[level]
    polys = []
    for i in range(p["k"] * p["l"] + p["k"]):
        base = 1056 * i
        c = []
        for m in range(32):
            w = int.from_bytes(blob_bytes[base + 32 + 32 * m : base + 64 + 32 * m], "big")
            c += [(w >> (32 * f)) & 0xFFFFFFFF for f in range(8)]
        polys.append(c)
    return polys


def verify(level, blob_bytes, msg, sig, ctx=b""):
    """ML-DSA.Verify (Alg. 3 then Alg. 8) on the expanded key blob."""
    p = PARAMS[level]
    k, l = p["k"], p["l"]
    if len(sig) != sig_bytes(level) or len(ctx) > 255:
        return False
    polys = blob_polys(blob_bytes, level)
    a = [polys[l * i : l * (i + 1)] for i in range(k)]
    t1 = polys[k * l :]
    tr = blob_bytes[1056 * (k * l + k) + 32 :]
    ct = sig[: p["ctilde"]]
    zlen = 32 * p["zbits"]
    zr = sig[p["ctilde"] : p["ctilde"] + l * zlen]
    hb = sig[p["ctilde"] + l * zlen :]
    zs, ok = [], True
    for j in range(l):
        z, fs = unpack_z(zr[zlen * j : zlen * (j + 1)], level)
        zs.append(z)
        ok &= norm_ok(fs, level)
    h = hint_unpack(list(hb), level)
    if not ok or h is None:
        return False
    c, _ = sample_in_ball(ct, p["tau"])
    zh = [ntt(z) for z in zs]
    ch = ntt(c)
    mu = hashlib.shake_256(tr + bytes([0, len(ctx)]) + ctx + msg).digest(64)
    w1b = b""
    for i in range(k):
        acc = [(sum(a[i][j][t] * zh[j][t] for j in range(l)) - ch[t] * t1[i][t]) % Q for t in range(256)]
        w = intt(acc)
        w1b += w1_encode_row([use_hint((h[i] >> t) & 1, w[t], p["gamma2"]) for t in range(256)], p["w1bits"])
    return hashlib.shake_256(mu + w1b).digest(p["ctilde"]) == ct
