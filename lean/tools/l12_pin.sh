#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# L12: recompile the generic verifiers ZKNOX_dilithium (ML-DSA-44), ZKNOX_dilithium65 and ZKNOX_dilithium87 of
# mldsa-verity 62886bc, compare them with the bytecode pinned in tests/generic, then deploy them in pyrevm and
# compare the deployed runtimes and the two arithmetic kernels that each constructor creates (tools/l12_deploy.py).
# Usage: tools/l12_pin.sh ROOT [SOLC] [PYTHON]
#   ROOT: the tree of formal/tests/check_wire.py (mldsa-verity 62886bc + nist-lean 2.0.0 files, submodules fetched),
#   SOLC: solc 0.8.30, PYTHON: an interpreter with pyrevm 0.3.7, eth-abi and eth-utils.
# The command is the one of bench/mldsa/negative/run.py `compile_all` (used by check_wire.py to build the verifiers).
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
root=$1
solc=${2:-solc}
py=${3:-python3}
"$solc" --version | grep -q 'Version: 0.8.30+commit.73712a01' || { echo "l12_pin: needs solc 0.8.30+commit.73712a01"; exit 1; }
(cd "$root" && sha256sum -c --quiet "$here/tests/generic/SOURCES.sha256") || { echo "l12_pin: sources differ"; exit 1; }
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
(cd "$root" && "$solc" --via-ir --optimize --optimize-runs 1000000 --evm-version osaka \
  --bin --bin-runtime -o "$out" --overwrite InterfaceVerifier/=lib/InterfaceVerifier/src/ \
  forge-std/=lib/forge-std/src/ sstore2/=lib/sstore2/contracts/ \
  src/ZKNOX_dilithium.sol src/ZKNOX_dilithium65.sol src/ZKNOX_dilithium87.sol >/dev/null)
for c in ZKNOX_dilithium ZKNOX_dilithium65 ZKNOX_dilithium87; do
  cmp "$out/$c.bin" "$here/tests/generic/$c.bin"
  cmp "$out/$c.bin-runtime" "$here/tests/generic/$c.bin-runtime"
done
echo "l12_pin: creation code and runtime of the three generic verifiers are byte-identical to tests/generic"
"$py" -I "$here/tools/l12_deploy.py" "$root" "$here/tests/generic"
