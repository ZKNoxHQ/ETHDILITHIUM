#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Replay the exact terminal block, solc's Yul lowering and a scalar oracle."""
from pathlib import Path
from random import Random
from subprocess import check_output
from tempfile import TemporaryDirectory
import re
import pyrevm

HERE = Path(__file__).resolve().parent
GEN = HERE / "generated"
LIMIT = 1 << 256
BIAS = ((1 << 64) - (1 << 33)) * sum(1 << (64*i) for i in range(4))


def reference(row, hints):
    result = bytearray(128)
    for i in range(64):
        word = int.from_bytes(row[32*i:32*i+32], "big")
        # Carry between 64-bit lanes belongs to the original packed addition.
        adjusted = (word + BIAS) % LIMIT
        for lane in range(4):
            j = 4*i + lane
            cell = (adjusted >> (64*lane+59)) & 31
            toggle = (hints >> j) & 1
            high = (((cell ^ toggle) + 1) >> 1) & 15
            result[j//2] |= high << (4 * (j % 2))
    return bytes(result)


def programs():
    # Preload the same row at offset 24 as the inverse transform would.
    init = bytes.fromhex("6108005f601837")
    code = bytes.fromhex((GEN / "phase.hex").read_text())
    matrix = (HERE.parent / "src/ZKNOX_matrix65.sol").read_text()
    start = int(re.search(r"MATRIX65_PHASE_END\s*=\s*(\d+)", matrix)[1])
    deployed = bytes.fromhex(re.search(r'MATRIX65_CODE\s*=\s*hex"([0-9a-f]+)"', matrix)[1])
    assert deployed[start:] == code
    with TemporaryDirectory() as work:
        source = Path(work) / "tail.yul"
        source.write_text("{ calldatacopy(24,0,2048)\n" + (GEN / "phase.yul").read_text() + "}\n")
        result = check_output(["solc", "--strict-assembly", "--optimize", "--evm-version",
                               "osaka", "--bin", str(source)], text=True)
    return init + code, bytes.fromhex(result.split("Binary representation:")[-1].strip())


def cases():
    rng = Random(650417)
    for bit in range(256):
        row = rng.randbytes(2048)
        yield row, 1 << bit
        yield row, (LIMIT-1) ^ (1 << bit)
    # Check all five-bit cells at each edge, including a carry into the next lane.
    for cell in range(32):
        for delta in (-1, 0, 1):
            v = ((cell << 59) + delta + (1 << 33)) % (1 << 64)
            for h in (0, LIMIT-1):
                yield v.to_bytes(8, "big") * 256, h
    for _ in range(2048):
        yield rng.randbytes(2048), rng.getrandbits(256)


def main():
    vm = pyrevm.EVM(spec_id="CANCUN")
    addresses = ["0x" + "31"*20, "0x" + "32"*20]
    for addr, code in zip(addresses, programs(), strict=True):
        vm.insert_account_info(addr, pyrevm.AccountInfo(code=code))
    for k, (row, hints) in enumerate(cases(), 1):
        biased = b"".join(((int.from_bytes(row[j:j+32], "big") + BIAS) % LIMIT).to_bytes(32, "big")
                          for j in range(0, 2048, 32))
        # Preserve the oracle's carry semantics. The tail receives the
        # transposed lanes after the full-width bias has been added.
        transposed = b"".join(biased[j+off:j+off+8] for j in range(0, 2048, 32)
                              for off in (0, 16, 8, 24))
        data = transposed + bytes(18480-2048) + hints.to_bytes(32, "big")
        want = reference(row, hints)
        for addr in addresses:
            actual = vm.message_call("0x"+"33"*20, addr, data, gas=2_000_000)
            assert actual == want, (k, addr, hints)
    print(f"OK: {k} phase rows, all 128 output bytes agree for the embedded code, solc Yul and scalar oracle")


if __name__ == "__main__":
    main()
