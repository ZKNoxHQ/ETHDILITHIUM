# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""Wire key of src/ZKNOX_mldsa_wire4x.sol: encoder, choice of blocks and an
independent expander.

    wire key = mode (1) | mask (M) | [rho (32)] | tr (64) | t1 | counts | A

The wire key of wire.py with the block counts moved in front of A: one byte per
derived polynomial, in increasing f. A derived polynomial then carries only the
words that its blocks do not fill. The contract derives the polynomials four at
a time (groups of consecutive derived polynomials in increasing f), one call of
the 4-way Keccak-f helper per block; a last group of one or two polynomials
uses the single helper.
"""
import wire
from wire import FIPS_T1, LEVEL_CODE, PARAMS, blob_polys, pack, pk_t1, polys_blob, rej_prefix, shape, unpack, ntt


def encode(level, pk, blob, blocks=None, mode=0):
    """`blocks` maps a polynomial f = i*l + j of A to its number of SHAKE128 blocks."""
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
    out += bytes(blocks[f] for f in sorted(blocks))
    for f in range(n_a):
        if f in blocks:
            prefix = rej_prefix(pk[:32], f % l, f // l, blocks[f])
            filled = 8 * (len(prefix) // 8)
            assert polys[f][:filled] == prefix[:filled], "the expanded key is not that of this rho"
            out += pack(polys[f][filled:], 23, 8)
        else:
            out += pack(polys[f], 23, 8)
    return out


def plan(level, pk, count, per=4, extra=0):
    """`count` polynomials derived from `per` blocks each, those whose first `per`
    blocks fill the most words, and with `extra` > 0 one more polynomial derived
    from `extra` blocks."""
    k, l, n_a, _ = shape(level)
    rho = pk[:32]
    assert count + (1 if extra else 0) <= n_a
    words = {f: [len(rej_prefix(rho, f % l, f // l, b)) // 8 for b in range(1, 6)] for f in range(n_a)}
    order = sorted(range(n_a), key=lambda f: (-words[f][per - 1], f))
    chosen = {f: per for f in order[:count]}
    if extra:
        left = [f for f in order if f not in chosen]
        chosen[max(left, key=lambda f: (words[f][extra - 1], -f))] = extra
    return chosen


def helper_calls(level, blocks):
    """(4-way calls, single permutations) that the contract makes for `blocks`."""
    fs = sorted(blocks)
    x4 = single = 0
    for g in range(0, len(fs), 4):
        group = fs[g:g + 4]
        if len(group) < 3:
            single += sum(blocks[f] for f in group)
        else:
            x4 += max(blocks[f] for f in group)
    return x4, single


def expand(level, key):
    """Expanded key of a wire key, or an AssertionError where the contract reverts."""
    k, l, n_a, m = shape(level)
    assert len(key) >= 1 + m + 64
    assert key[0] >> 6 == LEVEL_CODE[level]
    mode = key[0] & 0x3F
    mask = int.from_bytes(key[1:1 + m], "big")
    full = (1 << n_a) - 1
    assert mode in (0, FIPS_T1) and mask <= full
    h = 1 + m
    rho = None
    if mask != full:
        rho = key[h:h + 32]
        h += 32
    tr = key[h:h + 64]
    h += 64
    size = 320 if mode & FIPS_T1 else 736
    cursor = h + k * size
    assert cursor <= len(key)
    derived = [f for f in range(n_a) if not (mask >> f) & 1]
    counts = key[cursor:cursor + len(derived)]
    assert len(counts) == len(derived) and all(counts)
    cursor += len(derived)
    count = dict(zip(derived, counts))
    polys = []
    for f in range(n_a):
        coeffs = []
        if f in count:
            prefix = rej_prefix(rho, f % l, f // l, count[f])
            coeffs = prefix[:8 * (len(prefix) // 8)]
        tail = 23 * (32 - len(coeffs) // 8)
        chunk = key[cursor:cursor + tail]
        assert len(chunk) == tail
        polys.append(coeffs + unpack(chunk, 23, 8))
        cursor += tail
    assert cursor == len(key)
    for i in range(k):
        chunk = key[h + i * size:h + (i + 1) * size]
        if mode & FIPS_T1:
            polys.append(ntt([(c << 13) % wire.Q for c in unpack(chunk, 10, 4)]))
        else:
            polys.append(unpack(chunk, 23, 8))
    return polys_blob(polys, tr)
