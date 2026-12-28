#!/usr/bin/env bash
set -euo pipefail
cd reference
solc --via-ir --optimize --optimize-runs 1000000 --evm-version osaka --bin --overwrite -o ../out/reference InterfaceVerifier/=../lib/InterfaceVerifier/src/ src/ZKNOX_dilithium65.sol
cp ../out/reference/ZKNOX_dilithium65.bin ../artifacts/generic.bin
