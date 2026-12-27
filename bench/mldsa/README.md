# ML-DSA verification on the EVM

All three parameter sets fuse hint decoding, response decoding, norm checks and the forward NTT into one stateless kernel per level. A separate matrix kernel computes the row product, inverse NTT and high bits. Both addresses are immutable. Keys and signatures keep their existing wire format. No per-key installation is required.

## Measuring whole transactions (V25)

The [V25 report](../../verity/V25.md) covers the receipt of a complete transaction under the Osaka and Glamsterdam gas rules, the wire format of the key and the EIP-8141 model. [tx/README.md](tx/README.md) describes the harness and its commands. Run `bash verity/testV25.sh` from the repository root.

## Measuring V23 on ML-DSA-44 and ML-DSA-87

The [V23 report](../../verity/V23.md) separates cold call execution, transaction receipts and the minimum gas limit required at the proxy. The scripts use `referenceV22/src` from the ZIP or commit `6823afd` from a checkout. Run these commands at the repository root with the V20 dependencies.

```bash
bash bench/mldsa/replay4487_v23.sh out/v23
python3 bench/mldsa/check4487_v23.py out/v23
python3 bench/mldsa/segments87.py --v23 referenceV22 out/v23/profile.csv
python3 bench/mldsa/proxy_budget23.py out/v23
```

The third command uses the extracted ZIP. In a Git checkout, omit the two arguments after `--v23` to use the Git baseline and the archived V23 profile. Use `bash verity/testV23.sh` to run the component, replay and Foundry checks together.

## Measuring V22 on ML-DSA-65

The [V22 report](../../verity/V22.md) covers the direct Lean matrix backend and the response decoder. The replay compares the same signatures on V20 and V22 with the V20 SHAKE helper. Run from the repository root with `referenceV20/src` from the ZIP or the V20 commit in Git history.

```bash
bash bench/mldsa/replay65_v22.sh out/v22
python3 bench/mldsa/check65_v22.py out/v22
```

Run `bash verity/testV22.sh` for the component checks and Forge tests as well.

## Reproducing V20 at aa9870a

The [V20 report](../../verity/V20.md) lists dependencies, gas totals and coverage. The paired replay compares all three levels with `bf888c1`, using identical inputs directly and through a minimal ERC-1967 proxy on Osaka. It checks all four ABIs and storage layouts, receipts, warm calls and forwarding limits. It uses `referenceV19/src` from the ZIP or the baseline Git commit. The optional positional arguments are a baseline checkout or Git ref and an output path.

```bash
base=bf888c189f78c5b09c7cffdba1bcda06f063e3de
if [ -d referenceV19/src ]; then base=referenceV19; fi
MLDSA65_PACKED=1 bash bench/mldsa/replay_all.sh --v20 "$base" out/v20
MLDSA65_PACKED=v19 bash bench/mldsa/replay_all.sh --v20 "$base" out/v20/reuse
python bench/mldsa/check_v20.py out/v20 | cmp - verity/resultsV20/budgets.csv
python bench/mldsa/targets.py out/v20 | cmp - verity/resultsV20/targets.csv
python bench/mldsa/distribution87.py out/v20 | cmp - verity/resultsV20/distribution87.csv
python bench/mldsa/segments87.py | cmp - verity/resultsV20/segments87.csv
```

The V20 replay with the latest helper also uses Anvil call traces for [stage attribution](../../verity/resultsV20/profile.csv). Each verification starts cold. The host column includes memory expansion, account access and call overhead.

### Specialized verification kernels

[Direct87.lean](../../verity/Direct87.lean) assembles all three matrix runtimes. The [V20 notes](../../verity/V20.md) and [V22 notes](../../verity/V22.md) explain the phase link, the independent bytecode check and the cold gas figures.

- ML-DSA-44 decodes 18-bit fields and uses beta 78. ML-DSA-65 and 87 decode 20-bit fields with beta 196 and 120 respectively. A valid row produces a 3,080-byte compact transform. The original 44 decoder stays in the ETHDilithium path.
- SampleInBall consumes 39, 49 or 60 draws. The challenge path retains full sponge refills. The hint parser consumes a 32-byte ignored prefix and returns 4, 6 or 8 masks.
- The matrix row kernel consumes each mask in the unused first header slot of the local copy. It returns 192 bytes of packed six-bit values on 44 or 128 bytes of four-bit values on 65 and 87 directly into the final SHAKE input.
- The callers check every expanded-key header and validate the success flag and return length of each kernel call. All key material still arrives in calldata.

## Integration

| Parameter set | Contract | Expanded key, bytes | Signature, bytes | Matrix runtime, bytes | Initcode with argument, bytes |
|---|---|---:|---:|---:|---:|
| ML-DSA-44 | [ZKNOX_dilithium](../../src/ZKNOX_dilithium.sol) | 21,216 | 2,420 | 23,176 | 25,759 |
| ML-DSA-65 | [ZKNOX_dilithium65](../../src/ZKNOX_dilithium65.sol) | 38,112 | 3,309 | 22,818 | 26,877 |
| ML-DSA-87 | [ZKNOX_dilithium87](../../src/ZKNOX_dilithium87.sol) | 67,680 | 4,627 | 24,576 | 29,289 |

Pass the Keccak-f[1600] helper address as the only constructor argument. V20 and V22 use the same SHAKE helper. Use `MLDSA65_PACKED=v19` to reuse V19. All three verifiers also accept V18, V17, V16, V15, V12, V11, V10, V9, V8, V7 and the original helper. Level 65 also supports V6. Each verifier deploys its matrix kernel followed by a fused kernel of 21,182, 21,266 or 24,065 bytes respectively. Both kernels are reconstructed from compressed templates. The ML-DSA-87 matrix runtime uses all 24,576 bytes allowed by EIP-170. Keep the size tests enabled when changing the generator or compiler profile.

Both verify overloads, setKey and the storage layout are unchanged. Deploy the new implementation through its constructor to populate the immutable addresses. Check any implementation codehash allowlist and test the wallet's own upgrade authorization. ETHDilithium retains its original response decoder. The gas comparison covers the three FIPS verifiers.

## Tests

Run the following from the repository root with Foundry 1.7.1 and Solidity 0.8.30. The default profile uses via IR, one million optimizer runs and Osaka. The focused run exercises the KATs, kernel deployment, malformed kernel outputs, hint parsing and differential response decoding. It also runs the independent oracle suites and final challenge comparisons. Forge uses the existing FFI configuration to read the Keccak fixture.

```bash
git submodule update --init --recursive
bash bench/mldsa/check.sh
bash bench/mldsa/fuzz_all.sh
```

For the full suite, install the existing Python signer dependencies before running Forge.

```bash
python3 -m venv pythonref/myenv
pythonref/myenv/bin/python -m pip install -r pythonref/requirements.txt
forge test -vv
```

## Upgrade from the upstream oracle commit

Run `bash bench/mldsa/upgrade_87a400f.sh` to check a single upgrade from `87a400fc5c7561210e7436224762e9fc82953232` with the original V12 helper and with V20. The [paired results](../../verity/V20.md) separate execution gas from transaction receipts. The script compares four ABIs and storage layouts, checks exact return and revert data, and replays 335 calls per level directly and through ERC-1967.

## Independent oracle tests

The suites of `test/oracle_*.t.sol` compare the three levels with references that share no code with the verifiers: [`pythonref/oracle/fips204.py`](../../pythonref/oracle/fips204.py), written from FIPS 204 with the Python standard library only, and noble post-quantum. Inputs are signature-shaped buffers whose foreign bytes are random. Since the Verity ports, `_verifyTranscript*` decodes hints and responses in the fused forward kernel and draws the challenge with `_prepareChallenge*`. `OracleW1Boundary`, `OracleZDecoder`, `OracleSampleInBall`, `OracleSampleInBallStream` and `OracleHints` at 65 and 87 therefore exercise the retained Solidity stages (`_unpackZRotCalldata*`, `_sampleChallengeInPlace*`, `_matrixCore*`, `_parseHintCalldata65/87`), except for the matrix kernel and `_matrixRowsAt*`. `OracleHints` at 44 also covers the hint parser of the ETH verifier. `OracleChallengeStream`, `OracleHintFrame` and `OracleResponseRows` call the production entries with the layout of `_verifyTranscript*`.

| Suites (44, 65, 87) | Reference | Inputs |
|---|---|---|
| `OracleW1Boundary` | `fips204.py` | w1 of the kernel path for keys solved so that w' = A z - c t1 hits r0 = gamma2, r0 = 1 - gamma2, r0 in {0, 1} and the wrap of the last interval |
| `OracleZDecoder` | FIPS 204 norm bound | seven invalid values and seven valid limits at every field position, planted groups, inputs made of limits; verdict and every lane |
| `OracleHints` | `fips204.py`, Alg. 21 in Solidity | 600 encodings per level from the model, structured fuzzing against the transcription |
| `OracleSampleInBall` | `fips204.py` | 1,000 challenges per level |
| `OracleSampleInBallStream` | `fips204.py` (`sample_in_ball_stream`) | the in-place samplers on 400 crafted first blocks per level, served by a stub helper (`OracleStreamHelper`) and followed by 0x01 bytes, around the point where 128 index bytes no longer suffice; about half need the streaming restart, which a real challenge practically never reaches |
| `OracleE2E` | noble, cross-checked by `fips204.py` | 104 signature, message and context variants per level, both `verify` entries, SHAKE256 rate and 800-byte transcripts |
| `OracleChallengeStream` | `fips204.py` (`sample_in_ball_stream`) | the same 400 crafted first blocks through `_prepareChallenge*` and the 128-byte draw entry or the 2048-byte refill entry of the fused kernel, in poisoned scratch; the output must equal the kernel's raw entry on the compact sampler's polynomial, itself checked against the model digest |
| `OracleHintFrame` | `fips204.py` | the 600 encodings of `OracleHints` as hint frames of the fused kernel behind a random 32-byte prefix: the marker 1 or the k masks |
| `OracleResponseRows` | FIPS 204 norm bound | seven invalid values and seven valid limits at every field position through the response entry of the fused kernel, ignored prefix stirred, rows made of limits; accepted rows must equal the raw entry on the lanes q + gamma1 - f |
| `HelperMatrixE2E` | noble | the `OracleE2E` variants under every Keccak-f[1600] runtime the constructor accepts: 14 at 65 and 13 at 44 and 87, with V6 refused by the latter two |
| `VerifyInternalDirty` | noble | the `OracleE2E` variants through `verifyInternal` of an inheriting contract, 128 KiB of junk above the free pointer, two verifications per frame |

`HelperMatrixShakeTest` compares all 14 runtimes with the Solidity sponge of `ZKNOX_shake.sol` on 1,404 SHAKE256 input lengths (every length up to 1,100 except 800, every rate boundary up to 64 blocks, longer pseudo-random lengths) and with the original helper on 64 raw permutation states.

The oracle harness deploys the fused kernel for each level. The [packed checks](../../verity/check_packed.py) compare the raw and packed response entries against the standalone bounded forward transform. SampleInBall checks the in-place sampler and the retained compact routine against the same independent vectors. The four-way Lean replay includes all 312 oracle variants.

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

The standalone forward microbenchmark in `stages.py` takes expanded inputs. The matrix benchmark prepares five, six or eight 3,080-byte slots before timing and removes the folded phase bias after timing to compare all raw words with the reference. Use the complete [Verity replay](../../verity/README.md) to measure the fused ML-DSA-65 path.

Use Python 3.12 and put solc 0.8.30 on PATH. The following scripts operate locally. They compare full kernel outputs with the retained Solidity routines. The batch benchmark checks matching output hashes, measures both cold and warm starts and includes per-row copies. For each level it ends at the phase output to keep the arithmetic stages comparable. The matrix differential check additionally tests the complete deployed kernel against a scalar hint oracle. Caller memory is pre-expanded. Its results have a different scope from the validation execution table.

```bash
source pythonref/myenv/bin/activate
python -m pip install pyrevm==0.3.7 eth-utils eth-abi pycryptodome
python bench/mldsa/inheritance65.py
python pythonref/ntt_mont/check_hint16.py
python bench/mldsa/forward_equivalence.py
python bench/mldsa/forward_compare.py
python verity/check_packed.py
python bench/mldsa/decoder_compare.py
python bench/mldsa/decoder4487_compare.py
python bench/mldsa/sample_compare.py
python bench/mldsa/sample4487_compare.py
python bench/mldsa/matrix_compare.py
python bench/mldsa/stages.py
python pythonref/ntt_mont/model_ntt_dot.py
```

## Regenerating the Solidity sources

Run `bash verity/rebuild.sh` first to compile the Verity sources for all three levels. The Python generators below read the committed outputs in `verity/generated/`.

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
forge fmt src/ZKNOX_NTT_dilithium_dot.sol src/ZKNOX_forward65.sol src/ZKNOX_fused*.sol src/ZKNOX_matrix*.sol src/ZKNOX_dilithium*_core_dot.sol
git diff -- src
```
