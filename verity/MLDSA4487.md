# ML-DSA-44 and ML-DSA-87 with the V7 Verity kernels

> Archived V7 measurements. See the [V15 report](V15.md) for the current code and reproduction commands.

These measurements compare the previous 44/87 port (`e450a08509e1`) with the V7 port. Both use the same expanded keys, signature encodings and public interfaces. The V7 SHAKE helper can be shared by 44, 65 and 87. Each verifier also accepts the original helper at creation. Its immutable runtime hash is checked again by both public overloads. Upgrading a verifier does not require migrating keys or writing any new proxy state.

## Cold verification

The wallet benchmark calls `verify(bytes,bytes32,bytes)` on 100 signed digests with empty context. Each run starts with cold helper and kernel accounts. Proxy runs include the ERC-1967 slot read, forwarding and cold implementation access. Execution excludes intrinsic gas and the transaction calldata floor. The [paired replay](results4487/paired/summary.csv) uses the V7 helper on the candidate. A [second replay](results4487/legacy/summary.csv) uses the original helper on both versions.

| Level and route | Previous | V7 retaining original SHAKE | V7 with new SHAKE | Total saved |
|---|---:|---:|---:|---:|
| 44 direct | 497,786.29 | 493,851.96 | 477,436.96 | 4.09% |
| 44 ERC-1967 | 508,092.29 | 504,157.96 | 487,742.96 | 4.01% |
| 87 direct | 831,662.63 | 824,362.64 | 804,881.64 | 3.22% |
| 87 ERC-1967 | 860,038.63 | 852,738.64 | 833,257.64 | 3.11% |

Changing SHAKE accounts for 16,415 gas on 44 and 19,481 gas on 87 on these wallet inputs. The V7 verifier alone saves 3,934.33 and 7,299.99 gas respectively. The second wallet call in the same transaction averages 475,742.96 gas through the proxy for [44](results4487/warm44.log) and 821,257.64 for [87](results4487/warm87.log). Direct warm verification on 87 averages 797,381.64 gas.

| Standalone wallet receipt | Previous direct | V7 direct | Previous ERC-1967 | V7 ERC-1967 |
|---|---:|---:|---:|---:|
| [44](results4487/paired/44/receipts.csv) | 827,631.77 | 807,282.44 | 837,937.77 | 817,588.44 |
| [87](results4487/paired/87/receipts.csv) | 2,355,696.40 | 2,355,696.40 | 2,355,696.40 | 2,355,696.40 |

On 87 the 67,680-byte expanded key keeps these transactions at the EIP-7623 floor. In a larger transaction the effect on the receipt depends on that transaction's total calldata and execution. Longer messages require more SHAKE blocks. For example, the 100 variable-length KATs on 44 average 746,537.25 execution gas via proxy.

## Gas available to the caller

We measured both overloads for the 100 digests above and 1,024 additional digests over 32 deterministic test keys per level. The FIPS overload uses the same 32-byte message and an empty context. Each threshold was tested at its first passing gas amount and one gas below. The forwarded amount includes the margin needed by nested calls under EIP-150. It excludes the external measuring wrapper. These are sample maxima.

| ERC-1967 route | Highest cold execution | Highest minimum forwarded | Passing at the indicated cap |
|---|---:|---:|---:|
| 44 wallet | 488,653 | 498,480 | 1,124 / 1,124 at 499,999 |
| 44 FIPS | 489,082 | 498,944 | 1,124 / 1,124 at 499,999 |
| 87 wallet | 834,742 | 850,423 | 0 / 1,124 at 799,999 |
| 87 FIPS | 835,196 | 850,913 | 0 / 1,124 at 799,999 |

The [combined budget report](results4487/budgets.csv) uses the [44](results4487/limit44.csv) and [87](results4487/limit87.csv) forwarding tests plus the extra [44](results4487/digests44.csv) and [87](results4487/digests87.csv) measurements. No 87 proxy call in this digest sample passed with 839,999 gas forwarded.

For each level and route, 331 of the 335 paired calls improved. The `setKey` and truncated-signature cases tied. When the last hint count was changed to 255, rejection on both overloads cost an extra 2,742 gas on [44](results4487/paired/44/execution.csv) and 2,737 gas on [87](results4487/paired/87/execution.csv). These early exits now incur a cold call to the fused kernel. Return values and revert data matched.

## Creation costs

The [creation measurements](results4487/paired/deployment.csv) include deployment of both private kernels. The first pair uses a preinstalled helper at the benchmark address. Fresh deployments use two CREATE transactions, including a real helper deployment and the resulting address in the verifier's constructor. Its calldata adds 216 gas in this fixture. A shared V7 helper costs 3,205,274 gas once per chain. Proxy deployment and administration are excluded.

| Level | Previous verifier | V7 verifier | Saved | Previous fresh total | V7 fresh total | Saved |
|---|---:|---:|---:|---:|---:|---:|
| 44 | 11,099,727 | 10,558,801 | 4.87% | 16,115,308 | 13,764,291 | 14.59% |
| 87 | 11,730,839 | 11,073,487 | 5.60% | 16,746,420 | 14,278,977 | 14.73% |

| Level | Initcode with argument | Verifier runtime | Matrix runtime | Fused runtime |
|---|---:|---:|---:|---:|
| 44 | 35,855 | 5,645 | 23,524 | 19,957 |
| 87 | 37,265 | 6,458 | 24,447 | 20,688 |

The 87 matrix has 129 bytes of headroom under EIP-170. Use [DeployF1600Helper65.s.sol](../script/DeployF1600Helper65.s.sol) for the V7 runtime and pass the same helper address to the chosen constructors. Existing implementations stay bound to the hash they selected at creation.

## Implementation and validation

- [Emit44.lean](Emit44.lean) specializes the 18-bit decoder. [Emit.lean](Emit.lean) shares the 20-bit decoder between 65 and 87 with separate constants. The fused entries validate beta 78 and 120 for 44 and 87 respectively and emit 3,080 bytes per transformed polynomial. [Draw4487.lean](Draw4487.lean) handles 39 and 60 challenge draws including rejection and refill.
- The [hint assembler](../pythonref/ntt_mont/hint4487.py) is linked to the generated forward kernel. A frame includes an ignored prefix word and returns four or eight masks. Row outputs overwrite masks only after use. The final SHAKE call consumes the contiguous transcript hash and packed high bits. A transcript of exactly 800 bytes still takes the full sponge path.
- [Image4487.lean](Image4487.lean) reconstructs the matrix from a compressed template. The same paired-record decompressor as 65 expands its seed and the forward kernel. The matrix runtimes and their hashes remain unchanged from the previous port.
- The [paired run](results4487/paired/replay.log) compares all four ABIs and storage layouts. A minimal proxy fixture changes the ERC-1967 implementation slot directly, checks a storage sentinel and compares results and reverts. It exercises no governance or live upgrade. Anvil Osaka matched 1,340 receipts and call results per level for each helper configuration.
- [Noble 0.5.4](results4487/negative.json) covers 4,735 cases on 44, 5,681 on 65 and 7,179 on 87. The [trace comparison](results4487/trace.log) checks 315 complete traces per level. All 278 [Foundry tests](results4487/forge.log) passed across 64 suites in five groups. Coverage includes helper pinning, malformed kernel outputs, independent oracles, KATs and fuzzing.
- The [packed response tests](results4487/packed.log) cover 3,584 rows per port. [Permutation checks](results4487/permutation44.log) cover all 4,608 bits and all 262,144 possible 18-bit fields. [Hint checks](results4487/hints.log) cover 99,876 comparisons. [Challenge tests](results4487/draw.log) include rejection runs, fallback streams and dirty memory. [Matrix checks](results4487/symbolic.log) compare the dot products and phase bias to the original branch.
- The [Lean output](results4487/lean.log) records the assumptions of local lemmas for field bounds, hint validation, packed products and draws. Some use native bit-vector decision procedures. End-to-end equivalence of the deployed EVM bytecode to FIPS 204 remains unproved.

## Reproduction

The bundle requires Git history through `b530378cbeba`. The branch joins the ML-DSA-65 V7 and previous 44/87 port histories. The ZIP includes the submodules, generated files, test fixtures and baseline sources.

```bash
git fetch ./ETHDILITHIUM-Verity-44-87-v7.bundle refs/heads/perf/mldsa-4487-verity-v7
git merge --ff-only FETCH_HEAD
git submodule update --init --recursive
```

Use Foundry 1.7.1, solc 0.8.30, via IR, one million optimizer runs, Osaka, Python 3.12 and Node 24. From the project root choose the checks below. Generated outputs go to `out/`. Forge uses FFI for the helper fixtures.

```bash
python3 -m venv pythonref/myenv
source pythonref/myenv/bin/activate
python -m pip install -r pythonref/requirements.txt
python -m pip install pyrevm==0.3.7 eth-utils eth-abi pycryptodome
(cd js && npm ci --ignore-scripts)
python verity/report4487.py                     # audit the archived digest results
MLDSA65_PACKED=1 bash bench/mldsa/replay_all.sh --4487
bash verity/test4487.sh --components            # focused kernel checks
bash verity/test4487.sh                         # both helpers, full replay, Noble, traces and Forge
```

To regenerate the Solidity and Yul outputs, run `bash verity/rebuild.sh` with Lean 4.36.0. It checks Verity commit `ab64f5c457402b63f499b6b3a3fe78a5b9098239`. Set `VERITY_DIR` to an existing checkout of that revision to build offline.
