#!/usr/bin/env bash
set -euo pipefail
for l in 44 87; do
  port=$((8600+l))
  LEVEL=$l PORT=$port bash run.sh "$port" levels/test.mjs > "levels/logs/test$l.txt"
done
