#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Proof check and differential tests of the key-specific ML-DSA-65 verifiers
# (DFX rows, and the slab verifiers DFQ65X2, DFQ65G2 and DFQ65G3 of keyspecific2).
# Needs elan, node with `npm ci` done in bench/key-specific, and a Python
# with pyrevm 0.3.7 (see ../README.md). Extra arguments go to ks_check.py.
set -euo pipefail
cd "$(dirname "$0")"
unset LEAN_PATH
lake build MLDSA kscheck
(cd .. && python3 formal/tools/ks_gen.py --check && python3 formal/tools/ks_term_gen.py --check && \
  python3 formal/tools/ks_inv_gen.py --check && python3 formal/tools/ks_qterm_gen.py --check && \
  python3 formal/tools/ks_slab_gen.py --check && python3 formal/tools/ks_inl_gen.py --check && \
  python3 formal/tools/ks_g3_gen.py --check && python3 formal/tools/ks_fwd_gen.py --check && \
  python3 formal/tools/ks_dec_gen.py --check && python3 formal/tools/ks_draw_gen.py --check && \
  python3 formal/tools/ks_hint_gen.py --check && python3 formal/tools/ks_rec_gen.py --check && \
  python3 formal/tools/ks_host_gen.py --check)
tmp=$(mktemp)
trap 'rm -f -- "$tmp"' EXIT
{ lake env lean Axioms.lean; lake env lean KSAxioms.lean; } | tee "$tmp"
python3 - "$tmp" <<'PY'
from pathlib import Path
import re
import sys
results = Path(sys.argv[1]).read_text().splitlines()
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = [n for f in ("Axioms.lean", "KSAxioms.lean")
            for n in re.findall(r"^#print axioms (\S+)", Path(f).read_text(), re.M)]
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
(cd .. && python3 formal/tools/ks_check.py "$@")
