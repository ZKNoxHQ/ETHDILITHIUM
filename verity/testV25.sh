#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Run from a clone or an unpacked release with the dependencies of
# bench/mldsa/tx/README.md. `--quick` skips the complete Forge suite.
set -euo pipefail
cd "$(dirname "$0")/.."
export FOUNDRY_PROFILE=default PYTHONDONTWRITEBYTECODE=1
python=${PYTHON:-python3}
logs=out/v25
mkdir -p "$logs"

# Generated files: the transform of the front end and the test vectors.
"$python" pythonref/ntt_mont/gen_wire_ntt.py
"$python" bench/mldsa/tx/gen_wire_vectors.py | tee "$logs/vectors.log"
sha256sum -c verity/resultsV25/generated.sha256 | tee "$logs/generated.log"
forge fmt --check src/ZKNOX_mldsa_wire.sol src/ZKNOX_mldsa_wire_ntt.sol test/mldsa_wire.t.sol

# The front end against the JS tooling, the independent expander and the verifiers.
forge test --match-path test/mldsa_wire.t.sol -vv | tee "$logs/forge-wire.log"
grep -q '^Ran 10 test suites .*: 54 tests passed, 0 failed, 0 skipped (54 total tests)$' "$logs/forge-wire.log"

# Whole transactions under both rule sets, every receipt checked against txgas.py.
if [[ ! -d js/node_modules ]]; then (cd js && npm ci --ignore-scripts); fi
node bench/mldsa/wallet_all.mjs
cargo build --release --locked --manifest-path bench/mldsa/tx/txbench/Cargo.toml
"$python" bench/mldsa/tx/sweep.py "$logs" 100 | tee "$logs/sweep.log"
"$python" bench/mldsa/tx/report.py "$logs" > "$logs/report.log"
for csv in receipts deployment best payload proxy proxy_cheapest key_specific frame reference; do
    cmp "$logs/$csv.csv" "verity/resultsV25/$csv.csv"
done
cmp "$logs/tables.md" verity/resultsV25/tables.md

# expandKey on the benchmark keys with random numbers of blocks, against the JS expanded key.
"$python" bench/mldsa/tx/fuzz_expand.py "$logs" | tee "$logs/fuzz.log"
grep -q '^600 expansions equal to the expanded key of the JS tooling$' "$logs/fuzz.log"
"$python" - <<'EOF'
from pathlib import Path
report = Path("verity/V25.md").read_text()
blocks = Path("verity/resultsV25/tables.md").read_text().split("<!-- ")[1:]
for block in blocks:
    name, table = block.split(" -->\n", 1)
    assert table.strip() in report, f"table {name} of V25.md differs from resultsV25/tables.md"
print(f"V25.md holds the {len(blocks)} tables of resultsV25/tables.md")
EOF
if [[ ${1:-} == --quick ]]; then exit 0; fi

# The complete suite: the 313 cases of V23 and the suites added since.
forge test -vv | tee "$logs/forge.log"
"$python" verity/check_foundry23.py "$logs/forge.log"
