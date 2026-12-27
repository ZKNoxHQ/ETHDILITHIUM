#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L17a: checks of the pinned generic ML-DSA-44 verifier ZKNOX_dilithium (tests/generic) in pyrevm, on the KAT
test/KAT/oracle/e2e44.json of mldsa-verity (blob = serialize of the expanded key, valid signature).

1. The key bound (L17a/KeyBound44.lean). The verifier accepts the valid signature with the canonical blob. It
   REJECTS it (0xffffffff) when one key field c is replaced by a congruent 32-bit field c + m*q above the bound
   (decodeBlob, dotEvm and walletCall reduce mod q, so walletCall still accepts): t1 fields with m = 2 (>= 2^24,
   the t1 lane OFFW - Z*K borrows) and A fields with large m (the odd lane exceeds the bias q*2^26). Small lifts
   c + q stay accepted where the lanes allow it. So `VerifierCallB` (all blobs) is not satisfiable by the deployed
   bytecode; `KeyBound .l44` (every field < 2^23, the wire front end's blobs) is what the proof uses.
2. MatrixIn44 and groups44_mem (L17a/Lanes44.lean, Group44.lean). On an EIP-3155 trace of the accepting call, for
   each of the four calls of the matrix kernel (row i): the key words under DME hold the blob coefficients of row i
   (A[i][0..3], t1[i]), the response records hold NTT(z_j) and NTT(c), canonical, and the first 256 stores (the 64
   groups) are inv2(rawX44) at 32n+24/16/8/0.
Usage: l17a_check.py ROOT GENERIC   (ROOT: mldsa-verity tree with test/KAT and test/f1600_170.hex)"""
import hashlib, json, os, sys, tempfile
res = tempfile.mkstemp(prefix="l17a_check", dir=os.environ.get("TMPDIR", "/tmp"))[1]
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
a = m.deploy(CALLER, bytes.fromhex((gen / "ZKNOX_dilithium.bin").read_text().strip()) + encode(["address"], [HELPER]),
             gas=16_000_000)
o = json.loads((root / "test/KAT/oracle/e2e44.json").read_text())
h = lambda s: bytes.fromhex(s.removeprefix("0x"))
blob, size = h(o["blob"]), o["sigLen"]
sig, msg = h(o["sigs"])[:size], h(o["msgs"][0])
assert len(blob) == 21216 and size == 2420 and len(msg) == 32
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


# 1. the key bound. Slots 0..15: A[i][j] at 4i + j; 16..19: t1[i].
assert call(blob) == "024ad318"
REJ = ((16, 0, 2), (17, 5, 2), (19, 255, 3), (3, 7, 18))
for slot, k, mult in REJ:
    v = coeff(blob, slot, k) + mult * q
    assert 2 ** 23 <= v < 2 ** 32 and call(put(blob, slot, k, v)) == "ffffffff", (slot, k, mult)
ACC = ((0, 0, 1), (15, 100, 1), (5, 200, 1), (0, 0, 500))  # lifts the lanes absorb (here: small Z, or A slots)
for slot, k, mult in ACC:
    v = coeff(blob, slot, k) + mult * q
    assert v < 2 ** 32 and call(put(blob, slot, k, v)) == "024ad318", (slot, k, mult)
print(f"l17a_check: canonical blob accepted; {len(REJ)} congruent blobs with a field >= 2^23 rejected "
      f"(t1: c+2q, c+3q; A: c+18q); {len(ACC)} congruent lifts accepted")


# 2. the matrix kernel's input and its 64 groups
def rev8(k): return int(f"{k:08b}"[::-1], 2)
def zeta(k): return pow(1753, rev8(k), q)


def ntt(v):  # nist-lean schedule false (forward), Noble butterflies
    a_ = list(v)
    for stage in range(8):
        groups = 2 ** stage; half = 128 // groups
        for g in range(groups):
            w = zeta(groups + g)
            for off in range(half):
                i = 2 * half * g + off; j = i + half
                t = a_[j] * w % q; a_[i], a_[j] = (a_[i] + t) % q, (a_[i] - t) % q
    return a_


x = int.from_bytes(sig[32:32 + 2304], "little")
zh = [ntt([(2 ** 17 - ((x >> (18 * (256 * j + k))) & (2 ** 18 - 1))) % q for k in range(256)]) for j in range(4)]
s = hashlib.shake_256(sig[:32]).digest(8 + 4096); signs = int.from_bytes(s[:8], "little"); pos = 8; c = [0] * 256
for i in range(256 - 39, 256):
    while True:
        j = s[pos]; pos += 1
        if j <= i: break
    c[i] = c[j]; c[j] = 1 - 2 * (signs & 1); signs >>= 1
ch = ntt([v % q for v in c])

# The trace goes through a pipe to a forked reader (no trace file: the page cache of a multi-GB file can exceed
# the memory cgroup).
rfd, wfd = os.pipe()
pid = os.fork()
if pid == 0:
    os.close(wfd)
    calls, cur, prev = [], None, None
    with os.fdopen(rfd) as f:
        for line in f:
            if not line.startswith('{"pc"'): continue
            e = json.loads(line)
            if e["depth"] == 2 and e["pc"] == 0:
                cur = {"ops": [], "loads": {}, "stores": []}; calls.append(cur)
            if e["depth"] == 2 and cur is not None and len(cur["ops"]) == 2 and cur["ops"] != [0x60, 0x76]:
                calls.pop(); cur = None  # not the matrix kernel: drop it
            if e["depth"] == 2 and cur is not None:
                if prev is not None and prev["depth"] == 2 and prev["op"] == 0x35:
                    cur["loads"][prev["top"]] = int(e["stack"][-1], 16)
                if e["op"] == 0x52 and len(cur["stores"]) < 256:
                    cur["stores"].append((int(e["stack"][-1], 16), int(e["stack"][-2], 16)))
                if len(cur["ops"]) < 2: cur["ops"].append(e["op"])
            prev = {"depth": e["depth"], "op": e["op"], "top": int(e["stack"][-1], 16) if e["stack"] else 0}
    keep = [{"ops": c_["ops"], "loads": list(c_["loads"].items()), "stores": c_["stores"][:256]}
            for c_ in calls if c_["ops"] == [0x60, 0x76]]
    with open(res, "w") as g: json.dump(keep, g)
    os._exit(0)
os.close(rfd)
m.tracing = True
sys.stdout.flush(); fd = os.dup(1); os.dup2(wfd, 1); os.close(wfd)
try:
    ok = call(blob) == "024ad318"
finally:
    sys.stdout.flush(); os.dup2(fd, 1); os.close(fd)
m.tracing = False
assert os.waitpid(pid, 0)[1] == 0 and ok
calls = [{"ops": c_["ops"], "loads": dict(c_["loads"]), "stores": [tuple(x) for x in c_["stores"]]}
         for c_ in json.loads(Path(res).read_text())]
Path(res).unlink()
mx = [c_ for c_ in calls if c_["ops"] == [0x60, 0x76]]
assert len(mx) == 4, len(mx)
DME, OFFW = 0xffffffff00000000ffffffff, q << 23
zaddr = lambda n, j, o_: j * 3080 + n * 48 + 24 * o_
kaddr = lambda n, j, o_: 15400 + j * 1056 + 32 * (n // 2) + 32 - 16 * (n % 2) - 4 * o_
for row, call_ in enumerate(mx):
    L = call_["loads"]
    K = lambda j, mm: coeff(blob, 16 + row if j == 4 else 4 * row + j, mm)
    Z = lambda j, mm: ch[mm] if j == 4 else zh[j][mm]
    for n in range(64):
        for j in range(5):
            for o_ in range(2):
                assert L[kaddr(n, j, o_)] & DME == K(j, 4 * n + o_) + (K(j, 4 * n + 2 + o_) << 64)
                assert L[zaddr(n, j, o_)] % 2 ** 192 == Z(j, 4 * n + o_) + (Z(j, 4 * n + 2 + o_) << 64)
                assert K(j, 4 * n + o_) < 2 ** 23 and Z(j, 4 * n + o_) < q
    X = [sum(Z(j, mm) * K(j, mm) for j in range(4)) + OFFW - Z(4, mm) * K(4, mm) for mm in range(256)]
    stores = dict(call_["stores"][:256])
    for g in range(64):
        x0, x1, x2, x3 = X[4 * g:4 * g + 4]
        w0, w1, w2 = q - zeta(255 - 2 * g), q - zeta(254 - 2 * g), q - zeta(127 - g)
        u0, u1, u2, u3 = x0 + x1, (x0 - x1) * w0, x2 + x3, (x2 - x3) * w1
        y = [(u0 + u2) % q, (u1 + u3) % q, (u0 - u2) * w2 % q, (u1 - u3) * w2 % q]
        assert [stores[32 * g + 24], stores[32 * g + 16], stores[32 * g + 8], stores[32 * g]] == [y[0], y[2], y[1], y[3]]
print("l17a_check: 4 matrix-kernel calls: MatrixIn44 (blob row, NTT(z), NTT(c)) and the 64 groups = inv2(rawX44) hold")
