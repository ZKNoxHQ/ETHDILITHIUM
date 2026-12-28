#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Recompile the wire front end and compare it with the pinned bytecode of tests/wire.
# Usage: tools/wire_pin.sh ROOT [SOLC]
#   ROOT: a tree of mldsa-verity (62886bc + nist-lean 2.0.0 files), SOLC: solc 0.8.30 (default: solc).
# The command is the one of formal/tests/check_wire.py (and bench/mldsa/negative/run.py).
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
root=$1
solc=${2:-solc}
"$solc" --version | grep -q 'Version: 0.8.30+commit.73712a01' || { echo "wire_pin: needs solc 0.8.30+commit.73712a01"; exit 1; }
for f in src/ZKNOX_mldsa_wire.sol src/ZKNOX_mldsa_wire_ntt.sol; do
  want=$(grep " $f\$" "$here/tests/wire/SOURCES.sha256" | cut -d' ' -f1)
  got=$(sha256sum "$root/$f" | cut -d' ' -f1)
  [[ "$want" == "$got" ]] || { echo "wire_pin: $f differs from the pinned source"; exit 1; }
done
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
(cd "$root" && "$solc" --via-ir --optimize --optimize-runs 1000000 --evm-version osaka \
  --bin --bin-runtime -o "$out" --overwrite InterfaceVerifier/=lib/InterfaceVerifier/src/ \
  forge-std/=lib/forge-std/src/ sstore2/=lib/sstore2/contracts/ src/ZKNOX_mldsa_wire.sol >/dev/null)
cmp "$out/ZKNOX_mldsa_wire.bin-runtime" "$here/tests/wire/ZKNOX_mldsa_wire.bin-runtime"
cmp "$out/ZKNOX_mldsa_wire.bin" "$here/tests/wire/ZKNOX_mldsa_wire.bin"
echo "wire_pin: the runtime and the creation code of ZKNOX_mldsa_wire are byte-identical to tests/wire"
