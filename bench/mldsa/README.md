# ML-DSA verification on the EVM

ML-DSA-44 and 87 share a forward NTT kernel. ML-DSA-65 fuses response decoding and the forward NTT. Each parameter set has its own fused matrix product and inverse NTT kernel. The constructor deploys both kernels with immutable addresses. All transforms are recomputed from the existing expanded key and signature on every call. No per-key state or migration is required.

## Measuring this revision

See the [ML-DSA-65 Verity measurements and reproduction steps](../../verity/README.md), [earlier measurements for all three levels](validation/README.md) and [Lean proof scope](../../formal/README.md). Run `bash bench/mldsa/replay_all.sh` to compare against the [last branch commit with independent oracles](https://github.com/ZKNoxHQ/ETHDILITHIUM/commit/7cf3811090c9fd675d10b377860d6c02a32d9340). The script accepts a Git ref or local checkout as its first argument. It checks all four ABIs and storage layouts, then replays identical calldata directly and through an ERC-1967 proxy on Osaka. The detailed CSVs are generated under `out/validation`.

### Specialized verification kernels

- Both ports deploy the standalone bounded forward schedule. The response decoder maps a field f to q + gamma1 − f. Its 64-bit lanes lie in [8,249,346, 8,511,489] on 44 and [7,856,130, 8,904,705] on 87. The sampler produces canonical coefficients. Both therefore satisfy the strict bound of 2q required by the forward kernel.
- The response decoder handles twelve coefficients per full window, 27 bytes at 18 bits for 44 and 30 bytes at 20 bits for 87. The norm tests use the appropriate beta for each level. The original 44 decoder stays in the ETHDilithium path.
- SampleInBall consumes batches of 20 accepted draws. A leading zero operation pads the 39 draws of 44. Level 87 uses exactly 60 draws. Both retain the full sponge refill path.
- The matrix row kernel consumes its hint mask in the unused first header slot of the local copy. It returns 192 bytes of packed six-bit values on 44 or 128 bytes of four-bit values on 87 directly into the final SHAKE input. The 87 hint writer reuses a fixed four-iteration loop to fit under EIP-170.
- The generated callers check every expanded-key header and validate the success flag and return length of each kernel call. All key material still arrives in calldata. Kernels contain code and parameter constants only.

## Integration

| Parameter set | Contract | Expanded key, bytes | Signature, bytes | Matrix runtime, bytes | Initcode with argument, bytes |
|---|---|---:|---:|---:|---:|
| ML-DSA-44 | [ZKNOX_dilithium](../../src/ZKNOX_dilithium.sol) | 21,216 | 2,420 | 23,334 | 42,829 |
| ML-DSA-65 | [ZKNOX_dilithium65](../../src/ZKNOX_dilithium65.sol) | 38,112 | 3,309 | 23,487 | 36,722 |
| ML-DSA-87 | [ZKNOX_dilithium87](../../src/ZKNOX_dilithium87.sol) | 67,680 | 4,627 | 24,516 | 44,709 |

Pass the Keccak-f[1600] helper address as the only constructor argument. To reproduce the V7 ML-DSA-65 gas figures, use `bash verity/test.sh` or set `MLDSA65_PACKED=1` for `upgrade65.py` and its follow-up measurements. Set `MLDSA65_BASE_V6=1` for a V6 reference implementation. Use `MLDSA65_PACKED=v6` to measure the current verifier with the V6 helper. The all-level replay defaults to the legacy helper. Each verifier deploys its matrix kernel followed by a forward kernel of 15,983 bytes for levels 44 and 87 or 20,385 bytes for level 65. ML-DSA-65 reconstructs the matrix from a compressed template and expands the fused kernel once during creation. The ML-DSA-87 matrix runtime has 60 bytes of headroom under EIP-170. Keep the size tests enabled when changing the generator or compiler profile.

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

## Independent oracle tests

The suites of `test/oracle_*.t.sol` compare the three levels with references that share no code with the verifiers: [`pythonref/oracle/fips204.py`](../../pythonref/oracle/fips204.py), written from FIPS 204 with the Python standard library only, and noble post-quantum. The harnesses call the internal stages in the order and with the memory layout of `_verifyTranscript`, on signature-shaped buffers whose foreign bytes are random.

| Suites (44, 65, 87) | Reference | Inputs |
|---|---|---|
| `OracleW1Boundary` | `fips204.py` | w1 of the kernel path for keys solved so that w' = A z - c t1 hits r0 = gamma2, r0 = 1 - gamma2, r0 in {0, 1} and the wrap of the last interval |
| `OracleZDecoder` | FIPS 204 norm bound | seven invalid values and seven valid limits at every field position, planted groups, inputs made of limits; verdict and every lane |
| `OracleHints` | `fips204.py`, Alg. 21 in Solidity | 600 encodings per level from the model, structured fuzzing against the transcription |
| `OracleSampleInBall` | `fips204.py` | 1,000 challenges per level |
| `OracleSampleInBallStream` | `fips204.py` (`sample_in_ball_stream`) | the in-place samplers on 400 crafted first blocks per level, served by a stub helper (`OracleStreamHelper`) and followed by 0x01 bytes, around the point where 128 index bytes no longer suffice; about half need the streaming restart, which a real challenge practically never reaches |
| `OracleE2E` | noble, cross-checked by `fips204.py` | 104 signature, message and context variants per level, both `verify` entries, SHAKE256 rate and 800-byte transcripts |

The oracle harness deploys the standalone forward transform used by levels 44 and 87. The [fused level-65 checks](../../verity/check_packed.py) compare both entries against this transform. It uses the specialized FIPS decoder on level 44. SampleInBall checks the in-place sampler and the retained compact routine against the same independent vectors. The four-way Lean replay includes all 312 oracle variants.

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

The standalone forward microbenchmark in `stages.py` takes expanded inputs. For ML-DSA-65 the matrix benchmark prepares six 3,080-byte slots before timing and removes the folded phase bias after timing to compare all raw words with the reference. Use the complete [Verity replay](../../verity/README.md) to measure the fused ML-DSA-65 path.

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

Run `bash verity/rebuild.sh` first to compile the ML-DSA-65 Verity sources. The Python generators below read the committed outputs in `verity/generated/`.

The historical filenames ending in 65 also serve the other parameter sets. Run in a clean checkout and review the diff after regeneration.

```bash
set -e
gen=pythonref/ntt_mont
python "$gen/gen_ntt_dot.py" > src/ZKNOX_NTT_dilithium_dot.sol
python "$gen/gen_forward65.py" > src/ZKNOX_forward65.sol
python "$gen/gen_fused65.py" > src/ZKNOX_fused65.sol
for level in 44 65 87; do
    python "$gen/gen_matrix65.py" "$level" > "src/ZKNOX_matrix$level.sol"
    python "$gen/gen_core_dot.py" "$level" > "src/ZKNOX_dilithium${level#44}_core_dot.sol"
done
python "$gen/gen_frames4487.py"
forge fmt src/ZKNOX_NTT_dilithium_dot.sol src/ZKNOX_forward65.sol src/ZKNOX_fused65.sol src/ZKNOX_matrix*.sol src/ZKNOX_dilithium*_core_dot.sol
git diff -- src
```
