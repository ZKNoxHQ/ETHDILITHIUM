# SPDX-License-Identifier: MIT
"""Load and authenticate the exact fixture and its generated cut data."""

import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys

from Crypto.Hash import keccak

ROOT = Path(__file__).resolve().parents[2]
CHECKER = "b00539ab60b84b6ca37af057c754cc24d59ad392"
RUNTIME_SHA256 = "0621ed5319be8c453ee3a2586dc1e11583216538226b50455ed1cb17644f82c6"
RUNTIME_KECCAK256 = "c81c32521076a8d972e911488f29316721043e88b33e02914caae8432b89c20b"


def load():
    tools = Path(os.environ["PQ_RATCHETS_CHECKER"]).resolve(strict=True)
    head = subprocess.check_output(["git", "-C", str(tools), "rev-parse", "HEAD"], text=True).strip()
    if head != CHECKER or subprocess.check_output(
        ["git", "-C", str(tools), "status", "--porcelain", "--untracked-files=no"]
    ):
        raise RuntimeError(f"Expected clean tracked checker revision {CHECKER}")

    sys.path.insert(0, str(tools))
    import ratchet
    import z3
    import pysat

    if Path(ratchet.__file__).resolve().parent != tools / "ratchet":
        raise RuntimeError("The ratchet module did not load from the pinned checkout")
    if z3.get_version_string() != "5.5.0" or pysat.__version__ != "1.9.dev25":
        raise RuntimeError("Expected Z3 5.5.0 and python-sat 1.9.dev25")

    generator = [sys.executable, "-I", "-B", str(ROOT / "pythonref/gen_f1600_170.py")]
    fixture = (ROOT / "test/f1600_170.hex").read_bytes()
    if subprocess.check_output(generator) != fixture:
        raise RuntimeError("Generator output differs from the checked-in fixture")
    code = bytes.fromhex(fixture.decode())
    if (hashlib.sha256(code).hexdigest() != RUNTIME_SHA256
            or keccak.new(digest_bits=256, data=code).hexdigest() != RUNTIME_KECCAK256):
        raise RuntimeError("Unexpected runtime hash")

    cuts = json.loads(subprocess.check_output([*generator, "--cuts"]))
    labels = json.loads(subprocess.check_output([*generator, "--labels"]))
    if (len(cuts) != 25 or any(c["msize"] != 1056 for c in cuts)
            or [len(c["stack"]) for c in cuts] != [0] + [7] * 23 + [0]
            or any("any" in c["stack"] for c in cuts) or len(code) > 24576
            or any(c["rounds"] != 1 for c in cuts[:-1])):
        raise RuntimeError("Unexpected cut layout")
    print(f"Fixture: {len(code)} bytes, Keccak-256 0x{RUNTIME_KECCAK256}", flush=True)
    return code, cuts, labels
