# ML-DSA-65 in Verity, sixth optimization pass

The wallet overload consumes **596,239.67 gas on average through the ERC-1967 proxy** and **580,376.67 directly** on 100 signed 32-byte digests. Both overloads stayed below 600,000 gas on these inputs and on 1,024 additional signed digests. These figures require the packed SHAKE helper. Passing 599,999 gas to the proxy fails on all 100 wallet inputs because nested calls retain gas. A standalone wallet transaction still costs 1,364,881.20 gas on average.

## Cold execution and receipts

The reference is V5 at `1673abb0e3e1281b8d8f407ee68ccac1dc716b93`. Each mean covers 100 identical signed inputs per revision. Compilation uses solc 0.8.30 via IR, one million optimizer runs and Osaka. Execution includes the callee and its children, excluding intrinsic gas and the transaction floor. The [paired replay](results/execution.csv) uses pyrevm with Cancun rules. Anvil 1.7.1 on Osaka checks the [receipts](results/receipts.csv) and selected [execution traces](results/upgrade.log). The [summary](results/summary.csv) separates both meters.

| Input | Measure | Route | V5 | V6 | Saved |
|---|---|---|---:|---:|---:|
| Wallet | Execution | Direct | 598,510.23 | 580,376.67 | 18,133.56 |
| Wallet | Execution | ERC-1967 | 614,373.23 | 596,239.67 | 18,133.56 |
| Wallet | Receipt | Direct | 1,364,881.20 | 1,364,881.20 | 0.00 |
| Wallet | Receipt | ERC-1967 | 1,364,881.20 | 1,364,881.20 | 0.00 |
| FIPS, 32 bytes | Execution | Direct | 598,904.23 | 580,770.67 | 18,133.56 |
| FIPS, 32 bytes | Execution | ERC-1967 | 614,812.23 | 596,678.67 | 18,133.56 |
| FIPS, 32 bytes | Receipt | Direct | 1,366,311.20 | 1,366,311.20 | 0.00 |
| FIPS, 32 bytes | Receipt | ERC-1967 | 1,366,311.20 | 1,366,311.20 | 0.00 |
| FIPS, variable length | Execution | Direct | 877,456.73 | 841,386.08 | 36,070.65 |
| FIPS, variable length | Execution | ERC-1967 | 893,943.81 | 857,873.16 | 36,070.65 |
| FIPS, variable length | Receipt | Direct | 1,507,539.02 | 1,484,086.75 | 23,452.27 |
| FIPS, variable length | Receipt | ERC-1967 | 1,517,213.83 | 1,492,604.04 | 24,609.79 |

With [the original helper](results/legacy.csv), V6 averages 594,568.67 gas directly and 610,431.67 via proxy on the same wallet inputs. The arithmetic, sampler and hint changes account for 3,941.56 gas of the average saving. The three SHAKE calls save another 14,192. The [cumulative comparison](results/cumulative.csv) starts at [b530378cbeba](https://github.com/ZKNoxHQ/ETHDILITHIUM/commit/b530378cbeba2060f7c3c245199c66771067c4b6). All six passes together save 37,665 gas per direct verification on average and 1,171,303 gas at creation with a predeployed helper.

### Additional signed digests

A [separate generator](../bench/mldsa/digests65.mjs) uses deterministic Noble signatures over 32 fresh test keys with 32 digests per key. The [paired replay](../bench/mldsa/digests65.py) checks both return values in V5 and V6 for each input and route. The [full sample](results/digests.csv) records each cold execution. [All 2,048 additional proxy calls](results/digests.log) also succeeded with 610,000 gas forwarded.

| V6 cold execution | Mean | Min | Max | Below 600,000 |
|---|---:|---:|---:|---:|
| Wallet, direct | 580,388.34 | 579,575 | 581,429 | 1,024/1,024 |
| FIPS, direct | 580,782.34 | 579,969 | 581,823 | 1,024/1,024 |
| Wallet, ERC-1967 | 596,251.34 | 595,438 | 597,292 | 1,024/1,024 |
| FIPS, ERC-1967 | 596,690.34 | 595,877 | 597,731 | 1,024/1,024 |

### Repeated calls and forwarding limits

The [warm benchmark](../bench/mldsa/warm65.py) makes two STATICCALLs with identical calldata on a fresh machine for every pair. It first touches only the outer recipient, as for a transaction to that address. The second call reuses warm accounts and, on the proxy route, the implementation slot. Gas covers the callee and its children. The meter excludes wrapper instructions and the outer STATICCALL charge. It verifies both return values and checks every first call against the cold replay.

| V6 wallet execution | Mean | Min | Max | Below 600,000 |
|---|---:|---:|---:|---:|
| Direct, first | 580,376.67 | 579,779 | 581,130 | 100/100 |
| Direct, second | 572,876.67 | 572,279 | 573,630 | 100/100 |
| ERC-1967, first | 596,239.67 | 595,642 | 596,993 | 100/100 |
| ERC-1967, second | 584,239.67 | 583,642 | 584,993 | 100/100 |

The [V5 measurements](results/warm_previous.csv) and [V6 measurements](results/warm.csv) also cover the FIPS overload with the same digest and empty context. Separate transactions start cold. The existing 38,112-byte key and 3,309-byte signature keep each standalone wallet transaction at its calldata floor.

The [gas limit test](../bench/mldsa/limit65.py) checks the first successful gas amount and one gas below for [each input](results/limit.csv). The 63/64 forwarding rule applies to the proxy's DELEGATECALL and to the final SHAKE call. The wrapper receives enough gas to supply the requested amount. The following limits are the largest observed minimums over 100 inputs per route. Different hint distributions, rejection sampling, SHAKE refills and longer transcripts can cost more.

| Recipient | Overload | Max consumed | Max minimum forwarded | Successful with 599,999 |
|---|---|---:|---:|---:|
| Direct | Wallet | 581,130 | 583,354 | 100/100 |
| ERC-1967 | Wallet | 596,993 | 608,446 | 0/100 |
| Direct | FIPS | 581,524 | 583,777 | 100/100 |
| ERC-1967 | FIPS | 597,432 | 608,921 | 0/100 |

### Rejection costs

The [replay](../bench/mldsa/upgrade65.py) sets the last unsigned 20-bit field of one response polynomial in the first signed wallet vector to zero. Both overloads reject all five mutations in both versions. These checks are separate from the 335-call receipt corpus.

| First invalid polynomial | V5 wallet, direct | V6 wallet, direct | Saved |
|---|---:|---:|---:|
| 1 | 18,622 | 18,479 | 143 |
| 2 | 40,376 | 39,596 | 780 |
| 3 | 62,130 | 60,713 | 1,417 |
| 4 | 83,884 | 81,830 | 2,054 |
| 5 | 105,638 | 102,947 | 2,691 |

### Deployment and compatibility

| Deployment | V5 | V6 | Saved |
|---|---:|---:|---:|
| Creation gas including both kernels | 11,599,906 | 10,895,701 | 704,205 |
| Separate helper creation gas | 5,015,365 | 3,682,270 | 1,333,095 |
| Fresh verifier with actual helper address | 11,600,122 | 10,895,917 | 704,205 |
| Both fresh creation transactions | 16,615,487 | 14,578,187 | 2,037,300 |
| Verifier runtime in bytes | 7,957 | 6,035 | 1,922 |
| Matrix runtime in bytes | 23,487 | 23,487 | 0 |
| Forward runtime in bytes | 22,282 | 20,817 | 1,465 |
| Helper runtime in bytes | 23,299 | 16,953 | 6,346 |
| Initcode with helper argument in bytes | 38,366 | 37,365 | 1,001 |
| [Inherited test contract](results/inheritance.log) initcode in bytes | 41,175 | 39,522 | 1,653 |

Creation saves **6.07%** with an existing helper or **12.26%** if both deployments start from scratch. [Helper measurements](results/helper.log) use pyrevm and the same creation wrapper as the deployment scripts. The first row uses a preinstalled helper whose address contains two nonzero bytes. The [fresh Anvil deployments](results/upgrade.log) use actual CREATE addresses with 20 nonzero bytes, which add 216 gas to the verifier transaction. Both fresh verifiers pass the wallet check directly and through the proxy. The address and compiler metadata can slightly change intrinsic gas. These figures exclude wallet deployment, proxy deployment and the upgrade transaction.

Both overloads of `verify`, `setKey`, custom errors, internal verification overloads and the empty storage layout are preserved. The constructor still takes a single address. It accepts either supported SHAKE image and pins the selected code hash in an immutable. The new implementation creates the same two stateless arithmetic kernels in the same order. Their addresses are immutable. The matrix hash is unchanged. Review implementation, forward kernel and helper hashes if you use allowlists.

- For the reported V6 gas figures, use the [packed helper](../script/DeployF1600Helper65.s.sol). Its runtime hash is `0xd5ff9291ffbbe66c45ff6f7efc67c0f83a74a9f4d7d50c83d8b2583d7eda62c0`. The [generator](../pythonref/gen_f1600_65.py) reproduces the [runtime](../test/f1600_65.hex).
- If only the legacy helper is deployed, the faster route requires a separate helper deployment once per chain. A V6 verifier can still use the legacy address. Existing verifiers retain their original helper. Switching an existing proxy to a different helper requires upgrading to an implementation constructed with that helper.
- The [ERC-1967 test](../bench/mldsa/upgrade65.py) switches the implementation slot, checks a storage sentinel and compares return and revert bytes. The proxy returns the helper address selected by each implementation. The fixture is a minimal forwarding proxy. Wallet logic, proxy administration and authorization are outside the measurement.

## What changed

- **Response decoding.** The [Verity decoder](Response65.lean) scatters twelve 20-bit fields with two MUL and two MULMOD operations per full window. The [emitter](Emit.lean) places the fields at bits 20, 0 and 44 per lane and checks both bounds together. The working area starts at byte 16, matching the sampled challenge.
- **Forward transform.** The [schedule](../pythonref/ntt_mont/gen_forward65.py) represents the last twiddles as small ratios U/V modulo q and folds 1/V into the final dot products. The generator checks the bounds on the partial products. The 3,080-byte result still carries 128 compact payloads.
- **Sampling.** Both batches share [the Verity rejection loop](generated/draws.yul). The final unrestricted draw reads the next available byte of the second window. The [draw code](generated/draw.yul) reuses the width and shift on the stack. Refills retain the full 2,048-byte challenge path.
- **Hints.** The [forward kernel](../pythonref/ntt_mont/hint65.py) accepts a private 93-byte input with 32 ignored prefix bytes followed by the 61-byte hint. Each row uses a packed order check up to width 31. The wide path covers up to 55 indices. The reference Verity dispatcher remains in the differential tests.
- **SHAKE256.** The [helper](../pythonref/gen_f1600_65.py) keeps the packed state across rate blocks and handles both direct SHAKE and raw permutation calls. Its core adapts [evgk's pq-ratchets contribution](https://github.com/MuncleUscles/pq-ratchets/commit/4cbbf925e33218d49451dcee0a054873360b7002) under MIT. The three calls on a 32-byte digest use 21,767, 22,090 and 149,083 gas inside the helper.
- **Creation.** The [constructor](generated/image.yul) still expands 8,453 bytes into the 10,525-byte matrix template and reconstructs the 23,487-byte runtime. The 16,449-byte forward image expands to 20,817 bytes. Both runtime hashes are checked.

## Compilation and proof scope

LFG Labs Verity lowers the word functions through `compileStmtList`. Lean builds host statements using Verity’s Yul syntax tree and pretty printer. The sampler and constructor use inline Yul compiled by solc. Python assembles the SHAKE helper, the private hint entry and the NTT schedules. A restricted Lean emitter lowers the [packed response](generated/packed.yul), [challenge draws](generated/draw.yul) and [terminal matrix block](generated/phase.yul) to stack bytecode for the existing Python-generated transform schedules. The [packed check](check_packed.py) runs the actual decoder bytes, solc's independent strict-assembly lowering and a scalar oracle. The standalone Yul oracle uses no optimization because solc 0.8.30 hoists temporaries across windows and exceeds the stack limit with optimization. The deployed verifier uses the normal optimized profile.

[Bridge.lean](Bridge.lean) proves a lifted subtraction identity for the Verity model and checks the original three literal biases. [Emit.lean](Emit.lean) checks the additional offset before the first multiplication. [Order.lean](Order.lean) and the bridge cover packed row order, fallback padding and the cumulative counters. The fused order lemma covers widths 0 through 31. [SamplePrefix.lean](SamplePrefix.lean) covers the reduced initial clear, sliding rejection windows and the offset for the first 45 packed indices and the final draw condition. [Compact65.lean](Compact65.lean) covers the overlapping loads, the masked six-product sum, the decoder permutation and the three-field norm test. The [symbolic comparison](../bench/mldsa/matrix_equivalence.py) checks 1,536 calldata loads and the dot instructions, then verifies all 64 inverse outputs for arbitrary input words. It uses affine normalization modulo 2²⁵⁶, treating nonlinear expressions as opaque. The [axiom report](results/lean.log) records the native evaluation dependency of Lean's `bv_decide`.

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

The test script defaults to the fifth Verity revision in Git history. For the ZIP, replace the last line with `bash verity/test.sh reference`. For the six-pass comparison use `bash verity/test.sh b530378cbeba` from Git or `bash verity/test.sh original` from the ZIP. Output goes to `out/verity-tests`. The [recorded results](results/) use the same test programs. The main validation sets overlap.

| Check | Result |
|---|---|
| [Packed helper](results/helper.log) | 1,121 SHAKE256 inputs, 256 permutation states and 32 transcripts of exactly 800 bytes through the raw entry |
| [Scatter](results/windows.log) | All 21 full windows checked for single sources and no incoming carries at each of 240 bit positions |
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
| [Foundry](results/forge.log) | 103 tests passed across 30 suites for ML-DSA-65, Ledger compatibility, oracles, benchmarks, SHAKE refills and challenge comparison |
| [Osaka](results/upgrade.log) | 335 distinct calls, two versions and two routes, 1,340 transaction receipts and call results |
