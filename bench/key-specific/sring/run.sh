#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Builds the two forms of the S layout and replays the measurements of
# sring/README.md with the revm harness of glam.
#
# From bench/key-specific, after the tail, slab and deep replays
# (tail/generated, slab/generated, deep/generated, out/inputs) and with solc
# in the PATH. Every call checks its return value. DFQ44G3 (committed), DFS44G3
# and DFS44G3C run the suite of slab/scen.mjs for 100 keys with the boundary
# sets of glam and tail. Then the installation of 100 keys of each format, and
# the pieces of each form alone against their references (sring/check.py),
# with 200 mutants each.
set -euo pipefail
cd "$(dirname "$0")/.."
KS=${KSBENCH:-glam/ksbench/target/release/ksbench}
export KSBENCH=$KS
LOG=sring/logs
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$LOG"
[ -f out/inputs/65/boundaries_glam.json ] || node glam/boundaries.mjs
[ -f out/inputs/44/boundaries_tail.json ] || node tail/boundaries.mjs
export BOUNDARIES=boundaries,boundaries_glam,boundaries_tail SPEC=AMSTERDAM HELPER=none

for form in inline compact; do
  SRING_SLAB=$form python3 sring/slab.py
  SRING_SLAB=$form python3 sring/make.py 2> /dev/null | tail -n 1
done

bench() {
  local name=$1 layout=$2; shift 2
  env TESTS=1 DIRECT=revert LEVEL=44 IMPL=artifacts/$layout.bin "$@" node slab/scen.mjs "$TMP/$name.json" 100 > /dev/null
  "$KS" bench "$TMP/$name.json" > "$LOG/$name.txt" 2>&1 || { cat "$LOG/$name.txt"; exit 1; }
  "$KS" profile "$TMP/$name.json" 0 "$TMP/$name-profile.json" > /dev/null 2>&1
  python3 sring/results.py profile "$layout" "$TMP/$name-profile.json" > "$LOG/$name-profile.txt"
  rm "$TMP/$name.json"
  echo "$name $(grep -E '^valid' "$LOG/$name.txt")"
}

install() {
  local name=$1; shift
  env "$@" node glam/install.mjs "$TMP/$name.json" 44 "$KEYMOD" 100 > /dev/null
  "$KS" bench "$TMP/$name.json" > "$LOG/$name.txt" 2>&1
  rm "$TMP/$name.json"
  echo "$name $(grep -cE '^deploy' "$LOG/$name.txt") log"
}

bench q44g-bogota DFQ44G3  KEYMOD=./slab/keyg.mjs
bench s44-bogota  DFS44G3  KEYMOD=./sring/key-s.mjs SRING_SLAB=inline
bench s44c-bogota DFS44G3C KEYMOD=./sring/key-s.mjs SRING_SLAB=compact
KEYMOD=./slab/keyg.mjs    install slabs44g-bogota
KEYMOD=./sring/key-s.mjs  install slabs44s-bogota  SRING_SLAB=inline
KEYMOD=./sring/key-s.mjs  install slabs44sc-bogota SRING_SLAB=compact
SRING_SLAB=inline  python3 sring/check.py 200 | tee "$LOG/check.txt"
SRING_SLAB=compact python3 sring/check.py 200 | tee "$LOG/check-compact.txt"
python3 sring/results.py | tee "$LOG/results.txt"
