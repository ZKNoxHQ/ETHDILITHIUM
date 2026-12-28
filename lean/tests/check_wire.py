# SPDX-License-Identifier: MIT
"""The deployed wire front end against its Lean model, on the same wire keys.

Run from formal/ after `lake build nist`:  python3 tests/check_wire.py [FILE]
Requires solc 0.8.30, pyrevm 0.3.7, eth-abi and eth-utils. With FILE, the lines given
to the Lean model are also written there.

The bytecode of src/ZKNOX_mldsa_wire.sol and of the three verifiers runs in
revm. Each wire key is given to expandKey of the contract, and the answer
(the expanded key, or the revert BadWireKey) is given with the key to the
Lean model MLDSA.Wire.expand, which must return the same bytes or refuse the
key. The keys are the committed vectors of test/KAT/wire, honest encodings of
the keys of test/KAT/oracle under seeded random transports, and malformed keys
derived from them. verify of the contract is replayed in the same way on the
32-byte signatures of test/KAT/oracle.
"""
from pathlib import Path
from tempfile import TemporaryDirectory
import json
import os
import random
import re
import subprocess
import sys

if not __debug__:
    raise RuntimeError("Run without -O")
ROOT = Path(__file__).resolve().parents[2]
os.chdir(ROOT / "formal")
sys.path.insert(0, str(ROOT / "bench/mldsa/negative"))
sys.path.insert(0, str(ROOT / "bench/mldsa/tx"))
import run as evm
import wire
from eth_abi import decode, encode
from eth_utils import keccak

BAD_KEY = keccak(text="BadWireKey()")[:4]
EXPAND = "expandKey(bytes)"
BLOCKS = 8  # SHAKE128 blocks of the Lean stream: a polynomial is complete well before


def hexd(s):
    return s.removeprefix("0x").lower()


def call(machine, target, data):
    """Return data of a static call, or None for the revert BadWireKey()."""
    try:
        return bytes(machine.message_call(evm.CALLER, target, data, gas=60_000_000, is_static=True))
    except RuntimeError as err:
        match = re.fullmatch(r"Revert \{ gas_used: \d+, output: 0x([a-f0-9]*) \}", str(err))
        assert match and bytes.fromhex(match[1]) == BAD_KEY, str(err)[:200]
        return None


def field(v, lo, bits):
    return (v >> lo) & ((1 << bits) - 1)


def signatures(oracle):
    """The 32-byte variants of the oracle file: (message, signature, accepted)."""
    size = oracle["sigLen"]
    raw = bytes.fromhex(hexd(oracle["sigs"]))
    for value in oracle["variants"]:
        v = int(value, 16) if isinstance(value, str) else value
        if field(v, 104, 8) != 1:
            continue
        i = field(v, 0, 16)
        sig = bytearray(raw[i * size:(i + 1) * size])
        msg = bytearray.fromhex(hexd(oracle["msgs"][i]))
        for off in (16, 40):
            if field(v, off, 16) != 0xFFFF:
                sig[field(v, off, 16)] = field(v, off + 16, 8)
        if field(v, 64, 16) != 0xFFFF:
            msg[field(v, 64, 16)] ^= field(v, 80, 8)
        assert len(msg) == 32
        yield bytes(msg), bytes(sig), field(v, 96, 8) == 1


def transports(level, pk, blob, rnd):
    """Honest wire keys of one public key: (name, key, form of t1, blocks of each polynomial)."""
    n_a = wire.shape(level)[2]

    def one(name, blocks, mode):
        return f"{name}, mode {mode}", wire.encode(level, pk, blob, blocks, mode), mode, blocks

    for mode in (0, wire.FIPS_T1):
        yield one("explicit", {}, mode)
        for b in (1, 2, 3, 4, 5, 6, 255):
            yield one(f"all derived from {b} blocks", {f: b for f in range(n_a)}, mode)
        for share in (0.1, 0.5, 0.9):
            for _ in range(3):
                yield one("random transport", {f: rnd.choice([1, 2, 3, 4, 5, 6, 7, 255])
                                               for f in range(n_a) if rnd.random() < share}, mode)
        for total in (1, n_a, 2 * n_a + 1, 4 * n_a):
            yield one(f"plan of {total} blocks", wire.plan(level, pk, total), mode)


def malformed(level, key, rnd):
    """Keys derived from an honest one. Most are refused; some still decode, to another key."""
    k, l, n_a, m = wire.shape(level)
    yield "empty", b""
    yield "mode only", key[:1]
    yield "one byte short", key[:-1]
    yield "one byte long", key + b"\x00"
    yield "header only", key[:1 + m]
    for cut in (1 + m + 31, 1 + m + 96, len(key) // 2):
        yield f"cut at {cut}", key[:cut]
    for bit in (1, 2, 4, 8, 16, 32):
        yield f"mode bit {bit}", bytes([key[0] ^ bit]) + key[1:]
    for code in (0, 1, 2, 3):
        yield f"level code {code}", bytes([(code << 6) | (key[0] & 0x3F)]) + key[1:]
    mask = int.from_bytes(key[1:1 + m], "big")
    if 8 * m > n_a:
        yield "mask beyond k*l", key[:1] + (mask | (1 << n_a)).to_bytes(m, "big") + key[1 + m:]
        yield "mask top bit", key[:1] + (mask | (1 << (8 * m - 1))).to_bytes(m, "big") + key[1 + m:]
    for f in sorted(rnd.sample(range(n_a), 3)):
        yield f"mask bit {f} flipped", key[:1] + (mask ^ (1 << f)).to_bytes(m, "big") + key[1 + m:]
    for _ in range(12):
        pos = rnd.randrange(1 + m, len(key))
        changed = bytearray(key)
        changed[pos] ^= 1 << rnd.randrange(8)
        yield f"bit flipped at {pos}", bytes(changed)
    for _ in range(4):
        pos = rnd.randrange(1 + m, len(key))
        changed = bytearray(key)
        changed[pos] = 0
        yield f"zero at {pos}", bytes(changed)
    for size in (0, 1, 40, 200, len(key)):
        yield f"{size} random bytes after the mode", key[:1] + rnd.randbytes(size)


def main():
    lines = []
    expanded = refused = verified = accepted = encoded = 0
    with TemporaryDirectory() as temp:
        work = Path(temp)
        evm.compile_all(work)
        subprocess.run(["solc", "--via-ir", "--optimize", "--optimize-runs", "1000000", "--evm-version", "osaka",
                        "--bin", "-o", str(work), "--overwrite", "InterfaceVerifier/=lib/InterfaceVerifier/src/",
                        "forge-std/=lib/forge-std/src/", "sstore2/=lib/sstore2/contracts/",
                        "src/ZKNOX_mldsa_wire.sol"], cwd=ROOT, stdout=subprocess.PIPE, check=True)
        machine = evm.pyrevm.EVM(spec_id="CANCUN")
        helper = bytes.fromhex((ROOT / "test/f1600_170.hex").read_text())
        machine.insert_account_info(evm.HELPER, evm.pyrevm.AccountInfo(code=helper))
        verifiers = [evm.deploy(machine, work, "ZKNOX_dilithium" + suffix, encode(["address"], [evm.HELPER]))
                     for suffix in ("", "65", "87")]
        front = evm.deploy(machine, work, "ZKNOX_mldsa_wire", encode(["address"] * 3, verifiers))

        def expand(name, key):
            nonlocal expanded, refused
            answer = call(machine, front, evm.payload(EXPAND, key))
            if answer is None:
                refused += 1
                lines.append(f"expand:{BLOCKS}:{key.hex()}:revert")
                return None
            blob, = decode(["bytes"], answer)
            expanded += 1
            lines.append(f"expand:{BLOCKS}:{key.hex()}:{blob.hex()}")
            return blob

        for level in (44, 65, 87):
            rnd = random.Random(0x77697265 + level)
            oracle = json.loads((ROOT / f"test/KAT/oracle/e2e{level}.json").read_text())
            pk, blob = (bytes.fromhex(hexd(oracle[k])) for k in ("pk", "blob"))
            honest = list(transports(level, pk, blob, rnd))
            n_a = wire.shape(level)[2]
            for name, key, mode, blocks in honest:
                assert expand(name, key) == blob, (level, name)
                counts = ",".join(str(blocks.get(f, 0)) for f in range(n_a))
                lines.append(f"encode:{BLOCKS}:{level}:{pk.hex()}:{mode}:{counts}:{key.hex()}")
                encoded += 1
            # A changed key can still expand, and to the same key: a larger count of
            # blocks derives the same polynomial. Whatever the contract answers is replayed.
            for name, key, _, _ in honest[::9]:
                for other, bad in malformed(level, key, rnd):
                    expand(other, bad)
            committed = json.loads((ROOT / f"test/KAT/wire/wire{level}.json").read_text())
            for key in committed["wires"]:
                assert keccak(expand("committed", bytes.fromhex(hexd(key)))) == bytes.fromhex(hexd(committed["blobHash"]))
            for group in ("random", "edge"):
                for key, digest in zip(committed[group + "Wires"], committed[group + "Hashes"], strict=True):
                    assert keccak(expand(group, bytes.fromhex(hexd(key)))) == bytes.fromhex(hexd(digest))
            assert expand("zero blocks", bytes.fromhex(hexd(committed["zeroBlocks"]))) is None
            # verify(bytes,bytes32,bytes) on three transports and one refused key
            chosen = [honest[0][1], honest[3][1], honest[-1][1], honest[0][1][:-1]]
            for msg, sig, valid in signatures(oracle):
                for key in chosen:
                    answer = call(machine, front, evm.payload(evm.WALLET, key, msg, sig))
                    if answer is None:
                        word = "revert"
                    else:
                        assert len(answer) == 64 and answer[32:] == keccak(blob)
                        magic = evm.selector(evm.WALLET) if valid else b"\xff" * 4
                        assert answer[:32] == magic + bytes(28), (level, valid)
                        word = str(int(valid))
                        accepted += valid
                    verified += 1
                    lines.append(f"verify:{BLOCKS}:{key.hex()}:{msg.hex()}:{sig.hex()}:{word}")
            print(f"ML-DSA-{level}: {len(lines)} lines so far", flush=True)

    if len(sys.argv) > 1:
        Path(sys.argv[1]).write_text("\n".join(lines) + "\n")
    jobs = max(1, min(6, os.cpu_count() or 1))
    chunks = [lines[i::jobs] for i in range(jobs)]
    procs = [subprocess.Popen([".lake/build/bin/nist"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
             for _ in chunks]
    for proc, chunk in zip(procs, chunks):
        proc.stdin.write("\n".join(chunk) + "\n")
        proc.stdin.close()
    for proc, chunk in zip(procs, chunks):
        out = proc.stdout.read()
        assert proc.wait() == 0 and out.strip() == f"{len(chunk)} lines agree with the Lean models", out
    print(f"OK: {expanded} keys expanded to the same bytes and {refused} keys refused by the contract and by the "
          f"Lean model. {verified} calls of verify with the same answer, {accepted} accepted. "
          f"{encoded} keys of wire.py written identically by the Lean encoder.")


if __name__ == "__main__":
    main()
