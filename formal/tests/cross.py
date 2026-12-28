# SPDX-License-Identifier: MIT
"""Same public inputs, unmodified Noble, production EVM and both Lean paths."""
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from pathlib import Path
from tempfile import TemporaryDirectory
import json
import os
import subprocess
import sys
from check_models import corpus, hexd

if not __debug__:
    raise RuntimeError("Run without -O")
ROOT = Path(__file__).resolve().parents[2]
os.chdir(ROOT / "formal")
sys.path.insert(0, str(ROOT / "bench/mldsa/negative"))
import run as evm
sys.path.insert(0, str(ROOT / "pythonref/oracle"))
import fips204
from check_e2e import field, NONE


def oracle_vectors(level):
    """Expand the branch's packed FIPS 204 cases for the same four-way replay."""
    data = json.loads((ROOT / f"test/KAT/oracle/e2e{level}.json").read_text())
    pk = hexd(data["pk"])
    blob = bytes.fromhex(hexd(data["blob"]))
    assert data["level"] == level
    assert fips204.blob(*fips204.pk_expand(bytes.fromhex(pk), level)) == blob
    size = data["sigLen"]
    raw = bytes.fromhex(hexd(data["sigs"]))
    assert len(raw) == size * len(data["msgs"]) == size * len(data["ctxs"])
    for value in data["variants"]:
        v = int(value, 16)
        i = field(v, 0, 16)
        sig = bytearray(raw[i * size:(i + 1) * size])
        msg = bytearray.fromhex(hexd(data["msgs"][i]))
        ctx = bytes.fromhex(hexd(data["ctxs"][i]))
        for off in (16, 40):
            pos = field(v, off, 16)
            if pos != NONE:
                sig[pos] = field(v, off + 16, 8)
        pos = field(v, 64, 16)
        if pos != NONE:
            msg[pos] ^= field(v, 80, 8)
        if field(v, 88, 8):
            ctx = (ctx + bytes(1))[:255]
        expected = field(v, 96, 8)
        assert fips204.verify(level, blob, bytes(msg), bytes(sig), ctx) == expected
        yield [expected, pk, msg.hex(), sig.hex(), ctx.hex()]


def vectors(level):
    for row in corpus(level, 100):
        yield row[:5]
    if level in (65, 87):
        path = ROOT / f"test/KAT/ACVP_ML-DSA-{level}_sigVer-FIPS204.json"
        groups = json.loads(path.read_text())["testGroups"]
        pure, = [g for g in groups if g["signatureInterface"] == "external" and g["preHash"] == "pure"]
        assert pure["parameterSet"] == f"ML-DSA-{level}" and len(pure["tests"]) == 15
        for t in pure["tests"]:
            yield [int(t["testPassed"]), *[hexd(t[f]) for f in ("pk","message","signature","context")]]


def check_block(text):
    p = subprocess.run([".lake/build/bin/replay"], input=text, text=True,
                       stdout=subprocess.PIPE, check=True)
    assert p.stdout.strip() == f"{text.count(chr(10))} checks passed in both executable Lean models"
    return text.count("\n")


def replay(level, work, pool):
    machine = evm.pyrevm.EVM(spec_id="CANCUN")
    code = bytes.fromhex((ROOT / "test/f1600_170.hex").read_text())
    machine.insert_account_info(evm.HELPER, evm.pyrevm.AccountInfo(code=code))
    name = "ZKNOX_dilithium" + ("" if level == 44 else str(level))
    verifier = evm.deploy(machine, work, name, evm.encode(["address"], [evm.HELPER]))
    rows = list(vectors(level))
    assert len(rows) == (430 if level == 44 else 445)
    oracle = list(oracle_vectors(level))
    assert len(oracle) == 104 and sum(r[0] for r in oracle) == 16
    rows.extend(oracle)
    lines = [":".join(map(str, [level, *row])) for row in rows]
    blobs = subprocess.check_output(["node", "tests/noble.mjs"], text=True,
                                    input="\n".join(lines)+"\n").splitlines()
    h = sha256()
    wallet = 0
    tasks = []
    block = ""
    for i, (row, line, blob) in enumerate(zip(rows, lines, blobs, strict=True)):
        verdict, _, m, s, c = row
        key, msg, sig, ctx = map(bytes.fromhex, (blob, m, s, c))
        assert len(key) == evm.LEVELS[level][0]
        evm.check(machine, verifier, evm.payload(evm.FIPS, key, msg, sig, ctx),
                  verdict.to_bytes(32, "big"), (level, i, "FIPS"))
        if len(msg) == 32 and not ctx:
            magic = evm.selector(evm.WALLET) if verdict else b"\xff" * 4
            evm.check(machine, verifier, evm.payload(evm.WALLET, key, msg, sig),
                      magic + bytes(28), (level, i, "wallet"))
            wallet += 1
        record = line + ":" + blob + "\n"
        h.update(record.encode())
        block += record
        if i % 10 == 9 or i+1 == len(rows):
            tasks.append(pool.submit(check_block, block))
            block = ""
    print(f"ML-DSA-{level}: {len(rows)} inputs, {sum(r[0] for r in rows)} accepted, "
          f"{wallet} extra wallet calls. SHA256 {h.hexdigest()}", flush=True)
    return tasks


if __name__ == "__main__":
    with TemporaryDirectory() as work, ThreadPoolExecutor(max_workers=min(6, os.cpu_count() or 1)) as pool:
        evm.compile_all(Path(work))
        tasks = [t for level in (44,65,87) for t in replay(level, Path(work), pool)]
        checked = 0
        for t in tasks:
            checked += t.result()
            if checked % 100 < 10:
                print(f"{checked} complete", flush=True)
        assert checked == 1632
        print("OK: 1632 inputs shared by Noble JS, Solidity EVM, Lean compact and Lean packed. "
              "All extended-key bytes agree. 312 oracle cases also match Python FIPS 204.")
