# SPDX-License-Identifier: MIT
"""Prove the whole raw call with the pinned staged checker."""

import json
import os
from fixture import load

if __name__ == "__main__":
    code, cuts, _ = load()
    from ratchet import evm_staged_keccak as checker

    result = checker.prove_staged(code, cuts, workers=int(os.getenv("PROOF_WORKERS", "1")),
                                  progress=lambda s: print(
        "stage", s["stage"], s["gas"], s["solve_ms"], flush=True))
    if result["symbolic_gas"] != 21811:
        raise RuntimeError(f"Unexpected raw gas: {result['symbolic_gas']}")
    print(json.dumps(result, indent=2))
