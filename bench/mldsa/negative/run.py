"""Run independent positive and negative checks on the delivered verifiers.

From the repo root, after npm ci in js/, run python bench/mldsa/negative/run.py.
Requires Node 24, solc 0.8.30, pyrevm 0.3.7, eth-abi and eth-utils.
"""
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from hashlib import sha256
import json
import os
from pathlib import Path
import re
from subprocess import check_output, run
from tempfile import TemporaryDirectory

from eth_abi import encode
from eth_utils import keccak
import pyrevm

if not __debug__:
    raise RuntimeError("Run Python without -O so all assertions are enabled")

ROOT = Path(__file__).resolve().parents[3]
HERE = Path("bench/mldsa/negative")
LEVELS = {44: (21216, 2420, 80, 78), 65: (38112, 3309, 55, 196), 87: (67680, 4627, 75, 120)}
CALLER = "0x" + "1" * 40
HELPER = "0x" + "2" * 40
FIPS = "verify(bytes,bytes,bytes,bytes)"
WALLET = "verify(bytes,bytes32,bytes)"


@lru_cache(None)
def selector(name):
    return keccak(text=name)[:4]


def payload(name, *values):
    return selector(name) + encode(name.split("(")[1][:-1].split(","), values)


def check(machine, address, data, want, tag):
    try:
        actual = machine.message_call(CALLER, address, data, gas=7_000_000, is_static=True)
    except RuntimeError as err:
        if not isinstance(want, str):
            raise AssertionError((tag, str(err)[:160])) from err
        match = re.fullmatch(r"Revert \{ gas_used: \d+, output: 0x([a-f0-9]*) \}", str(err))
        assert match and match[1] == selector(want).hex(), (tag, want, str(err)[:160])
    else:
        assert actual == want, (tag, "unexpected return data", actual[:32].hex())


def deploy(machine, work, name, args=b""):
    code = bytes.fromhex((work / (name + ".bin")).read_text()) + args
    assert 0 < len(code) <= 49152, (name, len(code))
    return machine.deploy(CALLER, code, gas=16_000_000)


def compare_challenges(machine, work):
    target = deploy(machine, work, "CompareChallenge")
    count = 0

    def compare(a, b):
        nonlocal count
        expected = a == b and len(a) in (48, 64)
        check(machine, target, payload("compare(bytes,bytes)", a, b), int(expected).to_bytes(32, "big"),
              ("long challenge", len(a), len(b), count))
        count += 1

    lengths = [0, 1, 31, 32, 33, 47, 48, 49, 63, 64, 65, 96]
    for i in lengths:
        for j in lengths:
            compare(bytes(i), bytes(j))
    for n in (48, 64):
        data = bytes(range(n))
        compare(data, data)
        for i in range(8 * n):
            changed = bytearray(data)
            changed[i // 8] ^= 1 << (i % 8)
            compare(data, bytes(changed))
    return count


def check_hint(machine, target, raw, k, omega, counts, tag):
    # Independent row decoding on exactly omega index bytes and k row ends.
    # Require set bits at every indicated coefficient, including 0 and 255.
    assert len(raw) == omega + k
    lo = 0
    masks = []
    for hi in raw[omega:]:
        line = raw[lo:hi]
        if not lo <= hi <= omega or any(a >= b for a, b in zip(line, line[1:])):
            break
        masks.append(sum(1 << x for x in line))
        lo = hi
    valid = len(masks) == k and not any(raw[lo:omega])
    data = payload("hints(bytes)", raw)
    # Check that bytes following the hint do not affect its decision.
    actual = machine.message_call(CALLER, target, data[:68+len(raw)] + b"\xff" * 64,
                                  gas=1_000_000, is_static=True)
    assert len(actual) == 32 * (k + 1), tag
    assert actual[:32] == int(valid).to_bytes(32, "big"), tag
    if valid:
        assert actual[32:] == b"".join(m.to_bytes(32, "big") for m in masks), tag
    counts["mask-valid" if valid else "mask-invalid"] += 1
    return valid


def hint_cases(machine, target, k, omega, counts):
    def one(idx, ends):
        raw = bytes(idx).ljust(omega, b"\0") + bytes(ends)
        check_hint(machine, target, raw, k, omega, counts, (idx, ends))

    for row in range(k):
        for weight in range(omega + 1):
            # Put all nonzeros into precisely this row.
            indices = list(range(weight))
            if weight:
                indices[-1] = 255
            ends = [0] * row + [weight] * (k - row)
            one(indices, ends)
            if weight >= 2:
                indices[-1] = indices[-2]
                one(indices, ends)
            if weight < omega:
                one(indices + [1], ends)
        # Alter each row counter to every possible byte and enforce ordering.
        for value in range(256):
            ends = [1] * k
            ends[row] = value
            one([0], ends)
        for i in range(256):
            one([i], [0] * row + [1] * (k - row))


def check_key_errors(machine, target, key, msg, sig, counts):
    assert len(msg) == 32
    n = (len(key) - 96) // 1056
    args = [(FIPS, (msg, sig, b"")), (WALLET, (msg, sig))]
    for size in (0, 1, len(key) - 1, len(key) + 1, len(key) + 32):
        wrong = key[:size].ljust(size, b"\x00")
        check(machine, target, payload("setKey(bytes)", wrong), "BadKeyLength()", ("key-length", size))
        counts["setKey-revert"] += 1
        for name, tail in args:
            check(machine, target, payload(name, wrong, *tail), "BadPubKeyBlob()", ("verify-length", size))
            counts["shape-revert"] += 1

    # setKey only checks length. Both verify overloads inspect all 32 bytes
    # of each polynomial header and the final tr header.
    for index in range(n + 1):
        for j in range(32):
            changed = bytearray(key)
            changed[1056 * index + j] ^= 1 << (j % 8)
            for name, tail in args:
                check(machine, target, payload(name, bytes(changed), *tail), "BadPubKeyBlob()",
                      ("verify-shape", index, j, name))
                counts["shape-revert"] += 1
        check(machine, target, payload("setKey(bytes)", bytes(changed)), encode(["bytes"], [bytes(changed)]),
              ("setKey-shape", index))
        counts["setKey-shape-roundtrip"] += 1


def exercise(level, work):
    keylen, siglen, omega, beta = LEVELS[level]
    k = level // 10
    machine = pyrevm.EVM(spec_id="CANCUN")
    packed = level == 65 and os.getenv("MLDSA65_PACKED") == "1"
    fixture = "test/f1600_65.hex" if packed else "test/f1600_170.hex"
    helper_code = bytes.fromhex((ROOT / fixture).read_text())
    machine.insert_account_info(HELPER, pyrevm.AccountInfo(code=helper_code))
    verifier = deploy(machine, work, "ZKNOX_dilithium" + ("" if level == 44 else str(level)),
                      encode(["address"], [HELPER]))
    components = deploy(machine, work, f"Components{level}")
    check(machine, verifier, selector("f1600Helper()"), encode(["address"], [HELPER]), "helper")
    counts = Counter()
    tags = Counter()
    contexts, residues, lengths = set(), set(), set()
    hint_cases(machine, components, k, omega, counts)
    with (work / f"cases{level}.jsonl").open() as stream:
        metadata = json.loads(next(stream))
        assert metadata["version"] == "0.5.4" and metadata["level"] == level
        keys = [bytes.fromhex(blob) for blob in metadata["blobs"]]
        assert len(set(keys)) == 5
        for key in keys:
            assert len(key) == keylen
            check(machine, verifier, payload("setKey(bytes)", key), encode(["bytes"], [key]), "setKey")
            counts["setKey-valid"] += 1

        for line in stream:
            case = json.loads(line)
            tag, verdict = case["tag"], case["verdict"]
            category = tag.split("/")[0]
            tags[category] += 1
            if "delta" not in case:
                base = case
            row = {**base, **case.get("delta", {})}
            msg, ctx, sig = (bytes.fromhex(row[x]) for x in ("msg", "ctx", "sig"))
            key = keys[row["key"]]
            if "patch" in row:
                start, content = row["patch"]
                part = bytes.fromhex(content)
                sig = sig[:start] + part + sig[start + len(part):]

            if verdict == "context-error":
                assert len(ctx) > 255 and len(sig) == siglen
                want = "ContextTooLong()"
                counts["context-revert"] += 1
            elif len(sig) != siglen:
                assert category == "signature-length" and verdict is False
                want = "InvalidSignatureLength()"
                counts["length-revert"] += 1
            else:
                assert isinstance(verdict, bool) and len(ctx) <= 255
                want = int(verdict).to_bytes(32, "big")
                counts["fips-accept" if verdict else "fips-reject"] += 1
                if verdict:
                    contexts.add(len(ctx))
                    lengths.add(66 + len(ctx) + len(msg))
                    residues.add((66 + len(ctx) + len(msg)) % 136)
            check(machine, verifier, payload(FIPS, key, msg, sig, ctx), want, tag)
            if len(msg) == 32 and not ctx:
                magic = selector(WALLET) if verdict else b"\xff" * 4
                check(machine, verifier, payload(WALLET, key, msg, sig), magic + bytes(28), tag)
                counts["wallet-accept" if verdict else "wallet-reject"] += 1

            if category in ("hint-wire", "byte-hint", "norm") or verdict is True:
                valid = check_hint(machine, components, sig[-(omega+k):], k, omega, counts, tag)
                if category == "norm":
                    z = int(tag.split("/")[-1])
                    valid = valid and abs(z) < ((1 << (17 if level == 44 else 19)) - beta)
                    counts["norm-inside" if valid else "norm-outside"] += 1
                if verdict is True:
                    assert valid
                check(machine, components, payload("first(bytes)", sig), int(valid).to_bytes(32, "big"), tag)
                counts["stage-accept" if valid else "stage-reject"] += 1
            if tag == "wallet/anchor":
                check_key_errors(machine, verifier, key, msg, sig, counts)

    assert contexts == set(range(256)) and residues == set(range(136))
    assert {799, 800, 801} <= lengths
    assert sum(tags[x] for x in ["byte-hint", "byte-response", "byte-commitment"]) == siglen
    assert tags["wallet"] == 1 and tags["context"] == 256
    assert tags["wallet-digest"] == tags["wallet-other-key"] == tags["wallet-other-digest"] == 100
    assert counts["wallet-accept"] == 103 and counts["fips-accept"] == 645
    assert counts["norm-inside"] and counts["norm-outside"]
    return dict(level=level, contexts=len(contexts), rate_residues=len(residues),
                noble_cases=sum(tags.values()), categories=dict(tags), checks=dict(counts),
                input_sha256=sha256((work / f"cases{level}.jsonl").read_bytes()).hexdigest())


def make_vectors(level, work):
    with (work / f"cases{level}.jsonl").open("wb") as stream:
        run(["node", str(HERE / "cases.mjs"), str(level)], stdout=stream, cwd=ROOT, check=True)


def compile_all(work):
    version = check_output(["solc", "--version"], text=True)
    assert "Version: 0.8.30+" in version
    run(["solc", "--via-ir", "--optimize", "--optimize-runs", "1000000", "--evm-version", "osaka",
         "--bin", "-o", str(work), "InterfaceVerifier/=lib/InterfaceVerifier/src/",
         "forge-std/=lib/forge-std/src/", "sstore2/=lib/sstore2/contracts/",
         "src/ZKNOX_dilithium.sol", "src/ZKNOX_dilithium65.sol", "src/ZKNOX_dilithium87.sol",
         str(HERE / "Components.sol")], cwd=ROOT, stdout=-1, check=True)


def main():
    with TemporaryDirectory() as temp, ProcessPoolExecutor(max_workers=3) as pool:
        work = Path(temp)
        jobs = {p: pool.submit(make_vectors, p, work) for p in LEVELS}
        compile_all(work)
        challenge_checks = compare_challenges(pyrevm.EVM(spec_id="CANCUN"), work)
        results = []
        for p in LEVELS:
            jobs[p].result()
            results.append(pool.submit(exercise, p, work))
        levels = [future.result() for future in results]
    print(json.dumps({"noble": "0.5.4", "long_challenge_checks": challenge_checks,
                      "levels": levels}, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
