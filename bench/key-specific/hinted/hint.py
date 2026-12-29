# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Reference for the hint of the hinted verifiers. hint.mjs is the version
for signers; check.py compares the two. Slow, no dependency.

hint(level, pk, sig, transcript_tail) -> 600 bytes

The hint holds three states of the sponge that hashes mu || w1, each taken as
it enters a permutation: 2, 4, 6 for ML-DSA-44 and 65, 3, 6, 9 for ML-DSA-87.
Lane i of the three states makes a word H_i: bit z of the j-th state is bit
4 z + j of the word, j = 1, 2, 3. Bit 0 of every nibble is free. It carries one
lane in four, so that 25 lanes of three states take 600 bytes:

  bytes 96 q + 32 j, q < 6, j < 3   H_{4q+j}, with bit z of state j + 1 of
                                    lane 4 q + 3 in the free bit of nibble z
  bytes 576 .. 599                  nibbles 16 .. 63 of H_24, with bit
                                    n mod 16 of state n / 16 in the free bit
                                    of nibble n

The hint is a function of public data: anybody can compute it from
the key, the message and the signature.
"""
from hashlib import shake_128, shake_256

Q, N, D = 8380417, 256, 13
M64 = (1 << 64) - 1
P = {44: dict(k=4, l=4, tau=39, gamma1=1 << 17, gamma2=(Q - 1) // 88, omega=80, ct=32, sig=2420),
     65: dict(k=6, l=5, tau=49, gamma1=1 << 19, gamma2=(Q - 1) // 32, omega=55, ct=48, sig=3309),
     87: dict(k=8, l=7, tau=60, gamma1=1 << 19, gamma2=(Q - 1) // 32, omega=75, ct=64, sig=4627)}
STATES = {44: (2, 4, 6), 65: (2, 4, 6), 87: (3, 6, 9)}


# --- FIPS 202 ---------------------------------------------------------------

def _tables():
    """Round constants from the LFSR and rho offsets from the walk of FIPS 202, 3.2."""
    rc, r = [], 1
    for _ in range(24):
        v = 0
        for j in range(7):
            if r & 1:
                v |= 1 << ((1 << j) - 1)
            r = (r << 1) ^ (0x171 if r & 0x80 else 0)
        rc.append(v)
    rho, (x, y) = [0] * 25, (1, 0)
    for t in range(24):
        rho[x + 5 * y] = (t + 1) * (t + 2) // 2 % 64
        x, y = y, (2 * x + 3 * y) % 5
    return rc, rho


RC, RHO = _tables()


def keccak_f(a):
    a = list(a)
    for rc in RC:
        c = [a[x] ^ a[x + 5] ^ a[x + 10] ^ a[x + 15] ^ a[x + 20] for x in range(5)]
        b = [0] * 25
        for x in range(5):
            d = c[(x + 4) % 5] ^ ((c[(x + 1) % 5] << 1 | c[(x + 1) % 5] >> 63) & M64)
            for y in range(5):
                v, r = a[x + 5 * y] ^ d, RHO[x + 5 * y]
                b[y + 5 * ((2 * x + 3 * y) % 5)] = (v << r | v >> (64 - r)) & M64
        a = [b[i] ^ (~b[i // 5 * 5 + (i + 1) % 5] & b[i // 5 * 5 + (i + 2) % 5]) for i in range(25)]
        a[0] ^= rc
    return a


def pad(message):
    """SHAKE256 padding: a list of blocks of 17 lanes."""
    m = bytearray(message) + b'\x1f'
    m += bytes(-len(m) % 136)
    m[-1] |= 0x80
    return [[int.from_bytes(m[b + 8 * i:b + 8 * i + 8], 'little') for i in range(17)] for b in range(0, len(m), 136)]


def entering(message):
    """The state that enters each permutation of SHAKE256(message), then the last output."""
    s, states = [0] * 25, []
    for block in pad(message):
        s = [v ^ (block[i] if i < 17 else 0) for i, v in enumerate(s)]
        states.append(s)
        s = keccak_f(s)
    return states, s


def encode(states):
    """600 bytes from the three states."""
    bit = lambda j, i, z: states[j - 1][i] >> z & 1
    word = lambda i, free: sum(bit(j, i, z) << 4 * z + j for z in range(64) for j in (1, 2, 3)) | sum(free(z) << 4 * z for z in range(64))
    out = b''
    for i in range(24):
        if i % 4 < 3:
            out += word(i, lambda z: bit(i % 4 + 1, i // 4 * 4 + 3, z)).to_bytes(32, 'big')
    return out + word(24, lambda z: z > 15 and bit(z // 16, 24, z % 16)).to_bytes(32, 'big')[:24]


def hint_of(level, mu, w1):
    states, _ = entering(mu + w1)
    return encode([states[k - 1] for k in STATES[level]])


# --- FIPS 204: w1 of a signature --------------------------------------------

def _zetas():
    brv = lambda i: int(f'{i:08b}'[::-1], 2)
    return [pow(1753, brv(i), Q) for i in range(256)]


ZETAS = _zetas()


def ntt(a):
    a, m, size = list(a), 0, 128
    while size:
        for start in range(0, N, 2 * size):
            m += 1
            z = ZETAS[m]
            for j in range(start, start + size):
                t = z * a[j + size] % Q
                a[j], a[j + size] = (a[j] + t) % Q, (a[j] - t) % Q
        size //= 2
    return a


def intt(a):
    a, m, size = list(a), 256, 1
    while size < N:
        for start in range(0, N, 2 * size):
            m -= 1
            z = -ZETAS[m]
            for j in range(start, start + size):
                t = a[j]
                a[j], a[j + size] = (t + a[j + size]) % Q, z * (t - a[j + size]) % Q
        size *= 2
    f = pow(N, -1, Q)
    return [x * f % Q for x in a]


def rej_ntt(seed):
    out, size = [], 1008
    stream = shake_128(seed).digest(size)
    for i in range(0, size, 3):
        v = int.from_bytes(stream[i:i + 3], 'little') & 0x7FFFFF
        if v < Q:
            out.append(v)
        if len(out) == N:
            return out
    raise ValueError('RejNTTPoly needs more than 1008 bytes')


def unpack(data, bits):
    v = int.from_bytes(data, 'little')
    return [v >> (bits * i) & ((1 << bits) - 1) for i in range(8 * len(data) // bits)]


def sample_in_ball(level, seed, stream=None):
    """stream: replaces SHAKE256(seed), for the refill test."""
    tau = P[level]['tau']
    stream = stream or shake_256(seed).digest(1360)
    signs, pos, c = int.from_bytes(stream[:8], 'little'), 8, [0] * N
    for i in range(N - tau, N):
        while stream[pos] > i:
            pos += 1
        j = stream[pos]
        pos += 1
        c[i] = c[j]
        c[j] = Q - 1 if signs & 1 else 1
        signs >>= 1
    return c


def decode_hint(level, data):
    k, omega = P[level]['k'], P[level]['omega']
    h, at = [[0] * N for _ in range(k)], 0
    for i in range(k):
        end = data[omega + i]
        if not at <= end <= omega:
            return None
        for j in range(at, end):
            if j > at and data[j - 1] >= data[j]:
                return None
            h[i][data[j]] = 1
        at = end
    return h if not any(data[at:omega]) else None


def use_hint(h, r, gamma2):
    m = (Q - 1) // (2 * gamma2)
    r0 = r % (2 * gamma2)
    if r0 > gamma2:
        r0 -= 2 * gamma2
    r1, r0 = (0, r0 - 1) if r - r0 == Q - 1 else ((r - r0) // (2 * gamma2), r0)
    return (r1 + (1 if r0 > 0 else -1)) % m if h else r1


def w1_of(level, pk, sig, stream=None):
    """w1Encode(w1') of FIPS 204, Algorithm 8, or None if the signature does not decode."""
    p = P[level]
    k, l, bits = p['k'], p['l'], p['gamma1'].bit_length()
    rho = pk[:32]
    t1 = [unpack(pk[32 + 320 * i:352 + 320 * i], 10) for i in range(k)]
    size, ct = 32 * bits, p['ct']
    z = [[(p['gamma1'] - v) % Q for v in unpack(sig[ct + size * i:ct + size * (i + 1)], bits)] for i in range(l)]
    h = decode_hint(level, sig[ct + size * l:])
    if h is None:
        return None
    zh, ch = [ntt(v) for v in z], ntt(sample_in_ball(level, sig[:ct], stream))
    out, width = b'', 6 if level == 44 else 4
    for i in range(k):
        th = ntt([v << D for v in t1[i]])
        acc = [-c * t for c, t in zip(ch, th)]
        for j in range(l):
            a = rej_ntt(rho + bytes([j, i]))
            acc = [s + x * y for s, x, y in zip(acc, a, zh[j])]
        w = intt([v % Q for v in acc])
        v = sum(use_hint(h[i][n], w[n], p['gamma2']) << (width * n) for n in range(N))
        out += v.to_bytes(32 * width, 'little')
    return out


def mu_of(pk, message, ctx=b''):
    return shake_256(shake_256(pk).digest(64) + bytes([0, len(ctx)]) + ctx + message).digest(64)


def hint(level, pk, sig, message, ctx=b''):
    w1 = w1_of(level, pk, sig)
    return None if w1 is None else hint_of(level, mu_of(pk, message, ctx), w1)
