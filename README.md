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

### Key-specific ML-DSA-44, 65 and 87 (DFX)

The experimental [key-specific branch](https://github.com/ZKNoxHQ/ETHDILITHIUM/tree/perf/mldsa65-key-specific) compiles each public key into one contract per matrix row. The account registers the key once and passes an empty key argument to `verify`. Calldata falls from 23,812 to 2,596 bytes for ML-DSA-44, from 41,604 to 3,492 for ML-DSA-65 and from 72,484 to 4,804 for ML-DSA-87.

#### Verification gas

Each comparison uses the same 100 signed 32-byte digests per level through a cold ERC-1967 proxy. The generic baseline is V23 for 44 and 87 and V22 for 65. Full transaction costs include intrinsic gas, calldata and the applicable floor. The Hegotá benchmark uses the Bogota rules in Geth `b3564aed` with software SHAKE.

| ML-DSA | Fork | Generic execution | DFX execution | Generic full tx | DFX full tx | Saved per tx |
|---|---|---:|---:|---:|---:|---:|
| 44 | Osaka | 475,850 | 439,260 | 805,695 | 499,833 | 305,862 |
| 65 | Osaka | 583,264 | 517,423 | 1,364,881 | 592,228 | 772,653 |
| 87 | Osaka | 818,235 | 682,909 | 2,355,696 | 778,696 | 1,577,000 |
| 44 | Bogota | 477,450 | 442,660 | 1,538,968 | 497,233 | 1,041,735 |
| 65 | Bogota | 584,864 | 521,123 | 2,677,656 | 589,928 | 2,087,728 |
| 87 | Bogota | 819,835 | 687,909 | 4,653,976 | 777,696 | 3,876,280 |

#### DFX deployment gas

The implementation includes its arithmetic kernels. The first-key total includes the implementation, one SHAKE helper and the key contracts. All three levels can share the same helper. Costs exclude proxy deployment and the key pointer write.

| ML-DSA | Fork | Implementation | SHAKE | Per key | First-key total |
|---|---|---:|---:|---:|---:|
| 44 | Osaka | 9,533,282 | 3,587,563 | 14,106,374 | 27,227,219 |
| 65 | Osaka | 10,116,507 | 3,587,563 | 23,642,276 | 37,346,346 |
| 87 | Osaka | 9,185,274 | 3,587,563 | 37,772,494 | 50,545,331 |
| 44 | Bogota | 68,873,626 | 26,588,135 | 101,724,364 | 197,186,125 |
| 65 | Bogota | 73,740,071 | 26,588,135 | 170,675,014 | 271,003,220 |
| 87 | Bogota | 66,177,838 | 26,588,135 | 272,898,836 | 365,664,809 |

#### Transactions per key to break even

Divide the incremental deployment cost by the saving per standalone transaction and round up. The calculation uses unrounded mean receipts at a constant gas price. When both verifiers are available, only the key installation needs to be recovered. When starting from scratch, each path pays for its own shared contracts. If only the generic verifier is available, the first DFX key bears the full deployment cost.

| ML-DSA | Fork | Both deployed | Both start fresh | Only generic deployed |
|---|---|---:|---:|---:|
| 44 | Osaka | **47** | 44 | 90 |
| 65 | Osaka | **31** | 31 | 49 |
| 87 | Osaka | **24** | 23 | 33 |
| 44 | Bogota | **98** | 92 | 190 |
| 65 | Bogota | **82** | 81 | 130 |
| 87 | Bogota | **71** | 66 | 95 |

For ML-DSA-65, KF already stores the key in three data contracts. With shared contracts deployed, DFX recovers its additional per-key cost relative to KF after 860 transactions on Osaka and 6,091 on Bogota.

[44 and 87 implementation and replay](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/5771bf910256a17c9ccef817730cd3cb51b217c4/bench/key-specific/levels/README.md) · [44 and 87 results](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/5771bf910256a17c9ccef817730cd3cb51b217c4/bench/key-specific/levels/logs/summary.csv) · [65 implementation and replay](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/5771bf910256a17c9ccef817730cd3cb51b217c4/bench/key-specific/README.md) · [65 break-even calculations](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/5771bf910256a17c9ccef817730cd3cb51b217c4/bench/key-specific/fast/logs/crossover.txt)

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
