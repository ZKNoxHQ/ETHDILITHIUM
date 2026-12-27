#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Run from a clone or an unpacked release with the dependencies in V22.md.
set -euo pipefail
cd "$(dirname "$0")/.."
unset PYTHONOPTIMIZE MLDSA65_PACKED MLDSA65_BASE_V6 MLDSA_BASE_V{7,8,9,10,11,12,15,16,17,18,19,20}
export FOUNDRY_PROFILE=default PYTHONDONTWRITEBYTECODE=1
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
base=aa9870a521341cbe36f4777510d23ca8a85496b8
if [[ -d referenceV20/src ]]; then
    reference="$PWD/referenceV20"
else
    git archive "$base" src | tar -xf - -C "$work"
    reference="$work"
fi
logs=out/v22
extra=$logs/extras
mkdir -p "$extra"
sha256sum -c verity/resultsV22/rebuild.sha256 > "$logs/manifest.log"
# V20's component suite also compares against the pre-transpose V19 kernels.
bash verity/testV20.sh --components
python3 verity/check_short65.py | tee "$extra/short65.log"
python3 verity/check_hint_cost65.py "$reference" | tee "$extra/hint-cost65.log"
python3 bench/mldsa/matrix_equivalence.py "$reference/src/ZKNOX_matrix65.sol" | tee "$extra/symbolic65-v20.log"
python3 bench/mldsa/matrix_compare.py --compact "$reference" --level 65 | tee "$extra/matrix65-v20.log"
python3 bench/mldsa/compat_v20.py "$reference" | tee "$extra/compat-v20.log"
python3 bench/mldsa/row_stress.py "$reference" | tee "$extra/row_stress-v20.log"
if [[ ${1:-} == --components ]]; then exit 0; fi
if [[ ! -d js/node_modules ]]; then (cd js && npm ci --ignore-scripts); fi
node bench/mldsa/wallet_all.mjs
bash bench/mldsa/replay65_v22.sh "$logs" "$reference" | tee "$logs/replay.log"
python3 bench/mldsa/check65_v22.py "$logs"
for csv in targets profile deployment summary budgets scope; do
    cmp "$logs/$csv.csv" "verity/resultsV22/$csv.csv"
done
for mode in 0 1; do
    export MLDSA65_PACKED="$mode"
    suffix=""
    if [[ "$mode" == 0 ]]; then suffix="-original"; fi
    python3 bench/mldsa/negative/run.py > "$extra/negative$suffix.json"
    cmp "$extra/negative$suffix.json" "verity/resultsV20/extras/negative$suffix.json"
    python3 bench/mldsa/trace/compare.py | tee "$extra/trace$suffix.log"
done
python3 bench/mldsa/abi_words.py | tee "$extra/abi_words.log"
forge test -vv | tee "$extra/forge.log"
forge test --match-test '^testFuzz_all(Six)?Rows\(' --fuzz-runs 2048 \
    --fuzz-seed 0x364ea66045d4f9aa6cbbcc0b415f25476f0ff628d6267b0e8c52190c928f51f4 -vv | tee "$extra/fuzz-rows.log"
