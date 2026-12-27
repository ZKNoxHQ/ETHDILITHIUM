#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare the V20 fused kernels and sponge to V19 on arbitrary frames."""

from pathlib import Path
import hashlib
import random
import re
import sys

import pyrevm


class Pair:
    def __init__(self, images):
        self.vm = pyrevm.EVM(spec_id="CANCUN")
        self.caller = "0x" + "50" * 20
        self.targets = ["0x" + x * 20 for x in ("41", "42")]
        for addr, code in zip(self.targets, images, strict=True):
            self.vm.insert_account_info(addr, pyrevm.AccountInfo(code=code))

    def call(self, addr, data):
        result = self.vm.message_call(self.caller, addr, data, gas=50000000, is_static=True)
        return result, self.vm.result.gas_used

    def compare(self, data):
        (old, before), (new, after) = [self.call(addr, data) for addr in self.targets]
        assert old == new and after <= before, (len(data), before, after)
        return new, before - after


def fused(reference):
    rng = random.Random(847635)
    sizes = [0, 32, 93, 115, 116, 127, 128, 129, 582, 644, 2047, 2048, 2049]
    for level in (44, 65, 87):
        def image(root):
            text = (root / f"src/ZKNOX_fused{level}.sol").read_text()
            return bytes.fromhex(re.search(rf'FUSED{level}_CODE\s*=\s*hex"([a-f0-9]+)"', text)[1])

        pair = Pair([image(reference), image(Path("."))])
        for size in sizes:
            savings = [pair.compare(rng.randbytes(size))[1] for _ in range(512)]
            print(f"ML-DSA-{level} length {size}: 512 frames matched, savings {min(savings)}..{max(savings)}")


def shake():
    rng = random.Random(44)
    pair = Pair([bytes.fromhex(Path(f"test/f1600_65{x}.hex").read_text()) for x in ("_v19", "")])
    for _ in range(512):
        assert pair.compare(rng.randbytes(800))[1] == 0
    print("512 raw permutation inputs matched in output and gas")
    savings = []
    for size in [*range(2049), 20000, 65535, 65536, 65537, 135999, 136000, 136001]:
        if size == 800:
            continue
        data = rng.randbytes(size)
        result, delta = pair.compare(data)
        assert result == hashlib.shake_256(data).digest(136), size
        savings.append(delta)
    print(f"{len(savings)} SHAKE256 lengths matched hashlib and V19, savings {min(savings)}..{max(savings)}")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    fused(Path(sys.argv[1]) if len(sys.argv) > 1 else Path("referenceV19"))
    shake()
