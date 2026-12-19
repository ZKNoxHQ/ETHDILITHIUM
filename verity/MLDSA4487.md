# ML-DSA-44 and ML-DSA-87 with Verity

The two ports save **19,750 gas for ML-DSA-44** and **31,744 gas for ML-DSA-87** per valid wallet call on average. The savings are the same through the test ERC-1967 proxy. For ML-DSA-87 the calldata floor absorbs the full saving in standalone transactions.

This branch combines ZKNoxHQ/ETHDILITHIUM at `6fc1f77` with the supplied [ML-DSA-65 V5](README.md) at `1673abb`. The reference for the two ports is [b530378](https://github.com/ZKNoxHQ/ETHDILITHIUM/commit/b530378cbeba2060f7c3c245199c66771067c4b6). Its 44 and 87 verifiers have the same baseline costs as the supplied V5. The generated ML-DSA-65 kernels are unchanged from V5.

## Results

The [paired measurements](results4487/paired/summary.csv) use the same 100 signed 32-byte digests and expanded public keys per level on each revision. The wallet overload is `verify(bytes,bytes32,bytes)`. Solidity 0.8.30 targets Osaka via IR with 1,000,000 optimizer runs. Execution starts on a fresh pyrevm Cancun machine, with no warmed helper or kernel. Local Anvil 1.7.1 on Osaka checks selected traces, all 2,680 receipts and the corresponding call results. Execution excludes intrinsic charges, calldata and the transaction floor. Receipts include all three.

| Level and route | Cold execution before | Cold execution after | Saving | Receipt before | Receipt after |
|---|---:|---:|---:|---:|---:|
| 44 direct | 517,535.98 | 497,786.29 | 3.82% | 847,381.46 | 827,631.77 |
| 44 ERC-1967 | 527,841.98 | 508,092.29 | 3.74% | 857,687.46 | 837,937.77 |
| 87 direct | 863,406.57 | 831,662.63 | 3.68% | 2,355,696.40 | 2,355,696.40 |
| 87 ERC-1967 | 891,782.57 | 860,038.63 | 3.56% | 2,355,696.40 | 2,355,696.40 |

For 87, the 67,680-byte expanded key keeps these transactions at the EIP-7623 floor. In a larger transaction the effect on the receipt depends on that transaction's total calldata and execution. For the other overload with the same signed messages and an empty context, mean direct execution is 498,180.29 and 832,056.63 gas respectively.

| Level | Creation gas before | Creation gas after | Saved | Initcode bytes incl. argument | Verifier runtime bytes | Matrix runtime bytes | Fused runtime bytes |
|---|---:|---:|---:|---:|---:|---:|---:|
| 44 | 11,748,129 | 11,099,727 | 648,402 (5.52%) | 36,625 | 6,669 | 23,524 | 21,166 |
| 87 | 12,682,403 | 11,730,839 | 951,564 (7.50%) | 38,060 | 7,479 | 24,447 | 22,491 |

[Creation](results4487/paired/deployment.csv) includes both kernels. The Keccak-f helper is already installed. Proxy deployment and administration are excluded. The 87 matrix has **129 bytes** left before the 24,576-byte runtime limit. Check its size after any generator change.

## Gas available to the caller

| Direct wallet check | 44 | 87 |
|---|---:|---:|
| Maximum cold execution on 100 reference inputs | 498,503 | 832,687 |
| Highest minimum gas forwarded on those 100 inputs | 500,929 | 835,803 |
| Mean second call within one transaction | 490,286.29 | 824,162.63 |
| Mean cold execution on 1,024 additional inputs | 497,766.83 | 831,662.27 |
| Maximum cold execution on those additional inputs | 498,786 | 834,265 |

[44 forwarding](results4487/limit44.csv) and [87 forwarding](results4487/limit87.csv) test both sides of each measured threshold. Nested calls retain gas under EIP-150. An exact 500,000 gas cap can fail even when the final execution tally is lower. The wrapper's own charges are separate. No sample maximum is a universal bound.

The extra corpus uses 32 deterministic public test keys per level, with 32 different digests per key. All 1,024 cases improved through both overloads at each level. See [44](results4487/digests44.csv), [87](results4487/digests87.csv) and the [generator](../bench/mldsa/digests65.mjs).

**Invalid responses.** Fusing each norm check with its NTT saves work on valid responses and early failures. On a violation at the last coefficient of the last response, the earlier transforms have already run. The measured wallet rejection goes from 38,598 to 84,143 gas on [44](results4487/paired/44/upgrade.log) and from 63,747 to 153,086 on [87](results4487/paired/87/upgrade.log).

## Implementation

- [Response44.lean](Response44.lean) gathers nine 24-bit triples in a full window and uses four cyclic products to place 18-bit fields into packed lanes. [Response65.lean](Response65.lean) also emits the 20-bit decoder for 87 with beta 120. The accepted encoded ranges are 79 through 262,065 and 121 through 1,048,455.
- Each fused kernel decodes, checks the norm and runs the forward NTT for one response. The compact transform occupies 3,080 bytes, down from 4,096. The challenge path handles 39 or 60 draws. [Draw4487.lean](Draw4487.lean) generates packed sign and position operations. The SHAKE refill path is retained.
- Hint counts, order and padding are checked in calldata. Each matrix row consumes the compact transforms. The inverse stage absorbs the phase bias once. The terminal stage emits six-bit high parts for 44 or four-bit high parts for 87.
- The constructor reconstructs 56 repeated matrix blocks from a template and 336 root fragments. It checks hashes for the compressed seed and resulting code. The helpers and kernels are immutable and stateless. There is no key cache.

## Validation and scope

The [paired replay](results4487/paired/replay.log) compares all four ABI and storage layout files. The proxy fixture switches the ERC-1967 implementation slot and checks a storage sentinel, return values and revert data. It does not exercise any particular wallet's authorization logic. The inherited calldata overload has a separate harness.

- [Foundry](results4487/forge.log) passed all 272 tests across 64 suites. The run covered 48 Solidity test files in six groups with the default profile to bound compiler memory.
- [Noble 0.5.4](results4487/negative.json) covers 4,735 cases for 44 and 7,179 for 87, plus 5,681 for 65. The [trace comparison](results4487/trace.log) checks 315 complete traces per level, including the challenge, transforms, matrix rows and high parts.
- [Packed responses](results4487/packed.log) cover 3,584 rows per level. [Permutation checks](results4487/permutation44.log) cover all 4,608 bits and all 262,144 possible 18-bit fields. [Draw tests](results4487/draw.log) include crafted streams and refills. [Hint checks](results4487/hints.log) include 99,774 comparisons.
- Each [44](results4487/wide44.log) and [87](results4487/wide87.log) matrix run compares 3,336 rows with the previous format. [Symbolic checks](results4487/symbolic.log) compare the dot products and phase bias. The [terminal checks](results4487/phases.log) use a scalar oracle. The [constructor checks](results4487/image.log) reconstruct the exact code.
- [Lean output](results4487/lean.log) records the assumptions of the local lemmas for field bounds, hint validation, packed products and draw operations. Some use native bit-vector decision procedures. These lemmas cover selected transformations. The full compiler, Python linking steps, EVM execution and end-to-end equivalence to FIPS 204 remain outside the proof. The code has not been independently audited.

## Reproduction

In an existing ETHDILITHIUM repository with the history of `main` or `perf/mldsa-evm-kernels` through their shared ancestor `b9ca7f7`, the bundle creates the port branch locally. The source ZIP already contains Solidity dependencies and the reference snapshot.

```bash
git fetch ./ETHDILITHIUM-Verity-44-87.bundle refs/heads/perf/mldsa-4487-verity:refs/heads/perf/mldsa-4487-verity
git switch perf/mldsa-4487-verity
git submodule update --init --recursive
```

Use Foundry 1.7.1, solc 0.8.30, Python 3.12 and Node 24. From the project root, choose the desired run. Results go to `out/`. The Solidity tests use FFI to read the included Keccak runtime.

```bash
python3 -m venv pythonref/myenv
source pythonref/myenv/bin/activate
python -m pip install pyrevm==0.3.7 eth-utils eth-abi pycryptodome
(cd js && npm ci --ignore-scripts)
bash bench/mldsa/replay_all.sh --4487    # main comparison
bash verity/test4487.sh --components     # local kernel checks
bash verity/test4487.sh                  # components, replay, extra inputs, Noble, traces, Forge
```

The generated files are included. To regenerate from Lean 4.36.0, use `bash verity/rebuild.sh`. It checks Verity commit `ab64f5c457402b63f499b6b3a3fe78a5b9098239`. Set `VERITY_DIR` to an existing checkout at this revision to skip fetching. In Git, verify the result with `git diff --exit-code -- src verity/generated`.
