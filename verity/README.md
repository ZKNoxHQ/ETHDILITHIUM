# ML-DSA-65 in Verity, second optimization pass

The largest gain is at deployment. The constructor reconstructs 56 repeated sections of the matrix program from one template. This frees enough space to include the 15,983-byte forward program literally, eliminating its decompression loop in ML-DSA-65. The matrix and forward helpers remain immutable and stateless.

The [Verity source](Response65.lean) defines four contracts. [Emit.lean](Emit.lean) compiles their word functions with LFG Labs Verity, specializes fixed positions and emits [Yul](generated/). Solidity retains both public verification overloads, `setKey`, the constructor parameter and the helper hash check. The NTT schedules and SHAKE implementation retain their existing generators. The expanded public key is 38,112 bytes and the signature is 3,309 bytes. The ABI and empty storage layout are unchanged.

## Measurements

The reference is the first Verity revision, `f18d9033b6373093a0ecc2dc5ce1ec8d396fabc0`. Measurements use identical inputs, Solidity 0.8.30 via IR, one million optimizer runs, Anvil 1.7.1 and Osaka. Each mean covers 100 signatures. Cold execution excludes the intrinsic transaction cost and calldata floor. Receipts include both. See the [summary](results/summary.csv), [paired calls](results/execution.csv), [receipts](results/receipts.csv) and [upgrade checks](results/upgrade.log).

| Gas per call | First pass | Second pass | Saved |
|---|---:|---:|---:|
| Wallet execution, direct | 615,634.00 | 615,224.27 | 409.73 |
| Wallet execution, ERC-1967 | 631,497.00 | 631,087.27 | 409.73 |
| Wallet receipt, either route | 1,364,881.20 | 1,364,881.20 | 0.00 |
| FIPS execution, 32-byte messages, direct | 616,028.00 | 615,618.27 | 409.73 |
| FIPS execution, variable messages, direct | 894,610.42 | 894,204.94 | 405.48 |
| FIPS receipt, variable messages, direct | 1,517,487.36 | 1,517,238.71 | 248.65 |

On the wallet overload, every signed digest saved between 294 and 518 execution gas. The transaction data floor bound all 100 wallet receipts. The ERC-1967 test changes the implementation slot in a local fixture and checks a sentinel. Wallet-specific access control remains outside this test.

| Deployment | First pass | Second pass | Reduction |
|---|---:|---:|---:|
| Creation gas including both kernels | 12,320,065 | 11,742,282 | 577,783 |
| Verifier runtime in bytes | 14,153 | 14,077 | 76 |
| Matrix runtime in bytes | 24,218 | 24,218 | 0 |
| Forward runtime in bytes | 15,983 | 15,983 | 0 |
| Initcode with helper argument in bytes | 46,202 | 42,346 | 3,856 |
| [Inherited test contract](results/inheritance.log) initcode in bytes | 49,086 | 45,179 | 3,907 |

The inherited test fixture has 3,973 bytes left below 49,152. The implementation itself has 6,806 bytes left. The matrix has 358 bytes left below the runtime limit. Its hash changes. Review any implementation allowlists before upgrading. No network deployment is required to reproduce the measurements.

The [additional comparison](results/cumulative.csv) starts at [b530378cbeba](https://github.com/ZKNoxHQ/ETHDILITHIUM/commit/b530378cbeba2060f7c3c245199c66771067c4b6). On that branch the wallet mean was 618,041.67 and creation cost 12,067,004. The two passes together save 2,817.40 execution gas on average and 324,722 gas at creation.

## What changed

- **Hints.** A subtraction of packed cumulative counts gives the six row lengths. A single high-bit test on both words, followed by the weight check, rejects decreasing counts. The dispatcher checks widths of the same parity together, ordering common widths first. Widths 1 through 13 use dedicated cases. The generic path handles empty rows and widths 14 through 55. Retaining a dedicated case for 13 removed two observed regressions.
- **SampleInBall.** The [sampler](generated/sample.yul) reuses the unused part of the challenge slot for SHAKE output and guard bytes. It packs both sign constants into a single word, clears 52 input words and writes the remaining coefficients in increasing order. When the initial stream runs out, the fallback clears all 64 words and calls the streaming implementation. The [differential test](../bench/mldsa/sample_compare.py) starts with nonzero memory.
- **Matrix.** Four delta swaps transpose the 256 hint bits once per row. The terminal store consumes the hint bitset and three live constants directly, removing four stack copies. A row now takes 40,957 gas, down from 40,969. The six rows save 72 gas per verification.
- **Constructor.** The [generator](../pythonref/ntt_mont/gen_matrix65.py) normalizes four PUSH immediates with leading zeroes, making all 56 regular sections exactly 254 bytes long. A 6,785-byte compressed seed expands to 11,256 bytes. The [constructor Yul](generated/image.yul) copies the 109-byte header, adjusts key, split and output addresses, inserts six 24-bit values per section, then copies the remaining suffix. The constructor checks both the seed hash and the final image hash before CREATE. [An independent check](check_image.py) compiles the expansion with solc, compares all 24,218 bytes against the generated program and exercises four alternate coefficient tables.
- **Response decoder.** The first Verity pass uses three overlapping loads, a truncated product and three cyclic products to place 12 unsigned 20-bit fields in four lanes. This schedule is unchanged. The [model](../pythonref/ntt_mont/model_ntt_dot.py) checks bit placement, carry bounds and guard bytes.

## Compilation and proof scope

Verity lowers the word functions through `compileStmtList`. Lean builds host statements using Verity’s Yul syntax tree and pretty printer. The decoder, hint dispatcher, sampler and constructor use inline Yul compiled by solc. A restricted Lean stack emitter lowers the [terminal matrix block](generated/phase.yul) to [bytecode](generated/phase.hex) for the existing matrix schedule. A [three-way check](check_phase.py) compares that exact suffix to solc's Yul lowering and a scalar oracle.

[Order.lean](Order.lean) and [Bridge.lean](Bridge.lean) prove the packed order predicate for widths 5 through 13 and the cumulative counter validation, including exact decoded row lengths for accepted counters. The proofs connect to the executable Verity functions at the dispatcher inputs. [SamplePrefix.lean](SamplePrefix.lean) proves that the reduced initial clear preserves the 256 coefficients given accepted draw bounds and sequential scalar updates. The [axiom report](results/lean.log) records the native evaluation dependency of Lean's `bv_decide`.

The proof scope excludes pointer arithmetic, MCOPY behavior, the compiler, the custom stack emitter and full FIPS 204 equivalence. The MULMOD intrinsic assumes standard EVM semantics. The implementation has undergone local differential testing and has no independent audit.

## Reproduce

Run from the repository root. A source ZIP includes snapshots of the Solidity submodules. A Git checkout needs `git submodule update --init --recursive`. The Verity project has its own toolchain, separate from the existing `formal/` project. The regeneration script fetches [LFG Labs Verity](https://github.com/lfglabs-dev/verity/tree/ab64f5c457402b63f499b6b3a3fe78a5b9098239) at the pinned revision. Set `VERITY_DIR` to an existing checkout of that revision to reuse it. The small Lake project imports only the compiler and DSL modules needed by these kernels. The registry context declaration follows upstream `Contracts.Common` under the [MIT license](Verity-LICENSE.md).

Use Lean 4.36.0 via elan, Foundry 1.7.1, solc 0.8.30 on PATH, Python 3.12 and Node 24. The pre-generated Solidity sources also work without Lean.

```bash
python3 -m venv pythonref/myenv
source pythonref/myenv/bin/activate
python -m pip install -r pythonref/requirements.txt
python -m pip install pyrevm==0.3.7 eth-abi==6.0.0 eth-utils==6.0.0 pycryptodome==3.23.0
(cd js && npm ci --ignore-scripts)
bash verity/rebuild.sh
bash verity/test.sh
```

The test script defaults to the first Verity revision in Git history. For the ZIP, replace the last line with `bash verity/test.sh reference`. For the two-pass comparison use `bash verity/test.sh b530378cbeba` from Git or `bash verity/test.sh original` from the ZIP. Output goes to `out/verity-tests`. The [recorded results](results/) use the same test programs. The main validation sets overlap.

| Check | Result |
|---|---|
| [Decoder](results/decoder.log) | 5,120 boundary cases on dirty memory |
| [Hints](results/hints.log) | 21,262 encodings, 7,491 accepted with matching masks and 13,771 rejected |
| [Sampler](results/sample.log) | 4,096 full outputs in dirty memory, 768 sign projections and 12,288 rejection checks |
| [Constructor](results/image.log) | All 24,218 bytes matched, plus four synthetic tables and two guard words |
| [Matrix](results/matrix.log) | 3,336 matching rows, including unrestricted inputs |
| [Phase](results/phase.log) | 2,752 matching rows across the three implementations |
| [Noble 0.5.4](results/noble.json) | 5,681 ML-DSA-65 inputs, including 645 accepted, 5,024 rejected and 12 length or context reverts |
| [Foundry](results/forge.log) | 97 tests passed across 29 suites for ML-DSA-65, Ledger compatibility, oracles, benchmarks, SHAKE refills and challenge comparison |
| [Osaka](results/upgrade.log) | 335 distinct calls, two versions and two routes, 1,340 transaction receipts and call results |
