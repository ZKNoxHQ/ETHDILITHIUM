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

### Key-specific ML-DSA-44, 65 and 87

DFX compiles a public key into one contract per matrix row. The same account can then verify signatures by passing an empty key argument. Calldata falls from 23,812 to 2,596 bytes for 44, from 41,604 to 3,492 for 65 and from 72,484 to 4,804 for 87.

This branch adds four sets of layouts on top of DFX. The ABI is unchanged.

* [glam](bench/key-specific/glam/README.md). X links the 44 and 87 engine into the Osaka implementation. G targets the 65,536-byte code limit of EIP-7954, which the Bogota profile includes: one implementation holds the host, the kernels and the SHAKE helper, and the row programs are packed several per contract.
* [tail](bench/key-specific/tail/README.md). X2 and G2 run the code after the challenge transform in the host frame, with the inverse inline. The G terminal works in place, SHAKE256 inputs carry a marker word, the row constants are shorter and, on Osaka, the last row is cut in fragments behind the other rows.
* [slab](bench/key-specific/slab/README.md). The key is compiled as slabs inside the tail layouts (DFQ44X2, DFQ65X2, DFQ87X2 and DFQ44G2, DFQ65G2, DFQ87G2). A key contract evaluates consecutive quartets of coefficients for all the rows together and loads its inputs once: three, four and six key contracts on Osaka, one, two and three in the Bogota profile, 11 to 15 percent less key code than the tail rows. The terminal and the row arithmetic differ from DFX: the residues come out of MULMODs by q·2^h and are placed by overlapping stores. For 44 the last stage of the inverse, UseHint and the packing of w1, is generated on 32 coefficients at a time.
* [deep](bench/key-specific/deep/README.md). G3, for the Bogota profile: the G2 layouts with a forward kernel that keeps 116 words per response on the stack instead of memory, read with the DUPN, SWAPN and EXCHANGE of EIP-8024. 3,224 to 5,504 gas less per verification, same key contracts as G2. Osaka is unchanged.

X keeps the DFX rows. The tail and slab layouts need the key compiled again. G3 reads the keys of G2.

The tables compare 100 signed 32-byte digests per level through a cold ERC-1967 proxy. Generic verification uses V23 for 44 and 87 and V22 for 65. Transaction gas includes intrinsic costs, calldata and the applicable floor. The Hegotá benchmark uses the Bogota profile in Geth `b3564aed` with software SHAKE. The generic and DFX figures are Geth measurements. X, G, tail, slab and G3 figures come from the revm harness of `bench/key-specific/glam` on the same keys and digests, which reproduces the Geth figures of DFX to the unit. They have not been replayed with Geth. The linked runtimes, the slab terminals, the slab arithmetic, the UseHint and packing stage of the 44 slab layouts and the translated forward kernels of G3 have no audit and no Lean proof.

Best layout per level and fork. The Bogota rows are the G3 layouts, which need EIP-8024; without it the best layouts are DFQ44G2, DFQ65G2 and DFQ87G2 of the next table:

| Level | Fork | Layout | Generic execution | Key-specific execution | Generic tx | Key-specific tx | Gas saved per tx |
|:---|:---|:---|---:|---:|---:|---:|---:|
| 44 | Osaka | DFQ44X2 | 475,850 | **420,202** | 805,695 | 480,775 | 324,920 |
| 65 | Osaka | DFQ65X2 | 583,264 | **491,426** | 1,364,881 | 566,231 | 798,650 |
| 87 | Osaka | DFQ87X2 | 818,235 | **651,511** | 2,355,696 | 747,298 | 1,608,398 |
| 44 | Bogota | DFQ44G3 | 477,450 | **407,964** | 1,538,968 | 462,537 | 1,076,431 |
| 65 | Bogota | DFQ65G3 | 584,864 | **478,832** | 2,677,656 | 547,637 | 2,130,019 |
| 87 | Bogota | DFQ87G3 | 819,835 | **634,904** | 4,653,976 | 724,691 | 3,929,285 |

Execution gas per verification by layout. The G3 column is the slab key with the G3 kernel; the tail rows with that kernel (DFX44G3, DFX87G3) take 419,969 and 656,649:

| Level | Fork | DFX | X or G | Tail rows (X2, G2) | Slab key (DFQ) | Slab key, G3 (EIP-8024) |
|:---|:---|---:|---:|---:|---:|---:|
| 44 | Osaka | 439,260 | 437,492 | 433,184 | **420,202** |  |
| 65 | Osaka | 517,423 |  | 511,797 | **491,426** |  |
| 87 | Osaka | 682,909 | 681,665 | 675,545 | **651,511** |  |
| 44 | Bogota | 442,660 | 427,629 | 423,193 | 411,188 | **407,964** |
| 65 | Bogota | 521,123 | 505,567 | 499,026 | 482,816 | **478,832** |
| 87 | Bogota | 687,909 | 671,477 | 662,153 | 640,408 | **634,904** |

Key installation and break-even of the best layouts:

| Level | Fork | Layout | Contracts per key | Gas per key | Gas including shared deployment | Break-even with shared contracts in place |
|:---|:---|:---|---:|---:|---:|---:|
| 44 | Osaka | DFQ44X2 | 3 | 11,258,331 | 24,123,453 | **35 tx** |
| 65 | Osaka | DFQ65X2 | 4 | 19,023,757 | 32,509,217 | **24 tx** |
| 87 | Osaka | DFQ87X2 | 6 | 29,640,323 | 42,241,575 | **19 tx** |
| 44 | Bogota | DFQ44G3 | 1 | 80,280,898 | 174,819,835 | **75 tx** |
| 65 | Bogota | DFQ65G3 | 2 | 136,420,454 | 235,661,147 | **65 tx** |
| 87 | Bogota | DFQ87G3 | 3 | 212,354,757 | 305,066,829 | **55 tx** |

Break-even is the ceiling of the key installation cost divided by the saving per standalone transaction. The calculation uses unrounded means and a constant gas price. Gas per key is the harness mean over the 100 keys. Deployment totals include the implementation, its kernels and the SHAKE helper: on Osaka the three levels can share one helper, in the Bogota profile each implementation embeds its own. Proxy creation and writing the root pointer are excluded. With DFX rows the break-even was 47, 31 and 24 transactions on Osaka and 98, 82 and 71 on Bogota.

For 65, KF already stores the key in three data contracts. The slab key takes 187 transactions on Osaka and 933 in the Bogota profile (DFQ65G3; 1,003 for DFQ65G2) to recover its extra key cost against KF, where DFX took 860 and 6,091.

[Tail layouts](bench/key-specific/tail/README.md) · [tail measurements](bench/key-specific/tail/logs/summary.csv) · [tail decisions](bench/key-specific/tail/DECISIONS.md) · [Slab keys](bench/key-specific/slab/README.md) · [slab measurements](bench/key-specific/slab/logs/summary.csv) · [slab decisions](bench/key-specific/slab/DECISIONS.md) · [G and X layouts](bench/key-specific/glam/README.md) · [G and X measurements](bench/key-specific/glam/logs/summary.csv) · [44 and 87 implementation and replay](bench/key-specific/levels/README.md) · [44 and 87 measurements](bench/key-specific/levels/logs/summary.csv) · [65 implementation and replay](bench/key-specific/README.md) · [65 break-even](bench/key-specific/fast/logs/crossover.txt) · [G3 layouts](bench/key-specific/deep/README.md) · [G3 measurements](bench/key-specific/deep/logs/summary.csv) · [G3 decisions](bench/key-specific/deep/DECISIONS.md)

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
