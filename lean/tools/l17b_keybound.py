#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L17b: the key-field bound of the generic ML-DSA-87 verifier ZKNOX_dilithium87 (tests/generic), in pyrevm.

1. The deployed matrix kernel (tests/generic/matrix87.hex, the kernel the constructor creates) against a Python
   reference of one row (w = Σ_{j<7} Z_j∘K_j − Z_7∘K_7 mod q, FIPS 204 NTT^-1, HighBits with zero hint, 4-bit
   packing): equal on random canonical inputs; on the worst lanes (all values q − 1, odd coefficients: the seven
   matrix fields Kmax and t1 field 0, even coefficients: matrix fields 0 and t1 field Kmax) equal for
   Kmax ∈ {q−1, 2^23−1, 2^23, 2^23+1} and DIFFERENT for Kmax ∈ {2^23+2, 2^23+3, 2^24} (L17b/Tight87.lean:
   `key87_bound_exact`); equal on 80 random mixtures of extreme lanes with fields ≤ q−1 or ≤ 2^23+1.
2. The deployed verifier on the KAT test/KAT/oracle/e2e87.json of mldsa-verity: the canonical blob is accepted; the
   blob with every field c ≤ 8192 lifted to c + q (fields in [q, 2^23+1], the same key mod q) is accepted;
   lifts c + m·q far beyond 2^23 (a 32-bit field, the same key for `walletCall`, which reduces mod q) are rejected
   for the listed (slot, coefficient, m), so `VerifierCallB` (all blobs) fails for 87 too and `KeyBound` is needed.
Usage: l17b_keybound.py ROOT GENERIC   (ROOT: mldsa-verity tree with test/KAT and test/f1600_170.hex)"""
import json, random, sys
from pathlib import Path
import pyrevm
from eth_abi import encode
from eth_utils import keccak

root, gen = Path(sys.argv[1]), Path(sys.argv[2])
q = 8380417
CALLER, HELPER, T = "0x" + "1" * 40, "0x" + "2" * 40, "0x" + "31" * 20
m = pyrevm.EVM(spec_id="CANCUN")
m.insert_account_info(CALLER, pyrevm.AccountInfo(balance=10 ** 30))
m.insert_account_info(HELPER, pyrevm.AccountInfo(code=bytes.fromhex((root / "test/f1600_170.hex").read_text().strip())))
m.insert_account_info(T, pyrevm.AccountInfo(code=bytes.fromhex((gen / "matrix87.hex").read_text().strip())))


def brv(k): return int(f"{k:08b}"[::-1], 2)


ZE = [pow(1753, brv(k), q) for k in range(256)]


def invntt(a):  # FIPS 204 Algorithm 42
    a = list(a); k = 256; ln = 1
    while ln < 256:
        for st in range(0, 256, 2 * ln):
            k -= 1; z = (q - ZE[k]) % q
            for j in range(st, st + ln):
                t = a[j]; a[j] = (t + a[j + ln]) % q; a[j + ln] = (t - a[j + ln]) * z % q
        ln *= 2
    f = pow(256, q - 2, q)
    return [x * f % q for x in a]


G2 = (q - 1) // 32


def high(r):
    r %= q; r0 = r % (2 * G2)
    if r0 > G2: r0 -= 2 * G2
    return 0 if r - r0 == q - 1 else (r - r0) // (2 * G2)


def ref(K, Z):
    w = [(sum(Z[j][k] * K[j][k] for j in range(7)) - Z[7][k] * K[7][k]) % q for k in range(256)]
    w1 = [high(x) for x in invntt(w)]
    return bytes(w1[2 * i] | (w1[2 * i + 1] << 4) for i in range(128))


POS = [24, 48, 16, 40]


def calldata(K, Z):
    cd = bytearray(33088)
    for j in range(8):
        for k in range(256):
            p = 3080 * j + 48 * (k // 4) + POS[k % 4]
            cd[p:p + 8] = Z[j][k].to_bytes(8, "big")
            w = 24672 + 1056 * j + 32 * (k // 8)
            x = int.from_bytes(cd[w:w + 32], "big") | (K[j][k] << (32 * (k % 8)))
            cd[w:w + 32] = x.to_bytes(32, "big")
    return bytes(cd)


def kernel(K, Z):
    return bytes(m.message_call(CALLER, T, calldata(K, Z), gas=30_000_000, is_static=True))


rng = random.Random(1)
for _ in range(3):
    K = [[rng.randrange(q) for _ in range(256)] for _ in range(8)]
    Z = [[rng.randrange(q) for _ in range(256)] for _ in range(8)]
    assert kernel(K, Z) == ref(K, Z)


def worst(km):
    K = [[(km if j < 7 else 0) if k % 2 else (km if j == 7 else 0) for k in range(256)] for j in range(8)]
    return K, [[q - 1] * 256 for _ in range(8)]


res = {}
for km in (q - 1, 2 ** 23 - 1, 2 ** 23, 2 ** 23 + 1, 2 ** 23 + 2, 2 ** 23 + 3, 2 ** 24):
    K, Z = worst(km)
    out, r = kernel(K, Z), ref(K, Z)
    res[km] = sum(a != b for a, b in zip(out, r))
    assert (res[km] == 0) == (km <= 2 ** 23 + 1), (km, res[km])
print("l17b_keybound: matrix87 worst lanes, wrong output bytes by field bound:",
      ", ".join(f"2^23{km - 2 ** 23:+d}: {n}" for km, n in res.items()))
rng = random.Random(87)


def pick(top):
    r = rng.random()
    return 0 if r < .3 else top if r < .8 else rng.randrange(top + 1)


for t in range(80):
    top = q - 1 if t < 40 else 2 ** 23 + 1
    K = [[pick(top) for _ in range(256)] for _ in range(8)]
    Z = [[pick(q - 1) for _ in range(256)] for _ in range(8)]
    assert kernel(K, Z) == ref(K, Z), t
print("l17b_keybound: 80 extreme mixtures (fields <= q-1 or <= 2^23+1, values <= q-1): kernel = reference")

a = m.deploy(CALLER, bytes.fromhex((gen / "ZKNOX_dilithium87.bin").read_text().strip()) + encode(["address"], [HELPER]),
             gas=30_000_000)
o = json.loads((root / "test/KAT/oracle/e2e87.json").read_text())
h = lambda s: bytes.fromhex(s.removeprefix("0x"))
blob, size = h(o["blob"]), o["sigLen"]
sig, msg = h(o["sigs"])[:size], h(o["msgs"][0])
sel = keccak(text="verify(bytes,bytes32,bytes)")[:4]


def call(b):
    try:
        return bytes(m.message_call(CALLER, a, sel + encode(["bytes", "bytes32", "bytes"], [b, msg, sig]),
                                    gas=60_000_000, is_static=True))[:4].hex()
    except RuntimeError:
        return "revert"


def coeff(b, slot, k):
    w = 1056 * slot + 32 + 32 * (k // 8)
    return (int.from_bytes(b[w:w + 32], "big") >> (32 * (k % 8))) & 0xffffffff


def put(b, slot, k, v):
    w = 1056 * slot + 32 + 32 * (k // 8)
    x = int.from_bytes(b[w:w + 32], "big")
    x = (x & ~(0xffffffff << (32 * (k % 8)))) | (v << (32 * (k % 8)))
    return b[:w] + x.to_bytes(32, "big") + b[w + 32:]


assert call(blob) == "024ad318"
b, n = blob, 0
for s in range(64):
    for k in range(256):
        c = coeff(blob, s, k)
        if c + q <= 2 ** 23 + 1:
            b = put(b, s, k, c + q); n += 1
assert n > 0 and call(b) == "024ad318"
for s, k, mult in ((0, 3, 300), (30, 5, 200), (55, 255, 400), (63, 100, 16)):
    v = coeff(blob, s, k) + mult * q
    assert v < 2 ** 32 and call(put(blob, s, k, v)) == "ffffffff", (s, k, mult)
print(f"l17b_keybound: e2e87 accepted; {n} fields lifted into [q, 2^23+1] accepted; 4 lifts c+m*q >= 2^27 rejected")
