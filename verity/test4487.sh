#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Run from a checkout with initialized submodules or the source archive.
set -euo pipefail
cd "$(dirname "$0")/.."
export FOUNDRY_PROFILE=default
unset PYTHONOPTIMIZE
logs="$PWD/out/verity4487"
mkdir -p "$logs"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
if [[ -d original/src ]]; then
    base="$PWD/original"
else
    git archive b530378cbeba2060f7c3c245199c66771067c4b6 src | tar -xf - -C "$tmp"
    base="$tmp"
fi
python verity/check_packed44.py | tee "$logs/permutation44.log"
for n in 44 87; do
    python verity/check_packed.py "$n"
done | tee "$logs/packed.log"
for n in 44 87; do
    python verity/check_image.py "$n"
done | tee "$logs/image.log"
python verity/check_draw4487.py | tee "$logs/draw.log"
python verity/check_hints4487.py "$base" | tee "$logs/hints.log"
for n in 44 87; do
    python bench/mldsa/matrix_equivalence.py "$base/src/ZKNOX_matrix$n.sol"
done | tee "$logs/symbolic.log"
python bench/mldsa/phase4487.py | tee "$logs/phases.log"
for n in 44 87; do
    python bench/mldsa/matrix_compare.py --wide "$base" --level "$n" | tee "$logs/wide$n.log"
done
if [[ ${1:-} == --components ]]; then exit 0; fi
if [[ ! -d js/node_modules ]]; then
    (cd js && npm ci --ignore-scripts)
fi
EXTRA_4487_DIR="$logs" bash bench/mldsa/replay_all.sh --4487 "$base" "$logs/paired" | tee "$logs/paired-replay.log"
python bench/mldsa/negative/run.py > "$logs/negative.json"
python bench/mldsa/trace/compare.py | tee "$logs/trace.log"
forge test -vv | tee "$logs/forge.log"
