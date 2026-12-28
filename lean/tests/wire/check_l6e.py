# SPDX-License-Identifier: MIT
"""L6e: the NTT of t1 in mode 1 of the pinned wire front end, against the statement of `L6e.nttTurn`.

Usage (from the repository root):
    L0_WIRE_ROOT=<mldsa-verity tree> PATH=<dir of solc 0.8.30>:$PATH \
        <python with pyrevm 0.3.7, eth-abi, eth-utils> tests/wire/check_l6e.py

On mode-1 wire keys (t1 in FIPS 10-bit form) of ML-DSA-44/65/87 (honest keys of the KAT oracle with full and
partial masks, and keys with random t1 and random explicit A):
  * revm: expandKey of the pinned deployment returns the expanded key of the independent expander
    (bench/mldsa/tx/wire.py: hashlib and a schoolbook FIPS 204 NTT);
  * a small interpreter of the pinned runtime (written here) runs the same call; at every turn of the loop
    over t1 (pc 6947 to the loop head 6932) it checks the hypotheses and every conclusion of `nttTurn`:
    the stack 0x140, d, i, w3, w4, cp, 0xb60, w7..w15 (cp, d, i < 2^64, d >= 0x1a60), the table _TW_WIRE
    (`twWords` of L6e/Code.lean) at 0x160; at 6932 the stack with d + 1056, i + 1, cp + 320 and the rest
    unchanged, 32 at d, the words d + 32 + 32 m = 8 slots of 32 bits of Noble's forward NTT of 2^13 t1
    (here an independent iterative NTT in Noble's order and the FIPS one of wire.py), and memory outside
    [0, 64), [0x1260, 0x1a60), [d, d + 1056) unchanged;
  * the polynomial written by turn i is the chunk n_A + i of the expanded key returned by revm;
  * (L6f) setKey of the same key returns the key itself (`setKey{44,65,87}_mode1_model`/`_fips`).
"""
from pathlib import Path
from tempfile import TemporaryDirectory
import json
import os
import random
import re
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

EXPAND = "expandKey(bytes)"
SETKEY = "setKey(bytes)"
Q = 8380417
W = 1 << 256
IMM = [(567, 0), (4660, 0), (457, 1), (4717, 1), (165, 2), (4777, 2), (4846, 3), (4903, 4), (4963, 5)]
BUF, LIM, SMAX = 0x1260, 0x1A60, 1056


def tw_words():
    text = (HERE / "L6e/Code.lean").read_text()
    body = text[text.index("def twWords : List Nat := ["):]
    body = body[:body.index("]")]
    words = [int(x, 16) for x in re.findall(r"0x[0-9a-f]+", body)]
    assert len(words) == 80
    return words


def noble_ntt(v):
    """Noble's forward NTT (the stages of MLDSA.KS fwdStage / transformE false), Cooley-Tukey, natural order."""
    a = [x % Q for x in v]

    def brv8(k):
        return int(format(k, "08b")[::-1], 2)
    for stage in range(8):
        groups, half = 1 << stage, 128 >> stage
        for g in range(groups):
            w = pow(1753, brv8(groups + g), Q)
            for off in range(half):
                i = 2 * half * g + off
                x, y = a[i], a[i + half]
                a[i], a[i + half] = (x + y * w) % Q, (x - y * w) % Q
    return a


def fld(x, i):
    return (x >> (10 * i)) % 1024


def run_interp(code, cd, turns, check_turn):
    """Interpret the runtime on calldata cd until `turns` turns of the t1 loop are done."""
    pc, st, mem = 0, [], bytearray(1 << 18)
    imm_at = {off - 1: int.from_bytes(code[off:off + 32], "big") for off, _ in IMM}
    vals = {0x01: lambda a, b: (a + b) % W, 0x02: lambda a, b: (a * b) % W, 0x03: lambda a, b: (a - b) % W,
            0x04: lambda a, b: a // b if b else 0, 0x06: lambda a, b: a % b if b else 0,
            0x10: lambda a, b: int(a < b), 0x11: lambda a, b: int(a > b), 0x14: lambda a, b: int(a == b),
            0x12: lambda a, b: int((a - W if a >> 255 else a) < (b - W if b >> 255 else b)),
            0x13: lambda a, b: int((a - W if a >> 255 else a) > (b - W if b >> 255 else b)),
            0x16: lambda a, b: a & b, 0x17: lambda a, b: a | b, 0x18: lambda a, b: a ^ b,
            0x1B: lambda a, b: (b << a) % W if a < 256 else 0, 0x1C: lambda a, b: b >> a if a < 256 else 0}

    def cdw(a):
        return int.from_bytes(bytes(cd[a + i] if a + i < len(cd) else 0 for i in range(32)), "big")
    pending, done = None, 0
    while done < turns:
        if pc == 6947:
            assert pending is None
            pending = (list(st), bytes(mem))
        elif pc == 6932 and pending is not None:
            check_turn(cd, pending, (list(st), bytes(mem)))
            pending, done = None, done + 1
            continue_after = done < turns
            if not continue_after:
                break
        if pc in imm_at:
            st.append(imm_at[pc])
            pc += 33
            continue
        o = code[pc]
        if 0x60 <= o <= 0x7F:
            n = o - 0x5F
            st.append(int.from_bytes(code[pc + 1:pc + 1 + n], "big"))
            pc += 1 + n
            continue
        if o == 0x5F:
            st.append(0)
        elif 0x80 <= o <= 0x8F:
            st.append(st[-(o - 0x7F)])
        elif 0x90 <= o <= 0x9F:
            k = o - 0x8F
            st[-1], st[-1 - k] = st[-1 - k], st[-1]
        elif o in vals:
            a, b = st.pop(), st.pop()
            st.append(vals[o](a, b))
        elif o == 0x09:
            a, b, n = st.pop(), st.pop(), st.pop()
            st.append((a * b) % n if n else 0)
        elif o == 0x15:
            st.append(int(st.pop() == 0))
        elif o == 0x19:
            st.append(W - 1 - st.pop())
        elif o == 0x1A:
            i, x = st.pop(), st.pop()
            st.append((x >> (8 * (31 - i))) & 255 if i < 32 else 0)
        elif o == 0x34:
            st.append(0)
        elif o == 0x35:
            st.append(cdw(st.pop()))
        elif o == 0x36:
            st.append(len(cd))
        elif o == 0x37:
            d, off, n = st.pop(), st.pop(), st.pop()
            for i in range(n):
                mem[d + i] = cd[off + i] if off + i < len(cd) else 0
        elif o == 0x39:
            d, off, n = st.pop(), st.pop(), st.pop()
            for i in range(n):
                mem[d + i] = code[off + i] if off + i < len(code) else 0
        elif o == 0x3D:
            st.append(0)
        elif o == 0x5A:
            st.append(1 << 40)
        elif o == 0x50:
            st.pop()
        elif o == 0x51:
            a = st.pop()
            st.append(int.from_bytes(mem[a:a + 32], "big"))
        elif o == 0x52:
            a, v = st.pop(), st.pop()
            mem[a:a + 32] = v.to_bytes(32, "big")
        elif o == 0x5B:
            pass
        elif o == 0x56:
            pc = st.pop()
            continue
        elif o == 0x57:
            d, c = st.pop(), st.pop()
            if c:
                pc = d
                continue
        elif o == 0x5E:
            d, s_, n = st.pop(), st.pop(), st.pop()
            mem[d:d + n] = bytes(mem[s_:s_ + n])
        else:
            print(f"unmodelled opcode {o:#x} at {pc}")
            return False  # an instruction this interpreter does not model (e.g. a call) before the t1 turns
        pc += 1
    return True


def make_checker(tw, outputs):
    def check_turn(cd, before, after):
        st0, mem0 = before
        st1, mem1 = after
        top = st0[::-1]
        assert len(top) >= 16
        c140, d, i, w3, w4, cp, cb60 = top[:7]
        assert c140 == 0x140 and cb60 == 0xB60
        assert cp < 2 ** 64 and d < 2 ** 64 and i < 2 ** 64 and d >= LIM
        for j in range(80):
            assert int.from_bytes(mem0[0x160 + 32 * j:0x180 + 32 * j], "big") == tw[j]
        want = [0x140, d + 1056, i + 1, w3, w4, cp + 320, 0xB60] + top[7:]
        assert st1[::-1] == want
        assert int.from_bytes(mem1[d:d + 32], "big") == 32
        t1 = []
        for k in range(256):
            grp = int.from_bytes(bytes(cd[cp + 5 * (k // 4) + b] if cp + 5 * (k // 4) + b < len(cd) else 0
                                       for b in range(5)), "big")
            t1.append(8192 * fld(grp, k % 4))
        out = noble_ntt(t1)
        assert out == wire.ntt([c % Q for c in t1])
        for m in range(32):
            word = sum(out[8 * m + j] << (32 * j) for j in range(8))
            assert int.from_bytes(mem1[d + 32 + 32 * m:d + 64 + 32 * m], "big") == word
        for y in range(len(mem0)):
            if not (y < 64 or BUF <= y < LIM or d <= y < d + SMAX):
                assert mem0[y] == mem1[y], (y, hex(d))
        outputs.append(bytes(mem1[d:d + SMAX]))
    return check_turn


def random_key(level, rnd):
    k, l, n_a, m = wire.shape(level)
    return (bytes([(wire.LEVEL_CODE[level] << 6) | wire.FIPS_T1]) + ((1 << n_a) - 1).to_bytes(m, "big")
            + bytes(rnd.randrange(256) for _ in range(64 + 320 * k))
            + b"".join(wire.pack([rnd.randrange(Q) for _ in range(256)], 23, 8) for _ in range(n_a)))


def main():
    rnd = random.Random(0x4C3665)
    tw = tw_words()
    pinned_rt = bytes.fromhex((HERE / "tests/wire/ZKNOX_mldsa_wire.bin-runtime").read_text().strip())
    pinned_ctor = bytes.fromhex((HERE / "tests/wire/ZKNOX_mldsa_wire.bin").read_text().strip())
    n_keys = n_turns = 0
    with TemporaryDirectory() as temp:
        work = Path(temp)
        evm.compile_all(work)
        machine = evm.pyrevm.EVM(spec_id="CANCUN")
        helper = bytes.fromhex((WROOT / "test/f1600_170.hex").read_text())
        machine.insert_account_info(evm.HELPER, evm.pyrevm.AccountInfo(code=helper))
        verifiers = [evm.deploy(machine, work, "ZKNOX_dilithium" + s, encode(["address"], [evm.HELPER]))
                     for s in ("", "65", "87")]
        front = machine.deploy(evm.CALLER, pinned_ctor + encode(["address"] * 3, verifiers), gas=16_000_000)
        code = bytes(machine.basic(front).code)[:len(pinned_rt)]
        free = bytearray(code)
        for off, _ in IMM:
            free[off:off + 32] = pinned_rt[off:off + 32]
        assert bytes(free) == pinned_rt
        for level in (44, 65, 87):
            k, l, n_a, m = wire.shape(level)
            oracle = json.loads((WROOT / f"test/KAT/oracle/e2e{level}.json").read_text())
            pk, blob = (bytes.fromhex(oracle[x].removeprefix("0x")) for x in ("pk", "blob"))
            keys = [wire.encode(level, pk, blob, {}, wire.FIPS_T1)]
            keys += [random_key(level, rnd) for _ in range(3)]
            for key in keys:
                data = evm.payload(EXPAND, key)
                ans = machine.message_call(evm.CALLER, front, data, gas=60_000_000, is_static=True)
                got = decode(["bytes"], bytes(ans))[0]
                assert got == wire.expand(level, key), level
                sans = machine.message_call(evm.CALLER, front, evm.payload(SETKEY, key), gas=60_000_000, is_static=True)
                assert decode(["bytes"], bytes(sans))[0] == key, level
                outputs = []
                ok = run_interp(code, data, k, make_checker(tw, outputs))
                assert ok and len(outputs) == k, (level, len(outputs))
                for i in range(k):
                    assert got[(n_a + i) * 1056:(n_a + i + 1) * 1056] == outputs[i]
                n_keys += 1
                n_turns += k
            print(f"ML-DSA-{level}: {n_keys} keys, {n_turns} turns so far", flush=True)
    print(f"OK: {n_keys} mode-1 keys: revm expandKey = independent expander; {n_turns} turns of the t1 loop "
          f"satisfy the hypotheses and conclusions of L6e.nttTurn; each turn's polynomial is the chunk of the "
          f"expanded key returned by revm; setKey returned each key itself.")


if __name__ == "__main__":
    main()
