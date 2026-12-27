# Key-specific ML-DSA-44 and ML-DSA-87

[DFX44.sol](DFX44.sol) and [DFX87.sol](DFX87.sol) are experimental verifiers for an account that has already registered a key. The public ABI matches V23. As with DFX65, pass empty bytes as the first argument of both `verify` overloads. The account selects a trusted root through storage slot zero. Registration is external and `setKey` reverts. A generic caller that supplies the expanded key must change how it calls the verifier.

Layouts that touch fewer accounts per verification, X on Osaka and G in the Bogota profile, are in [glam](../glam/README.md). [tail](../tail/README.md) continues them: 4,308 to 9,324 gas less per verification and 7.6 to 10.5 percent less per key.

## Cold verification

All values are mean gas over 100 separate transactions per level and fork, with the same 100 signed 32-byte digests on each path. The generic verifier uses the original V23 helper. DFX uses the shared SHAKE helper from the DFX65 benchmark. The savings include this change. [Exact results](logs/summary.csv) and [calculation](results.py) are included.

| Level | Fork | V23 execution | DFX execution | Saved | V23 receipt | DFX receipt | Saved per tx |
|---|---|---:|---:|---:|---:|---:|---:|
| 44 | Osaka | 475,849.78 | 439,259.78 | 36,590 | 805,695.26 | 499,833.18 | 305,862.08 |
| 44 | Bogota | 477,449.78 | 442,659.78 | 34,790 | 1,538,968.00 | 497,233.18 | 1,041,734.82 |
| 87 | Osaka | 818,234.96 | 682,908.96 | 135,326 | 2,355,696.40 | 778,696.12 | 1,577,000.28 |
| 87 | Bogota | 819,834.96 | 687,908.96 | 131,926 | 4,653,976.00 | 777,696.12 | 3,876,279.88 |

Calldata falls from 23,812 to 2,596 bytes for 44 and from 72,484 to 4,804 bytes for 87. Geth evm t8n uses the Osaka and Bogota rules of build b3564aed. Bogota is the Hegotá benchmark profile used for 65. The measurements use software SHAKE and depend on this fork configuration.

Receipts come from uninstrumented calls through the same minimal ERC-1967 relay. To isolate execution when the transaction floor binds, two separate calls return GAS at entry and immediately before RETURN. The latter has no further memory expansion. Subtracting these readings cancels the cost of GAS. The harness verifies that each DFX receipt equals intrinsic plus measured execution and that the V23 receipt is at least this sum for its own path. These figures measure consumption, not the minimum gas limit.

## Deployment and break-even

| Level | Fork | Implementation and kernels | SHAKE | One key | Total with first key |
|---|---|---:|---:|---:|---:|
| 44 | Osaka | 9,533,282 | 3,587,563 | 14,106,374.04 | 27,227,219.04 |
| 44 | Bogota | 68,873,626 | 26,588,135 | 101,724,364.04 | 197,186,125.04 |
| 87 | Osaka | 9,185,274 | 3,587,563 | 37,772,493.76 | 50,545,330.76 |
| 87 | Bogota | 66,177,838 | 26,588,135 | 272,898,835.76 | 365,664,808.76 |

The first-key total includes SHAKE once. All three DFX levels can reuse the same helper. Each row is a separate creation transaction with its own address. The key cost includes all four or eight creations, including the root directory. Proxy creation, writing the root pointer, upgrade transactions and authorization logic are excluded.

The first profitable transaction is the ceiling of incremental deployment gas divided by the saving per standalone transaction. The calculation uses sums of unrounded receipts at equal gas prices, with one key used repeatedly. Bundling, key rotation and a change of gas price can move the crossover.

| Level | Fork | Shared contracts already deployed | Both alternatives start fresh | Only V23 already deployed |
|---|---|---:|---:|---:|
| 44 | Osaka | **47** | 44 | 90 |
| 44 | Bogota | **98** | 92 | 190 |
| 87 | Osaka | **24** | 23 | 33 |
| 87 | Bogota | **71** | 66 | 95 |

The middle column charges each option for its respective implementation and helper. Its threshold is lower because deploying the DFX shared contracts costs less than deploying the corresponding V23 contracts. The last column charges the whole first-key total to DFX.

## Construction

Both paths use precomposition from [DF](../METHOD.md). The last forward stage packs the responses and the challenge directly into Kronecker words. The challenge coefficient includes the minus sign from the verification equation. Each row returns the first two inverse layers in 2,072 bytes. The forward kernel also handles the remaining inverse and hint correction via a 2,104-byte entry, keeping the inverse shared between rows.

* ML-DSA-44 uses one five-term product. The key absorbs the 11-bit shift in a PUSH29. Each row occupies 16,311 bytes and the first adds 160 bytes.
* ML-DSA-87 uses two four-term products. The inputs absorb the 60-bit shift to fit PUSH22 constants. The kernel adds the products before shifting by 207 bits. Eight products of canonical residues sum to less than 2^49, so lower cross terms cannot carry into the selected field. Each row occupies 21,943 bytes and the first adds 288 bytes.

The first row's directory stores the other row addresses in order and the 64-byte public key hash. The code-length check does not authenticate these addresses or the programs. Bind the complete generated directory and row code hashes to the intended public key. Reserve slot zero and protect pointer writes in the account. The test relay simulates slot changes and rollback, without exercising upgrade authorization. No audit or end-to-end Lean proof is claimed.

## Reproduction

From the repository root, recompute the table from the committed measurements with Python 3.

```bash
python3 bench/key-specific/levels/results.py
```

For the full replay, use the [DFX65 prerequisites](../README.md#replay) and free ports 8644 and 8687. Run from the repository root with native solc 0.8.30 on PATH and EVM set to the absolute path of the pinned Geth evm binary.

```bash
bash bench/key-specific/levels/replay.sh
```

The replay regenerates the sources, compiles both implementations and the [V23 reference](https://github.com/ZKNoxHQ/ETHDILITHIUM/tree/742604e45d4e9a39e958f25e248a9d227130c10e/src), compares ABI and compiler storage layouts, checks hashes and runs the differential, Anvil and Geth suites. The slot-zero access is in assembly and is checked separately. Solidity warns about the named unused parameters of the reverting setKey function.

For a public key supplied as hex, first generate rows 1 through 3 for 44 or 1 through 7 for 87. From bench/key-specific, use `node levels/emit.mjs 44 public.hex out/key44` or `node levels/emit.mjs 87 public.hex out/key87`. Repeat the command with the child addresses appended in increasing row order to generate row zero. The manifest contains the runtime hashes. The generator does not broadcast any transactions.
