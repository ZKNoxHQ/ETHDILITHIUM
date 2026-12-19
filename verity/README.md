# ML-DSA-65 in Verity, fifth optimization pass

See also the [ML-DSA-44 and ML-DSA-87 port, measurements and reproduction](MLDSA4487.md).

On the 100 signed 32-byte digests, direct cold verification uses **598,510.23 gas on average** and **599,521 at most** with the wallet overload. The same signatures through the FIPS overload with empty context cost **598,904.23 on average** and **599,915 at most**. These measurements cover execution. A caller that forwards exactly 600,000 gas can still fail because of the gas retained at each nested call. The proxy route and standalone transaction receipts also remain above 600,000.

## Measurements

The reference is V4 at `6af700c4432d28c0fd05eaaaeb0eb88ef7d63d99`. Each mean covers 100 identical signed inputs per revision. Compilation uses Solidity 0.8.30 via IR, one million optimizer runs and Osaka. Execution excludes intrinsic gas and the transaction floor. The [paired replay](results/execution.csv) uses pyrevm with Cancun rules. Anvil 1.7.1 on Osaka checks the [receipts](results/receipts.csv) and selected [execution traces](results/upgrade.log). The [summary](results/summary.csv) separates both meters.

| Gas per call | V4 | V5 | Saved |
|---|---:|---:|---:|
| Wallet execution, direct | 602,665.47 | 598,510.23 | 4,155.24 |
| Wallet execution, ERC-1967 | 618,528.47 | 614,373.23 | 4,155.24 |
| Wallet receipt, either route | 1,364,881.20 | 1,364,881.20 | 0.00 |
| FIPS execution, 32-byte messages, direct | 603,059.47 | 598,904.23 | 4,155.24 |
| FIPS execution, 32-byte messages, ERC-1967 | 618,967.47 | 614,812.23 | 4,155.24 |
| FIPS receipt, 32-byte messages, either route | 1,366,311.20 | 1,366,311.20 | 0.00 |
| FIPS execution, variable messages, direct | 881,634.24 | 877,456.73 | 4,177.51 |
| FIPS receipt, variable messages, direct | 1,509,917.67 | 1,507,539.02 | 2,378.65 |
| FIPS receipt, variable messages, ERC-1967 | 1,519,754.09 | 1,517,213.83 | 2,540.26 |

All 100 wallet executions improve, saving 3,744 to 4,622 gas. The [cumulative comparison](results/cumulative.csv) starts at [b530378cbeba](https://github.com/ZKNoxHQ/ETHDILITHIUM/commit/b530378cbeba2060f7c3c245199c66771067c4b6), where wallet execution averaged 618,041.67 gas. The five passes save 19,531.44 gas per verification and 467,098 gas at deployment.

### Additional signed digests

A [separate generator](../bench/mldsa/digests65.mjs) uses deterministic Noble signatures over 32 fresh test keys with 32 digests per key. The [paired replay](../bench/mldsa/digests65.py) validates both return values in V4 and V5 on every input. Both overloads improve on all 1,024 inputs. The [full sample](results/digests.csv) includes two FIPS calls above the target, at 600,025 and 600,169 gas.

| Direct cold execution | V4 mean | V5 mean | V5 maximum | V5 below 600,000 |
|---|---:|---:|---:|---:|
| Wallet | 602,695.74 | 598,534.37 | 599,775 | 1,024/1,024 |
| FIPS, 32 bytes, empty context | 603,089.74 | 598,928.37 | 600,169 | 1,022/1,024 |

### Repeated calls and gas limits

The [warm benchmark](../bench/mldsa/warm65.py) makes two STATICCALLs with identical calldata on a fresh machine for every pair. It first touches only the outer recipient, as for a transaction to that address. The second call reuses warm accounts and, on the proxy route, the implementation slot. Gas covers the callee and its children. The meter excludes wrapper instructions and the outer STATICCALL charge. It verifies both return values and checks every first call against the cold replay.

| V5 wallet execution | Mean | Min | Max | Below 600,000 |
|---|---:|---:|---:|---:|
| Direct, first | 598,510.23 | 597,820 | 599,521 | 100/100 |
| Direct, second | 591,010.23 | 590,320 | 592,021 | 100/100 |
| ERC-1967, first | 614,373.23 | 613,683 | 615,384 | 0/100 |
| ERC-1967, second | 602,373.23 | 601,683 | 603,384 | 0/100 |

The [V4 measurements](results/warm_previous.csv) average 595,165.47 gas on the second direct wallet call and 606,528.47 through the proxy. The [V5 measurements](results/warm.csv) also cover the FIPS overload with the same digest and empty context. Separate transactions start cold. The existing 38,112-byte key and 3,309-byte signature keep each standalone wallet transaction at its calldata floor.

For the original 100 digests, the [gas limit test](../bench/mldsa/limit65.py) forwards a literal gas amount to the direct verifier on a fresh EVM. It checks the success boundary and one gas below for [each input](results/limit.csv). The last SHAKE call needs room for the EVM's 63/64 forwarding rule. The largest successful boundary is 601,917 gas for the wallet and 602,340 for the FIPS overload. Forwarding 603,000 works on both sets. At 599,999, every call returns the `HelperCallFailed()` error. These are sample bounds only. Different hint distributions, rejection sampling, SHAKE refills and longer transcripts can cost more.

### Rejection costs

The [replay](../bench/mldsa/upgrade65.py) sets the last unsigned 20-bit field of one response polynomial in the first signed wallet vector to zero. Both overloads reject all five mutations in both versions. These checks are separate from the 335-call receipt corpus.

| First invalid polynomial | V4 wallet, direct | V5 wallet, direct | Saved |
|---|---:|---:|---:|
| 1 | 18,817 | 18,622 | 195 |
| 2 | 41,166 | 40,376 | 790 |
| 3 | 63,515 | 62,130 | 1,385 |
| 4 | 85,864 | 83,884 | 1,980 |
| 5 | 108,213 | 105,638 | 2,575 |

### Deployment and compatibility

| Deployment | V4 | V5 |
|---|---:|---:|
| Creation gas including both kernels | 12,115,202 | 11,599,906 |
| Verifier runtime in bytes | 9,159 | 7,957 |
| Matrix runtime in bytes | 24,339 | 23,487 |
| Forward runtime in bytes | 22,718 | 22,282 |
| Initcode with helper argument in bytes | 40,229 | 38,366 |
| [Inherited test contract](results/inheritance.log) initcode in bytes | 44,421 | 41,175 |

Deployment saves **515,296 gas (4.25%)**. The matrix and forward runtimes have 1,089 and 2,294 bytes of EIP-170 headroom. The derived fixture has 7,977 bytes of EIP-3860 headroom. The supplied Keccak-f[1600] helper already exists in both measurements. The constructor checks its original code hash. Deployment costs exclude a wallet, a proxy and any upgrade transaction.

Both overloads of `verify`, `setKey`, custom errors, internal verification overloads and the empty storage layout are preserved. The local ERC-1967 fixture changes the implementation slot, checks a storage sentinel and compares return and revert data. Wallet upgrade authorization is outside the fixture. The new implementation creates both stateless kernels with immutable addresses in the same order. Their private byte protocol and runtime hashes change together. Check any codehash allowlist when upgrading.

## What changed

- **Response decoding.** The [Verity decoder](Response65.lean) reads each full window with two overlapping loads. A masked XOR and multiplication by 65,537 exchange byte pairs. The [emitter](Emit.lean) reuses the biased sum in the norm check, drops a redundant tail mask and folds one forward bias into eight input words.
- **Forward transform.** The [fused schedule](../pythonref/ntt_mont/gen_forward65.py) shares products across reflected rows and folds the inner twiddle into two linear combinations before phase recovery. Its 3,080-byte result still carries 128 compact payloads. The [host](../src/ZKNOX_dilithium65.sol) checks response length and the norm failure marker.
- **Sampling.** On the first SHAKE block, [Verity](generated/draws.yul) packs the accepted indices and signs into 128 bytes. The [forward kernel](generated/draw.yul) applies the 49 draws in order using pairs of eight-byte MCOPY operations in fresh memory. Refills retain the full 2,048-byte challenge path. The in-place sampler remains available.
- **Hints.** The [dispatcher](generated/rows.yul) specializes widths 1 through 11. Widths 12 through 17 share an order check and repeat the last live index when constructing the mask. Larger rows use the scalar path. Unusually concentrated hints can cost more than in V4.
- **Matrix and creation.** The [inverse schedule](../pythonref/ntt_mont/gen_matrix65.py) reuses constants and rearranges products and differences. A row costs 40,238 gas, down from 40,268. The [packer](../pythonref/ntt_mont/pack_kernel.py) chooses literal and copy lengths by dynamic programming using estimated calldata and copy costs. The [constructor](generated/image.yul) expands 8,453 bytes into a 10,525-byte matrix template and reconstructs the 23,487-byte runtime. The 15,778-byte forward image expands to 22,282 bytes. Both runtime hashes are checked.

## Compilation and proof scope

LFG Labs Verity lowers the word functions through `compileStmtList`. Lean builds host statements using Verity’s Yul syntax tree and pretty printer. The hint dispatcher, sampler and constructor use inline Yul compiled by solc. A restricted Lean emitter lowers the [packed response](generated/packed.yul), [challenge draws](generated/draw.yul) and [terminal matrix block](generated/phase.yul) to stack bytecode for the existing Python-generated transform schedules. The [packed check](check_packed.py) runs the actual decoder bytes, solc's independent strict-assembly lowering and a scalar oracle. The standalone Yul oracle uses no optimization because solc 0.8.30 hoists temporaries across windows and exceeds the stack limit with optimization. The deployed verifier uses the normal optimized profile.

[Bridge.lean](Bridge.lean) proves a lifted subtraction identity for the Verity model and checks the original three literal biases. [Emit.lean](Emit.lean) checks the additional offset before the first multiplication. [Order.lean](Order.lean) and the bridge cover packed row order, fallback padding and the cumulative counters. [SamplePrefix.lean](SamplePrefix.lean) covers the reduced initial clear, sliding rejection windows and the offset for the first 45 packed indices. [Compact65.lean](Compact65.lean) covers the overlapping loads, the masked six-product sum, the decoder permutation and the norm subtraction. The [symbolic comparison](../bench/mldsa/matrix_equivalence.py) checks 1,536 calldata loads and the dot instructions, then verifies all 64 inverse outputs for arbitrary input words. It uses affine normalization modulo 2²⁵⁶, treating nonlinear expressions as opaque. The [axiom report](results/lean.log) records the native evaluation dependency of Lean's `bv_decide`.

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

The test script defaults to the fourth Verity revision in Git history. For the ZIP, replace the last line with `bash verity/test.sh reference`. For the five-pass comparison use `bash verity/test.sh b530378cbeba` from Git or `bash verity/test.sh original` from the ZIP. Output goes to `out/verity-tests`. The [recorded results](results/) use the same test programs. The main validation sets overlap.

| Check | Result |
|---|---|
| [Fused transform](results/packed.log) | 3,584 packed rows, 1,536 valid and 2,048 invalid, plus 256 raw challenges |
| [Forward schedule](results/forward.log) | 4,096 reference bytes, 128 negative-root identities and 128 matching 192-bit compact payloads |
| [Reference decoder](results/decoder.log) | 5,120 boundary cases on dirty memory |
| [Hints](results/hints.log) | 21,262 encodings, 7,491 accepted with matching masks and 13,771 rejected |
| [Sampler](results/sample.log) | 4,096 full outputs in dirty memory, 336 forced rejection runs, 256 collision cases, 49 refills, 1,536 sign projections and 12,288 rejection checks |
| [Constructor](results/image.log) | All 23,487 bytes matched, plus four synthetic tables and two guard words |
| [Inverse schedule](results/inverse.log) | 768 split loads, 768 key loads, 64 matching biased words |
| [Matrix](results/matrix.log) | 3,336 matching rows, including unrestricted inputs |
| [Phase](results/phase.log) | 2,752 matching rows across the three implementations |
| [Noble 0.5.4](results/noble.json) | 5,681 ML-DSA-65 inputs, including 645 accepted, 5,024 rejected and 12 length or context reverts |
| [Foundry](results/forge.log) | 100 tests passed across 30 suites for ML-DSA-65, Ledger compatibility, oracles, benchmarks, SHAKE refills and challenge comparison |
| [Osaka](results/upgrade.log) | 335 distinct calls, two versions and two routes, 1,340 transaction receipts and call results |
