#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Paired cold/warm, gas forwarding and CREATE checks on ML-DSA-65 only.
# bash bench/mldsa/replay65_v22.sh [output directory] [V20 checkout]
set -euo pipefail
cd "$(dirname "$0")/../.."
unset PYTHONOPTIMIZE MLDSA65_BASE_V6 MLDSA_BASE_V{7,8,9,10,11,12,15,16,17,18,19}
export MLDSA_BASE_V20=1 MLDSA65_PACKED=1 PYTHONDONTWRITEBYTECODE=1
base=aa9870a521341cbe36f4777510d23ca8a85496b8
out=${1:-out/v22}
ref=${2:-referenceV20}
bench=bench/mldsa
mkdir -p "$out/65" "$out/extras"
out=$(cd "$out" && pwd)
folder="$out/65"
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
       sstore2/=lib/sstore2/contracts/ src/ZKNOX_dilithium65.sol)
}
wait_all() {
    local pid failed=0
    for pid in "$@"; do wait "$pid" || failed=1; done
    return "$failed"
}
compile previous & previous_pid=$!
compile current & current_pid=$!
node "$bench/wallet_all.mjs" 65 > "$folder/wallet.log" & wallet_pid=$!
wait_all "$previous_pid" "$current_pid" "$wallet_pid"
cat "$folder/wallet.log"
previous=$work/previous/compiled
current=$work/current/compiled
for ext in .abi _storage.json; do
    file=ZKNOX_dilithium65$ext
    cmp "$previous/$file" "$current/$file"
    cmp "verity/resultsV20/$file" "$current/$file"
    cp "$current/$file" "$out/"
done
echo "ML-DSA-65 ABI and storage matched V20"
paired() {
    python3 -u "$bench/upgrade65.py" --level 65 "$previous" "$current" \
      "$folder/execution.csv" "$folder/receipts.csv" > "$folder/upgrade.log" || return 1
    python3 "$bench/warm65.py" --level 65 "$current" "$folder/execution.csv" "$folder/warm.csv" \
      > "$folder/warm.log" & warm=$!
    python3 "$bench/limit65.py" "$current" "$folder/execution.csv" "$folder/limit.csv" 65 \
      > "$folder/limit.log" & limits=$!
    python3 "$bench/check65_v22.py" "$out" --profile "$previous" "$current" & trace=$!
    wait_all "$warm" "$limits" "$trace"
}
paired & pairs=$!
python3 "$bench/inheritance65.py" 65 > "$folder/inheritance.log" & inherited=$!
node "$bench/digests65.mjs" 65 |
    python3 "$bench/digests65.py" "$previous" "$current" "$folder/digests.csv" 65 > "$folder/digests.log" & digest=$!
node "$bench/digests65.mjs" 65 32 128 |
    python3 "$bench/forwarding65.py" "$current" 65 > "$out/extras/forwarding65.log" & extra=$!
wait_all "$pairs" "$inherited" "$digest" "$extra"
python3 "$bench/kat_limit65.py" "$current" "$folder"
python3 "$bench/check65_v22.py" "$out" --summarize
cat "$out/targets.csv" "$out/extras/forwarding65.log"
