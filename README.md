# ETHDILITHIUM

**ML-DSA-44, 65 and 87 · Noble 0.5.4 verification** — [V18 results for all three levels](verity/V18.md) · [V17](verity/V17.md) · [V16](verity/V16.md) · [V15](verity/V15.md) · [V14](verity/V14.md) · [V13](verity/V13.md) · [V12](verity/V12.md) · [V11](verity/V11.md) · [V10](verity/V10.md) · [V9](verity/V9.md) · [V8](verity/V8.md) · [V7 ML-DSA-65 Verity kernels and measurements](verity/README.md) · [ML-DSA-44 and 87 Verity port](verity/MLDSA4487.md) · [Earlier validation for all levels](bench/mldsa/validation/README.md) · [Lean 4 proofs and assumptions](formal/README.md) · [Benchmark instructions](bench/mldsa/README.md).

The final challenge is compared byte for byte. The Lean theorem relates two executable models. A separate differential suite checks the original Noble verifier and the deployed EVM code. The [independent oracle tests](bench/mldsa/README.md#independent-oracle-tests) also compare 312 cases with the Python FIPS 204 implementation. Run `bash formal/check.sh` to check the proofs and built-in fixtures.

The three verifiers accept the existing expanded keys and signatures. Verification needs no per-key storage or cache.
Run `git submodule update --init --recursive` before compiling Solidity.

ETHDILITHIUM gathers experiments around DILITHIUM adaptations for the ETHEREUM ecosystem. DILITHIUM signature scheme is a post-quantum digital signature algorithm.


## SPECIFICATION
The repo implements two version of DILITHIUM: one follows the NIST released implementation, and another is tunned for Ethereum Virtual Machine constraints. 
TODO write specifications (help with #Issue7).

Three NIST parameter sets are provided: ML-DSA-44 (`src/ZKNOX_dilithium.sol`, security category 2), ML-DSA-65 (`src/ZKNOX_dilithium65.sol`, category 3) and ML-DSA-87 (`src/ZKNOX_dilithium87.sol`, category 5), see [ML-DSA-65](#ml-dsa-65) and [ML-DSA-87](#ml-dsa-87) below.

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

Mean cold execution gas for 100 signed 32-byte digests with `verify(bytes,bytes32,bytes)` on Solidity 0.8.30, via IR, Osaka, one million optimizer runs. This excludes the transaction base cost, calldata and the transaction floor. V17 at `9ccc3f8` is the reference.

| Verifier | V17 direct | V18 direct | V17 via ERC-1967 | V18 via ERC-1967 | Saved per call |
|---|---:|---:|---:|---:|---:|
| ML-DSA-44 | 467,766.78 | 467,655.78 | 478,072.78 | 477,961.78 | 111.00 |
| ML-DSA-65 | 570,917.31 | 570,806.31 | 586,780.31 | 586,669.31 | 111.00 |
| ML-DSA-87 | 793,264.96 | 792,584.96 | 821,640.96 | 820,960.96 | 680.00 |

Against the upstream test branch at `87a400f`, V18 reduces the ML-DSA-87 proxy mean from 828,657.68 to 820,960.96 gas. The [V18 report](verity/V18.md) covers the direct upgrade from that commit, benchmarks with the installed SHAKE helper, the expanded oracle tests, transaction receipts and [gas by stage](verity/resultsV18/profile.csv). The 800,000 gas proxy target remains open.

The largest measured [minimum gas to forward](verity/resultsV18/budgets.csv) to the proxy on 1,124 wallet examples per level was 488,474, 598,903 and 837,769 respectively. Nested calls retain gas under EIP-150. Including 4,096 additional signatures per level, [ML-DSA-65](verity/resultsV18/extras/forwarding65.log) passed 5,220 of 5,220 wallet calls at 599,999 gas forwarded. [ML-DSA-87](verity/resultsV18/extras/forwarding87.log) passed all 5,220 at 839,999 and none at 799,999. These sample maxima depend on the proxy and inputs.

[Deploying all three implementations](verity/resultsV18/shared.csv) with two kernels each and one new shared SHAKE helper costs 36,678,240 gas, compared with 36,681,712 in V17. With SHAKE V18 already installed at the [benchmark address](verity/resultsV18/deployment.csv), the three implementations cost 10,423,729, 10,731,537 and 11,803,018 gas respectively.

See [the reproduction commands](bench/mldsa/README.md) for paired execution and receipt measurements. `make bench` measures a Solidity caller and individual test inputs.

|NTT kernel (256 coefficients) | Gas cost|
|-|-|
|nttFw / nttInv, one coefficient per word, mulmod|181,666 / 215,127|
|nttFwMont / nttInvMont, packed 4x64-bit lanes, radix-8 fused passes, Montgomery|48,319 / 50,811|
|Standalone bounded forward reference, per kernel call excluding caller and intrinsic gas|16,805|

The ML-DSA verifiers read the expanded key from calldata and process one row at a time.
The constructor creates two stateless kernels. A forward transform splits four packed
64-bit lanes per word. A matrix kernel computes the row product, inverse transform,
hint correction and final encoding. The Solidity routines of ADR-008 through ADR-014
remain available as references. ETHDilithium keeps its existing SSTORE2 key format and code.
The three ML-DSA verifiers run
SHAKE256 through a helper bound by code hash. The Solidity sponge glue in
`src/ZKNOX_shake_fast.sol` comes from fireblocks-labs/evm-ml-dsa-verifier (MIT).
[The generator](pythonref/gen_f1600_170.py) emits the 23,299-byte runtime.
Deploy it once per chain with `script/DeployF1600Helper.s.sol` (4,659,800 gas
for code deposit) and pass its address to each new verifier. Existing verifiers
remain bound to their original helper. See [proofs and measurements](test/f1600_replay/README.md)
and DECISIONS.md ADR-015.

For V18 at all three levels, run a dry deployment of the [17,864-byte helper](script/DeployF1600Helper65.s.sol) with
`forge script script/DeployF1600Helper65.s.sol:Script_Deploy_F1600_Helper65 --ffi`.
Supply its deployed address as the same single constructor argument.
The [generator](pythonref/gen_f1600_65.py) reproduces the [runtime](test/f1600_65.hex) and the [compressed creation code](test/f1600_65_init.hex).
All three levels still accept the original shared helper, V7, V8, V9, V10, V11, V12, V15, V16 and V17. ML-DSA-65 also accepts V6. Each implementation checks the specific code hash it selected at creation.

Dilithium is an implementation of the NIST standardized signature scheme, where the public key is expanded in order to save computations.
ETHDilithium is an alternative version with a cheaper hash function. Precomputations in the public key has been done in order to accelerate the verification. 

## ML-DSA-44 KEY
`ZKNOX_dilithium` holds no state. The expanded key (A_hat = ExpandA(rho),
t1 = NTT(t1 * 2^13), tr), 21,216 bytes, is passed in the calldata of every
verification: 20 polynomials of `[32][32 words]` (A row by row, then t1), then
tr, the same flat layout as the ML-DSA-65 key (DECISIONS.md ADR-010). `setKey`
checks the length and returns the key, which the caller binds to an account
with keccak256. `encodePubKeyFlat(aHat, tr, t1)` builds it in Solidity
(`script/Deploy_MLDSA_PK.s.sol` `flatKey()`), and from a seed
`pythonref/prepare_pk_for_deployment.py NIST <seed> flat` (the `abi` mode keeps
the SSTORE2 blob of ETHDilithium). The verifier runtime is 4,673 bytes.

## ML-DSA-65
`src/ZKNOX_dilithium65.sol` verifies ML-DSA-65 (FIPS 204, k = 6, l = 5, tau = 49,
gamma1 = 2^19, gamma2 = (q-1)/32, omega = 55, 3309-byte signatures) with the
same 4x64-bit lane layout as ML-DSA-44 and a choice of eight SHAKE256 helpers.
`src/ZKNOX_fused65.sol` contains the Verity response decoder linked to the
forward NTT. The internal arithmetic references include
`src/ZKNOX_dilithium65_core_dot.sol` (20-bit z decode by rotations, five-column
dot matvec, DECISIONS.md ADR-013), `src/ZKNOX_dilithium65_core_packed.sol`
(61-byte hints, 4-bit w1 with the gamma2 = (q-1)/32 Decompose, and the
reference forms of the decoder and of the matvec, which the tests hold the
dot kernels to) and `src/ZKNOX_shake_compact.sol` (`sampleInBallCompactTau`);
the scalar references are in `src/ZKNOX_dilithium65_core.sol`.

* **Key**: the expanded key (A_hat = ExpandA(rho), t1 = NTT(t1 * 2^13), tr),
  38,112 bytes, is passed in the calldata of every verification: 36
  polynomials of `[32][32 words]` (A row by row, then t1), then tr. Nothing is
  stored on chain; `setKey` checks the length and returns the key, which the
  caller binds to an account with keccak256 (DECISIONS.md ADR-007).
  `js/mldsa65.js` `publicKeyToBlob65` produces it from a 1952-byte FIPS 204
  public key.
* **Signer**: JavaScript, `js/mldsa65.js` / `node js/sign65.js` on
  `@noble/post-quantum` (see [js/README.md](js/README.md)); the NIST vectors
  of `test/KAT/` are replayed by `make test_signer65`.
* **Hardware signer**: the ECML-Signer Ledger app
  ([ZKNoxHQ/ecml-signer](https://github.com/ZKNoxHQ/ecml-signer), P2 = `0x01`)
  signs a 32-byte hash in pure mode with an empty context, which is what
  `verify(pk, bytes32 hash, sig)` checks; its public key goes through
  `publicKeyToBlob65` like any other. `test/ecml_signer_compat.t.sol` verifies
  signatures of its v2.4.0 release binary (`HYBRID_SIGN_HASH`,
  `SIGN_TX_MLDSA`): `forge test --match-contract EcmlSignerCompatTest`.
* **KATs** (`test/KAT/`, as given by NIST): `PQCsignKAT_Dilithium3.rsp`
  (100 vectors of the reference implementation's `PQCgenKAT_sign`, pq-crystals/dilithium
  d35ba3f, FIPS 204 ML-DSA-65; count 0 is `test/dilithium65KATS.t.sol`, the
  first 10 counts go through `test/dilithium65_vectors.t.sol`) and the ACVP
  `ML-DSA-65` groups of `ML-DSA-{keyGen,sigGen,sigVer}-FIPS204/internalProjection.json`
  (usnistgov/ACVP-Server 975de31); the 15 sigVer vectors of the external /
  pure interface (contexts of 0..255 bytes, corrupted z, hints, commitment,
  modified messages) are checked on-chain with NIST's expected verdicts.
* **Tests**: `make test_verifier65` (kernel differential and fuzz tests, KAT,
  NIST vectors), `make bench` includes `MLDSA65`.
* **Deployment**: `script/deploy_dilithium65.sh` / `DeployDilithium65.s.sol`
  (needs `F1600_HELPER`, the address of a supported Keccak-f[1600] helper. It checks
  the NIST KAT on the deployed verifier). The constructor deploys both kernels. No per-key installation is needed. The verifier runtime is 5,287 bytes.

## ML-DSA-87
`src/ZKNOX_dilithium87.sol` verifies ML-DSA-87 (FIPS 204, k = 8, l = 7,
tau = 60, beta = 120, omega = 75, 4627-byte signatures) in the form of the
ML-DSA-65 verifier. ML-DSA-87 has the gamma1 = 2^19 and gamma2 = (q-1)/32 of
ML-DSA-65, so the z decoder, UseHint and the 4-bit w1 encoding are those of
ML-DSA-65; what is specific is in `src/ZKNOX_dilithium87_core_dot.sol` (seven
z polynomials with the beta = 120 bound, seven-column dot matvec,
DECISIONS.md ADR-013), `src/ZKNOX_dilithium87_core_packed.sol` (83-byte
hints, eight-row w1, and the reference forms of the decoder and of the
matvec) and the scalar references in `src/ZKNOX_dilithium87_core.sol`.

* **Lane bound**: in the dot matvec a raw lane of seven columns reaches
  7 (q-1)^2 + q*2^23, 0.09 % below the q*2^26 bias of its difference branch
  (DECISIONS.md ADR-013); `test_core2Dot87_saturated` reaches that bound. In
  the reference kernel seven columns take the lanes up to 119 q^2 + q*2^28,
  hence its q*2^31 and q*2^32 offsets (ADR-012,
  `test_matvec_row87_saturated`).
* **Key**: 67,680 bytes passed in the calldata of every verification, 64
  polynomials of `[32][32 words]` (A row by row, seven per row, then t1), then
  tr. Nothing is stored on chain; `setKey` checks the length and returns the
  key. `js/mldsa87.js` `publicKeyToBlob87` produces it from a 2592-byte FIPS
  204 public key.
* **Signer**: `js/mldsa87.js` / `node js/sign87.js` on `@noble/post-quantum`;
  `make test_signer87` replays the NIST vectors of `test/KAT/`.
* **KATs** (`test/KAT/`, as given by NIST): `PQCsignKAT_Dilithium5.rsp`
  (100 vectors, FIPS 204 ML-DSA-87; count 0 is `test/dilithium87KATS.t.sol`,
  the first 10 counts go through `test/dilithium87_vectors.t.sol`, all 100
  through `make test_kat100_87`) and the ACVP `ML-DSA-87` groups of
  `ML-DSA-{keyGen,sigGen,sigVer}-FIPS204/internalProjection.json`
  (usnistgov/ACVP-Server); the 15 sigVer vectors of the external / pure
  interface are checked on-chain with NIST's expected verdicts.
* The direct KAT 0 call executed in 793,383 gas. With 72,644 bytes of calldata the
  local Osaka receipt was 2,357,000 gas at the EIP-7623 floor.
* **Tests**: `make test_verifier87`; `make bench` includes `MLDSA87`.
* **Deployment**: `script/deploy_dilithium87.sh` / `DeployDilithium87.s.sol`
  (needs `F1600_HELPER`, the same Keccak-f[1600] helper; checks the NIST KAT
  on the deployed verifier). The verifier runtime is 6,878 bytes.

## EXAMPLE 
An example of key generation, signature and verification in python is provided in the directory `pythonref/`.
It is also possible to verify a signature on-chain on Sepolia Testnet. See [here](pythonref/README.md#example) for more details.
Locally, a signature verification can also be verified in Solidity, as illustrated in [this file](test/dilithiumKATS.t.sol) with a KAT vector from the NIST submission. Further examples will be available in Kohaku project (Ethereum Foundation).

## DEPLOYMENTS
The deployed contracts on Sepolia (L1 and Arbitrum) are provided [here](https://github.com/ethereum/kohaku/blob/master/packages/pq-account/deployments/deployments.json), for Kohaku project.

## CONCLUSION
This repo provides an optimized version of DILITHIUM. Order of magnitudes were gained compared to other implementations. Despite those efforts, it is not feasible to reach the same cost as [Falcon](https://github.com/ZKNoxHQ/ETHFALCON) post-quantum signature. The implementation takes advantage of the NTT implementation of [this repository](https://github.com/ZKNoxHQ/NTT). The main reason for adopting Dilithium for Ethereum is the simplicity and efficiency of the signer algorithm for hardware wallet. 

----

_Acknowledgements._ Giacomo Pope for the [original](https://github.com/GiacomoPope/dilithium-py/) python implementation.
