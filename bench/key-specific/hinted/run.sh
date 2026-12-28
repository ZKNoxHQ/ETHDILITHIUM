#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
# Rebuild, check and measure the hinted verifiers. Needs the setup of the
# parent README (npm ci, solc 0.8.30, eth-utils, glam/ksbench, the inputs of
# out/inputs). JOBS scenarios run side by side (default 4).
#   bash hinted/run.sh
set -euo pipefail
cd "$(dirname "$0")/.."
export KSBENCH=${KSBENCH:-$PWD/glam/ksbench/target/release/ksbench}
export LOG=hinted/logs SRING_SLAB=inline
export TMP_RUN=$(mktemp -d)
trap 'rm -rf "$TMP_RUN"' EXIT
mkdir -p "$LOG"
[ -f out/inputs/65/boundaries_glam.json ] || node glam/boundaries.mjs
[ -f out/inputs/87/boundaries_tail.json ] || node tail/boundaries.mjs

python3 hinted/build.py 2> "$TMP_RUN/build.txt" || { cat "$TMP_RUN/build.txt"; exit 1; }
grep runtime "$TMP_RUN/build.txt" | tee "$LOG/sizes.txt"
python3 hinted/build.py --refill 2> /dev/null
python3 keccak4x/test_keccak4x.py | tee "$LOG/kernel.txt"
python3 hinted/check.py 24 | tee "$LOG/check.txt"

# Keep the totals of ksbench, not the line of every call.
bench() { "$KSBENCH" bench "$1" > "$1.out" 2>&1 || { grep -v '^[0-9]' "$1.out"; exit 1; }; grep -vE '^[0-9]+ ' "$1.out"; rm "$1" "$1.out"; }
job() {
  set -euo pipefail
  local base=$1 level=$2 fork=$3 key=$4 h=65 f=x
  [ "$level" = 87 ] && h=87
  [ "$fork" = OSAKA ] || f=g
  export LEVEL=$level SPEC=$fork KEYMOD=$key
  local plain=(IMPL=artifacts/$base.bin) hinted=(IMPL=artifacts/${base}H.bin HELPER=artifacts/hinted-helper$h$f.bin)
  [ "$fork" = OSAKA ] || plain+=(HELPER=none)
  local s=$TMP_RUN/$base
  case $5 in
    suite)
      env "${hinted[@]}" TESTS=1 DIRECT=revert BOUNDARIES=boundaries,boundaries_glam,boundaries_tail node hinted/scen.mjs "$s-suite.json" 100 > /dev/null
      bench "$s-suite.json" > "$LOG/${base}H.txt" ;;
    plain)
      env "${plain[@]}" node slab/scen.mjs "$s-plain.json" 100 > /dev/null
      bench "$s-plain.json" > "$LOG/$base.txt" ;;
    random)
      env "${hinted[@]}" node hinted/random.mjs "$s-random.json" 24 40 > /dev/null
      bench "$s-random.json" > "$LOG/random-${base}H.txt"
      env "${plain[@]}" node slab/random.mjs "$s-random.json" 24 40 > /dev/null
      bench "$s-random.json" > "$LOG/random-$base.txt" ;;
    refill)
      [ "$fork" = OSAKA ] || hinted[0]=IMPL=out/hinted/${base}H.bin
      env "${hinted[@]}" node hinted/refill.mjs "$TMP_RUN"
      for n in none edge late second third; do
        echo "stream $n"
        bench "$TMP_RUN/refill$level-$fork-$n.json" | grep -v '^deploy'
      done > "$LOG/refill-${base}H.txt" ;;
  esac
  echo "$base $5 ok"
}
export -f bench job
for kind in suite random refill plain; do
  cat <<EOF
DFQ44X2 44 OSAKA ./slab/key.mjs $kind
DFQ65X2 65 OSAKA ./slab/key.mjs $kind
DFQ87X2 87 OSAKA ./slab/key.mjs $kind
DFS44G3 44 AMSTERDAM ./sring/key-s.mjs $kind
DFQ65G3 65 AMSTERDAM ./slab/keyg.mjs $kind
DFQ87G3 87 AMSTERDAM ./slab/keyg.mjs $kind
EOF
done | xargs -P "${JOBS:-4}" -L 1 bash -c 'job "$@"' _
python3 hinted/results.py | tee "$LOG/results.txt"
