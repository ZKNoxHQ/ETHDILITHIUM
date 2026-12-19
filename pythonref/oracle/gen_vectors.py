"""Vectors of test/oracle_*.t.sol, from the independent FIPS 204 model fips204.py.

Run from the repository root:  python pythonref/oracle/gen_vectors.py
Deterministic: a rerun rewrites test/KAT/oracle/ identically.

w1_boundary<L>.json  Kernel-level cases where w' = A.z - c.t1 sits on the
    Decompose / UseHint boundaries. A[i][0] is solved in the NTT domain so that
    NTT^-1(A_i . zHat - cHat . t1Hat_i) equals a chosen target; the other
    polynomials of the key are derived from SHA-256 (key_word below, rebuilt by
    the Solidity test), so only column 0 is stored per case. Each case gives a
    signature-shaped buffer c~ || z || random bytes, the hint masks and the
    expected w1 (w1Encode of UseHint).
hints<L>.json  Hint encodings, valid and mutated, with the HintBitUnpack verdict
    and the first 8 bytes of SHA-256 of the k masks (32-byte big-endian words).
sib<L>.json  Challenge seeds and the first 8 bytes of SHA-256 of SampleInBall's
    output in the verifiers' layout (coefficient 4w+l in the 64-bit lane l of
    word w, entries 0, 1, q-1).
sib_stream<L>.json  Crafted first SHAKE256 blocks (136 bytes) for a stub helper
    that returns the block for any input and 0x01 bytes for the 800-byte
    permutation entry, so that the stream is block || 01*. The rejection
    counts surround the point where 128 index bytes no longer suffice, which
    forces the refill and the fallback paths; a continuation of 0x01 differs
    from the zero guard bytes of the one-block sampler, so reading past the
    block without falling back changes the result. Same digest as sib<L>.json.
"""

import hashlib
import json
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fips204 as F  # noqa: E402

Q = F.Q
OUT = "test/KAT/oracle"
LEVELS = (44, 65, 87)
BOUNDARY_CASES = 10
HINT_CASES = 600
SIB_CASES = 1000
SIB_STREAM_CASES = 400
KEY_TAG = b"ZKNOX oracle key"


def h8(data):
    return hashlib.sha256(data).digest()[:8]


def key_word(level, poly, word):
    d = hashlib.sha256(KEY_TAG + bytes([level, poly, word])).digest()
    return [int.from_bytes(d[4 * f : 4 * f + 4], "big") % Q for f in range(8)]


def key_poly(level, poly):
    return [c for m in range(32) for c in key_word(level, poly, m)]


# ---------------------------------------------------------------- boundaries


def boundary_values(g2):
    m_max = (Q - 1) // (2 * g2)
    vals = set()
    for m in range(m_max + 1):
        for d in (-2, -1, 0, 1, 2):
            vals.add((2 * g2 * m + d) % Q)
    for m in range(m_max):
        for d in (-2, -1, 0, 1, 2):
            vals.add(((2 * m + 1) * g2 + d) % Q)
    for d in range(4):
        vals.add((Q - 1 - d) % Q)
        vals.add(d)
        vals.add((Q - 2 - g2 + d) % Q)
    return sorted(vals)


def _use_hint_ge(h, r, g2):  # r0 >= 0 instead of r0 > 0
    m = (Q - 1) // (2 * g2)
    r1, r0 = F.decompose(r, g2)
    if h == 1:
        return (r1 + 1) % m if r0 >= 0 else (r1 - 1) % m
    return r1


def _use_hint_halfopen(h, r, g2):  # r0 in [-g2, g2) instead of (-g2, g2]
    m = (Q - 1) // (2 * g2)
    rp = r % Q
    r0 = rp % (2 * g2)
    if r0 >= g2:
        r0 -= 2 * g2
    r1 = 0 if rp - r0 == Q - 1 else (rp - r0) // (2 * g2)
    if h == 1:
        return (r1 + 1) % m if r0 > 0 else (r1 - 1) % m
    return r1


def _use_hint_nowrap(h, r, g2):  # r1 = (q-1)/(2 g2) left unreduced
    m = (Q - 1) // (2 * g2)
    rp = r % Q
    r0 = rp % (2 * g2)
    if r0 > g2:
        r0 -= 2 * g2
    r1 = (rp - r0) // (2 * g2)
    if h == 1:
        return (r1 + 1) % m if r0 > 0 else (r1 - 1) % m
    return r1


MUTANTS = {"r0 >= 0": _use_hint_ge, "[-g2, g2)": _use_hint_halfopen, "no wrap": _use_hint_nowrap}


def boundary_file(level, rng):
    p = F.PARAMS[level]
    k, l, g1, g2 = p["k"], p["l"], p["gamma1"], p["gamma2"]
    lo, hi = p["beta"] + 1, 2 * g1 - p["beta"] - 1
    nf = 256 * l
    rest = [[None] + [key_poly(level, i * l + j) for j in range(1, l)] for i in range(k)]
    t1h = [key_poly(level, k * l + i) for i in range(k)]
    pool = boundary_values(g2)
    stats = dict(coefficients=0, r0_eq_g2=0, r0_eq_1_minus_g2=0, r0_in_0_1=0, wrap=0)
    stats.update({"mutant " + m: 0 for m in MUTANTS})
    out = dict(level=level, cases=BOUNDARY_CASES, col0=[], sig=[], masks=[], w1=[])
    for case in range(BOUNDARY_CASES):
        boundary = case % 5 != 0
        while True:
            fs = []
            for _ in range(nf):
                u = rng.random()
                fs.append(lo if u < 0.05 else hi if u < 0.10 else rng.randrange(lo, hi + 1))
            zh = [F.ntt([(g1 - f) % Q for f in fs[256 * j : 256 * (j + 1)]]) for j in range(l)]
            if all(zh[0]):
                break
        zraw = sum(f << (p["zbits"] * i) for i, f in enumerate(fs)).to_bytes(nf * p["zbits"] // 8, "little")
        ctilde = bytes(rng.randrange(256) for _ in range(p["ctilde"]))
        ch = F.ntt(F.sample_in_ball(ctilde, p["tau"])[0])
        inv = [pow(x, -1, Q) for x in zh[0]]
        col0, w1 = b"", b""
        for i in range(k):
            if boundary:
                target = [rng.choice(pool) if rng.random() < 0.85 else rng.randrange(Q) for _ in range(256)]
            else:
                target = [rng.randrange(Q) for _ in range(256)]
            th = F.ntt(target)
            part = [sum(rest[i][j][t] * zh[j][t] for j in range(1, l)) for t in range(256)]
            a0 = [((th[t] + ch[t] * t1h[i][t] - part[t]) * inv[t]) % Q for t in range(256)]
            acc = [(a0[t] * zh[0][t] + part[t] - ch[t] * t1h[i][t]) % Q for t in range(256)]
            w = F.intt(acc)
            assert w == target
            density = rng.choice((0.0, 0.5, 1.0, 0.1))
            hm = sum(1 << t for t in range(256) if rng.random() < density)
            row = [F.use_hint((hm >> t) & 1, w[t], g2) for t in range(256)]
            col0 += F.blob_poly(a0)
            w1 += F.w1_encode_row(row, p["w1bits"])
            out["masks"].append("0x%064x" % hm)
            for t in range(256):
                h = (hm >> t) & 1
                r0 = F.decompose(w[t], g2)[1]
                stats["coefficients"] += 1
                stats["r0_eq_g2"] += r0 == g2
                stats["r0_eq_1_minus_g2"] += r0 == 1 - g2
                stats["r0_in_0_1"] += r0 in (0, 1)
                stats["wrap"] += w[t] % Q > Q - 1 - g2
                for name, fn in MUTANTS.items():
                    stats["mutant " + name] += fn(h, w[t], g2) != row[t]
        tail = bytes(rng.randrange(256) for _ in range(p["omega"] + p["k"]))
        out["col0"].append("0x" + col0.hex())
        out["sig"].append("0x" + (ctilde + zraw + tail).hex())
        out["w1"].append("0x" + w1.hex())
    return out, dict(pool=len(pool), **stats)


# --------------------------------------------------------------------- hints


def encode_hint(masks, omega):
    y = [0] * (omega + len(masks))
    idx = 0
    for i, m in enumerate(masks):
        for t in range(256):
            if (m >> t) & 1:
                y[idx] = t
                idx += 1
        y[omega + i] = idx
    return y


def random_valid_hint(rng, omega, k):
    masks = [0] * k
    kind = rng.randrange(4)
    if kind == 0:  # positions spread over all rows
        total = rng.choice([0, 1, 2, 3, 4, 5, 8, 9, omega // 2, omega - 1, omega, rng.randrange(omega + 1)])
        for pos in rng.sample(range(k * 256), total):
            masks[pos // 256] |= 1 << (pos % 256)
    elif kind == 1:  # one row only, possibly full
        r = rng.randrange(k)
        for t in rng.sample(range(256), rng.choice([1, 2, 3, 4, 5, 6, 7, omega - 1, omega])):
            masks[r] |= 1 << t
    elif kind == 2:  # row sizes around the parser's groups of four
        left = omega
        for r in range(k):
            n = min(left, rng.choice([0, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9]))
            for t in rng.sample(range(256), n):
                masks[r] |= 1 << t
            left -= n
    else:  # extreme indices 0, 1, 254, 255 and empty rows
        for r in range(k):
            if rng.random() < 0.5:
                for t in rng.sample([0, 1, 2, 127, 128, 253, 254, 255], rng.randrange(1, 5)):
                    masks[r] |= 1 << t
        while sum(bin(m).count("1") for m in masks) > omega:
            masks[rng.randrange(k)] = 0
    return masks


def mutate_hint(rng, y, omega, k):
    y = list(y)
    w = y[omega + k - 1]
    kind = rng.randrange(12)
    if kind == 0 and w < omega:  # nonzero padding byte
        y[rng.randrange(w, omega)] = rng.randrange(1, 256)
    elif kind == 1 and w >= 2:  # swap two indices
        a, b = rng.randrange(w), rng.randrange(w)
        y[a], y[b] = y[b], y[a]
    elif kind == 2 and w >= 2:  # duplicate an index
        a = rng.randrange(1, w)
        y[a] = y[a - 1]
    elif kind == 3:  # counts not monotonic
        i = rng.randrange(k - 1)
        y[omega + i] = min(255, y[omega + i + 1] + rng.randrange(1, 5))
    elif kind == 4:  # last count above omega
        y[omega + k - 1] = rng.choice([omega + 1, omega + 2, 100, 127, 128, 200, 255])
    elif kind == 5:  # a count with bit 7
        y[omega + rng.randrange(k)] |= 0x80
    elif kind == 6 and w >= 1:  # index replaced by a random byte
        y[rng.randrange(w)] = rng.randrange(256)
    elif kind == 7:  # move a row boundary
        i = rng.randrange(k)
        y[omega + i] = max(0, min(omega, y[omega + i] + rng.choice([-1, 1])))
    elif kind == 8:  # random bytes
        y = [rng.randrange(256) for _ in range(omega + k)]
    elif kind == 9:  # random sorted counts, random indices
        cs = sorted(rng.randrange(omega + 1) for _ in range(k))
        y[omega:] = cs
        for j in range(cs[-1]):
            y[j] = rng.randrange(256)
    elif kind == 10:  # a count decreased below an earlier one by exactly one
        i = rng.randrange(1, k)
        y[omega + i] = max(0, y[omega + i - 1] - 1)
    else:  # equal neighbours across a row boundary (valid) or inside a row (invalid)
        if w >= 2:
            a = rng.randrange(1, w)
            y[a] = y[a - 1]
    return y


def hints_file(level, rng):
    p = F.PARAMS[level]
    omega, k = p["omega"], p["k"]
    hs, oks, ds = bytearray(), bytearray(), bytearray()
    valid = 0
    for n in range(HINT_CASES):
        y = encode_hint(random_valid_hint(rng, omega, k), omega)
        if n % 3:
            y = mutate_hint(rng, y, omega, k)
        h = F.hint_unpack(y, level)
        hs += bytes(y)
        oks.append(0 if h is None else 1)
        ds += h8(b"".join(m.to_bytes(32, "big") for m in (h or [0] * k)))
        valid += h is not None
    out = dict(level=level, cases=HINT_CASES, h="0x" + hs.hex(), ok="0x" + oks.hex(), digest="0x" + ds.hex())
    return out, dict(valid=valid, rejected=HINT_CASES - valid)


# ------------------------------------------------------------- SampleInBall


def sib_file(level, rng):
    p = F.PARAMS[level]
    cts, ds = bytearray(), bytearray()
    longest = 0
    for _ in range(SIB_CASES):
        ct = bytes(rng.randrange(256) for _ in range(p["ctilde"]))
        c, pos = F.sample_in_ball(ct, p["tau"])
        longest = max(longest, pos)
        words = b"".join(sum(c[4 * w + l] << (64 * l) for l in range(4)).to_bytes(32, "big") for w in range(64))
        cts += ct
        ds += h8(words)
    out = dict(level=level, cases=SIB_CASES, ct="0x" + cts.hex(), digest="0x" + ds.hex())
    return out, dict(max_squeezed_bytes=longest)


def c_digest(c):
    return h8(b"".join(sum(c[4 * w + l] << (64 * l) for l in range(4)).to_bytes(32, "big") for w in range(64)))


def craft_block(rng, tau, rejections):
    """Eight sign bytes, then for each draw i its rejected bytes (> i) and one
    accepted byte (<= i), with self-swaps, moves of earlier positions and 0."""
    kind = rng.randrange(4)
    signs = bytes([0] * 8) if kind == 0 else bytes([255] * 8) if kind == 1 else bytes(rng.randrange(256) for _ in range(8))
    lo = 256 - tau
    before = [0] * 256
    for _ in range(rejections):
        before[rng.randrange(lo, 255)] += 1  # i = 255 accepts every byte
    filled, draws = [], []
    for i in range(lo, 256):
        draws += [rng.randrange(i + 1, 256) for _ in range(before[i])]
        u = rng.random()
        if u < 0.12:
            j = i
        elif u < 0.30 and filled:
            j = rng.choice(filled)
        elif u < 0.36:
            j = 0
        else:
            j = rng.randrange(i + 1)
        draws.append(j)
        filled += [i, j]
    block = signs + bytes(draws) + bytes(rng.randrange(256) for _ in range(136))
    return block[:136]


def sib_stream_file(level, rng):
    p = F.PARAMS[level]
    tau = p["tau"]
    edge = 128 - tau  # largest rejection count that fits in the first block
    blocks, ds = bytearray(), bytearray()
    refills = 0
    for n in range(SIB_STREAM_CASES):
        r = rng.choice([rng.randrange(12), edge - 1, edge, edge, edge + 1, edge + 1, edge + 2,
                        rng.randrange(edge - 12, edge + 13), rng.randrange(edge + 20, 200)])
        block = craft_block(rng, tau, max(0, r))
        c, pos = F.sample_in_ball_stream(block + b"\x01" * 4096, tau)
        refills += pos > 136
        blocks += block
        ds += c_digest(c)
    out = dict(level=level, cases=SIB_STREAM_CASES, block="0x" + blocks.hex(), digest="0x" + ds.hex())
    return out, dict(beyond_first_block=refills, within=SIB_STREAM_CASES - refills)


def main():
    os.makedirs(OUT, exist_ok=True)
    for level in LEVELS:
        for name, fn, seed in (
            ("w1_boundary", boundary_file, 1),
            ("hints", hints_file, 2),
            ("sib", sib_file, 3),
            ("sib_stream", sib_stream_file, 4),
        ):
            data, stats = fn(level, random.Random(f"ZKNOX oracle {name} {level} {seed}"))
            with open(os.path.join(OUT, f"{name}{level}.json"), "w") as fh:
                json.dump(data, fh, separators=(",", ":"))
                fh.write("\n")
            print(f"{name}{level}", stats)


if __name__ == "__main__":
    main()
