#!/usr/bin/env bash
set -euo pipefail
export EVM="${EVM:-evm}"
export PYTHONPATH="$PWD/pythonref"
unset COUNT
mkdir -p fast/logs
npm ci
node bench/mldsa/wallet_all.mjs >fast/logs/wallet
bash reference/build.sh
python3 fast/abi.py >fast/logs/abi
python3 shake/gen_f1600_65.py | cmp - fast/f1600_65.hex
python3 shake/gen_f1600_65.py --init | cmp - fast/f1600_65_init.hex
python3 fast/build.py >fast/logs/build
sha256sum -c fast/checksums
python3 fast/check_hash.py >fast/logs/hash
python3 fast/pair.py >fast/logs/pair
python3 fusion/check_x.py >fast/logs/forward
python3 kronecker/check_x.py >fast/logs/rows
bash run.sh 8559 test-x.mjs >fast/logs/anvil
for f in Osaka Bogota; do
  node generic.mjs "$f" >"fast/logs/$f-generic.txt"
  node intrinsic.mjs "$f" >"fast/logs/$f-intrinsic.txt"
  node geth-x.mjs "$f" >"fast/logs/$f.txt"
done
python3 fast/results.py | tee fast/logs/summary.txt
python3 crossover.py | tee fast/logs/crossover.txt
