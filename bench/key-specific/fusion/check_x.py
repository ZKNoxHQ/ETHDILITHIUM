#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Differential replay of the V20 response, hint and challenge NTT paths.

Run from the repository root with python3 kronecker/check_fusion.py.
No external signatures or network access are required.
"""

import argparse
import hashlib
import json
import re
from pathlib import Path
from random import Random

import pyrevm

from generate import front, join

ROOT = Path(__file__).resolve().parents[1]
Q, G1, BETA = 8380417, 1 << 19, 196
LO, HI = BETA + 1, 2 * G1 - BETA - 1
REJECT = (1).to_bytes(32, "big")
WIDTHS = (16, 31)


def runner(code):
    """Reuse the VM for independent read-only calls."""
    vm = pyrevm.EVM(spec_id="CANCUN")
    target, sender = "0x" + "11" * 20, "0x" + "22" * 20
    vm.insert_account_info(target, pyrevm.AccountInfo(code=code))

    def call(data):
        return vm.message_call(sender, target, data, gas=1_000_000, is_static=True)

    return call


def raw(poly):
    # Four low-to-high 64-bit lanes per big-endian word.
    return b"".join(poly[i ^ 3].to_bytes(8, "big") for i in range(256))


def unpack_split(data):
    """Read the pair layout consumed by the V20 matrix, including its stride."""
    assert len(data) == 3080
    values = []
    for k in range(256):
        n, i = divmod(k, 4)
        start = 48 * n + 24 * (i % 2) + 24 - 8 * (i // 2)
        values.append(int.from_bytes(data[start : start + 8], "big"))
    assert max(values) < Q
    return values


def challenge(rng, index):
    # SampleInBall from 49 accepted indices. Repeated indices exercise
    # replacement, including an index equal to the current tail.
    record = bytearray(rng.randbytes(128))
    c = [0] * 256
    for i in range(49):
        tail = 207 + i
        j = 0 if index == 0 else tail if index == 1 else rng.randrange(tail + 1)
        sign = index if index < 2 else rng.getrandbits(1)
        c[tail] = c[j]
        c[j] = Q - 1 if sign else 1
        # The final four draws use a 32-byte pointer bias in draw.yul.
        offset = i if i < 24 else i + 40
        record[offset] = (j ^ 3) + (4 if i < 45 else 0)
        record[offset + 32] = 8 * sign
    assert sum(bool(v) for v in c) == 49
    return bytes(record), raw(c)


def hints(old, new, rng):
    fixture = json.loads((ROOT / "test/KAT/oracle/hints65.json").read_text())
    frames, ok, digest = (
        bytes.fromhex(fixture[name].removeprefix("0x"))
        for name in ("h", "ok", "digest")
    )
    n = fixture["cases"]
    assert (len(frames), len(ok), len(digest)) == (61 * n, n, 8 * n)
    for i in range(n):
        data = rng.randbytes(32) + frames[i * 61 : (i + 1) * 61]
        ref = old(data)
        assert new(data) == ref, ("hint mismatch", i)
        if ok[i]:
            assert len(ref) == 192
            assert hashlib.sha256(ref).digest()[:8] == digest[8 * i : 8 * i + 8]
        else:
            assert ref == REJECT
    print(f"{n} oracle hints including {ok.count(0)} rejected frames")


def response(old, new, fields, rng):
    bits = sum(f << (20 * k) for k, f in enumerate(fields))
    data = rng.randbytes(4) + bits.to_bytes(640, "little")
    poly = raw([Q + G1 - f for f in fields])
    ref, got = old(data), new(data)
    assert len(ref) == 3080 and ref == old(poly)
    assert len(got) == 2048 and got == new(poly)
    return got, unpack_split(ref)


def main():
    if not __debug__:
        raise SystemExit("Run without -O so assertions are enabled")
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("--count", type=int, default=512)
    count = args.parse_args().count
    assert count >= 2
    source = (ROOT / "src/ZKNOX_fused65.sol").read_text()
    from gen_fused65 import build, link

    legacy = bytes.fromhex(
        re.search(r'FUSED65_CODE\s*=\s*hex"([0-9a-fA-F]+)"', source)[1]
    )
    packed = bytes.fromhex((ROOT / "verity/generated/packed.hex").read_text())
    assert link(packed, bytes.fromhex(build(3, lifted=True))) == legacy
    print("Default forward generator still reproduces V20 byte for byte")
    old = runner(legacy)
    kernel = runner(bytes.fromhex(Path("fast/forward.hex").read_text()))
    tag = bytes.fromhex("face6501")
    new = lambda x: kernel(tag+(bytes(28)+x if len(x) in (128,2048) else x[4:]))
    joins = {w: runner(join(w)) for w in WIDTHS}
    rng = Random(0xF065)
    hints(old, new, rng)
    invalid = [0, 1, BETA - 1, BETA, HI + 1, HI + 2, (1 << 20) - 1]
    limits = [LO, LO + 1, G1 - 1, G1, G1 + 1, HI - 1, HI]
    # Check every position, including fields crossing byte boundaries.
    center = sum(G1 << (20 * i) for i in range(256))
    for k in range(256):
        for f in invalid:
            data = rng.randbytes(4) + (center ^ ((G1 ^ f) << (20 * k))).to_bytes(
                640, "little"
            )
            assert old(data) == new(data) == REJECT, ("invalid z", k, f)
    print(f"{len(invalid)*256} invalid z frames rejected")

    def batch(rows, case):
        draws, refill = challenge(rng, case)
        c_old, c_new = old(draws), new(draws)
        assert len(c_old) == 3080 and c_old == old(refill), (
            "reference challenge",
            case,
        )
        assert len(c_new) == 2048 and c_new == new(refill), ("compact challenge", case)
        compact, expected = zip(*rows, strict=True)
        data = b"".join(compact) + c_new
        assert len(data) == 6 * 2048
        for w, call in joins.items():
            low = 0 if w == 16 else 11
            got = call(data)
            assert len(got) == 11272 and got[:3080] == c_old, (
                "challenge split",
                case,
                w,
            )
            words = (
                sum(x << (low + 49 * (4 - j)) for j, x in enumerate(col))
                for col in zip(*expected, strict=True)
            )
            assert got[3080:] == b"".join(x.to_bytes(32, "big") for x in words), (
                "Z",
                case,
                w,
            )

    # Every boundary coefficient is also checked after joining five responses.
    rows = []
    cases = 0
    for k in range(256):
        for f in limits:
            fields = [G1] * 256
            fields[k] = f
            rows.append(response(old, new, fields, rng))
            if len(rows) == 5:
                batch(rows, cases)
                rows = []
                cases += 1
    if rows:
        batch((rows * 5)[:5], cases)
        cases += 1
    print(f"{len(limits)*256} valid z boundary frames matched the raw path")
    for i in range(count):
        rows = []
        for j in range(5):
            fields = (
                [limits[(i + j) % len(limits)]] * 256
                if i < 2
                else [rng.randint(LO, HI) for _ in range(256)]
            )
            rows.append(response(old, new, fields, rng))
        batch(rows, cases)
        cases += 1
    print(f"{cases} challenge pairs (128-byte draws / 2048-byte raw)")
    print(
        f"{cases*len(joins)} joins checked across {WIDTHS}, including all c and Z bytes"
    )


if __name__ == "__main__":
    main()
