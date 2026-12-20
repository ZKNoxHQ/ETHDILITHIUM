#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Exercise a direct upgrade from the upstream oracle commit, including
# the option of keeping its original SHAKE V12 runtime installed.
set -euo pipefail
cd "$(dirname "$0")/../.."
unset PYTHONOPTIMIZE MLDSA65_BASE_V6 MLDSA_BASE_V7 MLDSA_BASE_V8 MLDSA_BASE_V9 MLDSA_BASE_V10 MLDSA_BASE_V11 MLDSA_BASE_V15 MLDSA_BASE_V16 MLDSA_BASE_V17 MLDSA_BASE_V18 MLDSA_BASE_V19
export MLDSA_BASE_V12=1
base=87a400fc5c7561210e7436224762e9fc82953232
out=${1:-out/from-87a400f}
mkdir -p "$out"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/old" "$tmp/new"
if [[ -d referenceV13/src ]]; then
    # The oracle commit changes tests and docs only.
    cp -R referenceV13/src "$tmp/old/"
else
    git archive "$base" src | tar -xf - -C "$tmp/old"
fi
cp -R src "$tmp/new/"
for version in old new; do
    cp -R lib "$tmp/$version/"
    ( cd "$tmp/$version"
      solc --via-ir --optimize --optimize-runs 1000000 --evm-version osaka \
          --bin --bin-runtime --abi --storage-layout -o compiled \
          InterfaceVerifier/=lib/InterfaceVerifier/src/ forge-std/=lib/forge-std/src/ \
          sstore2/=lib/sstore2/contracts/ src/ZKNOX_{dilithium,dilithium65,dilithium87,ethdilithium}.sol )
done
for contract in ZKNOX_{dilithium,dilithium65,dilithium87,ethdilithium}; do
    for ext in .abi _storage.json; do
        cmp "$tmp/old/compiled/$contract$ext" "$tmp/new/compiled/$contract$ext"
    done
    echo "$contract matched ABI and storage"
done
if [[ ! -d js/node_modules ]]; then (cd js && npm ci --ignore-scripts); fi
node bench/mldsa/wallet_all.mjs
for mode in 1 v12; do
    export MLDSA65_PACKED="$mode"
    profile=latest
    if [[ $mode == v12 ]]; then profile=reuse; fi
    pids=()
    for level in 87 65 44; do
        folder="$out/$profile/$level"
        mkdir -p "$folder"
        python -u bench/mldsa/upgrade65.py --level "$level" "$tmp/old/compiled" \
            "$tmp/new/compiled" "$folder/execution.csv" "$folder/receipts.csv" >"$folder/upgrade.log" 2>&1 &
        pids+=("$!")
    done
    failed=0
    for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
    for level in 87 65 44; do tail -n 4 "$out/$profile/$level/upgrade.log"; done
    if ((failed)); then exit 1; fi
    python bench/mldsa/summary_all.py "$out/$profile" --v20
done
