#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
# Replays the measurements of deep/README.md with the revm harness of glam.
#
# From bench/key-specific, after the DFX65, levels, glam, tail and slab replays,
#   python3 deep/gen.py && python3 tail/build.py DFQ65G3 DFQ44G3 DFQ87G3 DFX44G3 DFX87G3
# Every call checks its return value: the suite of glam/mkscen.mjs with the
# boundary sets of glam and tail for the three levels, and for the slab
# layouts the cases of slab/scen.mjs and the random transcripts of
# slab/random.mjs. Then the forward kernels against those of G2 (diff.mjs,
# diff.py) and their mutants (mutate.py). The key contracts are those of the
# G2 layouts: their installation is measured by tail/run.sh and slab/run.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
KS=${KSBENCH:-glam/ksbench/target/release/ksbench}
LOG=deep/logs
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$LOG"
[ -f out/inputs/65/boundaries_glam.json ] || node glam/boundaries.mjs
[ -f out/inputs/87/boundaries_tail.json ] || node tail/boundaries.mjs
export BOUNDARIES=boundaries,boundaries_glam,boundaries_tail SPEC=AMSTERDAM HELPER=none

bench() {
  local name=$1 scen=$2; shift 2
  env TESTS=1 DIRECT=revert "$@" node "$scen" "$TMP/$name.json" 100 > /dev/null
  "$KS" bench "$TMP/$name.json" > "$LOG/$name.txt" 2>&1 || { cat "$LOG/$name.txt"; exit 1; }
  rm "$TMP/$name.json"
  echo "$name $(grep -E '^valid' "$LOG/$name.txt")"
}

# Slab keys, the three levels.
for level in 65 44 87; do
  bench "q${level}g-bogota" slab/scen.mjs LEVEL=$level IMPL=artifacts/DFQ${level}G3.bin KEYMOD=./slab/keyg.mjs
done
# Rows of tail, 44 and 87.
bench g44-bogota  glam/mkscen.mjs LEVEL=44 IMPL=artifacts/DFX44G3.bin KEYMOD=./tail/key-g.mjs
bench g87-bogota  glam/mkscen.mjs LEVEL=87 IMPL=artifacts/DFX87G3.bin KEYMOD=./tail/key-g.mjs

# Fresh keys, messages and contexts against @noble/post-quantum, as slab/run.sh.
for level in 65 44 87; do
  name=random-q${level}g-bogota
  env LEVEL=$level IMPL=artifacts/DFQ${level}G3.bin KEYMOD=./slab/keyg.mjs node slab/random.mjs "$TMP/random.json" 8 24 > /dev/null
  "$KS" bench "$TMP/random.json" > "$LOG/$name.txt" 2>&1 || { cat "$LOG/$name.txt"; exit 1; }
  rm "$TMP/random.json"
  echo "$name $(grep -E '^random-valid' "$LOG/$name.txt")"
done

# The kernels alone: same bytes as G2 on 1,211 calls per level, range check
# at every position, then 60 mutants per level.
node deep/diff.mjs "$TMP" > /dev/null
python3 deep/diff.py "$TMP" "$KS" | tee "$LOG/diff.txt"
python3 deep/mutate.py "$TMP" "$KS" | tee "$LOG/mutants.txt"

python3 deep/results.py
