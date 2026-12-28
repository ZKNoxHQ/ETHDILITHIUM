#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L19f: deploy the pinned ZKNOX_ethdilithium (tests/eth/ZKNOX_ethdilithium.bin) in pyrevm (Osaka), compare the
deployed runtime with tests/eth/ZKNOX_ethdilithium.bin-runtime, store an ETH key with `setKey` (SSTORE2) and run
both `verify` entries on signatures of the Python reference (pythonref, ETH variant), comparing every answer with
the reference's (which tests/eth/check_eth.py compares with the Lean specification EthMLDSA.Verify).
Usage: l19f_deploy.py PYTHONREF DEPS ETH   (DEPS: where polyntt is installed, see tests/eth/check_eth.py)"""
import sys
from pathlib import Path

ref, deps, eth = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve(), Path(sys.argv[3]).resolve()
sys.path.insert(0, str(ref))
sys.path.insert(1, str(deps))
import pyrevm  # noqa: E402
from eth_abi import encode, decode  # noqa: E402
from eth_utils import keccak, function_signature_to_4byte_selector as sel  # noqa: E402
from dilithium_py.dilithium.default_parameters import Dilithium2 as D  # noqa: E402
from dilithium_py.keccak_prng.keccak_prng_wrapper import Keccak256PRNG as X  # noqa: E402

CALLER = "0x" + "1" * 40
m = pyrevm.EVM(spec_id="OSAKA")
m.insert_account_info(CALLER, pyrevm.AccountInfo(balance=10 ** 30))
a = m.deploy(CALLER, bytes.fromhex((eth / "ZKNOX_ethdilithium.bin").read_text().strip()), gas=30_000_000)
c = m.get_code(a)
assert c[-33:] == bytes(33)
c = c[:-33]
assert keccak(c) == bytes(m.basic(a).code_hash)
assert c == bytes.fromhex((eth / "ZKNOX_ethdilithium.bin-runtime").read_text().strip()), "runtime differs"
print(f"l19f_deploy: deployed runtime = tests/eth/ZKNOX_ethdilithium.bin-runtime ({len(c)} bytes)")

xs = dict(_xof=X, _xof2=X)
D.set_drbg_seed(bytes(range(48)))
pk, sk = D.keygen(**xs)
A, tr, t1 = D.pk_for_eth(pk)
blob = encode(["bytes", "bytes", "bytes"],
              [encode(["uint256[][][]"], [A.compact_256(32)]), tr,
               encode(["uint256[][]"], [[r[0] for r in t1.compact_256(32)]])])
out = m.message_call(CALLER, a, sel("setKey(bytes)") + encode(["bytes"], [blob]))
(ptr,) = decode(["bytes"], bytes(out))
assert len(ptr) == 20
code = m.get_code("0x" + ptr.hex())[:-33]
assert code == b"\x00" + blob, "SSTORE2 pointer code is not STOP || blob"
print(f"l19f_deploy: setKey stored the {len(blob)}-byte key blob at a pointer whose code is 0x00 || blob")


def call(data):
    try:
        return bytes(m.message_call(CALLER, a, data, is_static=True))
    except Exception:  # noqa: BLE001
        return "revert"


def v4(m_, sig, ctx, p=ptr):
    return call(sel("verify(bytes,bytes,bytes,bytes)") + encode(["bytes"] * 4, [p, m_, sig, ctx]))


def v3(dig, sig, p=ptr):
    return call(sel("verify(bytes,bytes32,bytes)") + encode(["bytes", "bytes32", "bytes"], [p, dig, sig]))


def ref4(m_, sig, ctx):
    try:
        return D.verify(pk, m_, sig, ctx, **xs)
    except ValueError:
        return "raise"


def flip(b, i):
    b = bytearray(b)
    b[i] ^= 1
    return bytes(b)


T, F = encode(["bool"], [True]), encode(["bool"], [False])
n = 0
for msg, ctx in ((b"We are ZKNox.", b""), (b"x" * 77, b"ctx"), (b"", bytes(range(255)))):
    sig = D.sign(sk, msg, ctx, **xs)
    for s, mm, cc in ((sig, msg, ctx), (flip(sig, 0), msg, ctx), (flip(sig, 500), msg, ctx),
                      (flip(sig, 2419), msg, ctx), (sig, msg + b"!", ctx), (sig, msg, ctx + b"?")):
        want = ref4(mm, s, cc)
        assert v4(mm, s, cc) == ("revert" if want == "raise" else T if want else F), (mm, cc)
        n += 1
    assert v4(msg, sig[:-1], ctx) == "revert"                      # require(signature.length == 2420)
    assert v4(msg, sig, ctx, ptr + b"\x00") == "revert"            # _pointer: pk.length != 20
    n += 2
assert v4(b"m", D.sign(sk, b"m", b"", **xs), bytes(256)) == "revert"   # ctx > 255
dig = bytes(range(32))
sig = D.sign(sk, dig, b"", **xs)
OK, NO = bytes.fromhex("024ad318") + bytes(28), bytes.fromhex("ffffffff") + bytes(28)
assert v3(dig, sig) == OK
assert v3(flip(dig, 3), sig) == NO
assert v3(dig, flip(sig, 7)) == NO
assert v3(dig, sig[:-1]) == NO                                     # wrong length: 0xffffffff
assert v3(dig, sig, ptr[:19]) == "revert"
print(f"l19f_deploy: {n + 6} verify calls agree with pythonref (ETH) and with the reject paths of the source")
