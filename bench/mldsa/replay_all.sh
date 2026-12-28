#!/usr/bin/env bash
# Rebuild both versions, check ABI/storage and replay all three parameter sets.
# --4487 [baseline checkout or Git ref] [output] selects the two new ports.
# --v8 [V7 checkout or Git ref] [output] includes all three levels and additional tests.
# --v9 [V8 checkout or Git ref] [output] runs the same checks against V8.
# --v20 [V19 checkout or Git ref] [output] uses V19 SHAKE on the reference.
# MLDSA65_PACKED=v19 retains the V19 SHAKE runtime on both sides.
# --v19 [V18 checkout or Git ref] [output] uses V18 SHAKE on the reference.
# MLDSA65_PACKED=v18 retains the V18 SHAKE runtime on both sides.
# --v18 [V17 checkout or Git ref] [output] uses V17 SHAKE on the reference.
# MLDSA65_PACKED=v17 retains the V17 SHAKE runtime on both sides.
# --v17 [V16 checkout or Git ref] [output] uses V16 SHAKE on the reference.
# MLDSA65_PACKED=v16 retains the V16 SHAKE runtime on both sides.
# --v16 [V15 checkout or Git ref] [output] runs both versions with the selected helper.
# --v15 [V14 checkout or Git ref] [output] runs the same checks against V14.
# Set MLDSA65_PACKED=v12 to keep the V12 SHAKE helper on both sides.
# --v14 [V13 checkout or Git ref] [output] runs the same checks against V13.
# --v13 [V12 checkout or Git ref] [output] runs the same checks against V12.
# Both sides use SHAKE V12 by default. MLDSA65_PACKED=v11 compares them on V11 SHAKE.
# --v12 [V11 checkout or Git ref] [output] runs the same checks against V11.
# MLDSA65_PACKED=v11 retains V11 SHAKE.
# --v11 [V10 checkout or Git ref] [output] runs both SHAKE profiles against V10 separately.
# MLDSA65_PACKED=v10 retains V10 SHAKE.
# --v10 [V9 checkout or Git ref] [output] runs the same checks against V9.
# MLDSA65_PACKED=v9 retains the V9 runtime with --v10.
# MLDSA65_PACKED=v8 retains the V8 runtime with --v9.
# MLDSA65_PACKED=1 selects the latest SHAKE image for the current verifier.
# MLDSA65_PACKED=v7 retains the V7 runtime with --v8.
# Set EXTRA_4487_DIR for warm and forwarding checks and 1,024 more signatures per level.
set -euo pipefail
cd "$(dirname "$0")/../.."
unset PYTHONOPTIMIZE
levels=(44 65 87)
summary_args=()
# Last upstream commit with the independent verifier oracles.
default_base=7cf3811090c9fd675d10b377860d6c02a32d9340
default_output=out/validation
paired=""
if [[ ${1:-} =~ ^--v(8|9|10|11|12|13|14|15|16|17|18|19|20)$ ]]; then
    paired=${1#--}
    summary_args=("$1")
    shift
    default_output=out/$paired
    unset MLDSA65_BASE_V6 MLDSA_BASE_V7 MLDSA_BASE_V8 MLDSA_BASE_V9 MLDSA_BASE_V10 MLDSA_BASE_V11 MLDSA_BASE_V12 MLDSA_BASE_V15 MLDSA_BASE_V16 MLDSA_BASE_V17 MLDSA_BASE_V18 MLDSA_BASE_V19
    if [[ $paired == v20 ]]; then
        default_base=bf888c189f78c5b09c7cffdba1bcda06f063e3de
        if [[ -d referenceV19/src ]]; then default_base=referenceV19; fi
        export MLDSA_BASE_V19=1
        reuse=v19
    elif [[ $paired == v19 ]]; then
        default_base=8120c5720e82289d7ddfc09293fdb65915dc96ae
        if [[ -d referenceV18/src ]]; then default_base=referenceV18; fi
        export MLDSA_BASE_V18=1
        reuse=v18
    elif [[ $paired == v18 ]]; then
        default_base=9ccc3f8e1633654249bc42562a13aba1f8c83883
        if [[ -d referenceV17/src ]]; then default_base=referenceV17; fi
        export MLDSA_BASE_V17=1
        reuse=v17
    elif [[ $paired == v17 ]]; then
        default_base=08112a32ebc4f543603c1e4d2b550d63aef31ad4
        if [[ -d referenceV16/src ]]; then default_base=referenceV16; fi
        export MLDSA_BASE_V16=1
        reuse=v16
    elif [[ $paired == v16 ]]; then
        default_base=e9b5659daf7272db82b6f87f307e1f178310dec8
        if [[ -d referenceV15/src ]]; then default_base=referenceV15; fi
        if [[ ${MLDSA65_PACKED:-1} == v12 ]]; then
            export MLDSA_BASE_V12=1
            reuse=v12
        else
            export MLDSA_BASE_V15=1
            reuse=v15
        fi
    elif [[ $paired == v15 || $paired == v14 || $paired == v13 ]]; then
        if [[ $paired == v15 ]]; then
            default_base=f876a9eccfb670cf556ed0969ff0dfab4cbd6952
            if [[ -d referenceV14/src ]]; then default_base=referenceV14; fi
        elif [[ $paired == v14 ]]; then
            default_base=9569f7f3927a83d2364e892963ff03d566a0bd0a
            if [[ -d referenceV13/src ]]; then default_base=referenceV13; fi
        else
            default_base=b57beec64b0c37e303800e00967580ba1fdbac43
            if [[ -d referenceV12/src ]]; then default_base=referenceV12; fi
        fi
        # V14 originally used V12 SHAKE. The v15 comparison can reuse it.
        if [[ ${MLDSA65_PACKED:-1} == v11 ]]; then
            export MLDSA_BASE_V11=1
            reuse=v11
        else
            export MLDSA_BASE_V12=1
            reuse=v12
        fi
    elif [[ $paired == v12 ]]; then
        default_base=24471a955401886cb0a2dcffacd35604e9129936
        if [[ -d referenceV11/src ]]; then default_base=referenceV11; fi
        export MLDSA_BASE_V11=1
        reuse=v11
    elif [[ $paired == v11 ]]; then
        default_base=caf32c473b155d7d9caa764d6c0944e08eb3d89c
        if [[ -d referenceV10/src ]]; then default_base=referenceV10; fi
        export MLDSA_BASE_V10=1
        reuse=v10
    elif [[ $paired == v10 ]]; then
        default_base=44f2d3e8358fd598a1800b60e4533ce2e3cbb738
        if [[ -d referenceV9/src ]]; then default_base=referenceV9; fi
        export MLDSA_BASE_V9=1
        reuse=v9
    elif [[ $paired == v9 ]]; then
        default_base=a0bddbcb88f206a8697f401c93971a8c455a85a7
        if [[ -d referenceV8/src ]]; then default_base=referenceV8; fi
        export MLDSA_BASE_V8=1
        reuse=v8
    else
        default_base=4f3f8fcd71ceb8842a9aef06343b1a31847a1ae3
        if [[ -d referenceV7/src ]]; then default_base=referenceV7; fi
        export MLDSA_BASE_V7=1
        reuse=v7
    fi
    export MLDSA65_PACKED=${MLDSA65_PACKED:-1}
    if [[ $MLDSA65_PACKED != 1 && $MLDSA65_PACKED != "$reuse" ]]; then
        echo "--$paired expects MLDSA65_PACKED=1 or MLDSA65_PACKED=$reuse" >&2
        exit 1
    fi
elif [[ ${1:-} == --4487 ]]; then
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
    local extras="" suffix=""
    if [[ -n $paired ]]; then
        extras="$folder"
    elif [[ ${#levels[@]} == 2 && -n ${EXTRA_4487_DIR:-} ]]; then
        extras=$EXTRA_4487_DIR
        suffix=$level
    fi
    if [[ -n $extras ]]; then
        local prev="$work/previous/compiled" curr="$work/current/compiled"
        mkdir -p "$extras"
        node bench/mldsa/digests65.mjs "$level" |
            python bench/mldsa/digests65.py "$prev" "$curr" "$extras/digests$suffix.csv" "$level" |
            tee "$extras/digests$suffix.log"
        python bench/mldsa/warm65.py --level "$level" "$curr" "$folder/execution.csv" \
            "$extras/warm$suffix.csv" | tee "$extras/warm$suffix.log"
        python bench/mldsa/limit65.py "$curr" "$folder/execution.csv" "$extras/limit$suffix.csv" "$level" |
            tee "$extras/limit$suffix.log"
    fi
}
if [[ ${#levels[@]} == 2 || -n $paired ]]; then
    # Each invocation creates a separate Anvil node on an ephemeral port.
    pids=()
    for level in "${levels[@]}"; do
        replay_level "$level" > "$work/replay$level.log" 2>&1 &
        pids+=("$!")
    done
    failed=0
    for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
    for level in "${levels[@]}"; do cat "$work/replay$level.log"; done
    if [[ $failed == 1 ]]; then exit 1; fi
else
    for level in "${levels[@]}"; do replay_level "$level"; done
fi
python bench/mldsa/summary_all.py "$output" "${summary_args[@]}"
if [[ -n $paired ]]; then
    python bench/mldsa/osaka.py "$work/previous/compiled" "$work/current/compiled" "$output/shared.csv"
    if [[ $paired =~ ^v(10|11|12|13|14|15|16|17|18|19|20)$ || ( $paired == v9 && $MLDSA65_PACKED == 1 ) ]]; then
        python bench/mldsa/profile_v9.py "$work/previous/compiled" "$work/current/compiled" "$output" "--$paired"
    fi
    if [[ $paired == v20 || $paired == v19 || $paired == v18 || $paired == v17 ]]; then
        python bench/mldsa/distribution87.py "$output" > "$output/distribution87.csv"
    fi
    python "bench/mldsa/check_$paired.py" "$output" | tee "$output/budgets.csv"
    if [[ $paired == v20 || $paired == v19 || $paired == v18 || $paired == v17 || $paired == v16 || $paired == v15 ]]; then python bench/mldsa/targets.py "$output" > "$output/targets.csv"; fi
fi
