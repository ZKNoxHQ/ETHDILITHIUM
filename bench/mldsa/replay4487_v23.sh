#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Usage from the repo root: bash bench/mldsa/replay4487_v23.sh [out/v23] [referenceV22]
set -euo pipefail
cd "$(dirname "$0")/../.."
unset PYTHONOPTIMIZE MLDSA65_BASE_V6 MLDSA_BASE_V{7,8,9,10,11,12,15,16,17,18,19}
export MLDSA_BASE_V20=1 MLDSA65_PACKED=1 PYTHONDONTWRITEBYTECODE=1
base=6823afd8ba4dd491bc32a40e3add1b7988ed9784
out=${1:-out/v23}
ref=${2:-referenceV22}
bench=bench/mldsa
mkdir -p "$out"/{44,87,extras}
out=$(cd "$out" && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/previous" "$work/current"
if [[ -d "$ref/src" ]]; then
    cp -R "$ref/src" "$work/previous/"
elif [[ $# -lt 2 ]]; then
    git archive "$base" src | tar -xf - -C "$work/previous"
else
    echo "Missing $ref/src" >&2
    exit 1
fi
cp -R src "$work/current/"
if [[ ! -d js/node_modules ]]; then (cd js && npm ci --ignore-scripts); fi
compile() {
    cp -R lib "$work/$1/"
    (cd "$work/$1"
     solc --via-ir --optimize --optimize-runs 1000000 --evm-version osaka \
       --bin --bin-runtime --abi --storage-layout -o compiled \
       InterfaceVerifier/=lib/InterfaceVerifier/src/ forge-std/=lib/forge-std/src/ \
       sstore2/=lib/sstore2/contracts/ src/ZKNOX_{dilithium,dilithium65,dilithium87}.sol)
}
wait_all() {
    local pid failed=0
    for pid in "$@"; do wait "$pid" || failed=1; done
    return "$failed"
}
compile previous & previous_pid=$!
compile current & current_pid=$!
node "$bench/wallet_all.mjs" 44 > "$out/44/wallet.log" & wallet44=$!
node "$bench/wallet_all.mjs" 87 > "$out/87/wallet.log" & wallet87=$!
wait_all "$previous_pid" "$current_pid" "$wallet44" "$wallet87"
cat "$out"/{44,87}/wallet.log
previous=$work/previous/compiled
current=$work/current/compiled
for contract in ZKNOX_dilithium ZKNOX_dilithium65 ZKNOX_dilithium87; do
    for ext in .abi _storage.json; do
        file=$contract$ext
        cmp "$previous/$file" "$current/$file"
        cmp "verity/resultsV20/$file" "$current/$file"
        cp "$current/$file" "$out/"
    done
done
echo "All three ABIs and storage layouts matched V22 and V20"
for ext in .bin .bin-runtime; do
    cmp "$previous/ZKNOX_dilithium65$ext" "$current/ZKNOX_dilithium65$ext"
done
echo "ML-DSA-65 creation and runtime images matched V22 byte for byte"
python3 "$bench/direct_all.py" --compiled "$current" | tee "$out/extras/direct-all-compiled.log"
python3 "$bench/direct87.py" --compiled "$current" | tee "$out/extras/direct87-compiled.log"

paired() {
    local level=$1 folder=$out/$1 warm limits trace kat
    python3 -u "$bench/upgrade65.py" --level "$level" "$previous" "$current" \
      "$folder/execution.csv" "$folder/receipts.csv" > "$folder/upgrade.log" || return 1
    python3 "$bench/warm65.py" --level "$level" "$current" "$folder/execution.csv" "$folder/warm.csv" \
      > "$folder/warm.log" & warm=$!
    python3 "$bench/limit65.py" "$current" "$folder/execution.csv" "$folder/limit.csv" "$level" \
      > "$folder/limit.log" & limits=$!
    python3 "$bench/kat_limit65.py" "$current" "$folder" "$level" > "$folder/kat_limits.log" & kat=$!
    python3 "$bench/check4487_v23.py" "$folder" --profile "$previous" "$current" & trace=$!
    wait_all "$warm" "$limits" "$trace" "$kat"
}
pids=()
for level in 44 87; do
    folder=$out/$level
    paired "$level" & pids+=("$!")
    python3 "$bench/inheritance65.py" "$level" > "$folder/inheritance.log" & pids+=("$!")
    node "$bench/digests65.mjs" "$level" |
        python3 "$bench/digests65.py" "$previous" "$current" "$folder/digests.csv" "$level" \
            > "$folder/digests.log" & pids+=("$!")
done
node "$bench/digests65.mjs" 87 32 128 |
    python3 "$bench/forwarding65.py" "$current" 87 "$out/87/forwarding.csv" \
        > "$out/extras/forwarding87.log" & pids+=("$!")
wait_all "${pids[@]}"
python3 "$bench/check4487_v23.py" "$out" --summarize
cat "$out/targets.csv" "$out/extras/forwarding87.log"
