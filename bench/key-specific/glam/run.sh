#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Replays the measurements of glam/README.md with the revm harness.
#
# From bench/key-specific, after the DFX65 and levels replays (out/inputs,
# out/levels and levels/generated must exist) and
#   cargo build --release --manifest-path glam/ksbench/Cargo.toml
# Every call checks its return value: valid, modified digest, FIPS with and
# without context, modified signature, short signature, other key, boundary
# transcripts, pk and setKey reverts, and direct calls to the implementation.
set -euo pipefail
cd "$(dirname "$0")/.."
KS=${KSBENCH:-glam/ksbench/target/release/ksbench}
LOG=glam/logs
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$LOG"
[ -f out/inputs/65/boundaries_glam.json ] || node glam/boundaries.mjs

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
  echo "$name $(cat "$LOG/$name.txt")"
}

# Committed DFX layouts.
bench dfx65-osaka  SPEC=OSAKA     LEVEL=65 NEG=1
bench dfx65-bogota SPEC=AMSTERDAM LEVEL=65 NEG=1
bench dfx44-osaka  SPEC=OSAKA     LEVEL=44 NEG=1
bench dfx44-bogota SPEC=AMSTERDAM LEVEL=44 NEG=1
bench dfx87-osaka  SPEC=OSAKA     LEVEL=87 NEG=1
bench dfx87-bogota SPEC=AMSTERDAM LEVEL=87 NEG=1

# Osaka: engine linked into the 44 and 87 implementations.
bench x44-osaka SPEC=OSAKA LEVEL=44 IMPL=artifacts/DFX44X.bin TESTS=1 DIRECT=revert
bench x87-osaka SPEC=OSAKA LEVEL=87 IMPL=artifacts/DFX87X.bin TESTS=1 DIRECT=revert

# Bogota: one implementation, packed rows.
bench g65-bogota SPEC=AMSTERDAM LEVEL=65 HELPER=none IMPL=artifacts/DFXG.bin   KEYMOD=./glam/key.mjs       TESTS=1 DIRECT=revert
bench g44-bogota SPEC=AMSTERDAM LEVEL=44 HELPER=none IMPL=artifacts/DFX44G.bin KEYMOD=./glam/keylevels.mjs TESTS=1 DIRECT=revert
bench g87-bogota SPEC=AMSTERDAM LEVEL=87 HELPER=none IMPL=artifacts/DFX87G.bin KEYMOD=./glam/keylevels.mjs TESTS=1 DIRECT=revert

# The raw challenge entry rewritten by engine_with_word, which honest
# signatures never reach, against the committed 44 and 87 engine.
node glam/rawdiff.mjs "$TMP"
for level in 44 87; do
  for pair in OSAKA:X AMSTERDAM:G; do
    fork=${pair%:*} layout=${pair#*:}
    "$KS" bench "$TMP/raw$level-$fork-base.json" > "$TMP/a.txt" 2> /dev/null
    "$KS" bench "$TMP/raw$level-$fork-$layout.json" > "$TMP/b.txt" 2> /dev/null
    [ "$(grep -c ' ok 0x' "$TMP/a.txt")" = 4 ] && cmp -s "$TMP/a.txt" "$TMP/b.txt" || { echo "raw challenge $level $layout differs"; exit 1; }
    echo "raw challenge $level $layout: identical to the committed engine"
  done
done

# Per-key row installation, 100 keys, one creation per contract.
install rows65-osaka   OSAKA     65 ./pre-key.mjs
install rows65-bogota  AMSTERDAM 65 ./pre-key.mjs
install rows65g-bogota AMSTERDAM 65 ./glam/key.mjs
install rows44-osaka   OSAKA     44 ./levels/key.mjs
install rows44-bogota  AMSTERDAM 44 ./levels/key.mjs
install rows44g-bogota AMSTERDAM 44 ./glam/keylevels.mjs
install rows87-osaka   OSAKA     87 ./levels/key.mjs
install rows87-bogota  AMSTERDAM 87 ./levels/key.mjs
install rows87g-bogota AMSTERDAM 87 ./glam/keylevels.mjs

python3 glam/results.py
