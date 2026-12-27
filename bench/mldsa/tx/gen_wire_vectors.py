# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""Vectors of test/mldsa_wire.t.sol: test/KAT/wire/wire{44,65,87}.json.

    python3 bench/mldsa/tx/gen_wire_vectors.py

Deterministic, from committed files only. Three families per level:

  oracle key   the key of test/KAT/oracle/e2e{level}.json (noble post-quantum),
               in ten transports of the wire format: both forms of t1, the
               plans of the bench, and polynomials derived from one to six
               SHAKE128 blocks or completely. Its expanded key is the one
               js/gen_oracle_e2e.js wrote, so the contract is compared with the
               JS tooling.
  random keys  random rho, t1 and tr. The expected hash is keccak256 of the
               expanded key rebuilt by wire.expand: hashlib SHAKE128 and a
               schoolbook NTT, no code shared with the contract or with JS.
  edge keys    extreme fields, same model: t1 at 1023 everywhere (the largest
               input of the transform, q - 1 once shifted), at zero, alternating;
               23-bit fields with every bit set and alternating.

and test/KAT/wire/streams.json: thirty crafted SHAKE128 output streams, served
to the contract by a stub in place of the Keccak-f[1600] helper, as the thirty
polynomials of an ML-DSA-65 matrix. Each round gives every polynomial a number
of blocks; the expected key holds the words FIPS 204 Alg. 30 fills from these
blocks and the explicit words of the wire for the rest. SHAKE128 of a real seed
practically never yields a candidate equal to q, a block that completes a word
count of 25, nor a polynomial that needs a sixth block.
"""
import hashlib
import json
from pathlib import Path

from eth_utils import keccak

import wire

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "test" / "KAT" / "wire"
RANDOM_DERIVED = 12
RANDOM_MIXED = 3
# blocks of the cheapest transport of each level under the Amsterdam rules (verity/V25.md)
BEST = {44: 4, 65: 16, 87: 37}


class Stream:
    """Deterministic bytes from SHAKE256 of a label."""

    def __init__(self, label):
        self.data = hashlib.shake_256(label.encode()).digest(1 << 20)
        self.at = 0

    def take(self, n):
        out = self.data[self.at:self.at + n]
        assert len(out) == n
        self.at += n
        return out

    def below(self, bound):
        return int.from_bytes(self.take(4), "big") % bound

    def sample(self, population, count):
        pool = list(population)
        return [pool.pop(self.below(len(pool))) for _ in range(count)]


WHOLE = 255  # block count that derives a polynomial completely


def random_key(level, rng):
    """A FIPS-shaped public key and its expanded form by the independent model."""
    k, l, n_a, m = wire.shape(level)
    rho = rng.take(32)
    tr = rng.take(64)
    t1 = [[int.from_bytes(rng.take(2), "big") & 1023 for _ in range(256)] for _ in range(k)]
    pk = rho + b"".join(sum(c << (10 * j) for j, c in enumerate(p)).to_bytes(320, "little") for p in t1)
    assert wire.pk_t1(pk, level) == t1
    seed = bytes([(wire.LEVEL_CODE[level] << 6) | wire.FIPS_T1]) + bytes(m) + rho + tr
    seed += b"".join(wire.pack(p, 10, 4) for p in t1) + bytes([WHOLE]) * n_a
    return pk, wire.expand(level, seed), seed


def random_blocks(n_a, rng):
    """Two polynomials out of three derived, from one to six blocks or completely."""
    return {f: (1, 2, 3, 4, 5, 6, WHOLE)[rng.below(7)] for f in range(n_a) if rng.below(3)}


def edge_keys(level, rng):
    """Extreme fields: named wire keys the random families practically never produce."""
    k, l, n_a, m = wire.shape(level)
    code = wire.LEVEL_CODE[level] << 6
    full = ((1 << n_a) - 1).to_bytes(m, "big")
    rho, tr = rng.take(32), rng.take(64)
    derived = bytes([code | wire.FIPS_T1]) + bytes(m) + rho + tr
    whole = bytes([WHOLE]) * n_a
    explicit = bytes([code]) + full + tr
    top = (1 << 23) - 1
    return [
        ("t1 all 1023", derived + wire.pack([1023] * 256, 10, 4) * k + whole),
        ("t1 all zero", derived + bytes(320 * k) + whole),
        ("t1 alternating",
         derived + (wire.pack([1023, 0] * 128, 10, 4) + wire.pack([0, 1023] * 128, 10, 4)) * (k // 2) + whole),
        ("t1 one field per group",
         derived + b"".join(wire.pack(([0] * (i % 4) + [1023] + [0] * (3 - i % 4)) * 64, 10, 4) for i in range(k))
         + whole),
        ("fields all ones", explicit + b"\xff" * (736 * (k + n_a))),
        ("fields alternating",
         explicit + (wire.pack([top, 0] * 128, 23, 8) + wire.pack([0, top] * 128, 23, 8)) * ((k + n_a) // 2)),
    ]


STREAM_LEVEL = 65
STREAMS = 30


def crafted_streams(rng):
    """Thirty lists of 24-bit candidates (bit 23 is the one FIPS 204 masks off)."""
    q, top = wire.Q, (1 << 23) - 1
    high = 1 << 23

    def rnd(count, reject):
        out = []
        for _ in range(count):
            r = int.from_bytes(rng.take(4), "big")
            v = q + r % (top - q + 1) if (r >> 24) % 100 < reject else r % q
            out.append(v | (high if (r >> 31) else 0))
        return out

    def clean(count):
        return [int.from_bytes(rng.take(4), "big") % q for _ in range(count)]

    exact = [0] * 280          # the 256th accepted candidate is the last one of the fifth block
    for i in rng.sample(range(279), 24):
        exact[i] = q
    sixth = [1] * 400          # 25 rejections in five blocks: one more block for one coefficient
    for i in rng.sample(range(280), 25):
        sixth[i] = top
    edges = [(i * 7919) % q for i in range(600)]
    for i in (7, 8, 15, 16, 55, 56, 63, 64, 111, 112, 167, 168, 223, 224, 230):
        edges[i] = q           # rejections on both sides of word and block boundaries
    streams = [
        [q - 1] * 300,                                             # the largest coefficient, never rejected
        [q] + [q - 1] * 300,                                       # one rejection, then seven fields pending
        [top if i % 2 else (i * 3) % q for i in range(600)],       # every other candidate rejected
        [q] * 56 + list(range(300)),                               # a whole block rejected
        edges,
        [(v % q) | high for v in range(5, 5 + 300)],               # bit 23 set on accepted values
        [[q, q + 1, q - 1, 0, top, 1, q - 2][i % 7] for i in range(700)],
        exact + [2] * 56,
        sixth,
        [q - 1] * 255 + [q] * 60 + [5] * 60,                       # the last coefficient after sixty rejections
    ]
    streams += [rnd(1000, reject) for reject in (1, 5, 10, 30, 40, 50)]
    # 25 words after four blocks, no field pending: the fifth block is seven words and ends
    # the polynomial. Twice: also as the last polynomial of the matrix, where a word
    # written past the end would land in t1.
    seven = clean(224) + clean(56) + clean(56)
    for i in rng.sample(range(224), 24):
        seven[i] = q
    # a clean first block, then one rejection in each of the seven groups of the second
    groups = []
    for g in range(7):
        s = clean(400)
        s[56 + 8 * g + (3 * g) % 8] = (q, top, q + 1, q | high, top | high, q, q + 2)[g]
        groups.append(s)
    last = clean(400)          # q itself as the last candidate of a block otherwise accepted whole
    last[55] = q
    first = clean(400)         # and as its first one
    first[0] = q
    realign = clean(400)       # eight rejections in the first block: no field pending at the second
    for i in rng.sample(range(56), 8):
        realign[i] = top
    below = [q - 1 if i % 3 else q - 2 for i in range(400)]        # q - 1 and q - 2 only
    streams += [seven] + groups + [last, first, realign, clean(400), below, seven]
    assert len(streams) == STREAMS
    return streams


def stream_prefix(candidates, blocks):
    """What FIPS 204 Alg. 30 accepts among the candidates of the first `blocks` blocks."""
    out = []
    for c in candidates[:56 * blocks]:
        if c & 0x7FFFFF < wire.Q:
            out.append(c & 0x7FFFFF)
            if len(out) == 256:
                break
    return out


def stream_vectors(rng):
    level = STREAM_LEVEL
    k, l, n_a, m = wire.shape(level)
    assert n_a == STREAMS
    streams = crafted_streams(rng)
    needed = 0
    for s in streams:
        blocks = 1
        while len(stream_prefix(s, blocks)) < 256:
            blocks += 1
        needed = max(needed, blocks)
    depth = needed + 2
    table = b""
    for s in streams:
        s = (s + [0] * (56 * depth))[:56 * depth]
        raw = b"".join(c.to_bytes(3, "little") for c in s)
        for lane in range(0, len(raw), 8):
            table += int.from_bytes(raw[lane:lane + 8], "little").to_bytes(32, "big")
    assert len(table) == STREAMS * depth * 672
    assert needed > 7
    rounds = [(f"{b} blocks", {f: b for f in range(n_a)}) for b in (1, 2, 3, 4, 5, 6, 7, needed + 1)]
    rounds.append(("whole", {f: WHOLE for f in range(n_a)}))
    cycle = (1, 2, 3, 4, 5, 6, 7, WHOLE)
    rounds.append(("mixed", {f: cycle[(5 * f + 3) % 8] for f in range(n_a) if f % 7}))
    rounds.append(("mixed, last explicit", {f: cycle[(3 * f + 1) % 8] for f in range(n_a - 1) if f % 5}))
    rho, tr = rng.take(32), rng.take(64)
    names, keys, hashes, derived = [], [], [], []
    for name, blocks in rounds:
        mask = sum(1 << f for f in range(n_a) if f not in blocks)
        key = bytes([wire.LEVEL_CODE[level] << 6]) + mask.to_bytes(m, "big") + rho + tr + bytes(736 * k)
        polys, words = [], 0
        for f in range(n_a):
            head = []
            if f in blocks:
                prefix = stream_prefix(streams[f], blocks[f])
                head = prefix[:8 * (len(prefix) // 8)]
                words += len(head) // 8
                key += bytes([blocks[f]])
            tail = [int.from_bytes(rng.take(3), "big") & 0x7FFFFF for _ in range(256 - len(head))]
            key += wire.pack(tail, 23, 8)
            polys.append(head + tail)
        blob = wire.polys_blob(polys + [[0] * 256] * k, tr)
        names.append(name)
        keys.append("0x" + key.hex())
        hashes.append("0x" + keccak(blob).hex())
        derived.append(words)
    return dict(level=level, blocks=depth, table="0x" + table.hex(), names=names, keys=keys, hashes=hashes,
                derivedWords=derived)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    doc = stream_vectors(Stream("ZKNOX wire streams"))
    (OUT / "streams.json").write_text(json.dumps(doc) + "\n")
    print(f"crafted streams: {doc['blocks']} blocks each, {(len(doc['table']) - 2) // 2} bytes of table, "
          f"{len(doc['keys'])} rounds, derived words {doc['derivedWords']}")
    for level in (44, 65, 87):
        k, l, n_a, m = wire.shape(level)
        oracle = json.loads((ROOT / "test" / "KAT" / "oracle" / f"e2e{level}.json").read_text())
        pk, blob = bytes.fromhex(oracle["pk"][2:]), bytes.fromhex(oracle["blob"][2:])
        rng = Stream(f"ZKNOX wire vectors {level}")
        best = BEST[level]
        transports = [
            ("t23b0", {}, 0),
            ("t10b0", {}, wire.FIPS_T1),
            (f"t10b{best}", wire.plan(level, pk, best), wire.FIPS_T1),
            (f"t23b{2 * n_a}", wire.plan(level, pk, 2 * n_a), 0),
            ("t10 one to six", {f: 1 + f % 6 for f in range(n_a)}, wire.FIPS_T1),
            ("t23 mixed", random_blocks(n_a, rng), 0),
            ("t10 whole", {f: WHOLE for f in range(n_a)}, wire.FIPS_T1),
            ("t23 five", {f: 5 for f in range(n_a)}, 0),
            ("t10 four", {f: 4 for f in range(n_a)}, wire.FIPS_T1),
            ("t10 two polynomials", dict(zip(rng.sample(range(n_a), 2), (3, 1))), wire.FIPS_T1),
        ]
        names, wires = [], []
        for name, blocks, mode in transports:
            w = wire.encode(level, pk, blob, blocks, mode)
            assert wire.expand(level, w) == blob, name
            names.append(name)
            wires.append("0x" + w.hex())
        # the same key with a count of zero blocks in front of an explicit polynomial
        f0 = min(transports[9][1])
        zero = wire.encode(level, pk, blob, {f0: 1}, 0)
        at = 1 + m + 32 + 64 + 736 * k + 736 * f0
        assert zero[at] == 1
        prefix = wire.rej_prefix(pk[:32], f0 % l, f0 // l, 1)
        polys, _ = wire.blob_polys(blob, level)
        zero = zero[:at] + b"\x00" + wire.pack(polys[f0], 23, 8) + zero[at + 1 + 23 * (32 - len(prefix) // 8):]
        random_wires, random_hashes = [], []
        for i in range(RANDOM_DERIVED + RANDOM_MIXED):
            rpk, rblob, seed = random_key(level, rng)
            if i < RANDOM_DERIVED // 2:
                w = seed
            else:
                w = wire.encode(level, rpk, rblob, random_blocks(n_a, rng), wire.FIPS_T1 * (i % 2))
                assert wire.expand(level, w) == rblob
            random_wires.append("0x" + w.hex())
            random_hashes.append("0x" + keccak(rblob).hex())
        edges = edge_keys(level, Stream(f"ZKNOX wire edges {level}"))
        doc = dict(level=level, keyBytes=len(blob), blobHash="0x" + keccak(blob).hex(), names=names, wires=wires,
                   zeroBlocks="0x" + zero.hex(),
                   randomWires=random_wires, randomHashes=random_hashes,
                   edgeNames=[name for name, _ in edges], edgeWires=["0x" + w.hex() for _, w in edges],
                   edgeHashes=["0x" + keccak(wire.expand(level, w)).hex() for _, w in edges])
        path = OUT / f"wire{level}.json"
        path.write_text(json.dumps(doc) + "\n")
        print(f"ML-DSA-{level}: {len(wires)} transports of the oracle key, {len(random_wires)} random keys, "
              f"{len(edges)} edge keys, {path.stat().st_size} bytes")


if __name__ == "__main__":
    main()
