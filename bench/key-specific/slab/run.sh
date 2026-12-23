#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Replays the measurements of slab/README.md with the revm harness of glam.
#
# From bench/key-specific, after the DFX65, levels, glam and tail replays,
#   python3 slab/gen.py && python3 tail/build.py DFQ65X2 DFQ65G2
# Every call checks its return value: the suite of glam/mkscen.mjs with the
# boundary sets of glam and tail, the three slab cases of slab/scen.mjs and
# the random transcripts of slab/random.mjs.
set -euo pipefail
cd "$(dirname "$0")/.."
KS=${KSBENCH:-glam/ksbench/target/release/ksbench}
LOG=slab/logs
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$LOG"
[ -f out/inputs/65/boundaries_glam.json ] || node glam/boundaries.mjs
[ -f out/inputs/65/boundaries_tail.json ] || node tail/boundaries.mjs
export BOUNDARIES=boundaries,boundaries_glam,boundaries_tail

bench() {
  local name=$1; shift
  env LEVEL=65 TESTS=1 DIRECT=revert "$@" node slab/scen.mjs "$TMP/$name.json" 100 > /dev/null
  "$KS" bench "$TMP/$name.json" > "$LOG/$name.txt" 2>&1 || { cat "$LOG/$name.txt"; exit 1; }
  echo "$name $(grep -E '^valid' "$LOG/$name.txt")"
}

# Fresh keys, messages and contexts, valid and with one flipped bit, against
# @noble/post-quantum. The default seed keeps the logs reproducible; SEED=os
# draws another one.
random() {
  local name=$1; shift
  env "$@" node slab/random.mjs "$TMP/$name.json" 8 24 > /dev/null
  "$KS" bench "$TMP/$name.json" > "$LOG/$name.txt" 2>&1 || { cat "$LOG/$name.txt"; exit 1; }
  echo "$name $(grep -E '^random-valid' "$LOG/$name.txt")"
}

install() {
  local name=$1 spec=$2 keymod=$3
  SPEC=$spec node glam/install.mjs "$TMP/$name.json" 65 "$keymod" 100 > /dev/null
  "$KS" bench "$TMP/$name.json" > "$LOG/$name.txt" 2>&1
  echo "$name $(( $(wc -w < "$LOG/$name.txt") - 1 )) creations"
}

# Osaka: four contracts of one slab, helper and terminal in their own accounts.
bench  q65-osaka  SPEC=OSAKA IMPL=artifacts/DFQ65X2.bin KEYMOD=./slab/key.mjs
random random-q65-osaka SPEC=OSAKA IMPL=artifacts/DFQ65X2.bin KEYMOD=./slab/key.mjs
# Bogota profile: one implementation, two contracts of two slabs.
bench  q65g-bogota SPEC=AMSTERDAM HELPER=none IMPL=artifacts/DFQ65G2.bin KEYMOD=./slab/keyg.mjs
random random-q65g-bogota SPEC=AMSTERDAM HELPER=none IMPL=artifacts/DFQ65G2.bin KEYMOD=./slab/keyg.mjs

# Per-key installation, 100 keys, one creation per contract.
install slabs65-osaka   OSAKA     ./slab/key.mjs
install slabs65g-bogota AMSTERDAM ./slab/keyg.mjs

python3 slab/results.py
