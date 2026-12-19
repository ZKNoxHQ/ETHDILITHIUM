# ML-DSA-65 in Verity, third optimization pass

The wallet verifier now takes **608,770.83 execution gas** on average. The [Solidity host](../src/ZKNOX_dilithium65.sol) passes packed responses to the forward NTT, which decodes them and checks their norm. A valid verification saves 6,453.44 gas compared with the second Verity pass. Standalone wallet transactions still hit the calldata floor.

## Measurements

The reference is `6a5aec6984b6ae952dd03ceda486bab8ec6150d9`. Each mean covers 100 identical signed inputs per revision with Solidity 0.8.30 via IR, one million optimizer runs, Anvil 1.7.1 and Osaka. Cold execution excludes intrinsic gas and the transaction floor. Receipts include both. See the [summary](results/summary.csv), [paired executions](results/execution.csv), [receipts](results/receipts.csv) and [upgrade checks](results/upgrade.log).

| Gas per call | V2 | V3 | Saved |
|---|---:|---:|---:|
| Wallet execution, direct | 615,224.27 | 608,770.83 | 6,453.44 |
| Wallet execution, ERC-1967 | 631,087.27 | 624,633.83 | 6,453.44 |
| Wallet receipt, either route | 1,364,881.20 | 1,364,881.20 | 0.00 |
| FIPS execution, 32-byte messages, direct | 615,618.27 | 609,164.83 | 6,453.44 |
| FIPS execution, variable messages, direct | 894,204.94 | 887,761.70 | 6,443.24 |
| FIPS receipt, variable messages, direct | 1,517,238.71 | 1,513,418.79 | 3,819.92 |
| FIPS receipt, variable messages, ERC-1967 | 1,527,475.06 | 1,523,501.75 | 3,973.31 |

The execution cost fell for every signed digest, by 6,325 to 6,517 gas. The variable-message receipts fell in 61 direct and 64 proxied cases. The other receipts in those series were unchanged. The [cumulative comparison](results/cumulative.csv) starts at [b530378cbeba](https://github.com/ZKNoxHQ/ETHDILITHIUM/commit/b530378cbeba2060f7c3c245199c66771067c4b6), where wallet execution averaged 618,041.67 gas. The three passes together save 9,270.84 gas per verification.

### Rejection costs

Each response now reaches its NTT as soon as its own norm passes. Early norm failures cost less. Later failures pay for preceding transforms. The [replay](../bench/mldsa/upgrade65.py) sets the last unsigned 20-bit field of one response polynomial in the first signed wallet vector to zero. These additional cases are separate from the 335-call receipt corpus. Both APIs reject each mutation in both versions, with the same execution deltas via the proxy.

| First invalid polynomial | V2 wallet, direct | V3 wallet, direct | V3 minus V2 |
|---|---:|---:|---:|
| 1 | 44,946 | 20,086 | −24,860 |
| 2 | 44,946 | 42,547 | −2,399 |
| 3 | 44,946 | 65,008 | +20,062 |
| 4 | 44,946 | 87,469 | +42,523 |
| 5 | 44,946 | 109,930 | +64,984 |

### Deployment and compatibility

| Deployment | V2 | V3 |
|---|---:|---:|
| Creation gas including both kernels | 11,742,282 | 12,388,589 |
| Verifier runtime in bytes | 14,077 | 9,724 |
| Matrix runtime in bytes | 24,218 | 24,062 |
| Forward runtime in bytes | 15,983 | 23,722 |
| Initcode with helper argument in bytes | 42,346 | 41,567 |
| [Inherited test contract](results/inheritance.log) initcode in bytes | 45,179 | 45,902 |

Creation costs 646,307 extra gas. At the measured wallet execution saving that corresponds to 101 verifications if each saving reduces the gas charged. The standalone wallet receipts show no such payback at this calldata floor. The two kernels have 514 and 854 bytes of runtime headroom. The derived fixture has 3,250 bytes of initcode headroom.

The constructor takes the same Keccak-f[1600] helper and checks the same hash. Both overloads of `verify`, `setKey`, custom errors, internal verification overloads and the empty storage layout are preserved. The key stays at 38,112 bytes and the signature at 3,309 bytes. The local ERC-1967 fixture changes the implementation slot, checks a storage sentinel, and compares return and revert data. Wallet upgrade authorization is outside the fixture. The new implementation deploys both immutable arithmetic helpers in the existing order. Both runtime hashes change. Check codehash allowlists when upgrading.

## What changed

- **Response and NTT.** [Response65.lean](Response65.lean) supplies the Verity word operations. [Emit.lean](Emit.lean) specializes 21 twelve-field windows and the final four fields. The host supplies four ignored bytes and the 640-byte row, letting each load use a nonnegative literal offset. [The decoder](generated/packed.yul) checks all 256 fields against the inclusive interval 197 through 1,048,379. The initial additions of 7q and 2048q on the first 8 and next 16 packed words are folded into subtraction constants. The [linker](../pythonref/ntt_mont/gen_fused65.py) checks for overwrites of unread words and changes exactly 64 input loads to memory loads. The challenge path applies the same additions to the raw 2,048-byte input. A successful call returns 4,096 bytes. A norm rejection returns the word 1. Other sizes, incorrect markers and failed calls revert with `HelperCallFailed()`.
- **Transform schedules.** [Mode 3](../pythonref/ntt_mont/gen_forward65.py) keeps seven sums on the stack across the two forward passes. The standalone kernels for levels 44 and 87 are unchanged. The [inverse schedule](../pythonref/ntt_mont/gen_matrix65.py) reuses intermediates and stores differences before consuming sums. The matrix cost falls from 40,957 to 40,865 gas per row.
- **Hints.** [Specialized rows](generated/rows.yul) read right-aligned indices and return immediately after a matching width. The order predicate ignores arbitrary prefix bytes. The generic loop handles empty rows and widths above 13.
- **SampleInBall.** The [sampler](generated/sample.yul) unrolls two batches of 24 accepted draws, reads the sign word once, and specializes each destination. It retains the full SHAKE refill path.
- **Constructor.** The [matrix template](generated/image.yul) expands a 9,241-byte compressed seed into 11,100 bytes, then reconstructs all 24,062 runtime bytes. The 16,182-byte forward image expands to 23,722 bytes. Longer compression matches reduce the number of copies during deployment. Runtime hashes are checked before CREATE.

## Compilation and proof scope

LFG Labs Verity lowers the word functions through `compileStmtList`. Lean builds host statements using Verity’s Yul syntax tree and pretty printer. The hint dispatcher, sampler and constructor use inline Yul compiled by solc. A restricted Lean emitter lowers the [packed response](generated/packed.yul) and [terminal matrix block](generated/phase.yul) to stack bytecode for the existing Python-generated transform schedules. The [packed check](check_packed.py) runs the actual decoder bytes, solc's independent strict-assembly lowering and a scalar oracle. The standalone Yul oracle uses no optimization because solc 0.8.30 hoists temporaries across windows and exceeds the stack limit with optimization. The deployed verifier uses the normal optimized profile.

[Bridge.lean](Bridge.lean) proves that the lifted subtraction gives the same Verity result and state as decoding followed by the addition for any 256-bit word and bias. It also checks the three literal biases. [Order.lean](Order.lean) and the bridge prove the order predicate for widths 5 through 13 and the cumulative counter validation, including exact decoded row lengths for accepted counters. [SamplePrefix.lean](SamplePrefix.lean) proves that the reduced initial clear preserves the 256 coefficients given accepted draw bounds and sequential scalar updates. The [axiom report](results/lean.log) records the native evaluation dependency of Lean's `bv_decide`.

The proofs exclude pointer arithmetic, MCOPY behavior, the compiler, the custom stack emitter and full FIPS 204 equivalence. The MULMOD intrinsic assumes standard EVM semantics. The implementation has undergone local differential testing and has no independent audit.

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

The test script defaults to the second Verity revision in Git history. For the ZIP, replace the last line with `bash verity/test.sh reference`. For the three-pass comparison use `bash verity/test.sh b530378cbeba` from Git or `bash verity/test.sh original` from the ZIP. Output goes to `out/verity-tests`. The [recorded results](results/) use the same test programs. The main validation sets overlap.

| Check | Result |
|---|---|
| [Fused transform](results/packed.log) | 3,584 packed rows, 1,536 valid and 2,048 invalid, plus 256 raw challenges |
| [Forward schedule](results/forward.log) | 4,096 matching symbolic output bytes and 128 negative-root identities |
| [Reference decoder](results/decoder.log) | 5,120 boundary cases on dirty memory |
| [Hints](results/hints.log) | 21,262 encodings, 7,491 accepted with matching masks and 13,771 rejected |
| [Sampler](results/sample.log) | 4,096 full outputs in dirty memory, 1,536 sign projections and 12,288 rejection checks |
| [Constructor](results/image.log) | All 24,062 bytes matched, plus four synthetic tables and two guard words |
| [Matrix](results/matrix.log) | 3,336 matching rows, including unrestricted inputs |
| [Phase](results/phase.log) | 2,752 matching rows across the three implementations |
| [Noble 0.5.4](results/noble.json) | 5,681 ML-DSA-65 inputs, including 645 accepted, 5,024 rejected and 12 length or context reverts |
| [Foundry](results/forge.log) | 100 tests passed across 30 suites for ML-DSA-65, Ledger compatibility, oracles, benchmarks, SHAKE refills and challenge comparison |
| [Osaka](results/upgrade.log) | 335 distinct calls, two versions and two routes, 1,340 transaction receipts and call results |
