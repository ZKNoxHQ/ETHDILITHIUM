#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Replays the measurements of slab/README.md with the revm harness of glam.
#
# From bench/key-specific, after the DFX65, levels, glam and tail replays,
#   python3 slab/gen.py && python3 slab/gen4487.py
#   python3 tail/build.py DFQ65X2 DFQ65G2 DFQ44X2 DFQ44G2 DFQ87X2 DFQ87G2
# Every call checks its return value: the suite of glam/mkscen.mjs with the
# boundary sets of glam and tail, the slab cases of slab/scen.mjs and the
# random transcripts of slab/random.mjs, for the three levels.
set -euo pipefail
cd "$(dirname "$0")/.."
KS=${KSBENCH:-glam/ksbench/target/release/ksbench}
LOG=slab/logs
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$LOG"
[ -f out/inputs/65/boundaries_glam.json ] || node glam/boundaries.mjs
[ -f out/inputs/87/boundaries_tail.json ] || node tail/boundaries.mjs
export BOUNDARIES=boundaries,boundaries_glam,boundaries_tail

bench() {
  local name=$1; shift
  env TESTS=1 DIRECT=revert "$@" node slab/scen.mjs "$TMP/$name.json" 100 > /dev/null
  "$KS" bench "$TMP/$name.json" > "$LOG/$name.txt" 2>&1 || { cat "$LOG/$name.txt"; exit 1; }
  rm "$TMP/$name.json"
  echo "$name $(grep -E '^valid' "$LOG/$name.txt")"
}

# Fresh keys, messages and contexts, valid and with one flipped bit, against
# @noble/post-quantum. The default seed keeps the logs reproducible; SEED=os
# draws another one.
random() {
  local name=$1; shift
  env "$@" node slab/random.mjs "$TMP/$name.json" 8 24 > /dev/null
  "$KS" bench "$TMP/$name.json" > "$LOG/$name.txt" 2>&1 || { cat "$LOG/$name.txt"; exit 1; }
  rm "$TMP/$name.json"
  echo "$name $(grep -E '^random-valid' "$LOG/$name.txt")"
}

install() {
  local name=$1 spec=$2 level=$3 keymod=$4
  SPEC=$spec node glam/install.mjs "$TMP/$name.json" "$level" "$keymod" 100 > /dev/null
  "$KS" bench "$TMP/$name.json" > "$LOG/$name.txt" 2>&1
  rm "$TMP/$name.json"
  echo "$name $(( $(wc -w < "$LOG/$name.txt") - 1 )) creations"
}

for level in ${LEVELS:-65 44 87}; do
  # Osaka: key contracts under 24,576 bytes, helper and terminal in their own accounts.
  bench  "q$level-osaka"  LEVEL=$level SPEC=OSAKA IMPL=artifacts/DFQ${level}X2.bin KEYMOD=./slab/key.mjs
  random "random-q$level-osaka" LEVEL=$level SPEC=OSAKA IMPL=artifacts/DFQ${level}X2.bin KEYMOD=./slab/key.mjs
  # Bogota profile: one implementation, key contracts under 65,536 bytes.
  bench  "q${level}g-bogota" LEVEL=$level SPEC=AMSTERDAM HELPER=none IMPL=artifacts/DFQ${level}G2.bin KEYMOD=./slab/keyg.mjs
  random "random-q${level}g-bogota" LEVEL=$level SPEC=AMSTERDAM HELPER=none IMPL=artifacts/DFQ${level}G2.bin KEYMOD=./slab/keyg.mjs
done

# Per-key installation, 100 keys, one creation per contract.
for level in ${LEVELS:-65 44 87}; do
  install "slabs$level-osaka"     OSAKA     $level ./slab/key.mjs
  install "slabs${level}g-bogota" AMSTERDAM $level ./slab/keyg.mjs
done

[ -n "${LEVELS:-}" ] || python3 slab/results.py
