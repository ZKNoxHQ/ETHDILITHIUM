#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail
cd "$(dirname "$0")"
unset LEAN_PATH
lake build MLDSA replay
tmp=$(mktemp)
trap 'rm -f -- "$tmp"' EXIT
lake env lean Axioms.lean | tee "$tmp"
python3 - "$tmp" <<'PY'
from pathlib import Path
import re
import sys
results = Path(sys.argv[1]).read_text().splitlines()
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("Axioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("Missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'([^']+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"Unexpected axiom report for {name}: {line}")
print(f"OK: checked the axiom dependencies of {len(results)} theorems.")
PY
lake env python3 tests/check_shake.py
python3 tests/check_models.py 0
