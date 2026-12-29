#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# L19f: recompile ZKNOX_ethdilithium (ZKNoxHQ main 9ddb195, src/ZKNOX_ethdilithium.sol) with the settings of
# foundry.toml [profile.default] (solc 0.8.30, via_ir, optimizer runs 1000000, evm_version osaka; remappings of
# the submodules InterfaceVerifier 5ec0596 and sstore2 0a28fe6) and compare it with tests/eth byte for byte, then
# deploy it in pyrevm (tools/l19f_deploy.py: runtime, setKey, both verify entries against pythonref).
# Usage: tools/l19f_pin.sh ROOT [SOLC] [PYTHON] [PYTHONREF DEPS]
#   ROOT: a tree with the main checkout's src/ and the submodules lib/InterfaceVerifier, lib/sstore2 (checked by
#   tests/eth/SOURCES.sha256); SOLC: solc 0.8.30; PYTHON: pyrevm, eth-abi, eth-utils, pycryptodome;
#   PYTHONREF DEPS: the reference and the directory of polyntt (both needed for the deployment check).
# The metadata hash at the end of the code (CBOR, 'ipfs') depends on the source paths; forge's build of the same
# sources differs from this one only there (it is data after the INVALID that ends the code, never executed).
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
root=$1
solc=${2:-solc}
py=${3:-python3}
"$solc" --version | grep -q 'Version: 0.8.30+commit.73712a01' || { echo "l19f_pin: needs solc 0.8.30+commit.73712a01"; exit 1; }
(cd "$root" && sha256sum -c --quiet "$here/tests/eth/SOURCES.sha256") || { echo "l19f_pin: sources differ"; exit 1; }
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
(cd "$root" && "$solc" --via-ir --optimize --optimize-runs 1000000 --evm-version osaka \
  --bin --bin-runtime -o "$out" --overwrite InterfaceVerifier/=lib/InterfaceVerifier/src/ \
  sstore2/=lib/sstore2/contracts/ src/ZKNOX_ethdilithium.sol >/dev/null)
cmp "$out/ZKNOX_ethdilithium.bin" "$here/tests/eth/ZKNOX_ethdilithium.bin"
cmp "$out/ZKNOX_ethdilithium.bin-runtime" "$here/tests/eth/ZKNOX_ethdilithium.bin-runtime"
echo "l19f_pin: creation code and runtime of ZKNOX_ethdilithium are byte-identical to tests/eth"
if [ $# -ge 5 ]; then
  "$py" -I "$here/tools/l19f_deploy.py" "$4" "$5" "$here/tests/eth"
fi
