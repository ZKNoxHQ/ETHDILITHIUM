#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Run in a checkout with the baseline commit and initialized submodules.
set -euo pipefail
cd "$(dirname "$0")/.."
base=${1:-10a12305b407e67430975f3cb0981b12e232557c}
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
python3 verity/check_hints.py | tee "$logs/hints.log"
python3 bench/mldsa/sample_compare.py | tee "$logs/sample.log"
python3 bench/mldsa/forward_equivalence.py | tee "$logs/forward.log"
python3 verity/check_packed.py | tee "$logs/packed.log"
python3 test/f1600_replay/packed65.py | tee "$logs/helper.log"
python3 verity/check_windows.py | tee "$logs/windows.log"
python3 verity/check_phase.py | tee "$logs/phase.log"
python3 verity/check_image.py | tee "$logs/image.log"
python3 bench/mldsa/inheritance65.py 65 | tee "$logs/inheritance.log"
MLDSA65_PACKED=1 python3 bench/mldsa/negative/run.py > "$logs/noble.json"
forge test --match-path 'test/{dilithium65*,oracle_*,ecml_signer_compat*,noble_challenge*,shake_refill*,benchmarks*}.t.sol' -vv | tee "$logs/forge.log"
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
python3 bench/mldsa/matrix_equivalence.py "$tmp/old/src/ZKNOX_matrix65.sol" | tee "$logs/inverse.log"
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
unset MLDSA65_BASE_V6
MLDSA65_PACKED=0 python3 bench/mldsa/upgrade65.py --level 65 "$tmp/old/compiled" "$tmp/new/compiled" \
    "$logs/legacy.csv" | tee "$logs/legacy.log"
if grep -q PACKED_CODEHASH65 "$tmp/old/src/ZKNOX_dilithium65.sol"; then
    export MLDSA65_BASE_V6=1
    MLDSA65_PACKED=v6 python3 bench/mldsa/upgrade65.py --level 65 "$tmp/old/compiled" "$tmp/new/compiled" \
        "$logs/reuse.csv" | tee "$logs/reuse.log"
fi
export MLDSA65_PACKED=1
python3 bench/mldsa/upgrade65.py --level 65 "$tmp/old/compiled" "$tmp/new/compiled" \
    "$logs/execution.csv" "$logs/receipts.csv" | tee "$logs/upgrade.log"
python3 bench/mldsa/warm65.py --previous "$tmp/old/compiled" "$logs/execution.csv" "$logs/warm_previous.csv" | tee "$logs/warm_previous.log"
python3 bench/mldsa/warm65.py "$tmp/new/compiled" "$logs/execution.csv" "$logs/warm.csv" | tee "$logs/warm.log"
python3 bench/mldsa/limit65.py "$tmp/new/compiled" "$logs/execution.csv" "$logs/limit.csv" | tee "$logs/limit.log"
node bench/mldsa/digests65.mjs | python3 bench/mldsa/digests65.py "$tmp/old/compiled" "$tmp/new/compiled" \
    "$logs/digests.csv" | tee "$logs/digests.log"
python3 verity/report.py "$logs" | tee "$logs/summary.csv"
