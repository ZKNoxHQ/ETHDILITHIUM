#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L22f: deploy the pinned legacy ZKNOX_dilithium_sstore2 (tests/legacy/ZKNOX_dilithium_sstore2.bin) in pyrevm
(Osaka), compare the deployed runtime with tests/legacy/ZKNOX_dilithium_sstore2.bin-runtime, store keys with
`setKey` (SSTORE2) and run both `verify` entries:
  - on the 24 vectors of the main checkout's test/KAT/mldsa44_sstore2_vectors.json (noble keys and signatures,
    blobs built by js/utils_mldsa.js): answer = the vector's `valid`, and for every vector whose blob is the
    FIPS expansion of its key (blob = abi.encode(abi.encode(A_hat), tr, abi.encode(NTT(t1 * 2^13))) computed
    here by pythonref's pk_for_eth with SHAKE), answer = pythonref's FIPS 204 ML-DSA-44 verify;
  - on signatures of pythonref (FIPS 204, SHAKE) with bit flips, wrong lengths, ctx > 255 and the 3-argument entry.
With a fifth argument (the replay program .lake/build/bin/legreplay, L22f/Replay.lean), every answer of the
contract on a key whose blob is the FIPS expansion is also replayed against nist-lean's FIPS204.Verify .l44
(`fips` lines), and every such blob against `keyBlob` of the Lean SHAKE expansion (`blob` lines).
Usage: l22f_deploy.py PYTHONREF DEPS LEGACY KAT [LEGREPLAY]"""
import subprocess
import json
import sys
from pathlib import Path

ref, deps, leg, kat = (Path(a).resolve() for a in sys.argv[1:5])
replay = Path(sys.argv[5]).resolve() if len(sys.argv) > 5 else None
LINES = []


def note(pk, m_, sig, ctx, got):
    """A replay line: the contract's answer on a FIPS key as the expected FIPS 204 verdict."""
    e = {T: "1", F: "0", "revert": "raise"}[got]
    LINES.append(f"fips:{e}:{pk.hex()}:{m_.hex()}:{sig.hex()}:{ctx.hex()}")
sys.path.insert(0, str(ref))
sys.path.insert(1, str(deps))
import pyrevm  # noqa: E402
from eth_abi import encode, decode  # noqa: E402
from eth_utils import keccak, function_signature_to_4byte_selector as sel  # noqa: E402
from dilithium_py.dilithium.default_parameters import Dilithium2 as D  # noqa: E402
from dilithium_py.shake.shake_wrapper import shake256, shake128  # noqa: E402

CALLER = "0x" + "1" * 40
GAS = 1_000_000_000
m = pyrevm.EVM(spec_id="OSAKA")
m.insert_account_info(CALLER, pyrevm.AccountInfo(balance=10 ** 30))
a = m.deploy(CALLER, bytes.fromhex((leg / "ZKNOX_dilithium_sstore2.bin").read_text().strip()), gas=30_000_000)
c = m.get_code(a)
assert c[-33:] == bytes(33)
c = c[:-33]
assert keccak(c) == bytes(m.basic(a).code_hash)
assert c == bytes.fromhex((leg / "ZKNOX_dilithium_sstore2.bin-runtime").read_text().strip()), "runtime differs"
print(f"l22f_deploy: deployed runtime = tests/legacy/ZKNOX_dilithium_sstore2.bin-runtime ({len(c)} bytes)")


def blob_of(pk):
    """setKey's argument for a FIPS 204 public key: the SHAKE expansion (A_hat, tr, NTT(t1 * 2^13))."""
    A, tr, t1 = D.pk_for_eth(pk, _xof=shake256, _xof2=shake128)
    return encode(["bytes", "bytes", "bytes"],
                  [encode(["uint256[][][]"], [A.compact_256(32)]), tr,
                   encode(["uint256[][]"], [[r[0] for r in t1.compact_256(32)]])])


def set_key(blob):
    out = m.message_call(CALLER, a, sel("setKey(bytes)") + encode(["bytes"], [blob]), gas=GAS)
    (ptr,) = decode(["bytes"], bytes(out))
    assert len(ptr) == 20
    assert m.get_code("0x" + ptr.hex())[:-33] == b"\x00" + blob, "SSTORE2 pointer code is not STOP || blob"
    return ptr


def call(data):
    try:
        return bytes(m.message_call(CALLER, a, data, is_static=True, gas=GAS))
    except Exception:  # noqa: BLE001
        return "revert"


def v4(p, m_, sig, ctx):
    return call(sel("verify(bytes,bytes,bytes,bytes)") + encode(["bytes"] * 4, [p, m_, sig, ctx]))


def v3(p, dig, sig):
    return call(sel("verify(bytes,bytes32,bytes)") + encode(["bytes", "bytes32", "bytes"], [p, dig, sig]))


def ref4(pk, m_, sig, ctx):
    try:
        return D.verify(pk, m_, sig, ctx)
    except ValueError:
        return "raise"


def flip(b, i):
    b = bytearray(b)
    b[i] ^= 1
    return bytes(b)


def hx(s):
    return bytes.fromhex(s[2:] if s.startswith("0x") else s)


T, F = encode(["bool"], [True]), encode(["bool"], [False])
OK, NO = bytes.fromhex("024ad318") + bytes(28), bytes.fromhex("ffffffff") + bytes(28)
J = json.loads(kat.read_text())
n = nf = 0
for v in J["vectors"]:
    pk, blob, msg, ctx, sig = (hx(v[k]) for k in ("pk", "blob", "msg", "ctx", "sig"))
    got = v4(set_key(blob), msg, sig, ctx)
    assert got == (T if v["valid"] else F), v["name"]
    n += 1
    if blob == blob_of(pk):
        assert got == (T if ref4(pk, msg, sig, ctx) else F), v["name"]
        nf += 1
        LINES.append(f"blob:{pk.hex()}:{blob.hex()}")
        note(pk, msg, sig, ctx, got)
h = J["hash32"]
p = set_key(hx(h["blob"]))
assert v3(p, hx(h["hash"]), hx(h["sig"])) == OK
assert v3(p, bytes(b ^ 0xff for b in hx(h["hash"])), hx(h["sig"])) == NO
assert v3(set_key(hx(h["wrongBlob"])), hx(h["hash"]), hx(h["sig"])) == NO
n += 3
print(f"l22f_deploy: {n} KAT calls answer as the vectors say, {nf} of them with the FIPS blob also as pythonref")

D.set_drbg_seed(bytes(range(48)))
pk, sk = D.keygen()
ptr = set_key(blob_of(pk))
LINES.append(f"blob:{pk.hex()}:{blob_of(pk).hex()}")
k = 0
for msg, ctx in ((b"We are ZKNox.", b""), (b"x" * 77, b"ctx"), (b"", bytes(range(255)))):
    sig = D.sign(sk, msg, ctx)
    for s, mm, cc in ((sig, msg, ctx), (flip(sig, 0), msg, ctx), (flip(sig, 500), msg, ctx),
                      (flip(sig, 2419), msg, ctx), (sig, msg + b"!", ctx), (sig, msg, ctx + b"?")):
        want = ref4(pk, mm, s, cc)
        got = v4(ptr, mm, s, cc)
        assert got == ("revert" if want == "raise" else T if want else F), (mm, cc)
        if len(s) == 2420:
            note(pk, mm, s, cc, got)
        k += 1
    assert v4(ptr, msg, sig[:-1], ctx) == "revert"                 # require(signature.length == 2420)
    assert v4(ptr + b"\x00", msg, sig, ctx) == "revert"            # require(pk.length == 20)
    k += 2
sm = D.sign(sk, b"m", b"")
assert v4(ptr, b"m", sm, bytes(256)) == "revert"                   # ctx > 255 (after the key read)
note(pk, b"m", sm, bytes(256), "revert")
dig = bytes(range(32))
sig = D.sign(sk, dig, b"")
assert v3(ptr, dig, sig) == OK
LINES.append(f"fips:1:{pk.hex()}:{dig.hex()}:{sig.hex()}:")
assert v3(ptr, flip(dig, 3), sig) == NO
assert v3(ptr, dig, flip(sig, 7)) == NO
assert v3(ptr, dig, sig[:-1]) == NO                                # wrong signature length: 0xffffffff
assert v3(ptr[:19], dig, sig) == NO                                # wrong key length: 0xffffffff (no revert)
assert v3(ptr + b"\x00", dig, sig) == NO
print(f"l22f_deploy: {k + 7} verify calls on pythonref keys agree with pythonref (FIPS 204) and the reject paths")
if replay is not None:
    r = subprocess.run([str(replay)], input="\n".join(LINES) + "\n", text=True, capture_output=True)
    print(r.stdout.strip() or r.stderr.strip())
    assert r.returncode == 0, r.stderr
    print(f"l22f_deploy: {len(LINES)} replay lines (key blobs and contract answers) agree with the Lean specification")
