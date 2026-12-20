#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Cross-check each Lean bytecode object and phase map with its deployed kernel.

Run from the repository root. Supply --compiled DIR to also deploy the three
release verifier creation images and read their child contracts from the EVM.
"""
import argparse
from pathlib import Path
import random
import re
import sys
from eth_utils import keccak
import pyrevm

sys.path.insert(0, str(Path("bench/mldsa").resolve()))
from matrix_compare import generated
from warm65 import contracts


def instructions(code):
    pos = 0
    while pos < len(code):
        op = code[pos]
        size = op - 0x5f if 0x60 <= op <= 0x7f else 0
        assert pos + 1 + size <= len(code)
        yield pos, op
        pos += 1 + size
    assert pos == len(code)


def run(level, compiled=None):
    if not __debug__:
        raise RuntimeError("Run with Python assertions enabled")
    gen = Path("verity/generated")
    code = bytes.fromhex((gen/f"matrix{level}.hex").read_text())
    inverse, phase = map(int,(gen/f"matrix{level}.map").read_text().split())
    assert code == generated(level)
    src = Path(f"src/ZKNOX_matrix{level}.sol").read_text()
    assert len(code) == int(re.search(rf"MATRIX{level}_SIZE\s*=\s*(\d+);", src)[1]) <= 24576
    digest = keccak(code).hex()
    assert digest == re.search(rf"MATRIX{level}_HASH\s*=\s*0x([a-f0-9]{{64}});", src)[1]
    assert phase == int(re.search(rf"MATRIX{level}_PHASE_END\s*=\s*(\d+);", src)[1])
    # The 44 suffix is generated in the same pass as the body. The other
    # levels also have a standalone object for the post-bias phase code.
    suffix = gen / ("phase.hex" if level == 65 else f"phase{level}.hex")
    if level != 44 or suffix.exists():
        assert code[phase:] == bytes.fromhex(suffix.read_text())
    program = dict(instructions(code))
    assert 0 < inverse < phase and inverse in program and phase in program
    stores = [pc for pc, op in program.items() if op == 0x52 and pc < inverse]
    assert len(stores) == 256
    assert all(op not in (0x51, 0x56, 0x57, 0xf3) for pc, op in program.items() if pc < inverse)
    slots = level % 10 + 1
    assert sum(op == 0x35 for pc, op in program.items() if pc < inverse) == 256 * slots
    # The 87 inverse retains two intermediate words on the stack. The
    # two smaller inverses keep two complete blocks of eight words live.
    transfers = 128 - (2 if level == 87 else 16)
    assert sum(op == 0x51 for pc, op in program.items() if inverse <= pc < phase) == transfers
    assert sum(op == 0x52 for pc, op in program.items() if inverse <= pc < phase) == transfers
    print(f"ML-DSA-{level} Lean output matches matrix image and phase boundaries", len(code), "bytes", digest)
    print("First 256 stores end at", stores[-1]+1, "inverse at", inverse, "phase tail at", phase)
    if compiled:
        accounts = contracts(Path(compiled), level)
        assert sum(image == code for image in accounts.values()) == 1
        print("Deployed matrix exactly matches the complete Lean object")
    vm = pyrevm.EVM(spec_id="CANCUN")
    target, caller = "0x" + "31"*20, "0x" + "51"*20
    vm.insert_account_info(target, pyrevm.AccountInfo(code=code))
    rng = random.Random(190000 + level)
    size = slots * (3080 + 1056)
    costs = set()
    for i in range(18):
        raw = bytes([255*i])*size if i < 2 else rng.randbytes(size)
        result = vm.message_call(caller, target, raw, gas=5000000, is_static=True)
        assert len(result) == (192 if level == 44 else 128)
        costs.add(vm.result.gas_used - 21000 - 16*size + 12*raw.count(0))
    assert len(costs) == 1
    print("18 EVM rows of", size, "bytes all consumed", costs.pop(), "gas per row")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiled", type=Path, help="directory with compiled release creation images")
    parser.add_argument("--level", type=int, choices=[44,65,87])
    args = parser.parse_args()
    for n in ([args.level] if args.level else [44,65,87]):
        run(n,args.compiled)
