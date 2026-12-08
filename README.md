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
expanded key, SWAR decode and hints), for ML-DSA-44, ETHDilithium, ML-DSA-65
and ML-DSA-87. The NIST variants hash through an external Keccak-f[1600]
helper contract bound by code hash; they hold no state and read the expanded
public key from the calldata of every verification. ETHDilithium keeps its
SSTORE2 key and its interface. Measured with `make bench` on the branch
(commit 8430a13, 2026-12-08, solc 0.8.30 via-IR, `optimizer_runs = 1000000`):

|Signature verification | Gas cost (execution)|Calldata gas|Status|
|-|-|-|-|
|Dilithium (ML-DSA-44)|933,224 (8.7x)|309,468| :white_check_mark: (NIST MLDSA KAT pass)|
|ETHDilithium|568,851 (8.5x)| | :white_check_mark: (MLDSAETH KAT pass)|
|Dilithium65 (ML-DSA-65)|1,113,813|538,132| :white_check_mark: (NIST ML-DSA-65 KAT and ACVP sigVer vectors pass)|
|Dilithium87 (ML-DSA-87)|1,520,873|934,400| :white_check_mark: (NIST ML-DSA-87 KAT and ACVP sigVer vectors pass)|
|nttFw / nttInv (256 coefficients)|48,319 / 50,811 (was 181,666 / 215,127)| | |
|forward NTT as the verifiers run it|31,082| | |

The calldata column is the calldata gas of the whole call on the KAT (key,
signature and message). Runtime sizes: 22,926, 22,467, 23,976 and 24,137
bytes.

Execution gas of `verify` on the successive experimental branches:

|Branch|Commit|Date|ML-DSA-44|ETHDilithium|ML-DSA-65|ML-DSA-87|
|-|-|-|-|-|-|-|
|`exp/packed-verifier`|f85ca80|2026-09-09|1,189,532|840,309| | |
|`mldsa65-calldata`|ccdc874|2026-10-21|1,006,093|679,733|1,198,467| |
|`mldsa87`|d46aa70|2026-10-30|1,006,093|679,733|1,198,467|1,633,524|
|`perf/dot-kernels`|8430a13|2026-12-08|933,224|568,851|1,113,813|1,520,873|

On `exp/packed-verifier` the ML-DSA-44 key is an SSTORE2 blob; from
`mldsa65-calldata` on it is passed in the calldata, as for ML-DSA-65 and -87.

For reference, fireblocks-labs/evm-ml-dsa-verifier measures 1,224,368 on
ML-DSA-44 with the same helper. The constructor of the NIST variants takes the
helper address (deployed once per chain, `script/DeployF1600Helper.s.sol`).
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
