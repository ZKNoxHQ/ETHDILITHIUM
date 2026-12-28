#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export EVM="${EVM:-evm}"
mkdir -p levels/generated levels/logs
npm ci
node bench/mldsa/wallet4487.mjs >levels/logs/wallet.txt
python3 levels/build.py >levels/logs/build.txt
bash levels/compile.sh
sha256sum -c levels/checksums
python3 levels/check.py | tee levels/logs/differential.txt
bash levels/anvil.sh
bash levels/measure.sh
python3 levels/results.py | tee levels/logs/summary.csv
