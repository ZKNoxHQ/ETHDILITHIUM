#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L12b: two checks of the pinned generic verifier ZKNOX_dilithium65 (tests/generic) in pyrevm, on the KAT
test/KAT/oracle/e2e65.json (blob = serialize of the expanded key, valid signatures).

1. KeyBound (L12b/Canon.lean): the verifier accepts the valid signature with the canonical blob, and REJECTS it
   (0xffffffff) when one key coefficient c is replaced by c + m*q (a 32-bit field: decodeBlob, dotEvm and
   walletCall are unchanged, they reduce mod q) for the listed (slot, coefficient, m). So `VerifierCallB` /
   `VerifierAccept65` (all blobs) are not satisfied by the deployed bytecode; `KeyBound` (< 2^23) is needed.
2. MatrixIn65 and groups65_mem (L12b/Lanes65.lean, GroupMem65.lean): an EIP-3155 trace of the accepting call
   gives, for each of the six calls of the matrix kernel (row i), every CALLDATALOAD and MSTORE. Checked: the key
   words under DME hold the blob coefficients of row i, the response records hold NTT(z_j) and NTT(c) (canonical,
   third lane zero), and the first 256 stores (the 64 groups) write inv2(rawX) at 32n+24/16/8/0 (Noble's first
   two inverse layers of the row's dot product, Python transcription of nist-lean's schedule).
Usage: l12b_check.py ROOT GENERIC   (ROOT: mldsa-verity tree with test/KAT and test/f1600_170.hex)"""
import hashlib, json, os, sys, tempfile
from pathlib import Path
import pyrevm
from eth_abi import encode
from eth_utils import keccak

root, gen = Path(sys.argv[1]), Path(sys.argv[2])
q = 8380417
CALLER, HELPER = "0x" + "1" * 40, "0x" + "2" * 40
m = pyrevm.EVM(spec_id="CANCUN")
m.insert_account_info(CALLER, pyrevm.AccountInfo(balance=10 ** 30))
m.insert_account_info(HELPER, pyrevm.AccountInfo(code=bytes.fromhex((root / "test/f1600_170.hex").read_text().strip())))
a = m.deploy(CALLER, bytes.fromhex((gen / "ZKNOX_dilithium65.bin").read_text().strip()) + encode(["address"], [HELPER]),
             gas=16_000_000)
o = json.loads((root / "test/KAT/oracle/e2e65.json").read_text())
h = lambda s: bytes.fromhex(s.removeprefix("0x"))
blob, size = h(o["blob"]), o["sigLen"]
sig, msg = h(o["sigs"])[:size], h(o["msgs"][0])
assert len(msg) == 32
sel = keccak(text="verify(bytes,bytes32,bytes)")[:4]


def call(b):
    try:
        return bytes(m.message_call(CALLER, a, sel + encode(["bytes", "bytes32", "bytes"], [b, msg, sig]),
                                    gas=60_000_000, is_static=True))[:4].hex()
    except RuntimeError as e:
        return "revert"


def coeff(b, slot, k):
    w = 1056 * slot + 32 + 32 * (k // 8)
    return (int.from_bytes(b[w:w + 32], "big") >> (32 * (k % 8))) & 0xffffffff


def put(b, slot, k, v):
    w = 1056 * slot + 32 + 32 * (k // 8)
    x = int.from_bytes(b[w:w + 32], "big")
    x = (x & ~(0xffffffff << (32 * (k % 8)))) | (v << (32 * (k % 8)))
    return b[:w] + x.to_bytes(32, "big") + b[w + 32:]


# 1. KeyBound
assert call(blob) == "024ad318"
for slot, k, mult in ((30, 5, 200), (30, 0, 3), (35, 255, 400), (0, 3, 300), (4, 3, 16)):
    v = coeff(blob, slot, k) + mult * q
    assert v < 2 ** 32 and call(put(blob, slot, k, v)) == "ffffffff", (slot, k, mult)
for slot, k in ((30, 0), (0, 0), (35, 100)):  # c + q stays accepted
    v = coeff(blob, slot, k) + q
    assert call(put(blob, slot, k, v)) == "024ad318", (slot, k)
print("l12b_check: canonical blob accepted; 5 congruent non-canonical blobs (coefficients >= 2^23) rejected")


# 2. the matrix kernel's input and its 64 groups
def rev8(k): return int(f"{k:08b}"[::-1], 2)
def zeta(k): return pow(1753, rev8(k), q)


def ntt(v):  # nist-lean schedule false (forward), Noble butterflies
    a = list(v)
    for stage in range(8):
        groups = 2 ** stage; half = 128 // groups
        for g in range(groups):
            w = zeta(groups + g)
            for off in range(half):
                i = 2 * half * g + off; j = i + half
                t = a[j] * w % q; a[i], a[j] = (a[i] + t) % q, (a[i] - t) % q
    return a


x = int.from_bytes(sig[48:48 + 3200], "little")
zh = [ntt([(2 ** 19 - ((x >> (20 * (256 * j + k))) & (2 ** 20 - 1))) % q for k in range(256)]) for j in range(5)]
s = hashlib.shake_256(sig[:48]).digest(8 + 4096); signs = int.from_bytes(s[:8], "little"); pos = 8; c = [0] * 256
for i in range(256 - 49, 256):
    while True:
        j = s[pos]; pos += 1
        if j <= i: break
    c[i] = c[j]; c[j] = 1 - 2 * (signs & 1); signs >>= 1
ch = ntt([v % q for v in c])

m.tracing = True
with tempfile.TemporaryDirectory() as tmp:
    tr = Path(tmp) / "trace.jsonl"
    sys.stdout.flush(); fd = os.dup(1); out = open(tr, "w"); os.dup2(out.fileno(), 1)
    try:
        assert call(blob) == "024ad318"
    finally:
        sys.stdout.flush(); os.dup2(fd, 1); out.close()
    m.tracing = False
    calls, cur, prev = [], None, None
    with open(tr) as f:
        for line in f:
            if not line.startswith('{"pc"'): continue
            e = json.loads(line)
            if e["depth"] == 2 and e["pc"] == 0:
                cur = {"ops": [], "loads": {}, "stores": []}; calls.append(cur)
            if e["depth"] == 2 and cur is not None:
                if prev is not None and prev["depth"] == 2 and prev["op"] == 0x35:
                    cur["loads"][int(prev["stack"][-1], 16)] = int(e["stack"][-1], 16)
                if e["op"] == 0x52:
                    cur["stores"].append((int(e["stack"][-1], 16), int(e["stack"][-2], 16)))
                if len(cur["ops"]) < 2: cur["ops"].append(e["op"])
            prev = e
mx = [c_ for c_ in calls if c_["ops"] == [0x60, 0x76]]
assert len(mx) == 6, len(mx)
DME, M64, OFFW = 0xffffffff00000000ffffffff, 2 ** 64 - 1, q << 23
zaddr = lambda n, j, o: j * 3080 + n * 48 + 24 * o
kaddr = lambda n, j, o: 18480 + j * 1056 + 32 * (n // 2) + 32 - 16 * (n % 2) - 4 * o
for row, call_ in enumerate(mx):
    L = call_["loads"]
    K = lambda j, mm: coeff(blob, 30 + row if j == 5 else 5 * row + j, mm)
    Z = lambda j, mm: ch[mm] if j == 5 else zh[j][mm]
    for n in range(64):
        for j in range(6):
            for o_ in range(2):
                assert L[kaddr(n, j, o_)] & DME == K(j, 4 * n + o_) + (K(j, 4 * n + 2 + o_) << 64)
                assert L[zaddr(n, j, o_)] % 2 ** 192 == Z(j, 4 * n + o_) + (Z(j, 4 * n + 2 + o_) << 64)
                assert K(j, 4 * n + o_) < 2 ** 23 and Z(j, 4 * n + o_) < q
    X = [sum(Z(j, mm) * K(j, mm) for j in range(5)) + OFFW - Z(5, mm) * K(5, mm) for mm in range(256)]
    stores = dict(call_["stores"][:256])
    for g in range(64):
        x0, x1, x2, x3 = X[4 * g:4 * g + 4]
        w0, w1, w2 = q - zeta(255 - 2 * g), q - zeta(254 - 2 * g), q - zeta(127 - g)
        u0, u1, u2, u3 = x0 + x1, (x0 - x1) * w0, x2 + x3, (x2 - x3) * w1
        y = [(u0 + u2) % q, (u1 + u3) % q, (u0 - u2) * w2 % q, (u1 - u3) * w2 % q]  # inv2 at 4g + 0..3
        assert [stores[32 * g + 24], stores[32 * g + 16], stores[32 * g + 8], stores[32 * g]] == [y[0], y[2], y[1], y[3]]
print("l12b_check: 6 matrix-kernel calls: MatrixIn65 (blob row, NTT(z), NTT(c)) and the 64 groups = inv2(rawX) hold")
