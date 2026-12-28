# SPDX-License-Identifier: MIT
"""L6d: the pinned wire front end in revm, on the cases of the L6d theorems, against the Lean model.

Usage (from the repository root, after `lake build nist`):
    L0_WIRE_ROOT=<nist-lean / mldsa-verity tree> PATH=<dir of solc 0.8.30>:$PATH \
        <python with pyrevm 0.3.7, eth-abi, eth-utils> tests/wire/check_l6d.py

What it checks, on the bytes of tests/wire/ZKNOX_mldsa_wire.bin (the creation code pinned by L6, whose
runtime the proofs are about):
  * WireCode: the deployed runtime is tests/wire/ZKNOX_mldsa_wire.bin-runtime outside the nine immutable
    operands, which hold the three verifiers and their helpers (the hypothesis `WireCode` of every theorem).
  * hperm: each helper answers Keccak-f[1600] of the 800-byte encoded state (`encState`), on random states,
    computed here independently (checked against hashlib's SHA3-256 / SHAKE128 sponges).
  * setKey (setKey{44,65,87}_model / _fips): on every honest mode-0 wire key (explicit, partial and empty
    masks, random transports and plans) setKey returns exactly abiBytes(wire) = 32 ++ len ++ wire ++ 0-pad;
    on malformed keys it reverts BadWireKey() exactly when expandKey does.
  * verify (wire_frontend{44,65,87}_nistD / nistP / soundD): on the same keys, verify returns
    (magic | 0xffffffff, keccak256(expanded key)) with the verdict of the oracle, and the expanded key is
    the one of the Lean model (replayed with the `nist` program: expand/verify lines).
  * mode 1 (t1 in FIPS 10-bit form, NTT on chain): expandKey against the Lean model (no theorem yet).
"""
from pathlib import Path
from tempfile import TemporaryDirectory
import hashlib
import json
import os
import random
import re
import subprocess
import sys

if not __debug__:
    raise RuntimeError("Run without -O")
HERE = Path(__file__).resolve().parents[2]
WROOT = Path(os.environ.get("L0_WIRE_ROOT", "/home/user/l0/evm/repo")).resolve()
sys.path.insert(0, str(WROOT / "bench/mldsa/negative"))
sys.path.insert(0, str(WROOT / "bench/mldsa/tx"))
os.chdir(WROOT)
import run as evm  # noqa: E402
import wire  # noqa: E402
from eth_abi import decode, encode  # noqa: E402
from eth_utils import keccak  # noqa: E402

BAD_KEY = keccak(text="BadWireKey()")[:4]
SETKEY = "setKey(bytes)"
EXPAND = "expandKey(bytes)"
BLOCKS = 8
NMIN = {44: 3043, 65: 4517, 87: 5992}
# operand offsets of the immutables in the runtime (tests/wire/SOURCE): v44, v44, v65, v65, v87, v87, h44, h65, h87
IMM = [(567, 0), (4660, 0), (457, 1), (4717, 1), (165, 2), (4777, 2), (4846, 3), (4903, 4), (4963, 5)]

# ---------------------------------------------------------------- Keccak-f[1600]
RC = [0x0000000000000001, 0x0000000000008082, 0x800000000000808A, 0x8000000080008000, 0x000000000000808B,
      0x0000000080000001, 0x8000000080008081, 0x8000000000008009, 0x000000000000008A, 0x0000000000000088,
      0x0000000080008009, 0x000000008000000A, 0x000000008000808B, 0x800000000000008B, 0x8000000000008089,
      0x8000000000008003, 0x8000000000008002, 0x8000000000000080, 0x000000000000800A, 0x800000008000000A,
      0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008]
ROT = [[0, 36, 3, 41, 18], [1, 44, 10, 45, 2], [62, 6, 43, 15, 61], [28, 55, 25, 21, 56], [27, 20, 39, 8, 14]]
M64 = (1 << 64) - 1


def rol(v, r):
    return ((v << r) | (v >> (64 - r))) & M64 if r else v


def keccak_f(a):
    """Keccak-f[1600] on 25 lanes, lane x + 5 y."""
    a = list(a)
    for rc in RC:
        c = [a[x] ^ a[x + 5] ^ a[x + 10] ^ a[x + 15] ^ a[x + 20] for x in range(5)]
        d = [c[(x - 1) % 5] ^ rol(c[(x + 1) % 5], 1) for x in range(5)]
        a = [a[i] ^ d[i % 5] for i in range(25)]
        b = [0] * 25
        for x in range(5):
            for y in range(5):
                b[y + 5 * ((2 * x + 3 * y) % 5)] = rol(a[x + 5 * y], ROT[x][y])
        a = [b[i] ^ (~b[(i % 5 + 1) % 5 + 5 * (i // 5)] & b[(i % 5 + 2) % 5 + 5 * (i // 5)]) for i in range(25)]
        a[0] ^= rc
    return a


def sponge(data, rate, suffix, out):
    data = bytearray(data) + bytes([suffix])
    while len(data) % rate:
        data.append(0)
    data[-1] |= 0x80
    s = [0] * 25
    for off in range(0, len(data), rate):
        for i in range(rate // 8):
            s[i] ^= int.from_bytes(data[off + 8 * i:off + 8 * i + 8], "little")
        s = keccak_f(s)
    res = b""
    while len(res) < out:
        res += b"".join(v.to_bytes(8, "little") for v in s[:rate // 8])
        s = keccak_f(s)
    return res[:out]


def enc_state(s):
    return b"".join(v.to_bytes(32, "big") for v in s)


def abi_bytes(b):
    n = len(b)
    return (32).to_bytes(32, "big") + n.to_bytes(32, "big") + b + bytes(-n % 32)


def call(machine, target, data):
    try:
        return bytes(machine.message_call(evm.CALLER, target, data, gas=60_000_000, is_static=True))
    except RuntimeError as err:
        match = re.fullmatch(r"Revert \{ gas_used: \d+, output: 0x([a-f0-9]*) \}", str(err))
        assert match and bytes.fromhex(match[1]) == BAD_KEY, str(err)[:200]
        return None


def main():
    for msg in (b"", b"abc", bytes(range(200))):
        assert sponge(msg, 136, 6, 32) == hashlib.sha3_256(msg).digest()
        assert sponge(msg, 168, 0x1F, 300) == hashlib.shake_128(msg).digest(300)
    rnd = random.Random(0x4C3664)
    lines = []
    n_set = n_set_rej = n_ver = n_acc = n_mode1 = n_perm = 0
    pinned_rt = bytes.fromhex((HERE / "tests/wire/ZKNOX_mldsa_wire.bin-runtime").read_text().strip())
    pinned_ctor = bytes.fromhex((HERE / "tests/wire/ZKNOX_mldsa_wire.bin").read_text().strip())
    with TemporaryDirectory() as temp:
        work = Path(temp)
        evm.compile_all(work)
        machine = evm.pyrevm.EVM(spec_id="CANCUN")
        helper = bytes.fromhex((WROOT / "test/f1600_170.hex").read_text())
        machine.insert_account_info(evm.HELPER, evm.pyrevm.AccountInfo(code=helper))
        verifiers = [evm.deploy(machine, work, "ZKNOX_dilithium" + s, encode(["address"], [evm.HELPER]))
                     for s in ("", "65", "87")]
        front = machine.deploy(evm.CALLER, pinned_ctor + encode(["address"] * 3, verifiers), gas=16_000_000)
        # WireCode
        code = bytes(machine.basic(front).code)
        # revm keeps legacy code padded with zero bytes (STOP) after its end
        assert len(code) >= len(pinned_rt) and not any(code[len(pinned_rt):]), (len(code), len(pinned_rt))
        code = code[:len(pinned_rt)]
        imm = [int(v, 16) for v in verifiers] + [int(evm.HELPER, 16)] * 3
        free = bytearray(code)
        for off, which in IMM:
            assert int.from_bytes(code[off:off + 32], "big") == imm[which], (off, which)
            assert code[off - 1] == 0x7F
            free[off:off + 32] = pinned_rt[off:off + 32]
        assert bytes(free) == pinned_rt
        print("WireCode: deployed runtime = pinned runtime outside the 9 immutable operands", flush=True)
        # hperm
        for _ in range(24):
            s = [rnd.getrandbits(64) for _ in range(25)]
            assert call(machine, evm.HELPER, enc_state(s)) == enc_state(keccak_f(s))
            n_perm += 1
        print(f"hperm: helper = Keccak-f[1600] on {n_perm} random states", flush=True)

        for level in (44, 65, 87):
            k, l, n_a, m = wire.shape(level)
            oracle = json.loads((WROOT / f"test/KAT/oracle/e2e{level}.json").read_text())
            pk, blob = (bytes.fromhex(oracle[x].removeprefix("0x")) for x in ("pk", "blob"))
            keys = [("explicit", wire.encode(level, pk, blob, {}, 0))]
            for b in (1, 2, 3, 5, 255):
                keys.append((f"empty mask, {b} blocks", wire.encode(level, pk, blob, {f: b for f in range(n_a)}, 0)))
            for share in (0.1, 0.5, 0.9):
                for _ in range(3):
                    keys.append(("partial mask", wire.encode(level, pk, blob, {f: rnd.choice([1, 2, 3, 4, 7, 255])
                                 for f in range(n_a) if rnd.random() < share}, 0)))
            for total in (1, n_a, 2 * n_a + 1):
                keys.append((f"plan {total}", wire.encode(level, pk, blob, wire.plan(level, pk, total), 0)))
            sigs = list(evm_sigs(oracle))[:6]
            for name, key in keys:
                assert key[0] == wire.LEVEL_CODE[level] << 6 and NMIN[level] <= len(key) < 2 ** 32
                assert wire.expand(level, key) == blob
                got = call(machine, front, evm.payload(SETKEY, key))
                assert got == abi_bytes(key), (level, name)
                n_set += 1
                ans = call(machine, front, evm.payload(EXPAND, key))
                assert decode(["bytes"], ans)[0] == blob
                lines.append(f"expand:{BLOCKS}:{key.hex()}:{blob.hex()}")
                for msg, sig, valid in sigs:
                    ans = call(machine, front, evm.payload(evm.WALLET, key, msg, sig))
                    assert len(ans) == 64 and ans[32:] == keccak(blob), (level, name)
                    magic = evm.selector(evm.WALLET) if valid else b"\xff" * 4
                    assert ans[:32] == magic + bytes(28), (level, name, valid)
                    lines.append(f"verify:{BLOCKS}:{key.hex()}:{msg.hex()}:{sig.hex()}:{int(valid)}")
                    n_ver += 1
                    n_acc += valid
                # malformed: setKey refuses exactly where expandKey does
                for _ in range(6):
                    bad = bytearray(key)
                    pos = rnd.randrange(len(bad))
                    bad[pos] ^= 1 << rnd.randrange(8)
                    for cand in (bytes(bad), key[:-1], key + b"\x00"):
                        a = call(machine, front, evm.payload(SETKEY, cand))
                        e = call(machine, front, evm.payload(EXPAND, cand))
                        assert (a is None) == (e is None), (level, name)
                        if a is None:
                            n_set_rej += 1
                            lines.append(f"expand:{BLOCKS}:{cand.hex()}:revert")
                        else:
                            assert a == abi_bytes(cand)
                            lines.append(f"expand:{BLOCKS}:{cand.hex()}:{decode(['bytes'], e)[0].hex()}")
            # mode 1: expandKey against the Lean model (task 3, no theorem yet)
            for blocks in ({}, {f: 2 for f in range(n_a)}):
                key = wire.encode(level, pk, blob, blocks, wire.FIPS_T1)
                ans = call(machine, front, evm.payload(EXPAND, key))
                assert decode(["bytes"], ans)[0] == blob
                assert call(machine, front, evm.payload(SETKEY, key)) == abi_bytes(key)
                lines.append(f"expand:{BLOCKS}:{key.hex()}:{blob.hex()}")
                n_mode1 += 1
            print(f"ML-DSA-{level}: {len(lines)} lines so far", flush=True)

    nist = HERE / ".lake/build/bin/nist"
    jobs = 3
    chunks = [lines[i::jobs] for i in range(jobs)]
    procs = [subprocess.Popen([str(nist)], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, cwd=HERE)
             for _ in chunks]
    for proc, chunk in zip(procs, chunks):
        proc.stdin.write("\n".join(chunk) + "\n")
        proc.stdin.close()
    for proc, chunk in zip(procs, chunks):
        out = proc.stdout.read()
        assert proc.wait() == 0 and out.strip() == f"{len(chunk)} lines agree with the Lean models", out
    print(f"OK: WireCode and hperm hold for the pinned deployment; setKey returned abiBytes(wire) on {n_set} "
          f"mode-0 keys and refused {n_set_rej} malformed keys exactly where expandKey does; {n_ver} verify calls "
          f"({n_acc} accepted) with keccak of the model's expanded key; {n_mode1} mode-1 keys expanded as the "
          f"model; {len(lines)} lines agree with the Lean models.")


def evm_sigs(oracle):
    size = oracle["sigLen"]
    raw = bytes.fromhex(oracle["sigs"].removeprefix("0x"))

    def field(v, lo, bits):
        return (v >> lo) & ((1 << bits) - 1)
    for value in oracle["variants"]:
        v = int(value, 16) if isinstance(value, str) else value
        if field(v, 104, 8) != 1:
            continue
        i = field(v, 0, 16)
        sig = bytearray(raw[i * size:(i + 1) * size])
        msg = bytearray.fromhex(oracle["msgs"][i].removeprefix("0x"))
        for off in (16, 40):
            if field(v, off, 16) != 0xFFFF:
                sig[field(v, off, 16)] = field(v, off + 16, 8)
        if field(v, 64, 16) != 0xFFFF:
            msg[field(v, 64, 16)] ^= field(v, 80, 8)
        yield bytes(msg), bytes(sig), field(v, 96, 8) == 1


if __name__ == "__main__":
    main()
