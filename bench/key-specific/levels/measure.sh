#!/usr/bin/env bash
set -euo pipefail
unset COUNT
for fork in Osaka Bogota; do
  for level in 44 87; do
    node levels/gas.mjs "$fork" "$level" > "levels/logs/$fork$level.txt" &
    jobs_to_wait+=("$!")
  done
done
failed=0
for pid in "${jobs_to_wait[@]}"; do wait "$pid" || failed=1; done
exit "$failed"
