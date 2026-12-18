# ML-DSA verification on the EVM

The three FIPS verifiers share a forward NTT kernel. Each parameter set has its own fused matrix product and inverse NTT kernel. The constructor deploys both kernels with immutable addresses. All transforms are recomputed from the existing expanded key and signature on every call. No per-key state or migration is required.

## End-to-end execution gas

These measurements use identical calldata for each before/after pair, a cold initial access to each helper and the default Osaka profile. The numbers cover execution inside the verifier, including memory expansion and calls. The transaction base cost, calldata pricing and EIP-7623 floor are excluded.

| Parameter set | KAT 0 before | KAT 0 after | Saved | Mean after, 100 KATs |
|---|---:|---:|---:|---:|
| ML-DSA-44 | 663,658 | 562,329 | 15.27% | 842,660.64 |
| ML-DSA-65 | 759,256 | 657,179 | 13.44% | 936,309.97 |
| ML-DSA-87 | 1,120,656 | 908,986 | 18.89% | 1,187,689.81 |

The baseline for ML-DSA-65 is optimization pass 10. The baselines for ML-DSA-44 and ML-DSA-87 are the corresponding verifiers in pass 12. These comparisons describe the individual optimization steps. For ML-DSA-87 the calldata floor masks the entire execution saving on a standalone KAT 0 transaction.

## Integration

| Parameter set | Contract | Expanded key, bytes | Signature, bytes | Matrix runtime, bytes | Initcode with argument, bytes |
|---|---|---:|---:|---:|---:|
| ML-DSA-44 | [ZKNOX_dilithium](../../src/ZKNOX_dilithium.sol) | 21,216 | 2,420 | 20,267 | 40,786 |
| ML-DSA-65 | [ZKNOX_dilithium65](../../src/ZKNOX_dilithium65.sol) | 38,112 | 3,309 | 21,803 | 43,423 |
| ML-DSA-87 | [ZKNOX_dilithium87](../../src/ZKNOX_dilithium87.sol) | 67,680 | 4,627 | 24,490 | 47,098 |

Use the same constructor argument, the existing Keccak-f[1600] helper address. The constructor creates the matrix kernel first, followed by the 11,668-byte forward kernel. This increases deployment gas. The ML-DSA-87 matrix runtime has 86 bytes of headroom under EIP-170. Keep the size tests enabled when changing the generator or compiler profile.

Both verify overloads, setKey and the storage layout are unchanged. An implementation upgrade requires deploying the new implementation through its constructor so the immutable addresses are populated. Tests with a minimal ERC-1967 forwarding proxy cover the implementation slot and return values. Integrators should also test their own upgrade authorization and deployment process. The Ethereum-specific verifier shares the new ML-DSA-44 response decoder. The gas table covers the FIPS verifiers only. This code is experimental and unaudited.

## Tests

Run the following from the repository root with Foundry 1.7.1 and Solidity 0.8.30. The default profile uses via IR, one million optimizer runs and Osaka. The focused run exercises the KATs, kernel deployment, malformed kernel outputs, hint parsing and differential response decoding. Forge uses the existing FFI configuration to read the Keccak fixture.

```bash
git submodule update --init --recursive
bash bench/mldsa/check.sh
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
| `OracleE2E` | noble, cross-checked by `fips204.py` | 104 signature, message and context variants per level, both `verify` entries, SHAKE256 rate and 800-byte transcripts |

The vectors are deterministic. Regenerate and compare them, then run the suites:

```bash
python3 pythonref/oracle/gen_vectors.py
node js/gen_oracle_e2e.js
python3 pythonref/oracle/check_e2e.py
git diff --exit-code test/KAT/oracle
forge test --match-path 'test/oracle_*' -vv
```

`check_e2e.py` also rebuilds each expanded key from the FIPS public key and compares it with the blob written by the repository's JS tooling.

## Differential checks and batch costs

Use Python 3.12 and put solc 0.8.30 on PATH. The following scripts operate locally. They compare full kernel outputs with the retained Solidity routines. The batch benchmark checks matching output hashes, measures both cold and warm starts and includes per-row copies. Caller memory is pre-expanded. Its results have a different scope from the end-to-end execution table.

```bash
source pythonref/myenv/bin/activate
python -m pip install pyrevm==0.3.7 eth-utils eth-abi pycryptodome
python bench/mldsa/forward_compare.py
python bench/mldsa/matrix_compare.py
python bench/mldsa/stages.py
python pythonref/ntt_mont/model_ntt_dot.py
```

## Regenerating the Solidity sources

The historical filenames ending in 65 also serve the other parameter sets. Run in a clean checkout and review the diff after regeneration.

```bash
set -e
gen=pythonref/ntt_mont
python "$gen/gen_ntt_dot.py" > src/ZKNOX_NTT_dilithium_dot.sol
python "$gen/gen_forward65.py" > src/ZKNOX_forward65.sol
for level in 44 65 87; do
    python "$gen/gen_matrix65.py" "$level" > "src/ZKNOX_matrix$level.sol"
    python "$gen/gen_core_dot.py" "$level" > "src/ZKNOX_dilithium${level#44}_core_dot.sol"
done
forge fmt src/ZKNOX_NTT_dilithium_dot.sol src/ZKNOX_forward65.sol src/ZKNOX_matrix*.sol src/ZKNOX_dilithium*_core_dot.sol
git diff -- src
```
