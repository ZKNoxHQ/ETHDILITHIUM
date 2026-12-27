#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Check all response bytes including the unaligned prefix and final four coefficients."""
from pathlib import Path
from random import Random
import re
import sys
import pyrevm


def run(level, bits, prefix, lo, reference):
    rng = Random(2300 + level)
    vm = pyrevm.EVM(spec_id="CANCUN")
    old, new = ("0x" + x * 20 for x in ("41", "42"))
    caller = "0x" + "50" * 20
    for target, root in ((old, reference), (new, Path("."))):
        src = (root / f"src/ZKNOX_fused{level}.sol").read_text()
        image = re.search(rf'FUSED{level}_CODE\s*=\s*hex"([a-f0-9]+)"', src)[1]
        vm.insert_account_info(target, pyrevm.AccountInfo(code=bytes.fromhex(image)))

    def call(target, frame):
        raw = vm.message_call(caller, target, frame, gas=2000000, is_static=True)
        return raw, vm.result.gas_used

    unit = 1 << bits
    start = sum((unit >> 1) << (i * bits) for i in range(252))
    deltas, valid = set(), 0
    for i in range(8192):
        if i >= 4096:
            start = sum(rng.randrange(lo, unit - lo + 1) << (j * bits) for j in range(252))
        tail = rng.randbytes(bits // 2)
        word = int.from_bytes(tail, "little")
        accepted = all(lo <= ((word >> (bits * j)) & (unit - 1)) <= unit - lo for j in range(4))
        frame = rng.randbytes(prefix) + start.to_bytes(252 * bits // 8, "little") + tail
        previous, before = call(old, frame)
        current, after = call(new, frame)
        assert current == previous and after < before, (level, i, before, after)
        if accepted:
            assert len(current) == 3080
        else:
            assert current == (1).to_bytes(32, "big")
        deltas.add(before - after)
        valid += accepted
    assert 0 < valid < 8192
    print(f"ML-DSA-{level} passed 8192 response tails vs V22, {valid} valid, {8192-valid} invalid. "
          f"Savings per response {sorted(deltas)}")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run with Python assertions enabled")
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("referenceV22")
    run(44, 18, 6, 79, root)
    run(87, 20, 4, 121, root)
