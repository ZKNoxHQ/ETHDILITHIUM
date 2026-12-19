#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Run from a clean checkout. Requires the host tools listed in README.md.
set -euo pipefail
cd "$(dirname "$0")/../../.."
export FOUNDRY_PROFILE=default
mkdir -p out/noble
unset PYTHONOPTIMIZE
(cd js && npm ci --ignore-scripts)
python pythonref/oracle/check_e2e.py
node bench/mldsa/wallet_all.mjs
python bench/mldsa/validation/fixtures.py
bash formal/check.sh
(cd formal && python3 tests/check_models.py && python3 tests/cross.py)
python bench/mldsa/trace/compare.py | tee out/noble/trace.log
python bench/mldsa/negative/run.py > out/noble/negative.json
python bench/mldsa/validation/reports.py out/noble
for name in forward_equivalence forward_compare decoder_compare decoder4487_compare sample_compare sample4487_compare matrix_compare; do
    python "bench/mldsa/$name.py"
done
python pythonref/ntt_mont/check_hint16.py
python pythonref/ntt_mont/model_ntt_dot.py
forge fmt --check
forge test -vv
bash bench/mldsa/fuzz_all.sh
bash bench/mldsa/replay_all.sh
