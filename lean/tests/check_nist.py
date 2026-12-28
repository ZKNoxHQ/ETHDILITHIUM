# SPDX-License-Identifier: MIT
"""The Lean transcription of FIPS 204 on NIST vectors, with both models of the verifier.

Run from the project root after `lake build nist`:  python3 tests/check_nist.py

Each line goes to .lake/build/bin/nist, which fails on the first disagreement.
  * The ACVP sigVer vectors of ML-DSA-44, 65 and 87 (test/KAT/ACVP_ML-DSA-*_sigVer-FIPS204.json,
    usnistgov/ACVP-Server 975de31): the external pure interface runs Algorithm 3 and the
    internal interface with a message runs Algorithm 8. Valid signatures and the four kinds
    of modification that the generator applies (message, commitment, z, hint).
  * The vectors of test/KAT/noble*.json and test/KAT/oracle/e2e*.json: valid signatures and
    corruptions of every field, contexts included.
On the lines of the external interface the answer of FIPS204.Verify is compared with the
expected one and with the answers of verifyNoble and of verifySerialized on the same input.
The pre-hash groups (HashML-DSA) and the groups that give mu instead of the message are
other algorithms and are not replayed.
"""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import json
import os
import subprocess

if not __debug__:
    raise RuntimeError("Run without -O")
# Unified project: run from the project root; the vectors are copied under tests/KAT (see tests/KAT/SOURCE).
KAT = Path(__file__).resolve().parent / "KAT"
os.chdir(KAT.parents[1])


def hexd(s):
    return s.removeprefix("0x").lower()


def field(v, lo, bits):
    return (v >> lo) & ((1 << bits) - 1)


def acvp(level):
    doc = json.loads((KAT / f"ACVP_ML-DSA-{level}_sigVer-FIPS204.json").read_text())
    assert doc["algorithm"] == "ML-DSA" and doc["mode"] == "sigVer" and doc["revision"] == "FIPS204"
    seen = 0
    for group in doc["testGroups"]:
        assert group["parameterSet"] == f"ML-DSA-{level}"
        if group["signatureInterface"] == "external" and group["preHash"] == "pure":
            kind = "ext"
        elif group["signatureInterface"] == "internal" and not group["externalMu"]:
            kind = "int"
        else:
            continue
        assert len(group["tests"]) == 15
        for t in group["tests"]:
            seen += 1
            yield [kind, level, int(t["testPassed"]), hexd(t["pk"]), hexd(t["message"]),
                   hexd(t["signature"]), hexd(t.get("context", ""))]
    assert seen == 30


def oracle(level):
    """The packed cases of test/KAT/oracle (see formal/tests/cross.py)."""
    doc = json.loads((KAT / f"oracle/e2e{level}.json").read_text())
    size = doc["sigLen"]
    raw = bytes.fromhex(hexd(doc["sigs"]))
    for value in doc["variants"]:
        v = int(value, 16) if isinstance(value, str) else value
        i = field(v, 0, 16)
        sig = bytearray(raw[i * size:(i + 1) * size])
        msg = bytearray.fromhex(hexd(doc["msgs"][i]))
        ctx = bytes.fromhex(hexd(doc["ctxs"][i]))
        for off in (16, 40):
            if field(v, off, 16) != 0xFFFF:
                sig[field(v, off, 16)] = field(v, off + 16, 8)
        if field(v, 64, 16) != 0xFFFF:
            msg[field(v, 64, 16)] ^= field(v, 80, 8)
        if field(v, 88, 8):
            ctx = (ctx + bytes(1))[:255]
        yield ["ext", level, field(v, 96, 8), hexd(doc["pk"]), msg.hex(), sig.hex(), ctx.hex()]


def noble(level):
    doc = json.loads((KAT / f"noble{level}.json").read_text())
    yield ["ext", level, 1, *[hexd(doc[k]) for k in ("pk", "msg", "sig", "ctx")]]


def run(block):
    text = "".join(":".join(map(str, row)) + "\n" for row in block)
    out = subprocess.run([".lake/build/bin/nist"], input=text, text=True, stdout=subprocess.PIPE, check=True)
    assert out.stdout.strip() == f"{len(block)} lines agree with the Lean models", out.stdout
    return len(block)


def main():
    rows = []
    for level in (44, 65, 87):
        nist = list(acvp(level))
        others = list(noble(level)) + list(oracle(level))
        print(f"ML-DSA-{level}: {len(nist)} ACVP vectors ({sum(r[2] for r in nist)} valid), "
              f"{len(others)} other vectors ({sum(r[2] for r in others)} valid)", flush=True)
        rows += nist + others
    jobs = max(1, min(6, os.cpu_count() or 1))
    blocks = [rows[i:i + 8] for i in range(0, len(rows), 8)]
    done = 0
    with ThreadPoolExecutor(max_workers=jobs) as pool:
        for n in pool.map(run, blocks):
            done += n
    assert done == len(rows) == 405, (done, len(rows))
    alg8 = sum(r[0] == "int" for r in rows)
    print(f"OK: {done} vectors. Algorithm 3 on {done - alg8} of them, equal to both models of the verifier; "
          f"Algorithm 8 on {alg8}. 90 are NIST ACVP vectors.")


if __name__ == "__main__":
    main()
