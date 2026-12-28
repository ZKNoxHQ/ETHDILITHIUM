#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Writes the 4-way Keccak-f[1600] helpers of src/ZKNOX_mldsa_wire4x.sol:

  test/f1600x4.hex, test/f1600x4_init.hex            Osaka: interleaved layout, loop of two rounds
  test/f1600x4_8024.hex, test/f1600x4_8024_init.hex  Bogota: interleaved layout, EIP-8024 (resident.py)

Calldata: the 800-byte state. Return: the permuted state, then the 21 rate
lanes in 64-bit fields (1,472 bytes). Run from the repository root.
"""
import os
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
os.environ.setdefault("RESIDENT_DIR", str(HERE.parent / "deep"))
sys.path.insert(0, str(HERE))
import keccak4x as K  # noqa: E402

ROOT = HERE.parents[2]
for name, variant in (("f1600x4", "loop"), ("f1600x4_8024", "resident")):
    rt = K.helper_runtime(variant, "bits")
    (ROOT / "test" / f"{name}.hex").write_text(rt.hex() + "\n")
    (ROOT / "test" / f"{name}_init.hex").write_text(K.init_code(rt).hex() + "\n")
    print(name, len(rt), "bytes")
