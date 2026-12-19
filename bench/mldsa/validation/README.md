# Verification against Noble 0.5.4

This revision integrates the optimized kernels and Lean project on top of [7cf3811](https://github.com/ZKNoxHQ/ETHDILITHIUM/commit/7cf3811090c9fd675d10b377860d6c02a32d9340). It retains both verification overloads, the expanded key format and the storage layout. No key-specific precomputation is stored. The [Lean project](../../../formal/README.md) gives the equivalence statement, assumptions and executable models.

## Production change

Noble compares the SHAKE result directly with the challenge in the signature. The old 65 and 87 paths compared Keccak-256 commitments to the two challenges. Equality of those commitments alone would require an extra collision assumption to infer byte equality.

The delivered contracts compare 32, 48 or 64 bytes directly, loading the original challenge from calldata. ML-DSA-65 ignores the lower 128 bits of the second word on both sides. The 48- and 64-byte inherited memory path also checks the actual lengths. The public ABI is unchanged.

## Independent tests from the branch

All 15 oracle suites are retained. The test harness calls the production forward kernel and ML-DSA-44 decoder. For each of 3,000 challenges it checks the in-place sampler against the compact routine and the independent Python vectors. Regenerating the twelve oracle JSON files reproduced them byte for byte. The original expectations, case generators and all five oracle test files are unchanged.

## Validation results

| Check | Scope | Recorded result |
|---|---|---|
| [Branch oracles](oracle.log) | Decompose boundaries, z, hints, challenge sampling and end-to-end decisions | 27 tests passed in 15 suites |
| [Lean](lean.log) | Clean build, transitive axiom check on 26 key statements, SHAKE and detailed fixtures | Passed |
| [Same inputs across four implementations](cross.log) | Unmodified Noble, compiled contract, compact Lean model and packed Lean model | 1,632 agreements, 699 valid and 933 invalid, all expanded bytes matched |
| [Lean replay](models.log) | 100 KATs, 100 wallet signatures, 200 modified inputs and 30 boundary cases at each level | 1,290 decisions per model, no exhausted tape |
| [Noble intermediate traces](trace.log) | 315 per level, including 333 accepted and 612 rejected signatures in total | 5,985 forward transforms and 5,670 matrix rows matched |
| [Conformance and failure cases](negative.json) | Five additional public test keys per level, independent of the KAT corpus | 17,595 inputs, including 1,935 accepted, 15,624 rejected and 36 length exceptions |
| [Components](components.log) | Response boundaries, sign bits, rejection, refill, matrix, NTT, phase and hints | 22,016 decoder boundary cases overall. Each level passed 4,096 SHAKE samples and 3,336 packed row comparisons |
| [Final comparison](challenge.log) | Mock the final helper response at its exact expected input | All 1,152 one-bit changes rejected, wrong lengths and failed calls checked |
| [Foundry](forge.log) | 60 suites on the default profile | 266 passed, 0 failed, 0 skipped |
| [Additional fuzzing](fuzz.log) | 16 fuzz targets, fixed seed, 2,048 runs per target | 74 tests passed, including 32,768 fuzz runs |
| [Upgrade and calls](replay.log) | ABI and layout of all four verifiers, inheritance, local direct calls and ERC-1967 proxy | 4,020 receipts and call results checked |

The sets overlap. The four-way run includes the 1,290-case corpus, the 30 external pure ACVP inputs supplied for levels 65 and 87 and all 312 oracle variants. For those 312 cases the Python FIPS 204 reference provides a fifth independent check of the key expansion and decision. The 44 corpus uses the repository KATs and generated cases. The fixture checks the success selector on each eligible wallet call. No tests rely on real account secrets.

The [trace suite](../trace/README.md) compares public-key components, tr, z, hints, challenge sampling, NTT, matrix residuals, inverse phases, high bits, w1, transcript, mu, final digest and decision. The largest observed absolute phase error was 893,178,662 units over 1,451,520 coefficients. This is a measurement on the corpus. [Phase.lean](../../../formal/MLDSA/Phase.lean) provides the conditional arithmetic proof.

The [negative suite](../negative/README.md) checks all 256 allowed context lengths, 136 SHAKE256 rate residues and one changed bit at each of 10,356 signature byte positions. Its overlapping checks include 16,635 hint mask cases, 3,669 first-stage outcomes, 12,804 wallet calls and 7,902 shape reverts. The EVM exposes errors for inputs that fall outside the compact-key relation. The test driver checks these separately.

## Wallet gas and upgrade compatibility

Direct, cold verification of 100 distinct signed 32-byte messages per level. Values exclude intrinsic transaction gas, calldata charges and the transaction floor. The [CSV](summary.csv) separates both ABI overloads, proxy paths, direct execution and full receipts.

| Level | 7cf3811 | Current | Saved | Current via proxy |
|---|---:|---:|---:|---:|
| 44 | 564,013.55 | 517,535.98 | 46,477.57 | 527,841.98 |
| 65 | 657,362.28 | 618,041.67 | 39,320.61 | 633,904.67 |
| 87 | 908,899.64 | 863,406.57 | 45,493.07 | 891,782.57 |

Each parameter directory contains execution and receipt CSVs, an upgrade log and an inheritance log. The proxy fixture changes the ERC-1967 implementation slot directly in a local test VM and checks a storage sentinel. Authorization and wallet-specific upgrade logic require separate integration tests. No deployment took place.

## Reproduction

Use Lean 4.19.0, Node 24, Python 3.12, Git, Foundry 1.7.1 and solc 0.8.30. The default profile uses via-IR, 1,000,000 optimizer runs and Osaka. Differential calls in pyrevm 0.3.7 run the supported instruction subset on Cancun and check return data. Gas comes from the separate Osaka replay. The full suite uses the existing FFI signer and requires the repository Python dependencies. Run from the root of a full checkout. The default gas replay needs the parent commit in the local Git history.

```bash
git submodule update --init --recursive
python3 -m venv pythonref/myenv
source pythonref/myenv/bin/activate
python -m pip install -r pythonref/requirements.txt
python -m pip install pyrevm==0.3.7 eth-abi eth-utils
bash bench/mldsa/validation/check.sh
```

For the proofs and three detailed examples alone, run `bash formal/check.sh`. For the ABI and gas replay alone, run `bash bench/mldsa/replay_all.sh` after installing the dependencies. The default baseline is `7cf3811090c9fd675d10b377860d6c02a32d9340`. The replay copies the parent sources into a temporary directory with `git archive`.

The [proof boundaries](../../../formal/README.md) matter. This release has no independent audit or formal proof of the JavaScript engine, solc output or the complete EVM execution.
