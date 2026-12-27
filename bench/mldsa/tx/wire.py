# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""Wire key of src/ZKNOX_mldsa_wire.sol: encoder and an independent expander.

    wire key = mode (1) | mask (M) | [rho (32)] | tr (64) | t1 | A

mode: level in bits 6-7 (1, 2, 3 for ML-DSA-44, 65, 87), FIPS_T1 for the 10-bit
t1 of the FIPS key. A polynomial of A whose mask bit is clear starts with a
count b of SHAKE128 blocks: the words these blocks fill are derived, the other
words follow as 23-bit fields.

The encoder takes the FIPS 204 public key and its expanded form (the `pk` of the
verifier, written by js/mldsa65.js and friends). The expander rebuilds the
expanded key from a wire key with hashlib only (SHAKE128, a schoolbook NTT), so
that the contract can be compared with something that shares no code with it.
"""
import hashlib

Q = 8380417
POLY = 1056
PARAMS = {44: (4, 4), 65: (6, 5), 87: (8, 7)}
LEVEL_CODE = {44: 1, 65: 2, 87: 3}
FIPS_T1 = 1
BLOCK = 168
ZETA = 1753


def shape(level):
    k, l = PARAMS[level]
    return k, l, k * l, (k * l + 7) // 8


def blob_polys(blob, level):
    """The polynomials of an expanded key and its tr."""
    k, l, n_a, _ = shape(level)
    count = n_a + k
    assert len(blob) == count * POLY + 96
    polys = []
    for f in range(count):
        chunk = blob[f * POLY:(f + 1) * POLY]
        assert int.from_bytes(chunk[:32], "big") == 32
        coeffs = []
        for m in range(32):
            w = int.from_bytes(chunk[32 + 32 * m:64 + 32 * m], "big")
            coeffs += [(w >> (32 * i)) & 0xFFFFFFFF for i in range(8)]
        polys.append(coeffs)
    tail = blob[count * POLY:]
    assert int.from_bytes(tail[:32], "big") == 64
    return polys, tail[32:]


def polys_blob(polys, tr):
    out = b""
    for coeffs in polys:
        out += (32).to_bytes(32, "big")
        for m in range(32):
            out += sum(c << (32 * i) for i, c in enumerate(coeffs[8 * m:8 * m + 8])).to_bytes(32, "big")
    return out + (64).to_bytes(32, "big") + tr


def pack(coeffs, bits, per_group):
    """Big-endian groups, least significant field first."""
    size = bits * per_group // 8
    out = b""
    for g in range(0, len(coeffs), per_group):
        assert all(0 <= c < (1 << bits) for c in coeffs[g:g + per_group])
        out += sum(c << (bits * i) for i, c in enumerate(coeffs[g:g + per_group])).to_bytes(size, "big")
    return out


def unpack(data, bits, per_group):
    size = bits * per_group // 8
    coeffs = []
    for g in range(0, len(data), size):
        x = int.from_bytes(data[g:g + size], "big")
        coeffs += [(x >> (bits * i)) & ((1 << bits) - 1) for i in range(per_group)]
    return coeffs


def pk_t1(pk, level):
    """t1 of a FIPS 204 public key (SimpleBitUnpack, 10 bits)."""
    k = PARAMS[level][0]
    assert len(pk) == 32 + 320 * k
    polys = []
    for i in range(k):
        r = int.from_bytes(pk[32 + 320 * i:352 + 320 * i], "little")
        polys.append([(r >> (10 * j)) & 1023 for j in range(256)])
    return polys


def rej_prefix(rho, column, row, blocks):
    """What RejNTTPoly (FIPS 204 Alg. 30) accepts in its first `blocks` SHAKE128 blocks,
    256 coefficients at most."""
    stream = hashlib.shake_128(rho + bytes([column, row])).digest(BLOCK * blocks)
    coeffs = []
    for t in range(0, len(stream), 3):
        z = stream[t] | (stream[t + 1] << 8) | ((stream[t + 2] & 0x7F) << 16)
        if z < Q:
            coeffs.append(z)
            if len(coeffs) == 256:
                break
    return coeffs


def plan(level, pk, total):
    """Polynomials of A to derive for `total` SHAKE128 blocks: {f: blocks}.

    A fifth block fills four words where each of the first four fills seven, so a
    polynomial takes four blocks at most. Polynomials whose first blocks reject
    nothing come first: their blocks fill whole words."""
    k, l, n_a, _ = shape(level)
    rho = pk[:32]
    assert total <= 4 * n_a
    words = {f: [len(rej_prefix(rho, f % l, f // l, b)) // 8 for b in range(1, 5)] for f in range(n_a)}
    order = sorted(range(n_a), key=lambda f: (-words[f][3], f))
    chosen = {f: 4 for f in order[:total // 4]}
    rest = total % 4
    if rest:
        left = [f for f in order if f not in chosen]
        chosen[max(left, key=lambda f: (words[f][rest - 1], -f))] = rest
    return chosen


def encode(level, pk, blob, blocks=None, mode=0):
    """Wire key. `blocks` maps a polynomial f = i*l + j of A to the number of SHAKE128
    blocks of RejNTTPoly it is derived from; the other polynomials are explicit."""
    k, l, n_a, m = shape(level)
    polys, tr = blob_polys(blob, level)
    blocks = dict(blocks or {})
    assert all(0 <= f < n_a and 1 <= b <= 255 for f, b in blocks.items())
    assert mode in (0, FIPS_T1)
    mask = sum(1 << f for f in range(n_a) if f not in blocks)
    out = bytes([(LEVEL_CODE[level] << 6) | mode]) + mask.to_bytes(m, "big")
    if blocks:
        out += pk[:32]
    out += tr
    if mode & FIPS_T1:
        for t1 in pk_t1(pk, level):
            out += pack(t1, 10, 4)
    else:
        for f in range(n_a, n_a + k):
            out += pack(polys[f], 23, 8)
    for f in range(n_a):
        if f in blocks:
            prefix = rej_prefix(pk[:32], f % l, f // l, blocks[f])
            filled = 8 * (len(prefix) // 8)
            assert polys[f][:filled] == prefix[:filled], "the expanded key is not that of this rho"
            out += bytes([blocks[f]]) + pack(polys[f][filled:], 23, 8)
        else:
            out += pack(polys[f], 23, 8)
    return out


# ---- independent expander ----

def _brv8(x):
    return int(format(x, "08b")[::-1], 2)


_ZETAS = [pow(ZETA, _brv8(i), Q) for i in range(256)]


def ntt(a):
    """FIPS 204 Alg. 41."""
    a = list(a)
    m, length = 0, 128
    while length >= 1:
        start = 0
        while start < 256:
            m += 1
            z = _ZETAS[m]
            for j in range(start, start + length):
                t = z * a[j + length] % Q
                a[j + length] = (a[j] - t) % Q
                a[j] = (a[j] + t) % Q
            start += 2 * length
        length //= 2
    return a


def expand(level, wire):
    """Expanded key of a wire key, or an AssertionError where the contract reverts."""
    k, l, n_a, m = shape(level)
    assert len(wire) >= 1 + m + 64
    assert wire[0] >> 6 == LEVEL_CODE[level]
    mode = wire[0] & 0x3F
    mask = int.from_bytes(wire[1:1 + m], "big")
    full = (1 << n_a) - 1
    assert mode in (0, FIPS_T1) and mask <= full
    h = 1 + m
    rho = None
    if mask != full:
        rho = wire[h:h + 32]
        h += 32
    tr = wire[h:h + 64]
    h += 64
    size = 320 if mode & FIPS_T1 else 736
    cursor = h + k * size
    assert cursor <= len(wire)
    polys = []
    for f in range(n_a):
        coeffs = []
        if not (mask >> f) & 1:
            assert cursor < len(wire) and wire[cursor] >= 1
            prefix = rej_prefix(rho, f % l, f // l, wire[cursor])
            coeffs = prefix[:8 * (len(prefix) // 8)]
            cursor += 1
        tail = 23 * (32 - len(coeffs) // 8)
        chunk = wire[cursor:cursor + tail]
        assert len(chunk) == tail
        polys.append(coeffs + unpack(chunk, 23, 8))
        cursor += tail
    assert cursor == len(wire)
    for i in range(k):
        chunk = wire[h + i * size:h + (i + 1) * size]
        if mode & FIPS_T1:
            polys.append(ntt([(c << 13) % Q for c in unpack(chunk, 10, 4)]))
        else:
            polys.append(unpack(chunk, 23, 8))
    return polys_blob(polys, tr)
