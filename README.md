# ETHDILITHIUM

ETHDILITHIUM gathers experiments around DILITHIUM adaptations for the ETHEREUM ecosystem. DILITHIUM signature scheme is a post-quantum digital signature algorithm.


## SPECIFICATION
The repo implements two version of DILITHIUM: one follows the NIST released implementation, and another is tunned for Ethereum Virtual Machine constraints. 
TODO write specifications (help with #Issue7).

## INSTALLATION
**This is an experimental work, not audited: DO NOT USE IN PRODUCTION, LOSS OF FUND WILL OCCUR**

The repo contains a solidity verifier and a python signer.

* **Installation:**
    ```bash
    make install
    ```
    (or `make install_signer` or `make install_verifier`)
* **Generation of test vectors:**
    ```bash
    make gen_test_vectors
    ```
    Generate the test vectors of `test/ZKNOX_dilithium.t.sol` and `test/ZKNOX_ethdilithium.t.sol`.
* **Tests:**
    ```bash
    make test
    ```
     (or `make test_signer` or `make test_verifier`)

## BENCHMARKS

**All three NIST ML-DSA parameter sets average less than 820k execution gas on Ethereum, including ERC-1967 proxy overhead.**

Results from the [mldsa-verity branch](https://github.com/ZKNoxHQ/ETHDILITHIUM/tree/mldsa-verity) (V23 for ML-DSA-44 and ML-DSA-87, V22 for ML-DSA-65).

| Verifier | NIST category | Direct | ERC-1967 proxy | Total transaction¹ |
|:---|:---:|---:|---:|---:|
| ML-DSA-44 | 2 | 465,544 | **475,850** | 805,695 |
| ML-DSA-65 | 3 | 567,401 | **583,264** | 1,364,881 |
| ML-DSA-87 | 5 | 789,859 | **818,235** | 2,355,696 |

Direct and proxy figures show mean cold execution gas over 100 signed 32-byte digests per parameter set using `verify(bytes,bytes32,bytes)`. Solidity 0.8.30, via IR, Osaka, 1M optimizer runs.

Expanded public keys are supplied through calldata. No per-key storage or cache is required.

¹ Mean gas for a standalone transaction through the proxy, including intrinsic gas, calldata and the EIP-7623 floor.

[V23 benchmarks](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/742604e45d4e9a39e958f25e248a9d227130c10e/verity/V23.md) · [V22 benchmarks](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/6823afd8ba4dd491bc32a40e3add1b7988ed9784/verity/V22.md) · [Reproduce results](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/742604e45d4e9a39e958f25e248a9d227130c10e/bench/mldsa/README.md) · [Lean proofs](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/742604e45d4e9a39e958f25e248a9d227130c10e/formal/README.md)

### Key-specific ML-DSA-44, 65 and 87 (DFX, X and G)

DFX compiles a public key into one contract per matrix row. The same account can then verify signatures by passing an empty key argument. Calldata falls from 23,812 to 2,596 bytes for 44, from 41,604 to 3,492 for 65 and from 72,484 to 4,804 for 87.

This branch adds two layouts that touch fewer cold accounts per verification. X links the 44 and 87 engine into the Osaka implementation. G targets the 65,536-byte code limit of EIP-7954, which the Bogota profile includes: one implementation holds the host, the kernels and the SHAKE helper, and the row programs are packed three per contract for 65, four in one contract for 44 and two per contract for 87. Osaka 65 keeps DFX.

The tables compare 100 signed 32-byte digests per level through a cold ERC-1967 proxy. Generic verification uses V23 for 44 and 87 and V22 for 65. Transaction gas includes intrinsic costs, calldata and the applicable floor. The Hegotá benchmark uses the Bogota profile in Geth `b3564aed` with software SHAKE. G and X figures come from the revm harness of `bench/key-specific/glam`, which reproduces the Geth figures of DFX to the unit. They have not been replayed with Geth.

| Level | Fork | Layout | Generic execution | Key-specific execution | Generic tx | Key-specific tx | Gas saved per tx |
|:---|:---|:---|---:|---:|---:|---:|---:|
| 44 | Osaka | X | 475,850 | **437,492** | 805,695 | 498,065 | 307,630 |
| 65 | Osaka | DFX | 583,264 | **517,423** | 1,364,881 | 592,228 | 772,653 |
| 87 | Osaka | X | 818,235 | **681,665** | 2,355,696 | 777,452 | 1,578,244 |
| 44 | Bogota | G | 477,450 | **427,629** | 1,538,968 | 482,202 | 1,056,766 |
| 65 | Bogota | G | 584,864 | **505,567** | 2,677,656 | 574,372 | 2,103,284 |
| 87 | Bogota | G | 819,835 | **671,477** | 4,653,976 | 761,264 | 3,892,712 |

Against DFX, G saves 15,556 (65), 15,031 (44) and 16,432 (87) execution gas per verification in the Bogota profile, and X saves 1,768 (44) and 1,244 (87) on Osaka.

| Level | Fork | Layout | Contracts per key | Gas per key | Gas including shared deployment | Break-even with shared contracts in place |
|:---|:---|:---|---:|---:|---:|---:|
| 44 | Osaka | X | 4 | 14,106,374 | 27,186,837 | **46 tx** |
| 65 | Osaka | DFX | 6 | 23,642,276 | 37,346,346 | **31 tx** |
| 87 | Osaka | X | 8 | 37,772,494 | 50,506,191 | **24 tx** |
| 44 | Bogota | G | 1 | 100,990,006 | 195,834,736 | **96 tx** |
| 65 | Bogota | G | 2 | 169,706,765 | 269,645,379 | **81 tx** |
| 87 | Bogota | G | 4 | 271,988,942 | 364,235,464 | **70 tx** |

Break-even is the ceiling of the key installation cost divided by the saving per standalone transaction. The calculation uses unrounded means and a constant gas price. Deployment totals include the implementation, its kernels and the SHAKE helper. X keeps the DFX rows. DFX and X levels can share one helper, while each G implementation embeds its own: in the Bogota profile the three G levels together cost 51,650,196 more to deploy than the three DFX levels, and each G key costs 0.3 to 0.7 percent less to install. Proxy creation and writing the root pointer are excluded.

For DFX65, the existing DF key programs can be reused. Against KF, which already stores the key in three data contracts, DFX takes 860 transactions on Osaka and 6,091 on Bogota to recover the extra key cost.

#### Tail layouts (proposed)

[`bench/key-specific/tail`](bench/key-specific/tail/README.md) continues X and G. The code after the challenge transform runs in the host frame, the G terminal works in place, SHAKE256 inputs carry a marker word, the row constants are shorter and, on Osaka, the last row is cut in fragments behind the other rows. Arithmetic and ABI are unchanged. Keys are compiled again.

For 65, [`bench/key-specific/slab`](bench/key-specific/slab/README.md) compiles the key another way inside the same layouts (DFQ65X2, DFQ65G2). A slab evaluates 16 quartets of coefficients for the six rows together and loads its inputs once: four key contracts on Osaka, two in the Bogota profile, 13 percent less key code than the DFX rows. Its terminal and its row arithmetic differ from DFX.

| Level | Fork | Layout | Key-specific execution | Tail layout | Execution | Saved | Gas per key | Tail gas per key | Break-even |
|:---|:---|:---|---:|:---|---:|---:|---:|---:|---:|
| 44 | Osaka | X | 437,492 | DFX44X2 | **433,184** | 4,308 | 14,106,377 | 12,631,504 | 46 → **41 tx** |
| 65 | Osaka | DFX | 517,423 | DFX65X2 | **511,797** | 5,626 | 23,642,277 | 21,665,873 | 31 → **28 tx** |
| 65 | Osaka | DFX | 517,423 | DFQ65X2 | **502,674** | 14,749 | 23,642,277 | 20,493,389 | 31 → **27 tx** |
| 87 | Osaka | X | 681,665 | DFX87X2 | **675,545** | 6,120 | 37,772,506 | 34,888,239 | 24 → **23 tx** |
| 44 | Bogota | G | 427,629 | DFX44G2 | **423,193** | 4,436 | 100,990,006 | 90,476,158 | 96 → **86 tx** |
| 65 | Bogota | G | 505,567 | DFX65G2 | **499,026** | 6,541 | 169,706,765 | 155,074,164 | 81 → **74 tx** |
| 65 | Bogota | G | 505,567 | DFQ65G2 | **494,054** | 11,513 | 169,706,765 | 147,250,061 | 81 → **70 tx** |
| 87 | Bogota | G | 671,477 | DFX87G2 | **662,153** | 9,324 | 271,988,942 | 250,569,990 | 70 → **65 tx** |

Same 100 keys and digests, same revm harness as G and X. Both gas-per-key columns are harness means; the Osaka figures of the table above are the committed one-key figures, a few gas lower. Not replayed with Geth. The linked runtimes have no audit and no Lean proof.

[Tail layouts](bench/key-specific/tail/README.md) · [measurements](bench/key-specific/tail/logs/summary.csv) · [decisions](bench/key-specific/tail/DECISIONS.md) · [65 slabs](bench/key-specific/slab/README.md) · [slab measurements](bench/key-specific/slab/logs/summary.csv) · [slab decisions](bench/key-specific/slab/DECISIONS.md)

[G and X layouts](bench/key-specific/glam/README.md) · [G and X measurements](bench/key-specific/glam/logs/summary.csv) · [44 and 87 implementation and replay](bench/key-specific/levels/README.md) · [44 and 87 measurements](bench/key-specific/levels/logs/summary.csv) · [65 implementation and replay](bench/key-specific/README.md) · [65 break-even](bench/key-specific/fast/logs/crossover.txt)

## EXAMPLE 
An example of key generation, signature and verification in python is provided in the directory `pythonref/`.
It is also possible to verify a signature on-chain on Sepolia Testnet. See [here](pythonref/README.md#example) for more details.
Locally, a signature verification can also be verified in Solidity, as illustrated in [this file](test/ZKNOX_dilithiumKATS.t.sol) with a KAT vector from the NIST submission. Further examples will be available in Kohaku project (Ethereum Foundation).

## DEPLOYMENTS
The deployed contracts on Sepolia (L1 and Arbitrum) are provided [here](https://github.com/ethereum/kohaku/blob/master/packages/pq-account/deployments/deployments.json), for Kohaku project.

## CONCLUSION
This repo provides an optimized version of DILITHIUM. Order of magnitudes were gained compared to other implementations. Despite those efforts, it is not feasible to reach the same cost as [Falcon](https://github.com/ZKNoxHQ/ETHFALCON) post-quantum signature. The implementation takes advantage of the NTT implementation of [this repository](https://github.com/ZKNoxHQ/NTT). The main reason for adopting Dilithium for Ethereum is the simplicity and efficiency of the signer algorithm for hardware wallet. 

----

_Acknowledgements._ Giacomo Pope for the [original](https://github.com/GiacomoPope/dilithium-py/) python implementation.
On `perf/dot-kernels`, the Keccak-f[1600] / SHAKE256 helper comes from [pq-ratchets](https://github.com/MuncleUscles/pq-ratchets) (MIT): the stride-two core is by Thomas Marchand ([Th0rgal](https://github.com/Th0rgal), pq-ratchets #615 and #47 here), the SHAKE256 wrapper and the replay harness of `test/f1600_replay` are by Edgars Nemše ([MuncleUscles](https://github.com/MuncleUscles), #44 here), with the other pq-ratchets contributors named in `pythonref/gen_f1600_170.py`. The Solidity sponge glue of `src/ZKNOX_shake_fast.sol` comes from [fireblocks-labs/evm-ml-dsa-verifier](https://github.com/fireblocks-labs/evm-ml-dsa-verifier) (MIT).
