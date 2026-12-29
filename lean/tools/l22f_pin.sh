#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# L22f: recompile the legacy ZKNOX_dilithium_sstore2 (ZKNoxHQ main c80754f, src/legacy/ZKNOX_dilithium_sstore2.sol)
# with the settings of foundry.toml [profile.default] (solc 0.8.30, via_ir, optimizer runs 1000000, evm_version
# osaka; remappings of the submodules InterfaceVerifier 5ec0596 and sstore2 0a28fe6) and compare it with
# tests/legacy byte for byte, then deploy it in pyrevm (tools/l22f_deploy.py: runtime, setKey, both verify entries
# on the KAT test/KAT/mldsa44_sstore2_vectors.json and on signatures of pythonref, against pythonref's FIPS 204).
# Usage: tools/l22f_pin.sh ROOT [SOLC] [PYTHON] [PYTHONREF DEPS KAT [LEGREPLAY]]
#   ROOT: a tree with the main checkout's src/ and lib/InterfaceVerifier, lib/sstore2 (checked by
#   tests/legacy/SOURCES.sha256); PYTHON: pyrevm, eth-abi, eth-utils, pycryptodome; PYTHONREF DEPS: as for
#   tools/l19f_pin.sh; KAT: the JSON file test/KAT/mldsa44_sstore2_vectors.json of the main checkout.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
root=$1
solc=${2:-solc}
py=${3:-python3}
"$solc" --version | grep -q 'Version: 0.8.30+commit.73712a01' || { echo "l22f_pin: needs solc 0.8.30+commit.73712a01"; exit 1; }
(cd "$root" && sha256sum -c --quiet "$here/tests/legacy/SOURCES.sha256") || { echo "l22f_pin: sources differ"; exit 1; }
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
(cd "$root" && "$solc" --via-ir --optimize --optimize-runs 1000000 --evm-version osaka \
  --bin --bin-runtime -o "$out" --overwrite InterfaceVerifier/=lib/InterfaceVerifier/src/ \
  sstore2/=lib/sstore2/contracts/ src/legacy/ZKNOX_dilithium_sstore2.sol >/dev/null)
cmp "$out/ZKNOX_dilithium_sstore2.bin" "$here/tests/legacy/ZKNOX_dilithium_sstore2.bin"
cmp "$out/ZKNOX_dilithium_sstore2.bin-runtime" "$here/tests/legacy/ZKNOX_dilithium_sstore2.bin-runtime"
echo "l22f_pin: creation code and runtime of ZKNOX_dilithium_sstore2 are byte-identical to tests/legacy"
if [ $# -ge 6 ]; then
  "$py" -I "$here/tools/l22f_deploy.py" "$4" "$5" "$here/tests/legacy" "$6" ${7:+"$7"}
fi
