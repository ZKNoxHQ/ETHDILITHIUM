#!/usr/bin/env bash
set -euo pipefail
solc --via-ir --optimize --optimize-runs 1000000 --evm-version osaka --bin --abi --storage-layout --overwrite -o out/levels InterfaceVerifier/=lib/InterfaceVerifier/src/ reference/src/ZKNOX_dilithium.sol reference/src/ZKNOX_dilithium87.sol levels/DFX44.sol levels/DFX87.sol
for level in 44 87; do
  generic=ZKNOX_dilithium
  if [[ $level == 87 ]]; then generic+=87; fi
  cmp "out/levels/$generic.abi" "out/levels/DFX$level.abi"
  cmp "out/levels/$generic"_storage.json "out/levels/DFX${level}_storage.json"
  echo "ML-DSA-$level ABI and compiler storage layout match V23"
done
