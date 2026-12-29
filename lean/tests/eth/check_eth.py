# SPDX-License-Identifier: MIT
"""L19f: replay the Lean specification of the ETH ML-DSA-44 variant (L19f/Spec.lean, `EthMLDSA.Verify`) against
the Python reference pythonref/dilithium_py (ZKNoxHQ main 9ddb195), `Dilithium2.verify(pk, m, sig, ctx,
_xof=Keccak256PRNG, _xof2=Keccak256PRNG)`, and its Keccak PRNG.

Usage, from the project root after `lake build ethreplay`:
    python3 -I tests/eth/check_eth.py [PYTHONREF [DEPS]]   (default /home/user/int/mainwt/pythonref)
Needs pycryptodome and polyntt (pythonref/requirements.txt; DEPS: a directory where they are installed, e.g.
`pip install --target DEPS "polyntt @ git+https://github.com/ZKNoxHQ/NTT.git@main#subdirectory=assets/pythonref/"`). Every line goes to .lake/build/bin/ethreplay, which fails on the first
disagreement:
  * kec: Keccak-256 of L19f/Keccak.lean against Crypto.Hash.keccak on inputs around the 136-byte rate;
  * prng: `_h(x, n)` (EthMLDSA.read) for several n; the script also checks, in Python, that successive `read`s of
    any lengths are slices of one stream (the Lean theorem `pyRead_stream`);
  * blob: the key blob that setKey stores (abi.encode of `pk_for_eth`, as test/ethdilithium.t.sol) against
    `keyBlob` of the Lean expansion `expandNoble .l44` at the Keccak PRNG (L19f/Key.lean);
  * eth: keys and signatures of the ETH variant made by the reference (deterministic DRBG seed), with messages and
    contexts of several lengths, and their corruptions (c~, z, h, message, context, signature length, |ctx| > 255),
    the expected answer being the reference's (1, 0, or "raise" for |ctx| > 255).
"""
import os
import subprocess
import sys
from pathlib import Path

ref = Path(sys.argv[1] if len(sys.argv) > 1 else "/home/user/int/mainwt/pythonref").resolve()
sys.path.insert(0, str(ref))
if len(sys.argv) > 2:
    sys.path.insert(1, str(Path(sys.argv[2]).resolve()))
from Crypto.Hash import keccak  # noqa: E402
from dilithium_py.dilithium.default_parameters import Dilithium2 as D  # noqa: E402
from dilithium_py.keccak_prng.keccak_prng_wrapper import Keccak256PRNG as X  # noqa: E402

root = Path(__file__).resolve().parents[2]
exe = root / ".lake/build/bin/ethreplay"
lines = []


def k256(b):
    h = keccak.new(digest_bits=256)
    h.update(b)
    return h.digest()


rnd = __import__("random").Random(19)
for n in (0, 1, 31, 32, 40, 135, 136, 137, 271, 272, 300):
    x = bytes(rnd.randrange(256) for _ in range(n))
    lines.append(f"kec:{x.hex()}:{k256(x).hex()}")

for n in (0, 5, 64, 200):
    x = bytes(rnd.randrange(256) for _ in range(n))
    for ln in (1, 8, 32, 33, 64, 100):
        p = X(x)
        p.flip()
        lines.append(f"prng:{x.hex()}:{ln}:{p.read(ln).hex()}")
    # successive reads are slices of one stream
    p = X(x)
    p.flip()
    whole = p.read(400)
    for _ in range(5):
        p = X(x)
        p.flip()
        got, off = b"", 0
        while off < 400:
            k = min(rnd.choice([1, 2, 3, 8, 31, 32, 33, 70]), 400 - off)
            got += p.read(k)
            off += k
        assert got == whole, "Keccak256PRNG: successive reads are not one stream"

D.set_drbg_seed(bytes(range(48)))
eth = dict(_xof=X, _xof2=X)


def verify(pk, m, sig, ctx):
    try:
        return "1" if D.verify(pk, m, sig, ctx, **eth) else "0"
    except ValueError:
        return "raise"


def add(pk, m, sig, ctx, want=None):
    got = verify(pk, m, sig, ctx)
    if want is not None:
        assert got == want, (want, got)
    lines.append(f"eth:{got}:{pk.hex()}:{m.hex()}:{sig.hex()}:{ctx.hex()}")


def flip(b, i):
    b = bytearray(b)
    b[i] ^= 1
    return bytes(b)


from eth_abi import encode  # noqa: E402


def key_blob(pk):
    A, tr, t1 = D.pk_for_eth(pk, **eth)
    return encode(["bytes", "bytes", "bytes"],
                  [encode(["uint256[][][]"], [A.compact_256(32)]), tr,
                   encode(["uint256[][]"], [[r[0] for r in t1.compact_256(32)]])])


for key in range(2):
    pk, sk = D.keygen(**eth)
    assert len(pk) == 1312
    lines.append(f"blob:{pk.hex()}:{key_blob(pk).hex()}")
    for m, ctx in ((b"We are ZKNox.", b""), (bytes(32), b""), (b"x" * 200, b"ctx"), (b"", bytes(range(255)))):
        sig = D.sign(sk, m, ctx, **eth)
        assert len(sig) == 2420
        add(pk, m, sig, ctx, "1")
        add(pk, m, flip(sig, 0), ctx)                    # c~
        add(pk, m, flip(sig, 32 + 100), ctx)             # z
        add(pk, m, flip(sig, 2420 - 1), ctx)             # hint counts
        add(pk, m, flip(sig, 2420 - 84 + 2), ctx)        # hint indices
        add(pk, flip(m, 0) if m else b"\x00", sig, ctx)  # message
        add(pk, m, sig, ctx + b"\x01")                   # context
        add(pk, m, sig[:-1], ctx, "0")                   # length
    add(pk, b"m", D.sign(sk, b"m", b"", **eth), bytes(256), "raise")
    # a FIPS 204 (SHAKE) signature of the same key is not an ETH signature
    add(pk, b"m", D.sign(sk, b"m", b""), b"")

print(f"check_eth: {len(lines)} lines, {sum(l.startswith('eth:') for l in lines)} verifications")
r = subprocess.run([str(exe)], input="\n".join(lines) + "\n", text=True, capture_output=True)
print(r.stdout.strip())
if r.returncode != 0:
    print(r.stderr.strip())
    sys.exit(1)
