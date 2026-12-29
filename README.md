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
* **Wire front end with the 4-way helper:**
    ```bash
    python3 bench/key-specific/keccak4x/build.py
    forge test --match-path test/mldsa_wire4x.t.sol
    ```

## BENCHMARKS

**All three NIST ML-DSA parameter sets average less than 820k execution gas on Ethereum, including ERC-1967 proxy overhead.**

Results from the [mldsa-verity branch](https://github.com/ZKNoxHQ/ETHDILITHIUM/tree/mldsa-verity) (V23 for ML-DSA-44 and ML-DSA-87, V22 for ML-DSA-65).

| Verifier | NIST category | Direct | ERC-1967 proxy | Total transaction¹ |
|:---|:---:|---:|---:|---:|
| ML-DSA-44 | 2 | 465,544 | **475,850** | 805,695 |
| ML-DSA-65 | 3 | 567,401 | **583,264** | 1,364,881 |
| ML-DSA-87 | 5 | 789,859 | **818,235** | 2,355,696 |

Direct and proxy figures show mean cold execution gas over 100 signed 32-byte digests per parameter set using `verify(bytes,bytes32,bytes)`. Solidity 0.8.30, via IR, Osaka, 1M optimizer runs.

Expanded public keys are supplied through calldata. No per-key storage or cache is required. The former ML-DSA-44 verifier, whose key is a 20-byte SSTORE2 pointer, is kept as [`ZKNOX_dilithium_sstore2`](src/legacy/ZKNOX_dilithium_sstore2.sol).

¹ Mean gas for a standalone transaction through the proxy, including intrinsic gas, calldata and the EIP-7623 floor.

[V23 benchmarks](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/742604e45d4e9a39e958f25e248a9d227130c10e/verity/V23.md) · [V22 benchmarks](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/6823afd8ba4dd491bc32a40e3add1b7988ed9784/verity/V22.md) · [Reproduce results](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/742604e45d4e9a39e958f25e248a9d227130c10e/bench/mldsa/README.md) · [Lean proofs](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/742604e45d4e9a39e958f25e248a9d227130c10e/formal/README.md)

### Whole transactions with a wire key (V25)

V25 of the mldsa-verity branch adds a stateless front end, [`ZKNOX_mldsa_wire`](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/62886bc9dfc7dea9e0ae3a87039dd2f006a1f291/src/ZKNOX_mldsa_wire.sol), in front of the three verifiers, which keep their bytecode. It takes the key in a wire format, rebuilds the expanded key in memory and returns keccak256 of that key with the verdict. The commitment an account holds on its expanded key stays valid and nothing is stored per key. The wire key carries 23-bit fields and the 10-bit `t1` of the FIPS 204 key. It leaves SHAKE128 blocks of the matrix to the chain for as long as the calldata floor pays for their execution.

| ML-DSA | Fork | Transport | Expanded key | Wire key | Change |
|:---|:---|:---|---:|---:|---:|
| 44 | Osaka | expanded key | 805,695 | 805,695 | |
| 65 | Osaka | `t23b0` | 1,364,881 | **1,215,374** | -11.0 % |
| 87 | Osaka | `t10b0` | 2,355,696 | **2,028,258** | -13.9 % |
| 44 | Bogota | `t10b4` | 1,538,968 | **990,417** | -35.6 % |
| 65 | Bogota | `t10b15` | 2,677,656 | **1,627,032** | -39.2 % |
| 87 | Bogota | `t10b36` | 4,653,976 | **2,761,624** | -40.7 % |

Mean gas of a standalone transaction through a cold ERC-1967 proxy, on the same 100 signed digests per level. `t10b15` carries the 10-bit `t1` and leaves 15 SHAKE128 blocks of the matrix to the chain. `t23b0` carries the transformed `t1` and the whole matrix in 23-bit fields. Called without a proxy, the front end reaches 982,073, 1,617,237 and 2,751,384 gas on Bogota. The transport is chosen per transaction and does not change the key hash.

The figures come from the revm harness of the branch. The Bogota rows use the Amsterdam gas schedule, which Bogota inherits. For the expanded key the harness gives the receipts and the execution gas of the Geth runs of this page. The wire-key rows have not been replayed with Geth. The front end has no audit. Its Lean proof is described in [lean/STATUS.md](lean/STATUS.md).

The key-specific comparison below takes the expanded key as its generic baseline. Against the wire key its saving per transaction is lower by 548,551, 1,050,624 and 1,892,352 gas on Bogota, and by 149,508 and 327,438 gas for ML-DSA-65 and ML-DSA-87 on Osaka.

[V25 report](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/62886bc9dfc7dea9e0ae3a87039dd2f006a1f291/verity/V25.md) · [Reproduce results](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/62886bc9dfc7dea9e0ae3a87039dd2f006a1f291/bench/mldsa/tx/README.md) · [Decision record](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/62886bc9dfc7dea9e0ae3a87039dd2f006a1f291/DECISIONS.md)


### Matrix blocks derived four at a time (`ZKNOX_mldsa_wire4x`)

[`ZKNOX_mldsa_wire4x`](src/ZKNOX_mldsa_wire4x.sol) is the wire front end with the SHAKE128 blocks of the matrix derived four at a time. The polynomials of the matrix are independent, so four of them share one call of a 4-way Keccak-f[1600] helper per block ([`bench/key-specific/keccak4x`](bench/key-specific/keccak4x/README.md)): it builds on [`ZKNOX_shake4x.sol`](src/ZKNOX_shake4x.sol), the 4-way SHAKE of this repository (commit 4b2fd43), which packs four Keccak states in each 256-bit word. Here the four states are interleaved bit by bit in each word, so that a rotation of the four lanes is a rotation of the word. The wire format moves the block counts in front of the matrix; the expanded key and its hash are unchanged ([ADR-020](DECISIONS.md)).

| ML-DSA | Fork | `ZKNOX_mldsa_wire` | `ZKNOX_mldsa_wire4x` | Change |
|:---|:---|---:|---:|---:|
| 44 | Bogota | 990,417 (`t10b4`) | **979,866** (`t10x4b1e1`) | -1.1 % |
| 65 | Bogota | 1,627,032 (`t10b15`) | **1,552,610** (`t10x7b3e3`) | -4.6 % |
| 87 | Bogota | 2,761,624 (`t10b36`) | **2,596,221** (`t10x27b2e2`) | -6.0 % |
| 65 | Osaka | 1,215,374 (`t23b0`) | 1,215,374 (`t23x0`) | 0 |
| 87 | Osaka | 2,028,258 (`t10b0`) | 2,023,608 (`t10x0`) | -0.2 % |

Same harness and keys as the table above, through the cold ERC-1967 proxy. `t10x7b3e3` derives 7 polynomials from 3 blocks each and one more from 3 blocks. On Osaka the cheapest transport derives no block, so the helper brings nothing there. The two 4-way helpers and `verify` and `expandKey` of this front end are [proved in Lean](#what-is-proved) on their bytecode. [Results](bench/mldsa/tx/results4x/best4x.csv) · [Reproduce](bench/mldsa/tx/README.md#the-4-way-front-end)

**Wire format.** `mode | mask | [rho] | tr | t1 | counts | A`. It is the format of `ZKNOX_mldsa_wire` with the block counts moved in front of the matrix: one byte per derived polynomial, in increasing order, instead of one byte at the head of each derived polynomial. The front end thus knows every polynomial to derive before it reads one. A key that derives no block is the same in both formats. The encoder and an independent expander are in [`bench/mldsa/tx/wire4x.py`](bench/mldsa/tx/wire4x.py).

**Derivation.** Derived polynomials are taken four at a time in increasing order. Each call of the 4-way helper advances the four SHAKE128 streams by one block and returns their rate in 64-bit fields. A group stops as soon as none of its polynomials takes another block. A last group of one or two polynomials goes through the Keccak-f[1600] helper of the verifier, one block at a time.

**Contracts.** The constructor takes the three verifiers and the 4-way helper; a zero helper sends every block through the verifier's helper. One deployment serves the three levels, and accounts keep their commitment to the expanded key: `verify` returns the same hash as `ZKNOX_mldsa_wire`, which is unchanged.

| Contract | Osaka | Bogota |
|:---|---:|---:|
| 4-way helper | `test/f1600x4.hex`, 7,764 bytes, 49,627 gas per call, 1,705,371 gas to deploy | `test/f1600x4_8024.hex` (EIP-8024), 22,780 bytes, 43,673 gas per call, 35,412,596 gas to deploy |
| `ZKNOX_mldsa_wire4x` | 4,769,347 gas to deploy | 34,244,341 gas to deploy |

**Tests.** `forge test --match-path test/mldsa_wire4x.t.sol` (13 tests: transports of the oracle key against the expanded key of the JS tooling, verdicts, random keys against the independent expander, malformed keys, the helper against a Python Keccak-f[1600]). `python3 bench/mldsa/tx/fuzz_expand4x.py out/v4x` expands 1,200 random transports of the 300 benchmark keys under both helpers. `python3 bench/key-specific/keccak4x/test_keccak4x.py` checks every kernel variant.

### Key-specific ML-DSA-44, 65 and 87

The experimental [key-specific branch](https://github.com/ZKNoxHQ/ETHDILITHIUM/tree/keyspecific2) compiles each public key into contracts. The account registers the key once and passes an empty key argument to `verify`. Calldata falls from 23,812 to 2,596 bytes for ML-DSA-44, from 41,604 to 3,492 for ML-DSA-65 and from 72,484 to 4,804 for ML-DSA-87.

DFX, the first layout, compiles one contract per matrix row. The current layouts run the end of the verification in the frame of the verifier and shorten the key code. On Osaka the SHAKE helper stays a separate account (X2). Under the 65,536-byte code limit of EIP-7954, which the Bogota profile includes, one implementation holds the kernels and the helper (G2). For the three levels the key is compiled as slabs, contracts that evaluate all the rows of the matrix together (DFQ44X2, DFQ65X2, DFQ87X2 and DFQ44G2, DFQ65G2, DFQ87G2). The Bogota profile also includes EIP-8024: the G3 layouts (DFQ44G3, DFQ65G3, DFQ87G3) keep the temporaries of the forward transform on the stack with DUPN, SWAPN and EXCHANGE, and read the key contracts of G2. For ML-DSA-44 in that profile the S layout (DFS44G3) changes the arithmetic: a word holds four coefficients 64 apart, an element of Z_q[Z]/(Z^4 + 1) with Z = X^64, so a matrix entry is one MULMOD, and the transforms of length eight take as roots of unity the powers of Z, which rotate the lanes. Its key is one contract, compiled by its own key compiler.

#### Verification gas

Each comparison uses the same 100 signed 32-byte digests per level through a cold ERC-1967 proxy. The generic baseline is V23 for 44 and 87 and V22 for 65. Full transaction costs include intrinsic gas, calldata and the applicable floor. The Hegotá benchmark uses the Bogota rules in Geth `b3564aed` with software SHAKE. The Bogota rows need EIP-8024: the S layout for 44 and the G3 layouts for 65 and 87; without it the G2 layouts of the second table apply.

| ML-DSA | Fork | Layout | Generic execution | Key-specific execution | Generic full tx | Key-specific full tx | Saved per tx |
|:---|:---|:---|---:|---:|---:|---:|---:|
| 44 | Osaka | DFQ44X2 | 475,850 | **420,202** | 805,695 | 480,775 | 324,920 |
| 65 | Osaka | DFQ65X2 | 583,264 | **491,426** | 1,364,881 | 566,231 | 798,650 |
| 87 | Osaka | DFQ87X2 | 818,235 | **651,511** | 2,355,696 | 747,298 | 1,608,398 |
| 44 | Bogota | DFS44G3 | 477,450 | **363,468** | 1,538,968 | 418,041 | 1,120,927 |
| 65 | Bogota | DFQ65G3 | 584,864 | **478,832** | 2,677,656 | 547,637 | 2,130,019 |
| 87 | Bogota | DFQ87G3 | 819,835 | **634,904** | 4,653,976 | 724,691 | 3,929,285 |

Execution gas by layout. The G3 column is the slab key with the G3 kernel, the S column is DFS44G3:

| ML-DSA | Fork | DFX | X or G | Tail rows (X2, G2) | Slab key (DFQ) | Slab key, G3 (EIP-8024) | S (EIP-8024) |
|:---|:---|---:|---:|---:|---:|---:|---:|
| 44 | Osaka | 439,260 | 437,492 | 433,184 | **420,202** |  |  |
| 65 | Osaka | 517,423 |  | 511,797 | **491,426** |  |  |
| 87 | Osaka | 682,909 | 681,665 | 675,545 | **651,511** |  |  |
| 44 | Bogota | 442,660 | 427,629 | 423,193 | 411,188 | 407,964 | **363,468** |
| 65 | Bogota | 521,123 | 505,567 | 499,026 | 482,816 | **478,832** |  |
| 87 | Bogota | 687,909 | 671,477 | 662,153 | 640,408 | **634,904** |  |

The generic and DFX figures are Geth measurements. The other layouts are measured with the revm harness of the branch on the same keys and digests, which reproduces the Geth figures of DFX to the unit. They have not been replayed with Geth. None of these layouts has an audit. [lean/STATUS.md](lean/STATUS.md) lists the ones whose deployed bytecode is proved in Lean (every X2, G2 and G3 layout of DFQ at the three levels, DFS44G3 and DFS44G3C) and the hypotheses that remain. DFX, X, G and the tail rows have no complete proof.

#### Deployment gas

The implementation includes its arithmetic kernels. On Osaka the three levels can share one SHAKE helper. In the Bogota profile each implementation embeds its own. The first-key total adds the key contracts. Costs exclude proxy deployment and the key pointer write.

| ML-DSA | Fork | Layout | Implementation | SHAKE | Per key | Key contracts | First-key total |
|:---|:---|:---|---:|---:|---:|---:|---:|
| 44 | Osaka | DFQ44X2 | 9,277,559 | 3,587,563 | 11,258,331 | 3 | 24,123,453 |
| 65 | Osaka | DFQ65X2 | 9,897,897 | 3,587,563 | 19,023,757 | 4 | 32,509,217 |
| 87 | Osaka | DFQ87X2 | 9,013,689 | 3,587,563 | 29,640,323 | 6 | 42,241,575 |
| 44 | Bogota | DFS44G3 | 79,104,031 | embedded | 82,340,332 | 1 | 161,444,363 |
| 65 | Bogota | DFQ65G3 | 99,240,693 | embedded | 136,420,454 | 2 | 235,661,147 |
| 87 | Bogota | DFQ87G3 | 92,712,072 | embedded | 212,354,757 | 3 | 305,066,829 |

#### Transactions per key to break even

Divide the incremental deployment cost by the saving per standalone transaction and round up. The calculation uses unrounded mean receipts at a constant gas price. When both verifiers are available, only the key installation needs to be recovered. When starting from scratch, each path pays for its own shared contracts. If only the generic verifier is available, the first key bears the full deployment cost.

| ML-DSA | Fork | Layout | Both deployed | Both start fresh | Only generic deployed |
|:---|:---|:---|---:|---:|---:|
| 44 | Osaka | DFQ44X2 | **35** | 32 | 75 |
| 65 | Osaka | DFQ65X2 | **24** | 24 | 41 |
| 87 | Osaka | DFQ87X2 | **19** | 17 | 27 |
| 44 | Bogota | DFS44G3 | **74** | 54 | 145 |
| 65 | Bogota | DFQ65G3 | **65** | 63 | 111 |
| 87 | Bogota | DFQ87G3 | **55** | 50 | 78 |

With DFX the first column was 47, 31 and 24 on Osaka and 98, 82 and 71 on Bogota. With the slab key DFQ44G3 (407,964 gas per verification, 80,280,898 gas per key) the ML-DSA-44 row on Bogota was 75, 68 and 163. DFS44G3C, the S layout with a compact key contract, takes 364,140 gas per verification and 74,008,631 gas per key: 67, 46 and 137.

For ML-DSA-65, KF already stores the key in three data contracts. With shared contracts deployed, the slab key recovers its additional per-key cost relative to KF after 187 transactions on Osaka and 933 on Bogota, where DFX took 860 and 6,091.

[S layout](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/aa1686a878764ed8fdac004fbb23c6baccc72bf2/bench/key-specific/sring/README.md) · [S results](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/aa1686a878764ed8fdac004fbb23c6baccc72bf2/bench/key-specific/sring/logs/results.txt) · [G3 layouts](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/aa1686a878764ed8fdac004fbb23c6baccc72bf2/bench/key-specific/deep/README.md) · [G3 results](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/aa1686a878764ed8fdac004fbb23c6baccc72bf2/bench/key-specific/deep/logs/summary.csv) · [Tail layouts](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/aa1686a878764ed8fdac004fbb23c6baccc72bf2/bench/key-specific/tail/README.md) · [tail results](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/aa1686a878764ed8fdac004fbb23c6baccc72bf2/bench/key-specific/tail/logs/summary.csv) · [Slab keys](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/aa1686a878764ed8fdac004fbb23c6baccc72bf2/bench/key-specific/slab/README.md) · [slab results](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/aa1686a878764ed8fdac004fbb23c6baccc72bf2/bench/key-specific/slab/logs/summary.csv) · [X and G layouts](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/aa1686a878764ed8fdac004fbb23c6baccc72bf2/bench/key-specific/glam/README.md) · [44 and 87 implementation and replay](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/aa1686a878764ed8fdac004fbb23c6baccc72bf2/bench/key-specific/levels/README.md) · [65 implementation and replay](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/aa1686a878764ed8fdac004fbb23c6baccc72bf2/bench/key-specific/README.md) · [65 DFX break-even calculations](https://github.com/ZKNoxHQ/ETHDILITHIUM/blob/aa1686a878764ed8fdac004fbb23c6baccc72bf2/bench/key-specific/fast/logs/crossover.txt)

## FORMAL VERIFICATION IN LEAN

The [`lean/`](lean) project (Lean 4.36.0) proves that deployed EVM bytecode returns the verdict of ML-DSA.Verify. The proofs start from the bytes of the contracts, so for a proved contract solc, the Yul sources and the generators do not have to be trusted.

### How the proof is built

1. **Specification.** `ML-DSA.Verify` of FIPS 204 and the SHAKE functions of FIPS 202 are transcribed in Lean. The transcription is proved equal to an independent one, the Lean note `000014-standards` of Anthropic, for the three levels and contexts of at most 255 bytes.
2. **Bytecode.** A model of the EVM runs the bytes of each contract: ABI decoding, SHAKE, SampleInBall, NTT, matrix product, UseHint, the final comparison and the rejection paths.
3. **Link.** A model of the verifier of [`@noble/post-quantum`](https://github.com/paulmillr/noble-post-quantum) connects the two: the bytecode agrees with it, and it agrees with FIPS 204.

For a key-specific layout the result reads: called on a key registered from the public key `pk`, the deployed contract returns the success word if and only if FIPS 204 accepts `(pk, message, signature, context)`.

### What is proved

| Contract | ML-DSA | Fork | Proved on the bytecode | Theorems |
|:---|:---|:---|:---|:---|
| DFQ44X2 | 44 | Osaka | constructor, both `verify` entries, key contracts | [L14a](lean/L14a), [L15](lean/L15) |
| DFS44G3, DFS44G3C | 44 | Bogota | constructor, both `verify` entries, key contracts | [L16l](lean/L16l), [L16m](lean/L16m), [L16n](lean/L16n) |
| DFQ44G2, DFQ44G3 | 44 | Bogota | constructor, both `verify` entries, key contracts | [L21a](lean/L21a) |
| DFQ65X2 | 65 | Osaka | constructor, both `verify` entries, key contracts | [Headline](lean/Headline.lean), [L15](lean/L15) |
| DFQ65G2, DFQ65G3 | 65 | Bogota | constructor, both `verify` entries, key contracts | [L3c](lean/L3c), [L15](lean/L15) |
| DFQ87X2 | 87 | Osaka | constructor, both `verify` entries, key contracts | [L14c](lean/L14c), [L15](lean/L15) |
| DFQ87G2, DFQ87G3 | 87 | Bogota | constructor, both `verify` entries, key contracts | [L19d](lean/L19d), [L18f](lean/L18f) |
| [DFQ44X2H, DFQ65X2H, DFQ87X2H](bench/key-specific/hinted/README.md) | 44, 65, 87 | Osaka | `verify(bytes,bytes32,bytes)` with the hinted SHAKE256 helper it calls: accepts if and only if FIPS 204 accepts and the hint is the one of the signature | [H4](lean/H4), [X4](lean/X4) |
| [DFS44G3H, DFQ65G3H, DFQ87G3H](bench/key-specific/hinted/README.md) | 44, 65, 87 | Bogota | the same | [H4](lean/H4), [X4](lean/X4) |
| `ZKNOX_dilithium`, `ZKNOX_dilithium65`, `ZKNOX_dilithium87` | 44, 65, 87 | Osaka | constructor, both `verify` entries, for expanded keys whose fields are below 2^23 | [L19c](lean/L19c), [L17e](lean/L17e), [L12j](lean/L12j), [L17g](lean/L17g), [L21b](lean/L21b), [L20c](lean/L20c), [L20e](lean/L20e) |
| `ZKNOX_mldsa_wire`, all transports: key sent in full (`t23b0`), `t10b…`, matrix blocks derived on chain | 44, 65, 87 | Osaka | `verify` together with the generic verifier and the SHAKE helper it calls, `setKey`, `expandKey` | [L21e](lean/L21e), [L19a](lean/L19a), [L17e](lean/L17e), [L12j](lean/L12j), [L17g](lean/L17g), [L6d](lean/L6d), [L6f](lean/L6f) |
| `ZKNOX_mldsa_wire4x` and its 4-way Keccak helpers | 44, 65, 87 | Osaka, Bogota | `verify` together with the generic verifier and the helpers it calls, for every valid transport, and `expandKey`; the two helpers from call to return | [W4](lean/W4), [X4](lean/X4) |
| HegotaDevnet deployment of DFQ65G3 | 65 | Bogota | both `verify` entries called through its EIP-1167 proxy, contract created from the tagged init code | [L23b](lean/L23b) |
| `ZKNOX_ethdilithium` (Keccak generator in place of SHAKE) | 44 | Osaka | constructor, `setKey`, `verify(bytes,bytes,bytes,bytes)` | [L23e](lean/L23e), [L20f](lean/L20f), [L19f](lean/L19f) |

The two `verify` entries are `verify(bytes,bytes32,bytes)` and `verify(bytes,bytes,bytes,bytes)`, the second one with a context. The two wire front ends only have the first one.

### What is not proved

| Item | State |
|:---|:---|
| DFX, X, G and the tail row layouts | No proof of a whole contract. |
| Hinted layouts (DFQ44X2H and the five others) | The constructor, the registration of the key and the `verify` entry with a context. |
| `ZKNOX_mldsa_wire` | Its own constructor. The theorems assume that the installed front end holds the addresses of the three verifiers and of their helpers. |
| `ZKNOX_mldsa_wire4x` | Its own constructor, and the revert on a wire key that the format does not allow. |
| `ZKNOX_ethdilithium` | The `verify(bytes,bytes32,bytes)` entry: only the rejection of wrong lengths is proved. |
| `ZKNOX_dilithium_sstore2` | No theorem says that it accepts the right signatures. Proved: the deployment, `setKey` and the rejection of wrong lengths ([L22f](lean/L22f)). |

### What the theorems assume

- **Deployment.** The contract was created from the proved init code and its code has not changed. The generic verifiers must be deployed with the helper `f1600_170.hex` (for ML-DSA-65, also `test/f1600_65.hex`), and the two kernels they create must land on unused addresses. For the two wire front ends and the hinted layouts the installed code is assumed.
- **Key.** The registered key is the expansion of `pk`. Lean does not check the transaction that registers it. For the proxy of HegotaDevnet, the proxy code and its storage are assumed too.
- **SHAKE helper.** The X2 constructors accept several builds of the helper. The proof covers one, `bench/key-specific/fast/f1600_65.hex`. The generic verifiers are proved with `f1600_170.hex`. `ZKNOX_dilithium65`, and the wire front end in front of it, are also proved with `test/f1600_65.hex`, the helper deployed on HegotaDevnet ([L23a](lean/L23a)). `ZKNOX_mldsa_wire4x` is proved with `f1600_170.hex` and either of the two 4-way helpers, or none.
- **EVM.** The model of the EVM is written for this project. Gas is not modelled: a call that runs out of gas is outside the theorems. KECCAK256 is an abstract function. The wire front ends answer with a hash of the expanded key, so for a wire key that was not produced from `pk` by the reference encoder, acceptance implies the FIPS 204 verdict unless KECCAK256 has a collision on that key.
- **Rejected signatures.** The challenge sampler of the contracts has no bound. If SHAKE never supplied enough draws, the contract would run out of gas instead of returning the failure word. It never accepts in that case, and every valid signature terminates.

### Checking

`lean/l0_check.sh` builds the project and checks that the listed theorems depend only on the three standard axioms of Lean (`propext`, `Classical.choice`, `Quot.sound`) and that the sources contain no `sorry`. The last full run, on 2026-12-29, covered 21,018 theorems. A build from scratch takes several hours on 4 cores and 16 GB. Without its optional inputs the script skips the comparisons with the Solidity sources and the tests in revm: its header lists them.

The proofs do not replace an audit. [lean/STATUS.md](lean/STATUS.md) gives every theorem name and hypothesis, and [lean/VACUOUS.md](lean/VACUOUS.md) lists the early statements that must not be used.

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
The one-way Keccak-f[1600] / SHAKE256 helpers are adapted from [pq-ratchets](https://github.com/MuncleUscles/pq-ratchets) (MIT):
- `test/f1600_170.hex`: the stride-two core is by Thomas Marchand ([Th0rgal](https://github.com/Th0rgal), pq-ratchets #615 and #47 here), the SHAKE256 wrapper and the replay harness of `test/f1600_replay` are by Edgars Nemše ([MuncleUscles](https://github.com/MuncleUscles), #44 here);
- `test/f1600_65.hex` and the key-specific verifiers: the packed core is by [evgk](https://github.com/evgk) (pq-ratchets #943), with thanks to banse for #652.

The other pq-ratchets contributors are named in [`pythonref/gen_f1600_170.py`](pythonref/gen_f1600_170.py) and [`pythonref/gen_f1600_65.py`](pythonref/gen_f1600_65.py). The four-way Keccak kernels are not derived from this code, but the Osaka hinted helper of ML-DSA-44 and 65 embeds the packed one-way helper for its other hashes.

The [hinted verifiers](bench/key-specific/hinted/README.md) recheck a sponge from its intermediate states. The closest precedent we know is the Keccak library of Cairo, [`cairo_keccak/keccak.cairo`](https://github.com/starkware-libs/cairo-lang/blob/082af75faa8e3a099bae8183e017398e211121f5/src/starkware/cairo/common/cairo_keccak/keccak.cairo#L334-L471) (StarkWare, 2022). The other references are in [Prior work](bench/key-specific/hinted/README.md#prior-work).

The Solidity sponge glue of `src/ZKNOX_shake_fast.sol` comes from [fireblocks-labs/evm-ml-dsa-verifier](https://github.com/fireblocks-labs/evm-ml-dsa-verifier) (MIT).
