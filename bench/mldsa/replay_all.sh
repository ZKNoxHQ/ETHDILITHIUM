#!/usr/bin/env bash
# Rebuild both versions, check ABI/storage and replay all three parameter sets.
set -euo pipefail
cd "$(dirname "$0")/../.."
# Last upstream commit with the independent verifier oracles.
baseline=${1:-7cf3811090c9fd675d10b377860d6c02a32d9340}
output=${2:-out/validation}
mkdir -p "$output"
output=$(cd "$output" && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/previous" "$work/current"
cp -R src "$work/current/"
if [[ -d "$baseline/src" ]]; then
    cp -R "$baseline/src" "$work/previous/"
else
    git archive "$baseline" src | tar -xf - -C "$work/previous"
fi
if diff -qr "$work/previous/src" "$work/current/src" >/dev/null; then
    echo "Supply the previous release Git ref or path as argument one." >&2
    exit 1
fi
for version in previous current; do
    cp -R lib "$work/$version/"
    (
        cd "$work/$version"
        solc --via-ir --optimize --optimize-runs 1000000 --evm-version osaka \
            --bin --bin-runtime --abi --storage-layout -o compiled \
            InterfaceVerifier/=lib/InterfaceVerifier/src/ forge-std/=lib/forge-std/src/ \
            sstore2/=lib/sstore2/contracts/ src/ZKNOX_{dilithium,dilithium65,dilithium87,ethdilithium}.sol
    )
done
for contract in ZKNOX_{dilithium,dilithium65,dilithium87,ethdilithium}; do
    for ext in .abi _storage.json; do
        file=compiled/$contract$ext
        cmp "$work/previous/$file" "$work/current/$file"
        cp "$work/current/$file" "$output/"
    done
    echo "$contract matched ABI and storage"
done
if [[ ! -d js/node_modules ]]; then
    (cd js && npm ci --ignore-scripts)
fi
node bench/mldsa/wallet_all.mjs
for level in 44 65 87; do
    folder="$output/$level"
    mkdir -p "$folder"
    python -u bench/mldsa/upgrade65.py --level "$level" "$work/previous/compiled" "$work/current/compiled" \
        "$folder/execution.csv" "$folder/receipts.csv" | tee "$folder/upgrade.log"
    python -u bench/mldsa/inheritance65.py "$level" | tee "$folder/inheritance.log"
done
python bench/mldsa/summary_all.py "$output"
