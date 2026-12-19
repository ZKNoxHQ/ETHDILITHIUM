#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Run in a checkout with the baseline commit and initialized submodules.
set -euo pipefail
cd "$(dirname "$0")/.."
base=${1:-b530378cbeba2060f7c3c245199c66771067c4b6}
export FOUNDRY_PROFILE=default
unset PYTHONOPTIMIZE
logs="$PWD/out/verity-tests"
mkdir -p "$logs"
if [[ ! -d js/node_modules ]]; then
    (cd js && npm ci --ignore-scripts)
fi
python3 pythonref/ntt_mont/model_ntt_dot.py | tee "$logs/model.log"
python3 bench/mldsa/decoder_compare.py | tee "$logs/decoder.log"
python3 bench/mldsa/matrix_compare.py --level 65 | tee "$logs/matrix.log"
python3 verity/check_phase.py | tee "$logs/phase.log"
python3 bench/mldsa/inheritance65.py 65 | tee "$logs/inheritance.log"
python3 bench/mldsa/negative/run.py > "$logs/noble.json"
forge test --match-path 'test/{dilithium65*,oracle_*,ecml_signer_compat*,noble_challenge*,benchmarks*}.t.sol' -vv | tee "$logs/forge.log"
node bench/mldsa/wallet_all.mjs
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/old" "$tmp/new"
if [[ -d "$base/src" ]]; then
    cp -R "$base/src" "$tmp/old/"
else
    git archive "$base" src | tar -xf - -C "$tmp/old"
fi
cp -R src "$tmp/new/"
for version in old new; do
    cp -R lib "$tmp/$version/"
    (
        cd "$tmp/$version"
        solc --via-ir --optimize --optimize-runs 1000000 --evm-version osaka \
          --bin --bin-runtime --abi --storage-layout -o compiled \
          InterfaceVerifier/=lib/InterfaceVerifier/src/ forge-std/=lib/forge-std/src/ \
          sstore2/=lib/sstore2/contracts/ src/ZKNOX_dilithium65.sol
    )
done
python3 bench/mldsa/upgrade65.py --level 65 "$tmp/old/compiled" "$tmp/new/compiled" \
    "$logs/execution.csv" "$logs/receipts.csv" | tee "$logs/upgrade.log"
python3 verity/report.py "$logs" | tee "$logs/summary.csv"
