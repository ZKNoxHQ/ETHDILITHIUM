# SPDX-License-Identifier: MIT
"""Compare the fixture and PR #44 baseline on Prague revm (Anvil)."""

import hashlib
import os
from pathlib import Path
import random
import subprocess

from fixture import load

dual, _, _ = load()
from ratchet.evm_gas import Anvil
from ratchet.keccak_ref import keccak_f1600

baseline = Path(os.environ["ETHDILITHIUM_BASELINE"]).resolve(strict=True)
base_pin = "92db3e480ad1837a5ecd00cc7b1da1a2f7a19808"
raw_base_fixture = subprocess.check_output(
    ["git", "-C", str(baseline), "show", f"{base_pin}:test/f1600_170.hex"])
base = bytes.fromhex(raw_base_fixture.decode().strip())
rng = random.Random(44)

with Anvil(os.environ.get("ANVIL", "anvil")) as evm:
    print("runtime sizes", len(base), len(dual), flush=True)
    for k in range(16):
        lanes = [rng.getrandbits(64) for _ in range(25)] if k else [0] * 25
        data = b"".join(x.to_bytes(32, "big") for x in lanes)
        expected = b"".join(x.to_bytes(32, "big") for x in keccak_f1600(lanes))
        old = evm.measure(base, data)
        new = evm.measure(dual, data)
        assert old == (True, expected, 29145), ("baseline raw", k)
        assert new == (True, expected, 23514), ("candidate raw", k)
    print("raw800", 29145, 23514, flush=True)
    for n in (0, 1, 8, 32, 64, 135, 136, 137, 255, 271, 272, 273, 799,
              801, 815, 816, 817, 1024, 4096):
        data = rng.randbytes(n)
        expected = hashlib.shake_256(data).digest(136)
        old = evm.measure(base, data)
        new = evm.measure(dual, data)
        assert old[:2] == new[:2] == (True, expected), ("shake", n)
        print(n, old[2], new[2], flush=True)
