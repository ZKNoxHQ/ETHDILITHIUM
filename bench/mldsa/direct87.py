#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Cross-check the Lean matrix object, its phase map and the deployed ML-DSA-87 kernel."""
import argparse
from pathlib import Path
import random
import re
from eth_utils import keccak
import pyrevm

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


def run(compiled=None):
    if not __debug__:
        raise RuntimeError("Run with Python assertions enabled")
    gen = Path("verity/generated")
    code = bytes.fromhex((gen/"matrix87.hex").read_text())
    inverse, phase = map(int,(gen/"matrix87.map").read_text().split())
    assert code == generated(87)
    src = Path("src/ZKNOX_matrix87.sol").read_text()
    assert len(code) == int(re.search(r"MATRIX87_SIZE\s*=\s*(\d+);", src)[1]) <= 24576
    digest = keccak(code).hex()
    assert digest == re.search(r"MATRIX87_HASH\s*=\s*0x([a-f0-9]{64});", src)[1]
    assert phase == int(re.search(r"MATRIX87_PHASE_END\s*=\s*(\d+);", src)[1])
    assert code[phase:] == bytes.fromhex((gen/"phase87.hex").read_text())
    program = dict(instructions(code))
    assert 0 < inverse < phase and inverse in program and phase in program
    stores = [pc for pc, op in program.items() if op == 0x52 and pc < inverse]
    assert len(stores) == 256
    assert all(op not in (0x51, 0x56, 0x57, 0xf3) for pc, op in program.items() if pc < inverse)
    assert sum(op == 0x35 for pc, op in program.items() if pc < inverse) == 2048
    # Three of the 64 intermediate words are carried directly on the stack.
    assert sum(op == 0x51 for pc, op in program.items() if inverse <= pc < phase) == 125
    assert sum(op == 0x52 for pc, op in program.items() if inverse <= pc < phase) == 125
    print("ML-DSA-87 Lean output matches matrix image and phase suffix", len(code), "bytes", digest)
    print("First 256 stores end at", stores[-1]+1, "inverse blocks at", inverse, "phase tail at", phase)
    if compiled:
        accounts = contracts(Path(compiled), 87)
        assert sum(image == code for image in accounts.values()) == 1
        print("Deployed matrix exactly matches the complete Lean object")
    vm = pyrevm.EVM(spec_id="CANCUN")
    target, caller = "0x" + "31"*20, "0x" + "51"*20
    vm.insert_account_info(target, pyrevm.AccountInfo(code=code))
    rng = random.Random(190087)
    size = 8*(3080+1056)
    costs = set()
    for i in range(18):
        raw = bytes([255*i])*size if i < 2 else rng.randbytes(size)
        result = vm.message_call(caller, target, raw, gas=5000000, is_static=True)
        assert len(result) == 128
        costs.add(vm.result.gas_used - 21000 - 16*size + 12*raw.count(0))
    assert len(costs) == 1
    print("18 EVM rows of 33088 bytes all consumed", costs.pop(), "gas per row")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiled", type=Path, help="directory with compiled release creation images")
    run(parser.parse_args().compiled)
