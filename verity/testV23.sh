#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Run from a clone or an unpacked release with the dependencies in V23.md.
set -euo pipefail
cd "$(dirname "$0")/.."
unset PYTHONOPTIMIZE MLDSA65_PACKED MLDSA65_BASE_V6 MLDSA_BASE_V{7,8,9,10,11,12,15,16,17,18,19,20}
export FOUNDRY_PROFILE=default PYTHONDONTWRITEBYTECODE=1
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
base=6823afd8ba4dd491bc32a40e3add1b7988ed9784
if [[ -d referenceV22/src ]]; then
    reference="$PWD/referenceV22"
else
    git archive "$base" src | tar -xf - -C "$work"
    reference="$work"
fi
logs=out/v23
extra=$logs/extras
mkdir -p "$extra"
sha256sum -c verity/resultsV23/rebuild.sha256 > "$logs/manifest.log"
# V20's component suite also compares against the pre-transpose V19 kernels.
bash verity/testV20.sh --components
python3 verity/check_short65.py | tee "$extra/short65.log"
python3 verity/check_short4487.py | tee "$extra/short4487.log"
python3 verity/check_hint_cost4487.py "$reference" | tee "$extra/hint-cost4487.log"
python3 verity/check_response4487.py "$reference" | tee "$extra/responses4487.log"
python3 bench/mldsa/compat_v20.py "$reference" | tee "$extra/compat-v22.log"
for n in 44 87; do
    python3 bench/mldsa/matrix_equivalence.py "$reference/src/ZKNOX_matrix$n.sol" | tee "$extra/symbolic$n-v22.log"
    python3 bench/mldsa/matrix_compare.py --compact "$reference" --level "$n" | tee "$extra/matrix$n-v22.log"
done
python3 bench/mldsa/row_stress.py "$reference" | tee "$extra/row_stress-v22.log"
if [[ ${1:-} == --components ]]; then exit 0; fi
if [[ ! -d js/node_modules ]]; then (cd js && npm ci --ignore-scripts); fi
node bench/mldsa/wallet_all.mjs
bash bench/mldsa/replay4487_v23.sh "$logs" "$reference" | tee "$logs/replay.log"
python3 bench/mldsa/check4487_v23.py "$logs"
python3 bench/mldsa/segments87.py --v23 "$reference" "$logs/profile.csv" | tee "$logs/segments87.csv"
python3 bench/mldsa/proxy_budget23.py "$logs" | tee "$logs/proxy-budget.csv"
for csv in targets profile deployment summary budgets scope segments87 proxy-budget; do
    cmp "$logs/$csv.csv" "verity/resultsV23/$csv.csv"
done
for mode in 0 1; do
    export MLDSA65_PACKED="$mode"
    suffix=""
    if [[ "$mode" == 0 ]]; then suffix="-original"; fi
    python3 bench/mldsa/negative/run.py > "$extra/negative$suffix.json"
    cmp "$extra/negative$suffix.json" "verity/resultsV22/extras/negative$suffix.json"
    python3 bench/mldsa/trace/compare.py | tee "$extra/trace$suffix.log"
done
python3 bench/mldsa/abi_words.py | tee "$extra/abi_words.log"
forge test -vv | tee "$extra/forge.log"
python3 verity/check_foundry23.py "$extra/forge.log"
forge test --match-test '^testFuzz_all(Six)?Rows\(' --fuzz-runs 2048 \
    --fuzz-seed 0x364ea66045d4f9aa6cbbcc0b415f25476f0ff628d6267b0e8c52190c928f51f4 -vv | tee "$extra/fuzz-rows.log"
