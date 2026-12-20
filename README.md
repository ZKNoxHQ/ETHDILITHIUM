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

### ML-DSA on [`mldsa-verity`](https://github.com/ZKNoxHQ/ETHDILITHIUM/tree/mldsa-verity)

Mean cold execution gas for `verify(bytes,bytes32,bytes)` over 100 signed
32-byte digests per level. The proxy uses ERC-1967. Execution excludes
intrinsic gas and calldata charges. Deployment includes both kernels
with the shared SHAKE helper already installed.

| Verifier | Direct | Via proxy | Deployment |
|---|---:|---:|---:|
| ML-DSA-44 | 470,366 | 480,672 | 9,931,628 |
| ML-DSA-65 | 574,221 | 590,084 | 10,176,532 |
| ML-DSA-87 | 800,282 | 828,658 | 10,504,308 |

Across 1,124 wallet inputs, ML-DSA-65 required up to 602,434 gas forwarded
to the proxy under EIP-150. [V13 benchmarks and reproduction steps](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/9569f7f3927a83d2364e892963ff03d566a0bd0a/verity/V13.md)

### Experimental wallet verification on [`perf/mldsa-evm-kernels`](https://github.com/ZKNoxHQ/ETHDILITHIUM/tree/b530378cbeba2060f7c3c245199c66771067c4b6)

Mean execution gas for `verify(bytes,bytes32,bytes)` over 100 signed 32-byte
digests per level. Each pair uses the same calldata and starts with cold
accounts. The contracts were compiled with solc 0.8.30 via IR for Osaka
with 1,000,000 optimizer runs. Savings compare direct calls. The last
column includes the cost of a minimal ERC-1967 proxy.

| Verifier | 7cf3811 direct | b530378 direct | Saved | b530378 via proxy |
|---|---:|---:|---:|---:|
| ML-DSA-44 | 564,013.55 | **517,535.98** | 8.24% | 527,841.98 |
| ML-DSA-65 | 657,362.28 | **618,041.67** | 5.98% | 633,904.67 |
| ML-DSA-87 | 908,899.64 | **863,406.57** | 5.01% | 891,782.57 |

All 300 direct calls used less gas. The figures exclude deployment, the
transaction base cost and calldata charges. In the [Osaka replay](https://github.com/ZKNoxHQ/ETHDILITHIUM/tree/b530378cbeba2060f7c3c245199c66771067c4b6/bench/mldsa/validation),
the EIP-7623 calldata floor kept standalone wallet receipts unchanged for
ML-DSA-65 and ML-DSA-87. ML-DSA-44 saved 46,477.57 gas per transaction on average.

The three verifiers keep the same ABI, signature format and expanded keys.
They read the key from calldata on every call and store no per-key data.
The [validation suite](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/b530378cbeba2060f7c3c245199c66771067c4b6/bench/mldsa/validation/README.md) passed 266 Foundry
tests. Noble 0.5.4, the compiled EVM code and both executable Lean models
agreed on 1,632 inputs, including 312 checked by an independent Python
implementation of FIPS 204. The [Lean proof](https://github.com/ZKNoxHQ/ETHDILITHIUM/tree/b530378cbeba2060f7c3c245199c66771067c4b6/formal) establishes equivalence
between the models under the documented assumptions. The comparison with
JavaScript and EVM bytecode is differential testing.

### Main branch

```bash
make bench
```

|Signature verification | Gas cost|Status|
|-|-|-|
|Dilithium|8.1M| :white_check_mark: (NIST MLDSA KAT pass)|
|ETHDilithium|4.9M| :white_check_mark: (MLDSAETH KAT pass)|

### Experimental: packed verifiers (branch `perf/dot-kernels`)

Same KATs and signature formats, on a packed 4x64-bit-lane layout end to end
(Montgomery NTT with dot-product in-word layers, matrix-vector product on the
expanded key, SWAR decode and hints, UseHint read in fixed point from the last
inverse NTT pass), for ML-DSA-44, ETHDilithium, ML-DSA-65 and ML-DSA-87. The
NIST variants hash through an external Keccak-f[1600] / SHAKE256 helper
contract bound by code hash; they hold no state and read the expanded public
key from the calldata of every verification. ETHDilithium keeps its SSTORE2
key, its native Keccak and its interface. Commit 5b9a6b4 adds to 5490308
the norm of z checked on eight 32-bit lanes at once, z decoded into a single
allocation, w1 packed without first dropping the low bit of the cell index,
and the SampleInBall signs read by one byte reversal (patch of the
ZKNOX-ethPQ-exp experiments). Measured with `make bench` on the branch (commit
5b9a6b4, 2026-12-13, Forge 1.5.1, solc 0.8.30 via-IR,
`optimizer_runs = 1000000`):

|Signature verification | Gas cost (execution)|Calldata gas|Status|
|-|-|-|-|
|Dilithium (ML-DSA-44)|735,126 (11.0x)|309,468| :white_check_mark: (NIST MLDSA KAT pass)|
|ETHDilithium|532,703 (9.1x)| | :white_check_mark: (MLDSAETH KAT pass)|
|Dilithium65 (ML-DSA-65)|885,906|538,132| :white_check_mark: (NIST ML-DSA-65 KAT and ACVP sigVer vectors pass)|
|Dilithium87 (ML-DSA-87)|1,235,371|934,400| :white_check_mark: (NIST ML-DSA-87 KAT and ACVP sigVer vectors pass)|
|nttFw / nttInv (256 coefficients)|48,319 / 50,811 (was 181,666 / 215,127)| | |
|forward NTT as the verifiers run it|30,890| | |

The calldata column is the calldata gas of the whole call on the KAT (key,
signature and message). Runtime sizes: 21,139, 20,378, 21,539 and 21,697
bytes.

The helper is generated by `pythonref/gen_f1600_170.py`: 23,299 bytes, 21,811
gas per raw Keccak-f[1600] permutation (DECISIONS.md ADR-015 on the branch).
It is deployed once per chain with `script/DeployF1600Helper.s.sol` and its
address is passed to the constructor of each NIST verifier. Verifiers deployed
before this helper remain bound to the previous one.

### Execution gas history

`make bench` measures a single `verify` call from a Solidity test contract,
including caller overhead. The two `perf/mldsa-evm-kernels` rows use a
32-byte message for ML-DSA-44 and ETHDilithium and KAT 0 (33 bytes) for
ML-DSA-65 and ML-DSA-87.
The wallet table above measures a different entry point over 100 inputs.

|Branch|Commit|Date|ML-DSA-44|ETHDilithium|ML-DSA-65|ML-DSA-87|
|-|-|-|-|-|-|-|
|`exp/packed-verifier`|f85ca80|2026-09-09|1,189,532|840,309| | |
|`mldsa65-calldata`|ccdc874|2026-10-21|1,006,093|679,733|1,198,467| |
|`mldsa87`|d46aa70|2026-10-30|1,006,093|679,733|1,198,467|1,633,524|
|`perf/dot-kernels`|8430a13|2026-12-08|933,224|568,851|1,113,813|1,520,873|
|`perf/dot-kernels`|5490308|2026-12-13|742,154|542,657|893,611|1,245,746|
|`perf/dot-kernels`|5b9a6b4|2026-12-13|735,126|532,703|885,906|1,235,371|
|`perf/mldsa-evm-kernels`|4f509be|2026-12-18|579,534|479,675|662,031|916,733|
|`perf/mldsa-evm-kernels`|[b530378](https://github.com/ZKNoxHQ/ETHDILITHIUM/commit/b530378cbeba2060f7c3c245199c66771067c4b6)|2026-12-19|533,341|479,675|623,031|871,329|

The rows for 5490308, 5b9a6b4, 4f509be and b530378 use Forge 1.5.1.
For 5490308, Forge 1.10.1 reports 2,500 more gas on ETHDilithium, ML-DSA-65
and ML-DSA-87, as recorded in `VERSION.md`.

At [4f509be](https://github.com/ZKNoxHQ/ETHDILITHIUM/tree/4f509be262b9d7128ff84fea8dbcdbe7b716d2bc/bench/mldsa),
each NIST verifier deploys two stateless EVM kernels at construction. One
unrolls the forward NTT. The other fuses the matrix-vector product with the
inverse NTT, one row at a time. Each call reads the expanded key from
calldata. The ABI and signature formats are unchanged. ETHDilithium shares
the optimized ML-DSA-44 response and hint decoders and keeps its SSTORE2 key.

Compared with 5b9a6b4, `verify` at 4f509be uses 21.17% less gas for ML-DSA-44,
25.27% less for ML-DSA-65, 25.79% less for ML-DSA-87 and 9.95% less for
ETHDilithium. These figures exclude deployment and transaction calldata costs.

Commit [7cf3811](https://github.com/ZKNoxHQ/ETHDILITHIUM/commit/7cf3811090c9fd675d10b377860d6c02a32d9340) added independent oracle tests
without changing the verifiers. Commit [b530378](https://github.com/ZKNoxHQ/ETHDILITHIUM/tree/b530378cbeba2060f7c3c245199c66771067c4b6/bench/mldsa) specializes
response decoding, samples the challenge in place and packs each matrix
row directly into the final SHAKE input. The final comparison checks every
challenge byte. Relative to 4f509be, `make bench` reports savings of
7.97% for ML-DSA-44, 5.89% for ML-DSA-65 and 4.95% for ML-DSA-87.
ETHDilithium remains at 479,675 gas.

On `exp/packed-verifier` the ML-DSA-44 key is an SSTORE2 blob; from
`mldsa65-calldata` on it is passed in the calldata, as for ML-DSA-65 and -87.

For reference, fireblocks-labs/evm-ml-dsa-verifier measures 1,224,368 on
ML-DSA-44 with its own Keccak-f[1600] helper, which the verifiers of this
repository used up to commit ec2f7e6.
See `VERSION.md` and `DECISIONS.md` on the branch for the measurements, the
bounds and what was tried and rejected.

Dilithium is an implementation of the NIST standardized signature scheme, where the public key is expanded in order to save computations.
ETHDilithium is an alternative version with a cheaper hash function. Precomputations in the public key has been done in order to accelerate the verification. 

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
