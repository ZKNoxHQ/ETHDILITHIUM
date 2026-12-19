#!/usr/bin/env bash
# Rebuild both versions, check ABI/storage and replay all three parameter sets.
# --4487 [baseline checkout or Git ref] [output] selects the two new ports.
# MLDSA65_PACKED=1 selects V7 SHAKE only for the current verifier.
# Set EXTRA_4487_DIR for warm and forwarding checks and 1,024 more signatures per level.
set -euo pipefail
cd "$(dirname "$0")/../.."
unset PYTHONOPTIMIZE
levels=(44 65 87)
summary_args=()
# Last upstream commit with the independent verifier oracles.
default_base=7cf3811090c9fd675d10b377860d6c02a32d9340
default_output=out/validation
if [[ ${1:-} == --4487 ]]; then
    shift
    levels=(44 87)
    summary_args=(--4487)
    default_base=e450a08509e104dbb0312105f50d27ae0c81d319
    if [[ -d reference4487/src ]]; then default_base=reference4487; fi
    default_output=out/paired4487
fi
baseline=${1:-$default_base}
output=${2:-$default_output}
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
compile_version() {
    local version="$1"
    cp -R lib "$work/$version/"
    (
        cd "$work/$version"
        solc --via-ir --optimize --optimize-runs 1000000 --evm-version osaka \
            --bin --bin-runtime --abi --storage-layout -o compiled \
            InterfaceVerifier/=lib/InterfaceVerifier/src/ forge-std/=lib/forge-std/src/ \
            sstore2/=lib/sstore2/contracts/ src/ZKNOX_{dilithium,dilithium65,dilithium87,ethdilithium}.sol
    )
}
compile_version previous &
previous_pid=$!
compile_version current &
current_pid=$!
failed=0
wait "$previous_pid" || failed=1
wait "$current_pid" || failed=1
if [[ $failed == 1 ]]; then exit 1; fi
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
replay_level() {
    local level="$1"
    local folder="$output/$level"
    mkdir -p "$folder"
    python -u bench/mldsa/upgrade65.py --level "$level" "$work/previous/compiled" "$work/current/compiled" \
        "$folder/execution.csv" "$folder/receipts.csv" | tee "$folder/upgrade.log"
    python -u bench/mldsa/inheritance65.py "$level" | tee "$folder/inheritance.log"
    if [[ ${#levels[@]} == 2 && -n ${EXTRA_4487_DIR:-} ]]; then
        local prev="$work/previous/compiled" curr="$work/current/compiled"
        mkdir -p "$EXTRA_4487_DIR"
        node bench/mldsa/digests65.mjs "$level" |
            python bench/mldsa/digests65.py "$prev" "$curr" "$EXTRA_4487_DIR/digests$level.csv" "$level" |
            tee "$EXTRA_4487_DIR/digests$level.log"
        python bench/mldsa/warm65.py --level "$level" "$curr" "$folder/execution.csv" \
            "$EXTRA_4487_DIR/warm$level.csv" | tee "$EXTRA_4487_DIR/warm$level.log"
        python bench/mldsa/limit65.py "$curr" "$folder/execution.csv" "$EXTRA_4487_DIR/limit$level.csv" "$level" |
            tee "$EXTRA_4487_DIR/limit$level.log"
    fi
}
if [[ ${#levels[@]} == 2 ]]; then
    # Each invocation creates a separate Anvil node on an ephemeral port.
    replay_level 44 > "$work/replay44.log" 2>&1 &
    pid44=$!
    replay_level 87 > "$work/replay87.log" 2>&1 &
    pid87=$!
    failed=0
    wait "$pid44" || failed=1
    wait "$pid87" || failed=1
    cat "$work/replay44.log" "$work/replay87.log"
    if [[ $failed == 1 ]]; then exit 1; fi
else
    for level in "${levels[@]}"; do replay_level "$level"; done
fi
python bench/mldsa/summary_all.py "$output" "${summary_args[@]}"
