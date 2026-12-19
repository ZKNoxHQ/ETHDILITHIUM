# ML-DSA-65 in Verity, fourth optimization pass

The first direct wallet verification averages **602,665.47 execution gas**, 2,665.47 above the 600,000 target. A second verification of the same input in the same transaction averages **595,165.47**. Deploying the verifier and both arithmetic kernels costs **12,115,202 gas**, down 273,387 (2.21%) from V3. The 100 standalone wallet receipts remain at the Osaka calldata floor.

## Measurements

The reference is V3 at `fe7ffbecd3f802f246da8bbb87b26ba3e5773231`. Each mean covers 100 identical signed inputs per revision. Compilation uses Solidity 0.8.30 via IR, one million optimizer runs and Osaka. Execution excludes intrinsic gas and the transaction floor. The [paired replay](results/execution.csv) uses pyrevm with Cancun rules. Anvil 1.7.1 on Osaka checks the [receipts](results/receipts.csv) and selected [execution traces](results/upgrade.log). The [summary](results/summary.csv) separates both meters.

| Gas per call | V3 | V4 | Saved |
|---|---:|---:|---:|
| Wallet execution, direct | 608,770.83 | 602,665.47 | 6,105.36 |
| Wallet execution, ERC-1967 | 624,633.83 | 618,528.47 | 6,105.36 |
| Wallet receipt, either route | 1,364,881.20 | 1,364,881.20 | 0.00 |
| FIPS execution, 32-byte messages, direct | 609,164.83 | 603,059.47 | 6,105.36 |
| FIPS execution, variable messages, direct | 887,761.70 | 881,634.24 | 6,127.46 |
| FIPS receipt, variable messages, direct | 1,513,418.79 | 1,509,917.67 | 3,501.12 |
| FIPS receipt, variable messages, ERC-1967 | 1,523,501.75 | 1,519,754.09 | 3,747.66 |

All 100 wallet executions improve, saving 5,910 to 6,258 gas. The [cumulative comparison](results/cumulative.csv) starts at [b530378cbeba](https://github.com/ZKNoxHQ/ETHDILITHIUM/commit/b530378cbeba2060f7c3c245199c66771067c4b6), where wallet execution averaged 618,041.67 gas. The four passes save 15,376.20 gas per verification. Creation still costs 48,198 more than that initial version.

### Repeated calls

The [warm benchmark](../bench/mldsa/warm65.py) makes two STATICCALLs with identical calldata on a fresh machine for every pair. It first touches only the outer recipient, as for a transaction to that address. The second call reuses warm accounts and, on the proxy route, the implementation slot. Gas covers the callee and its children. The meter excludes wrapper instructions and the outer STATICCALL charge. It verifies both return values and checks every first call against the cold replay.

| V4 wallet execution | Mean | Min | Max | Below 600,000 |
|---|---:|---:|---:|---:|
| Direct, first | 602,665.47 | 601,878 | 604,130 | 0/100 |
| Direct, second | 595,165.47 | 594,378 | 596,630 | 100/100 |
| ERC-1967, first | 618,528.47 | 617,741 | 619,993 | 0/100 |
| ERC-1967, second | 606,528.47 | 605,741 | 607,993 | 0/100 |

The [V3 measurements](results/warm_previous.csv) average 601,270.83 gas on the second direct wallet call and 612,633.83 through the proxy. The [V4 measurements](results/warm.csv) also cover the FIPS overload with the same digest and empty context. Separate transactions start cold. The existing 38,112-byte key and 3,309-byte signature keep each standalone wallet transaction at its calldata floor.

### Rejection costs

The [replay](../bench/mldsa/upgrade65.py) sets the last unsigned 20-bit field of one response polynomial in the first signed wallet vector to zero. Both overloads reject all five mutations in both versions. These checks are separate from the 335-call receipt corpus.

| First invalid polynomial | V3 wallet, direct | V4 wallet, direct | Saved |
|---|---:|---:|---:|
| 1 | 20,086 | 18,817 | 1,269 |
| 2 | 42,547 | 41,166 | 1,381 |
| 3 | 65,008 | 63,515 | 1,493 |
| 4 | 87,469 | 85,864 | 1,605 |
| 5 | 109,930 | 108,213 | 1,717 |

### Deployment and compatibility

| Deployment | V3 | V4 |
|---|---:|---:|
| Creation gas including both kernels | 12,388,589 | 12,115,202 |
| Verifier runtime in bytes | 9,724 | 9,159 |
| Matrix runtime in bytes | 24,062 | 24,339 |
| Forward runtime in bytes | 23,722 | 22,718 |
| Initcode with helper argument in bytes | 41,567 | 40,229 |
| [Inherited test contract](results/inheritance.log) initcode in bytes | 45,902 | 44,421 |

The matrix and forward runtimes have 237 and 1,858 bytes of EIP-170 headroom. The derived fixture has 4,731 bytes of EIP-3860 headroom. The supplied Keccak-f[1600] helper already exists in both measurements. The constructor checks its original code hash. Deployment costs exclude a wallet, a proxy and any upgrade transaction.

Both overloads of `verify`, `setKey`, custom errors, internal verification overloads and the empty storage layout are preserved. The local ERC-1967 fixture changes the implementation slot, checks a storage sentinel, and compares return and revert data. Wallet upgrade authorization is outside the fixture. The new implementation creates both stateless kernels with immutable addresses in the same order. Their private byte protocol and runtime hashes change together. Check any codehash allowlist when upgrading.

## What changed

- **Forward transform.** The [Verity emitter](Emit.lean) changes the subtraction constant twice in a stack register, replacing repeated large literals in the [packed decoder](generated/packed.yul). [Mode 3](../pythonref/ntt_mont/gen_forward65.py) reorders the forward butterflies. Each polynomial now returns an 8-byte prefix and 128 payloads of 24 bytes each. A norm failure still returns the word 1. The host checks both call success and return length.
- **Matrix.** The [host](../src/ZKNOX_dilithium65.sol) passes six compact slots plus one 6,336-byte key row, 24,816 bytes instead of 30,912. Each load overlaps the preceding payload by 8 bytes. The accumulation retains only bits 0–63 and 128–191. The [inverse](../pythonref/ntt_mont/gen_matrix65.py) shares the terminal bias across outputs with full 256-bit carries. [Verity](Response65.lean) places the 5-bit cells using four loads starting 1, 3, 5 and 7 bytes early. Matrix execution drops from 40,865 to 40,268 gas per row.
- **Hints and sampling.** The [row dispatcher](generated/rows.yul) checks packed order and specializes common widths. The host reuses the last 192 bytes of the SHAKE preimage for masks until consumed. [SampleInBall](generated/sample.yul) uses overlapping stores for rejections, clears the guard and 52 coefficient words together and preserves the full refill path. The temporary input for the sixth transform uses the beginning of the key row before the host copies the first row.
- **Construction.** The [matrix template](generated/image.yul) expands an 8,946-byte compressed seed to 11,377 bytes, then reconstructs all 24,339 runtime bytes. The 15,883-byte compressed forward image expands to 22,718 bytes. The constructor checks both runtime hashes.

## Compilation and proof scope

LFG Labs Verity lowers the word functions through `compileStmtList`. Lean builds host statements using Verity’s Yul syntax tree and pretty printer. The hint dispatcher, sampler and constructor use inline Yul compiled by solc. A restricted Lean emitter lowers the [packed response](generated/packed.yul) and [terminal matrix block](generated/phase.yul) to stack bytecode for the existing Python-generated transform schedules. The [packed check](check_packed.py) runs the actual decoder bytes, solc's independent strict-assembly lowering and a scalar oracle. The standalone Yul oracle uses no optimization because solc 0.8.30 hoists temporaries across windows and exceeds the stack limit with optimization. The deployed verifier uses the normal optimized profile.

[Bridge.lean](Bridge.lean) proves that the lifted subtraction gives the same Verity result and state as decoding followed by the addition for any 256-bit word and bias. It also checks the three literal biases. [Order.lean](Order.lean) and the bridge prove the order predicate for widths 5 through 13 and the cumulative counter validation, including exact decoded row lengths for accepted counters. [SamplePrefix.lean](SamplePrefix.lean) proves that the reduced initial clear preserves the 256 coefficients given accepted draw bounds and sequential scalar updates. It also models how a sliding rejection window preserves the unread suffix. [Compact65.lean](Compact65.lean) proves that changing the upper 64 bits of every split word preserves the masked six-product sum, and that prefix bits do not affect the four shifted load masks. The [symbolic comparison](../bench/mldsa/matrix_equivalence.py) checks 1,536 relocated calldata loads and the unchanged dot instructions. It then verifies the exact additional bias in all 64 inverse outputs for arbitrary input words. This check uses affine normalization modulo 2²⁵⁶, treating nonlinear expressions as opaque. The [axiom report](results/lean.log) records the native evaluation dependency of Lean's `bv_decide`.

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

The test script defaults to the third Verity revision in Git history. For the ZIP, replace the last line with `bash verity/test.sh reference`. For the four-pass comparison use `bash verity/test.sh b530378cbeba` from Git or `bash verity/test.sh original` from the ZIP. Output goes to `out/verity-tests`. The [recorded results](results/) use the same test programs. The main validation sets overlap.

| Check | Result |
|---|---|
| [Fused transform](results/packed.log) | 3,584 packed rows, 1,536 valid and 2,048 invalid, plus 256 raw challenges |
| [Forward schedule](results/forward.log) | 4,096 reference bytes, 128 negative-root identities and 128 matching 192-bit compact payloads |
| [Reference decoder](results/decoder.log) | 5,120 boundary cases on dirty memory |
| [Hints](results/hints.log) | 21,262 encodings, 7,491 accepted with matching masks and 13,771 rejected |
| [Sampler](results/sample.log) | 4,096 full outputs in dirty memory, 336 forced rejection runs, 1,536 sign projections and 12,288 rejection checks |
| [Constructor](results/image.log) | All 24,339 bytes matched, plus four synthetic tables and two guard words |
| [Inverse schedule](results/inverse.log) | 768 relocated split loads, 768 relocated key loads, 64 matching biased words |
| [Matrix](results/matrix.log) | 3,336 matching rows, including unrestricted inputs |
| [Phase](results/phase.log) | 2,752 matching rows across the three implementations |
| [Noble 0.5.4](results/noble.json) | 5,681 ML-DSA-65 inputs, including 645 accepted, 5,024 rejected and 12 length or context reverts |
| [Foundry](results/forge.log) | 100 tests passed across 30 suites for ML-DSA-65, Ledger compatibility, oracles, benchmarks, SHAKE refills and challenge comparison |
| [Osaka](results/upgrade.log) | 335 distinct calls, two versions and two routes, 1,340 transaction receipts and call results |
