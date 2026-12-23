#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Measurements of tail/README.md with the revm harness of glam/ksbench.
#
# From bench/key-specific, after the DFX65, levels and glam replays,
#   python3 tail/rows.py && python3 tail/build.py
# Every call checks its return value (functional suite of glam/mkscen.mjs).
set -euo pipefail
cd "$(dirname "$0")/.."
KS=${KSBENCH:-glam/ksbench/target/release/ksbench}
LOG=tail/logs
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$LOG"
[ -f out/inputs/65/boundaries_glam.json ] || node glam/boundaries.mjs
[ -f out/inputs/87/boundaries_tail.json ] || node tail/boundaries.mjs
export BOUNDARIES=boundaries,boundaries_glam,boundaries_tail

bench() {
  local name=$1; shift
  env "$@" node glam/mkscen.mjs "$TMP/$name.json" 100 > /dev/null
  "$KS" bench "$TMP/$name.json" > "$LOG/$name.txt" 2>&1 || { cat "$LOG/$name.txt"; exit 1; }
  echo "$name $(grep -E '^valid' "$LOG/$name.txt")"
}

install() {
  local name=$1 spec=$2 level=$3 keymod=$4
  SPEC=$spec node glam/install.mjs "$TMP/$name.json" "$level" "$keymod" 100 > /dev/null
  "$KS" bench "$TMP/$name.json" > "$LOG/$name.txt" 2>&1
  python3 - "$name" "$LOG/$name.txt" <<'PY'
import re, sys
d = [int(x) for x in re.search(r'^deploy \[([0-9, ]*)\]', open(sys.argv[2]).read(), re.M)[1].split(',')]
assert len(d) % 100 == 0
print(f'{sys.argv[1]} {len(d) // 100} creations per key, {sum(d) / 100:,.2f} gas per key')
PY
}

for level in 65 44 87; do
  bench "x$level-osaka"  SPEC=OSAKA     LEVEL=$level IMPL=artifacts/DFX${level}X2.bin KEYMOD=./tail/key-x.mjs TESTS=1 DIRECT=revert
  bench "g$level-bogota" SPEC=AMSTERDAM LEVEL=$level HELPER=none IMPL=artifacts/DFX${level}G2.bin KEYMOD=./tail/key-g.mjs TESTS=1 DIRECT=revert
done

# The raw challenge entry of the 44 and 87 engines, which honest signatures
# never reach, against the committed engine.
node tail/rawdiff.mjs "$TMP"
for level in 44 87; do
  for pair in OSAKA:X AMSTERDAM:G; do
    fork=${pair%:*} layout=${pair#*:}
    "$KS" bench "$TMP/raw$level-$fork-base.json" > "$TMP/a.txt" 2> /dev/null
    "$KS" bench "$TMP/raw$level-$fork-$layout.json" > "$TMP/b.txt" 2> /dev/null
    [ "$(grep -c ' ok 0x' "$TMP/a.txt")" = 4 ] && cmp -s "$TMP/a.txt" "$TMP/b.txt" || { echo "raw challenge $level $layout differs"; exit 1; }
    echo "raw challenge $level ${layout}2: identical to the committed engine"
  done
done

if [ "${INSTALL:-1}" = 1 ]; then
  for level in 65 44 87; do
    install "rows$level-osaka"   OSAKA     $level ./tail/key-x.mjs
    install "rows${level}g-bogota" AMSTERDAM $level ./tail/key-g.mjs
  done
fi
