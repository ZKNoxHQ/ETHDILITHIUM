# ML-DSA verification on the EVM

The ML-DSA-44 and ML-DSA-87 verifiers now use the same two-kernel architecture as ML-DSA-65 V5. One kernel decodes and checks each response polynomial before applying the forward NTT. The other computes one matrix row, applies the inverse transform and packs the high bits after hint processing. Each verifier creates both kernels at deployment and stores their addresses as immutables. The public key travels in calldata and each call recomputes every transform on a valid signature.

## Reproducing the ML-DSA-44 and ML-DSA-87 comparison

Use Foundry 1.7.1, solc 0.8.30, Python 3.12 and Node 24. A Git checkout needs its Solidity submodules initialized. The source archive includes copies. The command writes the CSVs and logs to `out/paired4487`. From the repository root, run the following commands.

```bash
python3 -m venv pythonref/myenv
source pythonref/myenv/bin/activate
python -m pip install pyrevm==0.3.7 eth-utils eth-abi pycryptodome
(cd js && npm ci --ignore-scripts)
bash bench/mldsa/replay_all.sh --4487
python bench/mldsa/negative/run.py > out/paired4487/negative.json
```

The default comparison uses the `original/` snapshot in the archive or [b530378](https://github.com/ZKNoxHQ/ETHDILITHIUM/commit/b530378cbeba2060f7c3c245199c66771067c4b6) in Git. For these two parameter sets, that version and the supplied ML-DSA-65 V5 archive give identical baseline execution and deployment costs. To select a different reference, pass a checkout directory or Git ref and an optional output directory after `--4487`. Running without the flag retains the earlier three-level comparison against `7cf3811`.

The [replay](../../verity/results4487/paired/replay.log) checks the four verifier ABIs and storage layouts. Per level it sends 335 distinct inputs to both revisions directly and through a minimal ERC-1967 proxy. The corpus contains 100 original KAT messages, their 100 signed 32-byte digests through each overload, 30 transcript boundary cases, four additional invalid inputs and one `setKey` call. Noble 0.5.4 generates deterministic digest signatures from published test key pairs. The boundary cases include 135–137 and 799–801 bytes of SHAKE input and contexts up to 255 bytes.

- `summary.csv` separates cold execution and transaction receipts. Each execution starts on a fresh pyrevm Cancun machine and excludes intrinsic gas, calldata charges and the EIP-7623 floor. Anvil Osaka checks the execution meter from selected traces and validates all 1,340 receipts and return values per level. For 87, the expanded key keeps the standalone digest transactions at their calldata floor.
- `deployment.csv` gives creation transaction gas, initcode length with the helper argument and runtime sizes in bytes. The Keccak helper is already installed. No proxy creation or upgrade transaction is included.
- Each level's `upgrade.log` records the kernel code hashes, reverts, storage checks and the effect of an invalid final coefficient in each successive polynomial. A late norm rejection can cost more because earlier polynomials have already been transformed. `inheritance.log` covers the internal calldata overload.
- The [independent conformance suite](negative/README.md) checks [17,595 inputs](../../verity/results4487/negative.json) across three levels. Its coverage includes all allowed context lengths, changed signatures, hint and norm boundaries, expanded key checks and additional wallet digests. The component probes exercise retained reference routines. End-to-end calls execute the deployed kernels.

See also the [ML-DSA-65 V5 results](../../verity/README.md), [earlier measurements for all three levels](validation/README.md) and [Lean proof scope](../../formal/README.md).

## Results on 100 signed digests

The [paired measurements](../../verity/results4487/paired/summary.csv) use the same test keys and calldata on both revisions. Values are mean gas per wallet call. The [deployment table](../../verity/results4487/paired/deployment.csv) gives the separate one-time cost of installing the verifier and both kernels.

| ML-DSA | Route | Cold execution before | Cold execution after | Saved | Receipt before | Receipt after |
|---|---|---:|---:|---:|---:|---:|
| 44 | Direct | 517,535.98 | 497,786.29 | 19,749.69 | 847,381.46 | 827,631.77 |
| 44 | ERC-1967 | 527,841.98 | 508,092.29 | 19,749.69 | 857,687.46 | 837,937.77 |
| 87 | Direct | 863,406.57 | 831,662.63 | 31,743.94 | 2,355,696.40 | 2,355,696.40 |
| 87 | ERC-1967 | 891,782.57 | 860,038.63 | 31,743.94 | 2,355,696.40 | 2,355,696.40 |

Creation gas falls from 11,748,129 to 11,099,727 for ML-DSA-44 and from 12,682,403 to 11,730,839 for ML-DSA-87. Both constructors expand the forward kernel and reconstruct the first 56 matrix blocks from a template. The constructor checks the template data and the final runtime against their expected hashes.

## Implementation

- Each full response window contains twelve fields. ML-DSA-44 accepts 18-bit values from 79 through 262,065 and ML-DSA-87 accepts 20-bit values from 121 through 1,048,455. A failed norm check returns a dedicated marker. Each successful transform returns 3,080 bytes, including an eight-byte prefix and 128 consecutive 192-bit payloads.
- On the first SHAKE block, SampleInBall packs 39 draws on 44 or 60 draws on 87 into a 128-byte record. When more input is needed, the full sampler restarts and passes the resulting 2,048-byte polynomial to the same transform.
- The matrix row kernel reads its hint mask from the unused first header slot of the local key copy. The 44 kernel writes 192 bytes of packed six-bit values per row. The 87 kernel writes 128 bytes of four-bit values. The outputs go straight into the final SHAKE input.
- The verifiers check each expanded-key header, the helper code hash, the success of each kernel call and the exact return length. ETHDilithium retains its original response decoder.

## Integration

| Parameter set | Contract | Expanded key, bytes | Signature, bytes | Matrix runtime, bytes | Forward runtime, bytes | Initcode with argument, bytes |
|---|---|---:|---:|---:|---:|---:|
| ML-DSA-44 | [ZKNOX_dilithium](../../src/ZKNOX_dilithium.sol) | 21,216 | 2,420 | 23,524 | 21,166 | 36,625 |
| ML-DSA-65 | [ZKNOX_dilithium65](../../src/ZKNOX_dilithium65.sol) | 38,112 | 3,309 | 23,487 | 22,282 | 38,366 |
| ML-DSA-87 | [ZKNOX_dilithium87](../../src/ZKNOX_dilithium87.sol) | 67,680 | 4,627 | 24,447 | 22,491 | 38,060 |

Use the existing Keccak-f[1600] helper address as the only constructor argument. The constructor creates the matrix kernel followed by the fused forward kernel. The ML-DSA-87 matrix runtime has 129 bytes of headroom under EIP-170. Keep the size tests enabled when changing the generator or compiler profile.

Both `verify` overloads, `setKey` and the empty storage layout are unchanged. Deploy each implementation through its constructor to populate the immutable addresses. Check any implementation code hash allowlist. The proxy fixture changes the implementation slot directly and verifies a storage sentinel. A wallet's own upgrade authorization still requires integration testing.

## Tests

Run the following from the repository root with Foundry 1.7.1 and Solidity 0.8.30. The default profile uses via IR, one million optimizer runs and Osaka. The focused run exercises the KATs, kernel deployment, malformed kernel outputs, hint parsing and differential response decoding. It also runs the independent oracle suites and final challenge comparisons. Forge uses the existing FFI configuration to read the Keccak fixture.

```bash
if [ -e .git ]; then
    git submodule update --init --recursive
fi
bash bench/mldsa/check.sh
bash bench/mldsa/fuzz_all.sh
```

For the full suite, install the existing Python signer dependencies before running Forge.

```bash
python3 -m venv pythonref/myenv
pythonref/myenv/bin/python -m pip install -r pythonref/requirements.txt
forge test -vv
```

## Independent oracle tests

The suites in `test/oracle_*.t.sol` compare all three levels against [a standalone Python implementation of FIPS 204](../../pythonref/oracle/fips204.py) and Noble. The harnesses also test intermediate values in signature-shaped buffers with random surrounding bytes.

| Suites (44, 65, 87) | Reference | Inputs |
|---|---|---|
| `OracleW1Boundary` | `fips204.py` | w1 of the kernel path for keys solved so that w' = A z - c t1 hits r0 = gamma2, r0 = 1 - gamma2, r0 in {0, 1} and the wrap of the last interval |
| `OracleZDecoder` | FIPS 204 norm bound | seven invalid values and seven valid limits at every field position, planted groups and inputs made of limits, with the verdict and every lane checked |
| `OracleHints` | `fips204.py`, Alg. 21 in Solidity | 600 encodings per level from the model, structured fuzzing against the transcription |
| `OracleSampleInBall` | `fips204.py` | 1,000 challenges per level |
| `OracleE2E` | noble, cross-checked by `fips204.py` | 104 signature, message and context variants per level, both `verify` entries, SHAKE256 rate and 800-byte transcripts |

The 44 and 87 oracle adapters call the fused transform with full-width input rows. The [packed decoder checks](../../verity/check_packed.py) compare those results and the packed response path with the retained standalone transform. The [draw checks](../../verity/check_draw4487.py) cover compact records and refills. The public entry points are checked separately in end-to-end tests.

Regenerate the deterministic vectors from a clean checkout and run the suites with the locked JavaScript dependencies.

```bash
(cd js && npm ci --ignore-scripts)
python3 pythonref/oracle/gen_vectors.py
node js/gen_oracle_e2e.js
python3 pythonref/oracle/check_e2e.py
git diff --exit-code test/KAT/oracle
forge test --match-path 'test/oracle_*' -vv
```

`check_e2e.py` also rebuilds each expanded key from the FIPS public key and compares it with the blob written by the repository's JS tooling.

## Differential checks and batch costs

The forward microbenchmark in `stages.py` sends full-width polynomials through the raw challenge branch of each fused kernel. The matrix benchmark packs all inputs into 3,080-byte slots before timing and removes the folded phase bias afterwards for an exact comparison with Solidity. Use the end-to-end replay for the cost of response decoding, compact draws and transcript processing.

Use Python 3.12 and put solc 0.8.30 on PATH. The following scripts operate locally. They compare full kernel outputs with the retained Solidity routines. The batch benchmark checks matching output hashes, measures both cold and warm starts and includes per-row copies. For each level it ends at the phase output to keep the arithmetic stages comparable. The matrix differential check additionally tests the complete deployed kernel against a scalar hint oracle. Caller memory is pre-expanded. Its results have a different scope from the validation execution table.

```bash
source pythonref/myenv/bin/activate
python -m pip install pyrevm==0.3.7 eth-utils eth-abi pycryptodome
python bench/mldsa/inheritance65.py
python pythonref/ntt_mont/check_hint16.py
python bench/mldsa/forward_equivalence.py
python bench/mldsa/forward_compare.py
for level in 44 65 87; do python verity/check_packed.py "$level"; done
python verity/check_packed44.py
for level in 44 65 87; do python verity/check_image.py "$level"; done
python verity/check_draw4487.py
python verity/check_hints4487.py
python bench/mldsa/decoder_compare.py
python bench/mldsa/decoder4487_compare.py
python bench/mldsa/sample_compare.py
python bench/mldsa/sample4487_compare.py
python bench/mldsa/matrix_compare.py
python bench/mldsa/stages.py
python pythonref/ntt_mont/model_ntt_dot.py
```

## Regenerating the Solidity sources

Run `bash verity/rebuild.sh` with the pinned Lean and Verity toolchain to rebuild the three levels from source. The Python generators below read the committed Verity outputs in `verity/generated/`. The Solidity regeneration commands work without Lean.

The historical filenames ending in 65 also serve the other parameter sets. Run in a clean checkout and review the diff after regeneration.

```bash
set -e
gen=pythonref/ntt_mont
python "$gen/gen_ntt_dot.py" > src/ZKNOX_NTT_dilithium_dot.sol
python "$gen/gen_forward65.py" > src/ZKNOX_forward65.sol
for level in 44 65 87; do
    python "$gen/gen_fused65.py" "$level" > "src/ZKNOX_fused$level.sol"
    python "$gen/gen_matrix65.py" "$level" > "src/ZKNOX_matrix$level.sol"
    python "$gen/gen_core_dot.py" "$level" > "src/ZKNOX_dilithium${level#44}_core_dot.sol"
done
python "$gen/gen_frames4487.py"
python verity/renderDraw4487.py
python verity/renderImages4487.py
forge fmt src/ZKNOX_NTT_dilithium_dot.sol src/ZKNOX_forward65.sol src/ZKNOX_fused*.sol src/ZKNOX_matrix*.sol src/ZKNOX_dilithium*_core_dot.sol
git diff -- src
```
