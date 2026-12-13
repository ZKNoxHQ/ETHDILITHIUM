# SPDX-License-Identifier: MIT
"""Compare the fixture and PR #44 baseline on Prague revm (Anvil)."""

import hashlib
import os
from pathlib import Path
import random
import subprocess

from fixture import load

dual, _, _ = load()
from ratchet.evm_gas import Anvil, TARGET
from ratchet.keccak_ref import keccak_f1600

baseline = Path(os.environ["ETHDILITHIUM_BASELINE"]).resolve(strict=True)
base_pin = "fc7d9f628663190cf6557df5cafb2a61ec7baff8"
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
        assert old == (True, expected, 23514), ("baseline raw", k)
        assert new == (True, expected, 21811), ("candidate raw", k)
    print("raw800", 23514, 21811, flush=True)
    for n in (0, 1, 8, 32, 64, 135, 136, 137, 255, 271, 272, 273, 799,
              801, 815, 816, 817, 1024, 4096):
        data = rng.randbytes(n)
        expected = hashlib.shake_256(data).digest(136)
        old = evm.measure(base, data)
        new = evm.measure(dual, data)
        assert old[:2] == new[:2] == (True, expected), ("shake", n)
        print(n, old[2], new[2], flush=True)

    # Exercise every padding position after zero or more full blocks,
    # including the lengths immediately adjacent to the raw dispatch.
    evm.rpc("anvil_setCode", [TARGET, "0x" + dual.hex()])
    for n in range(1025):
        if n == 800:
            continue
        data = rng.randbytes(n)
        result = evm.rpc("eth_call", [{"to": TARGET, "data": "0x" + data.hex()}, "latest"])
        assert result == "0x" + hashlib.shake_256(data).hexdigest(136), ("sweep", n)
    print("SHAKE256 sweep passed for 1,024 lengths")
