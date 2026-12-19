#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare the packed ML-DSA-44/87 hint parsers with a scalar reference.

The optional argument is an older project directory for paired timing.
The Solidity timings include ABI dispatch and return encoding. The fused
kernel uses raw fixed-size calldata, so its timing is reported separately.
"""
from collections import Counter
from pathlib import Path
import random
import re
from statistics import mean
import subprocess
import sys

from eth_abi import encode
from eth_utils import keccak
import pyrevm


ROOT = Path(__file__).resolve().parents[1]
SENDER = "0x" + "11" * 20
ADDRESS = "0x" + "22" * 20
FUSED = "0x" + "33" * 20
SELECTOR = keccak(text="hint(bytes)")[:4]


def scalar(h, omega):
    start, masks = 0, []
    for end in h[omega:]:
        if not start <= end <= omega or any(h[i] <= h[i - 1] for i in range(start + 1, end)):
            return None
        masks.append(sum(1 << x for x in h[start:end]))
        start = end
    return None if any(h[start:omega]) else masks


def inputs(rows, omega):
    rng = random.Random(4487 + rows)
    # Every width in every position, with both order failures at every pair.
    for pos in range(rows):
        for n in range(omega + 1):
            row = sorted(rng.sample(range(256), n))
            h = bytes(row + [0] * (omega - n + pos) + [n] * (rows - pos))
            yield h
            for i in range(1, n):
                yield h[:i] + h[i - 1:i] + h[i + 1:]
                yield h[:i - 1] + h[i - 1:i + 1][::-1] + h[i + 1:]
            if not pos:
                for i in range(n, omega):
                    yield h[:i] + b"\x80" + h[i + 1:]
        for v in range(256):
            yield bytes(omega + pos) + bytes([v]) + bytes([omega]) * (rows - pos - 1)
    # Two wide rows reuse the same scratch words. Break ordering across
    # the 31-byte split in either row, including when empty rows intervene.
    for first in range(rows - 1):
        for last in range(first + 1, rows):
            ends = [0] * first + [32] * (last - first) + [omega] * (rows - last)
            h = bytes(range(32)) + bytes(range(omega - 32)) + bytes(ends)
            yield h
            for i in (32 - 31, omega - 31):
                yield h[:i] + h[i - 1:i] + h[i + 1:]
    # Mixed short, wide and empty rows. Exercise the boundary between two
    # rows independently of the adjacent bytes consumed by CALLDATALOAD.
    for _ in range(5000):
        ends = sorted(rng.choices(range(omega + 1), k=rows))
        data = bytes(x for a, b in zip([0] + ends, ends) for x in sorted(rng.sample(range(256), b - a)))
        h = data + bytes(omega - ends[-1]) + bytes(ends)
        yield h
        i = rng.randrange(len(h))
        yield h[:i] + bytes([h[i] ^ (1 << rng.randrange(8))]) + h[i + 1:]


def compile_parser(project, rows, omega):
    src = (project / "src/ZKNOX_hint_calldata.sol").read_text()
    src += f"""
contract T {{
    function hint(bytes calldata h) external pure returns(bool ok, uint256[{rows}] memory masks) {{
        uint256 start;
        uint256 dst;
        assembly ("memory-safe") {{
            start := add(h.offset,32)
            dst := masks
        }}
        ok = _parseHintRows(start, dst, {omega});
    }}
}}
"""
    result = subprocess.check_output(
        ["solc", "--via-ir", "--optimize", "--optimize-runs", "1000000",
         "--evm-version", "osaka", "--bin-runtime", "-"],
        text=True, input=src,
    )
    code = bytes.fromhex(result.strip().splitlines()[-1])
    evm = pyrevm.EVM(spec_id="CANCUN")
    evm.insert_account_info(ADDRESS, pyrevm.AccountInfo(code=code))
    return evm, len(code)


def run(evm, h, omega, prefix=b"\xa5" * 32):
    expected = scalar(h, omega)
    raw = prefix + h + b"\x63" * 32
    # A single ABI bytes argument with nonzero bytes before and after the slice.
    payload = SELECTOR + encode(["bytes"], [raw])
    ret = evm.message_call(SENDER, ADDRESS, payload, gas=7_000_000, is_static=True)
    assert ret[:32] == int(expected is not None).to_bytes(32, "big"), h.hex()
    if expected is not None:
        assert ret[32:] == b"".join(z.to_bytes(32, "big") for z in expected), h.hex()
    return expected is not None, evm.result.gas_used - 21000 - 16 * len(payload) + 12 * payload.count(0)


def run_fused(evm, h, omega, prefix=b"\xa5" * 32):
    expected = scalar(h, omega)
    frame = prefix + h
    ret = evm.message_call(SENDER, FUSED, frame, gas=7_000_000, is_static=True)
    want = ((1).to_bytes(32, "big") if expected is None else
            b"".join(z.to_bytes(32, "big") for z in expected))
    assert ret == want, h.hex()
    return expected is not None, evm.result.gas_used - 21000 - 16 * len(frame) + 12 * frame.count(0)


def check(level, rows, omega, kat, siglen, previous):
    evm, size = compile_parser(ROOT, rows, omega)
    source = (ROOT / f"src/ZKNOX_fused{level}.sol").read_text()
    raw = re.search(rf'FUSED{level}_CODE\s*=\s*hex"([a-f0-9]+)"', source)
    evm.insert_account_info(FUSED, pyrevm.AccountInfo(code=bytes.fromhex(raw.group(1))))
    trials = Counter()
    for h in inputs(rows, omega):
        valid, _ = run(evm, h, omega)
        assert run_fused(evm, h, omega)[0] == valid
        trials[valid] += 1
    print(f"ML-DSA-{level}: {sum(trials.values())} Solidity and fused comparisons against scalar, "
          f"{trials[True]} valid, {trials[False]} rejected, harness {size} bytes")
    entries = (ROOT / f"pythonref/assets/PQCsignKAT_Dilithium{kat}.rsp").read_text().splitlines()
    signatures = [bytes.fromhex(line.split(" = ")[1])[:siglen] for line in entries if line.startswith("sm = ")]
    assert len(signatures) == 100
    machines = [("packed", evm, run), ("fused (raw)", evm, run_fused)]
    if previous:
        machines.insert(0, ("previous", compile_parser(previous, rows, omega)[0], run))
    for name, machine, decode in machines:
        costs = []
        for sig in signatures:
            h = sig[-rows - omega:]
            valid, gas = decode(machine, h, omega, sig[-32 - len(h):-len(h)])
            assert valid
            costs.append(gas)
        print(f"  {name}: 100 hint fields, execution gas mean {mean(costs):.2f}, "
              f"min {min(costs)}, max {max(costs)}")


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) > 2:
        raise SystemExit("usage: python verity/check_hints4487.py [previous-project]")
    baseline = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    check(44, 4, 80, 2, 2420, baseline)
    check(87, 8, 75, 5, 4627, baseline)
