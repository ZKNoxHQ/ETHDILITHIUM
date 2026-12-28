# ML-DSA-65 in Verity, seventh optimization pass

> Archived V7 measurements. See [V23 for ML-DSA-44 and ML-DSA-87](V23.md) and [V22 for ML-DSA-65](V22.md) for the current code and reproduction commands.

The wallet overload consumes **593,187.67 gas on average through the ERC-1967 proxy** and **577,324.67 directly** on 100 signed 32-byte digests. Both overloads stayed below 600,000 gas on these inputs and on 1,024 additional signed digests. The measured savings are 829 gas with the same helper and 3,052 gas with the new helper. Passing 599,999 gas to the proxy still fails on every wallet input in the reference sample because nested calls retain gas. A standalone wallet transaction still costs 1,364,881.20 gas on average.

## Cold execution and receipts

The reference is V6 at `10a12305b407e67430975f3cb0981b12e232557c`. Each mean covers 100 identical signed inputs per revision. Compilation uses solc 0.8.30 via IR, one million optimizer runs and Osaka. Execution includes the callee and its children, excluding intrinsic gas and the transaction floor. The [paired replay](results/execution.csv) uses pyrevm with Cancun rules. Anvil 1.7.1 on Osaka checks the [receipts](results/receipts.csv) and selected [execution traces](results/upgrade.log). The [summary](results/summary.csv) separates both meters.

| Input | Measure | Route | V6 | V7 | Saved |
|---|---|---|---:|---:|---:|
| Wallet | Execution | Direct | 580,376.67 | 577,324.67 | 3,052.00 |
| Wallet | Execution | ERC-1967 | 596,239.67 | 593,187.67 | 3,052.00 |
| Wallet | Receipt | Direct | 1,364,881.20 | 1,364,881.20 | 0.00 |
| Wallet | Receipt | ERC-1967 | 1,364,881.20 | 1,364,881.20 | 0.00 |
| FIPS, 32 bytes | Execution | Direct | 580,770.67 | 577,718.67 | 3,052.00 |
| FIPS, 32 bytes | Execution | ERC-1967 | 596,678.67 | 593,626.67 | 3,052.00 |
| FIPS, 32 bytes | Receipt | Direct | 1,366,311.20 | 1,366,311.20 | 0.00 |
| FIPS, 32 bytes | Receipt | ERC-1967 | 1,366,311.20 | 1,366,311.20 | 0.00 |
| FIPS, variable length | Execution | Direct | 841,386.08 | 835,783.13 | 5,602.95 |
| FIPS, variable length | Execution | ERC-1967 | 857,873.16 | 852,270.21 | 5,602.95 |
| FIPS, variable length | Receipt | Direct | 1,484,086.75 | 1,480,703.70 | 3,383.05 |
| FIPS, variable length | Receipt | ERC-1967 | 1,492,604.04 | 1,488,999.18 | 3,604.86 |

With [the V6 helper](results/reuse.csv), V7 averages 579,547.67 gas directly and 595,410.67 via proxy on the same wallet inputs. The verifier deployment costs 10,722,013 gas with this helper. The [original shared helper](results/legacy.csv) yields 593,739.67 gas directly and 609,602.67 via proxy. The [cumulative comparison](results/cumulative.csv) starts at [b530378cbeba](https://github.com/ZKNoxHQ/ETHDILITHIUM/commit/b530378cbeba2060f7c3c245199c66771067c4b6). All seven passes together save 40,717 gas per direct wallet verification on average and 1,344,965 gas at creation with the respective predeployed helpers.

The [335 paired calls](results/execution.csv) include 331 reductions and four ties on each route. An 800-byte SHAKE transcript selects the raw permutation entry. That entry costs 422 gas more per call than in V6. The four complete 800-byte boundary tests still save 148 gas each. Rare challenge refills can also incur the extra permutation cost.

### Additional signed digests

A [separate generator](../bench/mldsa/digests65.mjs) uses deterministic Noble signatures over 32 fresh test keys with 32 digests per key. The [paired replay](../bench/mldsa/digests65.py) checks both return values in V6 and V7 for each input and route. The [full sample](results/digests.csv) records each cold execution. [All 2,048 additional proxy calls](results/digests.log) also succeeded with 607,000 gas forwarded. Testing each minimum and one gas below gave a maximum required budget of 605,624 gas for the wallet and 606,099 gas for FIPS. All 2,048 calls failed at 599,999 gas.

| V7 cold execution | Mean | Min | Max | Below 600,000 |
|---|---:|---:|---:|---:|
| Wallet, direct | 577,336.34 | 576,523 | 578,377 | 1,024/1,024 |
| FIPS, direct | 577,730.34 | 576,917 | 578,771 | 1,024/1,024 |
| Wallet, ERC-1967 | 593,199.34 | 592,386 | 594,240 | 1,024/1,024 |
| FIPS, ERC-1967 | 593,638.34 | 592,825 | 594,679 | 1,024/1,024 |

### Repeated calls and forwarding limits

The [warm benchmark](../bench/mldsa/warm65.py) makes two STATICCALLs with identical calldata on a fresh machine for every pair. It first touches only the outer recipient, as for a transaction to that address. The second call reuses warm accounts and, on the proxy route, the implementation slot. Gas covers the callee and its children. The meter excludes wrapper instructions and the outer STATICCALL charge. It verifies both return values and checks every first call against the cold replay.

| V7 wallet execution | Mean | Min | Max | Below 600,000 |
|---|---:|---:|---:|---:|
| Direct, first | 577,324.67 | 576,727 | 578,078 | 100/100 |
| Direct, second | 569,824.67 | 569,227 | 570,578 | 100/100 |
| ERC-1967, first | 593,187.67 | 592,590 | 593,941 | 100/100 |
| ERC-1967, second | 581,187.67 | 580,590 | 581,941 | 100/100 |

The [V6 measurements](results/warm_previous.csv) and [V7 measurements](results/warm.csv) also cover the FIPS overload with the same digest and empty context. Separate transactions start cold. The existing 38,112-byte key and 3,309-byte signature keep each standalone wallet transaction at its calldata floor.

The [Osaka replay](results/upgrade.log) independently measures both proxy limits with fresh CREATE addresses on Anvil. Its highest required gas and the number of successes at 599,999 match the pyrevm measurements for the same 200 calls.

The [gas limit test](../bench/mldsa/limit65.py) checks the first successful gas amount and one gas below for [each input](results/limit.csv). The 63/64 forwarding rule applies to the proxy's DELEGATECALL and to the final SHAKE call. The wrapper receives enough gas to supply the requested amount. The following limits are the largest observed minimums over 100 inputs per route. Different hint distributions, rejection sampling, SHAKE refills and longer transcripts can cost more.

| Recipient | Overload | Max consumed | Max minimum forwarded | Successful with 599,999 |
|---|---|---:|---:|---:|
| Direct | Wallet | 578,078 | 580,277 | 100/100 |
| ERC-1967 | Wallet | 593,941 | 605,320 | 0/100 |
| Direct | FIPS | 578,472 | 580,700 | 100/100 |
| ERC-1967 | FIPS | 594,380 | 605,795 | 0/100 |

### Rejection costs

The [replay](../bench/mldsa/upgrade65.py) sets the last unsigned 20-bit field of one response polynomial in the first signed wallet vector to zero. Both overloads reject all five mutations in both versions. These checks are separate from the 335-call receipt corpus.

| First invalid polynomial | V6 wallet, direct | V7 wallet, direct | Saved |
|---|---:|---:|---:|
| 1 | 18,479 | 18,468 | 11 |
| 2 | 39,596 | 39,463 | 133 |
| 3 | 60,713 | 60,458 | 255 |
| 4 | 81,830 | 81,453 | 377 |
| 5 | 102,947 | 102,448 | 499 |

### Deployment and compatibility

| Deployment | V6 | V7 | Saved |
|---|---:|---:|---:|
| Creation gas including both kernels | 10,895,701 | 10,722,039 | 173,662 |
| Separate helper creation gas | 3,682,270 | 3,205,274 | 476,996 |
| Fresh verifier with actual helper address | 10,895,917 | 10,722,255 | 173,662 |
| Both fresh creation transactions | 14,578,187 | 13,927,529 | 650,658 |
| Verifier runtime in bytes | 6,035 | 6,035 | 0 |
| Matrix runtime in bytes | 23,487 | 23,487 | 0 |
| Forward runtime in bytes | 20,817 | 20,385 | 432 |
| Helper runtime in bytes | 16,953 | 15,418 | 1,535 |
| Helper initcode in bytes | 16,964 | 3,177 | 13,787 |
| Verifier initcode with helper argument in bytes | 37,365 | 36,722 | 643 |
| [Inherited test contract](results/inheritance.log) initcode in bytes | 39,522 | 38,879 | 643 |

Creation saves **1.59%** with preinstalled helpers or **4.46%** if both deployments start from scratch. [Helper measurements](results/helper.log) use pyrevm and the creation code of the corresponding deployment scripts. The first row uses a preinstalled helper whose address contains two nonzero bytes. The [fresh Anvil deployments](results/upgrade.log) use actual CREATE addresses with 20 nonzero bytes, which add 216 gas to the verifier transaction. Both fresh verifiers pass the wallet check directly and through the proxy. The address and compiler metadata can slightly change intrinsic gas. These figures exclude wallet deployment, proxy deployment and the upgrade transaction.

Both overloads of `verify`, `setKey`, custom errors, internal verification overloads and the empty storage layout are preserved. The constructor still takes a single address. It accepts any of three supported SHAKE images and pins the selected code hash in an immutable. The new implementation creates the same two stateless arithmetic kernels in the same order. Their addresses are immutable. The matrix hash is unchanged. Review implementation, forward kernel and helper hashes if you use allowlists.

- For the reported V7 gas figures, deploy the [new helper](../script/DeployF1600Helper65.s.sol). Its runtime hash is `0x06761ae3e9735f6f5975a80c0660d47b5c924fc0a92d922c2d23d0c8c048050b`. The [generator](../pythonref/gen_f1600_65.py) reproduces the [runtime](../test/f1600_65.hex) and the [compressed creation code](../test/f1600_65_init.hex).
- An upgrade can reuse the [V6 helper](../test/f1600_65_v6.hex) or the [original helper](../test/f1600_170.hex) without deploying a new helper. Switching helpers requires a new implementation constructed with the desired address. The [pinning tests](../test/dilithium65_vectors.t.sol) confirm both overloads reject replacement code at the selected address, including a different supported helper.
- The [ERC-1967 test](../bench/mldsa/upgrade65.py) switches the implementation slot, checks a storage sentinel and compares return and revert bytes. The proxy returns the helper address selected by each implementation. The fixture is a minimal forwarding proxy. Wallet logic, proxy administration and authorization are outside the measurement.

## What changed

- **Response decoding.** The [Verity emitter](Emit.lean) keeps a common modulus available to the last two products in each response row. The [packed decoder](generated/packed.yul) now adds the extra lift only to words 32 and 33. These changes save 55 gas per signature.
- **Forward transform.** Six columns use the identity `4808194 × 2285 ≡ −3397 (mod 8380417)` in the [generated schedule](../pythonref/ntt_mont/gen_forward65.py). The next multipliers compensate for the scale. The [symbolic comparison](../bench/mldsa/forward_equivalence.py) bounds rounding and carries, then verifies all 128 compact output words modulo the required 192 bits. The V10 schedule retains one further difference on the stack.
- **SHAKE256.** The [helper](../pythonref/gen_f1600_65.py) keeps each lane rotated by 32 bits between absorption blocks and reverses the bytes within each half. The three calls on a 32-byte digest use 21,454, 21,718 and 147,545 gas inside the helper. Together they save 2,223 gas. The core adapts [evgk's pq-ratchets contribution](https://github.com/MuncleUscles/pq-ratchets/commit/4cbbf925e33218d49451dcee0a054873360b7002) under MIT.
- **Creation.** The [Verity inflater](generated/inflate.yul) expands pairs of literal and back-reference records for both arithmetic kernels and the SHAKE deployment. The [matrix constructor](generated/image.yul) processes two adjacent groups together. It expands 7,984 packed bytes into a 10,525-byte template that reconstructs the original 23,487-byte runtime. The 16,074-byte forward image expands to 20,385 bytes. Both arithmetic images and the SHAKE runtime are checked against their expected hashes. The verifier reuses scratch memory after creating the matrix.

## Compilation and proof scope

LFG Labs Verity lowers the word functions through `compileStmtList`. Lean builds host statements using Verity’s Yul syntax tree and pretty printer. The sampler and constructors use Verity-generated Yul compiled by solc. Python assembles the SHAKE helper, the private hint entry and the NTT schedules. A restricted Lean emitter lowers the [packed response](generated/packed.yul), [challenge draws](generated/draw.yul) and [terminal matrix block](generated/phase.yul) to stack bytecode for the existing Python-generated transform schedules. The [packed check](check_packed.py) runs the actual decoder bytes, solc's independent strict-assembly lowering and a scalar oracle. The standalone Yul oracle uses no optimization because solc 0.8.30 hoists temporaries across windows and exceeds the stack limit with optimization. The deployed verifier uses the normal optimized profile.

[Bridge.lean](Bridge.lean) proves a lifted subtraction identity for the Verity model and checks the original three literal biases. [Emit.lean](Emit.lean) checks the additional offset before the first multiplication. [Order.lean](Order.lean) and the bridge cover packed row order, fallback padding and the cumulative counters. The fused order lemma covers widths 0 through 31. [SamplePrefix.lean](SamplePrefix.lean) covers the reduced initial clear, sliding rejection windows and the offset for the first 45 packed indices and the final draw condition. [Compact65.lean](Compact65.lean) covers the overlapping loads, the masked six-product sum, the decoder permutation and the three-field norm test. The [symbolic comparison](../bench/mldsa/matrix_equivalence.py) checks 1,536 calldata loads and the dot instructions, then verifies all 64 inverse outputs for arbitrary input words. It uses affine normalization modulo 2²⁵⁶, treating nonlinear expressions as opaque. The [axiom report](results/lean.log) records the native evaluation dependency of Lean's `bv_decide` in mldsa-verity 62886bc; in the unified project (L8) every Verity theorem is kernel-checked and depends on propext, Classical.choice and Quot.sound at most (L8Axioms.lean, L8AxiomsDirect.lean).

The phase error bounds use a separate executable symbolic check. The Lean proofs exclude SHAKE, the creation code, pointer arithmetic, MCOPY behavior, the compiler, the custom stack emitter and full FIPS 204 equivalence. The MULMOD intrinsic assumes standard EVM semantics. The implementation has undergone local differential testing and has no independent audit.

## Upgrading from a Git checkout

The bundle includes the [upstream SampleInBall tests](https://github.com/ZKNoxHQ/ETHDILITHIUM/commit/6fc1f779fd414d3341d1575eac8792d345a973f6) and all seven ML-DSA-65 passes. The three stream tests cover 400 first blocks per parameter set. From a clean checkout of this upstream revision or V1 through V6, use the bundle path in the first command and run the following.

```bash
git fetch /path/to/ETHDILITHIUM-Verity-65-v7.bundle refs/heads/perf/mldsa65-verity-v7
git merge --ff-only FETCH_HEAD
```

## Reproduce

Run from the repository root. A source ZIP includes snapshots of the Solidity submodules. A Git checkout needs `git submodule update --init --recursive`. The Verity project has its own toolchain, separate from the existing `formal/` project. The regeneration script fetches [LFG Labs Verity](https://github.com/lfglabs-dev/verity/tree/ab64f5c457402b63f499b6b3a3fe78a5b9098239) at the pinned revision. Set `VERITY_DIR` to an existing checkout of that revision to reuse it. The small Lake project imports only the compiler and DSL modules needed by these kernels. The registry context declaration follows upstream `Contracts.Common` under the [MIT license](Verity-LICENSE.md).

Use Lean 4.36.0 via elan, Foundry 1.7.1, solc 0.8.30 on PATH, Python 3.12 and Node 24. The pre-generated Solidity sources also work without Lean. The helper generator uses eth-utils and solc for the compressed creation code.

```bash
python3 -m venv pythonref/myenv
source pythonref/myenv/bin/activate
python -m pip install -r pythonref/requirements.txt
python -m pip install pyrevm==0.3.7 eth-abi==6.0.0 eth-utils==6.0.0 pycryptodome==3.23.0
(cd js && npm ci --ignore-scripts)
bash verity/rebuild.sh
bash verity/test.sh
```

The test script defaults to the sixth Verity revision in Git history. For the ZIP, replace the last line with `bash verity/test.sh reference`. For the seven-pass comparison use `bash verity/test.sh b530378cbeba` from Git or `bash verity/test.sh original` from the ZIP. Output goes to `out/verity-tests`. The [recorded results](results/) use the same test programs. The main validation sets overlap.

| Check | Result |
|---|---|
| [Packed helper](results/helper.log) | 1,121 SHAKE256 inputs, 256 permutation states and 32 transcripts of exactly 800 bytes through the raw entry. Two damaged deployment images reverted |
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
| [Foundry](results/forge.log) | 107 tests passed across 33 suites for ML-DSA-65, Ledger compatibility, oracles, benchmarks, SHAKE refills and challenge comparison |
| [Osaka](results/upgrade.log) | 335 distinct calls, two versions and two routes, 1,340 transaction receipts and call results |
