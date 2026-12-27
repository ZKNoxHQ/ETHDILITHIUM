#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Run from a checkout at this revision or the source ZIP.
set -euo pipefail
cd "$(dirname "$0")/.."
unset PYTHONOPTIMIZE MLDSA65_BASE_V6 MLDSA_BASE_V7 MLDSA_BASE_V8 MLDSA_BASE_V9 MLDSA_BASE_V10 MLDSA_BASE_V11 MLDSA_BASE_V12 MLDSA_BASE_V15 MLDSA_BASE_V16 MLDSA_BASE_V17 MLDSA_BASE_V18 MLDSA_BASE_V19
export FOUNDRY_PROFILE=default
logs="$PWD/out/v20"
mkdir -p "$logs/extras"
extra=$logs/extras
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
base=bf888c189f78c5b09c7cffdba1bcda06f063e3de
if [[ -d referenceV19/src ]]; then
    reference="$PWD/referenceV19"
else
    git archive "$base" src | tar -xf - -C "$tmp"
    reference="$tmp"
fi
python3 bench/mldsa/forward_equivalence.py | tee "$extra/forward.log"
python3 verity/check_windows.py | tee "$extra/windows.log"
python3 verity/check_v10_words.py | tee "$extra/words.log"
python3 verity/check_staging.py | tee "$extra/staging.log"
python3 verity/check_scratch.py | tee "$extra/scratch.log"
python3 bench/mldsa/row_stress.py "$reference" | tee "$extra/row_stress.log"
python3 verity/check_entry.py | tee "$extra/entry.log"
python3 verity/check_packed44.py | tee "$extra/permutation44.log"
for n in 44 65 87; do
    python3 verity/check_packed.py "$n" | tee "$extra/packed$n.log"
    python3 verity/check_image.py "$n" | tee "$extra/image$n.log"
    python3 bench/mldsa/matrix_equivalence.py "$reference/src/ZKNOX_matrix$n.sol" | tee "$extra/symbolic$n.log"
    python3 bench/mldsa/matrix_compare.py --compact "$reference" --level "$n" | tee "$extra/matrix$n.log"
done
python3 verity/check_phase.py | tee "$extra/phase65.log"
python3 bench/mldsa/phase4487.py | tee "$extra/phase4487.log"
python3 bench/mldsa/frozen_phase.py "$reference" | tee "$extra/frozen-phase.log"
python3 bench/mldsa/direct_all.py | tee "$extra/direct-all.log"
python3 verity/check_compensation.py | tee "$extra/compensation.log"
python3 bench/mldsa/compat_v20.py "$reference" | tee "$extra/compat.log"
python3 verity/check_hints.py | tee "$extra/hints65.log"
python3 verity/check_hint_headers.py | tee "$extra/hint_headers.log"
python3 verity/check_short87.py | tee "$extra/short87.log"
python3 verity/check_hints4487.py "$reference" | tee "$extra/hints4487.log"
python3 verity/check_draw4487.py | tee "$extra/draw.log"
python3 bench/mldsa/sample_compare.py | tee "$extra/sample.log"
python3 verity/refill_cost.py "$reference" | tee "$extra/refill.log"
python3 test/f1600_replay/packed65.py | tee "$extra/helper.log"
if [[ ${1:-} == --components ]]; then exit 0; fi
if [[ ! -d js/node_modules ]]; then
    (cd js && npm ci --ignore-scripts)
fi
mkdir -p "$logs/reuse"
MLDSA65_PACKED=v19 bash bench/mldsa/replay_all.sh --v20 "$reference" "$logs/reuse" | tee "$logs/reuse/replay.log"
MLDSA65_PACKED=0 python3 bench/mldsa/negative/run.py > "$extra/negative-original.json"
MLDSA65_PACKED=0 python3 bench/mldsa/trace/compare.py | tee "$extra/trace-original.log"
export MLDSA65_PACKED=1
bash bench/mldsa/replay_all.sh --v20 "$reference" "$logs" | tee "$logs/replay.log"
python3 bench/mldsa/segments87.py "$reference" "$logs/profile.csv" | tee "$logs/segments87.csv"
# Extra ML-DSA-65 and ML-DSA-87 wallet probes use keys after the paired benchmark range.
solc --via-ir --optimize --optimize-runs 1000000 --evm-version osaka \
    --bin --bin-runtime -o "$tmp/extended" --overwrite \
    InterfaceVerifier/=lib/InterfaceVerifier/src/ forge-std/=lib/forge-std/src/ \
    sstore2/=lib/sstore2/contracts/ src/ZKNOX_{dilithium,dilithium65,dilithium87,ethdilithium}.sol
python3 bench/mldsa/direct_all.py --compiled "$tmp/extended" | tee "$extra/direct-all-compiled.log"
node bench/mldsa/digests65.mjs 65 32 128 |
    python3 bench/mldsa/forwarding65.py "$tmp/extended" | tee "$extra/forwarding65.log"
node bench/mldsa/digests65.mjs 87 32 128 |
    python3 bench/mldsa/forwarding65.py "$tmp/extended" 87 | tee "$extra/forwarding87.log"
python3 bench/mldsa/abi_words.py | tee "$extra/abi_words.log"
python3 bench/mldsa/negative/run.py > "$extra/negative.json"
python3 bench/mldsa/trace/compare.py | tee "$extra/trace.log"
forge test -vv | tee "$extra/forge.log"
