# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""Vectors of test/mldsa_wire4x.t.sol: test/KAT/wire4x/wire4x{44,65,87}.json and
test/KAT/wire4x/keccak4x.json.

    python3 bench/mldsa/tx/gen_wire4x_vectors.py

Deterministic, from committed files only.

  oracle key   the key of test/KAT/oracle/e2e{level}.json in transports of the
               4-way format: both forms of t1 without derivation, the cheapest
               plans of the Bogota sweep, groups of one to four polynomials
               with equal and unequal block counts, and polynomials derived
               completely (count 255). Its expanded key is the one
               js/gen_oracle_e2e.js wrote.
  random keys  random rho, t1 and tr with random block counts; the expected hash
               is keccak256 of the expanded key rebuilt by wire4x.expand
               (hashlib SHAKE128, schoolbook NTT, no code shared with the contract).
  bad keys     a zero count, a missing count, one byte short, one byte too many.

keccak4x.json: four random states in both layouts and the answer the helper
must give (permuted state, then the rate in 64-bit fields), by the Python
Keccak-f of bench/key-specific/keccak4x/keccak4x.py.
"""
import json
import sys
from pathlib import Path

from eth_utils import keccak

import wire
import wire4x
from gen_wire_vectors import Stream, random_key

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "test" / "KAT" / "wire4x"
sys.path.insert(0, str(ROOT / "bench" / "key-specific" / "keccak4x"))
import keccak4x as K  # noqa: E402

# cheapest plans of the Amsterdam sweep (bench/mldsa/tx/sweep4x.py)
BEST = {44: (5, 1, 0), 65: (8, 3, 0), 87: (28, 2, 0)}


def transports(level, pk, n_a):
    count, per, extra = BEST[level]
    fs = list(range(n_a))
    return [
        ("t23x0", {}, 0),
        ("t10x0", {}, wire.FIPS_T1),
        (f"t10x{count}b{per}", wire4x.plan(level, pk, count, per, extra), wire.FIPS_T1),
        ("t23 one", {fs[3]: 4}, 0),
        ("t10 two", {fs[1]: 2, fs[6]: 4}, wire.FIPS_T1),
        ("t23 three unequal", {fs[0]: 1, fs[2]: 5, fs[5]: 3}, 0),
        ("t10 four unequal", {fs[0]: 4, fs[1]: 1, fs[4]: 2, fs[7]: 6}, wire.FIPS_T1),
        ("t23 five", {f: 4 for f in fs[:5]}, 0),
        ("t10 all whole", {f: 255 for f in fs}, wire.FIPS_T1),
        ("t23 all four", {f: 4 for f in fs}, 0),
        ("t10 seven mixed", {f: 1 + (f * 5) % 7 for f in fs[1:8]}, wire.FIPS_T1),
    ]


def keccak_vectors(rng):
    out = []
    for layout in ("fields", "bits"):
        states = [[int.from_bytes(rng.take(8), "big") for _ in range(25)] for _ in range(4)]
        ref = [K.keccak_f(s) for s in states]
        conv = K.interleave if layout == "bits" else (lambda l: sum(v << (64 * k) for k, v in enumerate(l)))
        inp = b"".join(conv([states[k][i] for k in range(4)]).to_bytes(32, "big") for i in range(25))
        res = b"".join(conv([ref[k][i] for k in range(4)]).to_bytes(32, "big") for i in range(25))
        res += b"".join(sum(ref[k][i] << (64 * k) for k in range(4)).to_bytes(32, "big") for i in range(21))
        out.append(dict(layout=layout, input="0x" + inp.hex(), output="0x" + res.hex()))
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    rng = Stream("wire4x vectors")
    for level in (44, 65, 87):
        k, l, n_a, m = wire.shape(level)
        oracle = json.loads((ROOT / "test" / "KAT" / "oracle" / f"e2e{level}.json").read_text())
        pk, blob = bytes.fromhex(oracle["pk"][2:]), bytes.fromhex(oracle["blob"][2:])
        names, wires = [], []
        for name, blocks, mode in transports(level, pk, n_a):
            w = wire4x.encode(level, pk, blob, blocks, mode)
            assert wire4x.expand(level, w) == blob, name
            names.append(name)
            wires.append("0x" + w.hex())
        random_wires, random_hashes = [], []
        for i in range(6):
            rpk, rblob, _ = random_key(level, rng)
            chosen = rng.sample(range(n_a), 1 + rng.below(n_a))
            blocks = {f: [1, 2, 3, 4, 5, 7, 255][rng.below(7)] for f in chosen}
            w = wire4x.encode(level, rpk, rblob, blocks, wire.FIPS_T1 * (i % 2))
            assert wire4x.expand(level, w) == rblob
            random_wires.append("0x" + w.hex())
            random_hashes.append("0x" + keccak(rblob).hex())
        # bad keys, from the key with four derived polynomials
        good = wire4x.encode(level, pk, blob, {0: 4, 1: 4, 2: 4, 3: 4}, 0)
        counts_at = 1 + m + 32 + 64 + k * 736
        zero = bytearray(good)
        zero[counts_at + 2] = 0
        missing = wire4x.encode(level, pk, blob, {0: 4, 1: 4, 2: 4, 3: 4}, 0)
        missing = missing[:counts_at] + missing[counts_at + 1:]
        bad = ["0x" + bytes(zero).hex(), "0x" + missing.hex(), "0x" + good[:-1].hex(), "0x" + (good + b"\0").hex()]
        doc = dict(level=level, blobHash="0x" + keccak(blob).hex(), names=names, wires=wires,
                   randomWires=random_wires, randomHashes=random_hashes, badWires=bad)
        (OUT / f"wire4x{level}.json").write_text(json.dumps(doc, indent=1) + "\n")
        print(f"ML-DSA-{level}: {len(wires)} transports of the oracle key, {len(random_wires)} random keys, "
              f"{len(bad)} bad keys")
    (OUT / "keccak4x.json").write_text(json.dumps(dict(cases=keccak_vectors(rng)), indent=1) + "\n")


if __name__ == "__main__":
    main()
