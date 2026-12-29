#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Recompile the wire front end with the 4-way helper and compare it with the pinned bytecode of tests/wire4x.
# Usage: tools/wire4x_pin.sh [SOLC]     SOLC: solc 0.8.30 (default: solc). The sources are those of this repository.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
root=$(cd "$here/.." && pwd)
solc=${1:-solc}
"$solc" --version | grep -q 'Version: 0.8.30+commit.73712a01' || { echo "wire4x_pin: needs solc 0.8.30+commit.73712a01"; exit 1; }
(cd "$root" && sha256sum --quiet -c "$here/tests/wire4x/SOURCES.sha256") || { echo "wire4x_pin: a source differs from the pinned one"; exit 1; }
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
(cd "$root" && "$solc" --via-ir --optimize --optimize-runs 1000000 --evm-version osaka \
  --bin --bin-runtime -o "$out" --overwrite InterfaceVerifier/=lib/InterfaceVerifier/src/ \
  forge-std/=lib/forge-std/src/ sstore2/=lib/sstore2/contracts/ src/ZKNOX_mldsa_wire4x.sol >/dev/null)
cmp "$out/ZKNOX_mldsa_wire4x.bin-runtime" "$here/tests/wire4x/ZKNOX_mldsa_wire4x.bin-runtime"
cmp "$out/ZKNOX_mldsa_wire4x.bin" "$here/tests/wire4x/ZKNOX_mldsa_wire4x.bin"
echo "wire4x_pin: the runtime and the creation code of ZKNOX_mldsa_wire4x are byte-identical to tests/wire4x"
