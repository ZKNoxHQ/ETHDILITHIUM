# ETHDILITHIUM (branch `for-audit`)

Solidity verifiers for ML-DSA (FIPS 204, formerly Dilithium), the NIST
post-quantum signature standard, for the three parameter sets:

| Parameter set | Category | Verifier | Public key / signature |
|-|-|-|-|
| ML-DSA-44 | 2 | `src/dilithium44/ZKNOX_dilithium44.sol` | 1312 / 2420 bytes |
| ML-DSA-65 | 3 | `src/dilithium65/ZKNOX_dilithium65.sol` | 1952 / 3309 bytes |
| ML-DSA-87 | 5 | `src/dilithium87/ZKNOX_dilithium87.sol` | 2592 / 4627 bytes |

**This is an experimental work, not audited: DO NOT USE IN PRODUCTION, LOSS OF FUND WILL OCCUR**

This branch holds the verifiers, a JavaScript signer on
[`@noble/post-quantum`](https://github.com/paulmillr/noble-post-quantum)
(`js/`), the C reference implementation (`c-ref/`) and the NIST test vectors
(`test/KAT/`), and nothing else: it is the branch `perf/dot-kernels` (commit
`ec2f7e6`) without what the NIST verifiers do not use, see
[SCOPE OF THIS BRANCH](#scope-of-this-branch).

## INSTALLATION

```bash
git clone --recurse-submodules -b for-audit https://github.com/ZKNoxHQ/ETHDILITHIUM
make install            # foundryup, the submodules, and `npm ci` in js/
```

(or `make install_verifier` for Foundry and the submodules alone,
`make install_signer` for the JS packages alone.) The verifiers need Foundry
with solc 0.8.30; the signer and the on-the-fly tests need node. Nothing needs
Python.

## TESTS

```bash
make test
```

| Target | What runs |
|-|-|
| `make test_verifier` | the Solidity suite (`forge test`, lite profile): NIST KATs, NIST ACVP sigVer vectors with NIST's expected verdicts, differential and fuzz tests of every kernel against the scalar code |
| `make test_signer` | the JS signers against the NIST vectors: ACVP keyGen, sigGen, sigVer and the 100 signatures of each `PQCsignKAT_Dilithium{2,3,5}.rsp` |
| `make test_onthefly` | fresh keys and hedged signatures made by noble at test time (`js/onthefly.js` through `vm.ffi`), verified by the three verifiers |
| `make test_verifier_slow` | the Solidity suite in the shipped profile (via-IR, optimizer), a few minutes to compile |
| `make test_verifier44` / `65` / `87` | one parameter set |
| `make test_kat100_44` / `_65` / `_87` | all 100 vectors of a `.rsp` file through the verifier |
| `make test_cref`, `make test_cref_kat` | the C reference implementation: its self-tests, and that it regenerates the three `.rsp` files of `test/KAT/` byte for byte |
| `make check_generated` | the generated kernels are what `tools/gen` emits |

`make test` is the first three. The vectors of the Solidity suite are committed
(`test/KAT/mldsa{44,65,87}_*.json`, `test/dilithium*/dilithium*KATS.t.sol`);
`make gen_test_vectors` rebuilds them from the NIST files with the JS signer
and reproduces them byte for byte.

## BENCHMARKS

```bash
make bench
```

```
Verification, execution gas (test/benchmarks.t.sol)
  MLDSA44                 897,221
  MLDSA65               1,062,312
  MLDSA87               1,451,772
  NTTFwMont                48,319
  NTTFwScalar             181,666
  NTTInvMont               50,811
  NTTInvScalar            215,127
  SampleInBallNIST        556,530

Whole transaction, key and signature in the calldata (test/dilithium*/dilithium*_key.t.sol)
             calldata B    execution     calldata        total
  ML-DSA-44      23,968      897,828      309,584    1,228,412
  ML-DSA-65      41,760    1,061,250      538,132    1,620,382
  ML-DSA-87      72,640    1,447,828      934,400    2,403,228
```

|Signature verification | Execution gas | Calldata gas | Status|
|-|-|-|-|
|ML-DSA-44 (`ZKNOX_dilithium44`)|0.90M|0.31M| :white_check_mark: NIST KAT and ACVP sigVer vectors pass|
|ML-DSA-65 (`ZKNOX_dilithium65`)|1.06M|0.54M| :white_check_mark: NIST KAT and ACVP sigVer vectors pass|
|ML-DSA-87 (`ZKNOX_dilithium87`)|1.45M|0.93M| :white_check_mark: NIST KAT and ACVP sigVer vectors pass|

Measured with solc 0.8.30 via-IR, `optimizer_runs = 1000000` (DECISIONS.md
ADR-004), on count 0 of each `PQCsignKAT_Dilithium{2,3,5}.rsp` (33-byte
message, empty context).

* **Execution gas** is the gas of the external `verify` call as its caller
  measures it. `test/benchmarks.t.sol` holds a budget for each parameter set
  (1.0M, 1.2M, 1.6M) and fails above it.
* **Calldata gas**: the expanded key travels in the calldata of every
  verification with the signature and is read in place from there, 21,216
  bytes for ML-DSA-44, 38,112 for ML-DSA-65 and 67,680 for ML-DSA-87
  (DECISIONS.md ADR-007, ADR-010, ADR-012). The second table is what a whole
  transaction pays (21,000 + calldata + execution).

|NTT kernel (256 coefficients) | Gas cost|
|-|-|
|nttFw / nttInv, one coefficient per word, mulmod|181,666 / 215,127|
|nttFwMont / nttInvMont, packed 4x64-bit lanes, radix-8 fused passes, Montgomery|48,319 / 50,811|
|forward transform as the verifiers run it (lane-split output): mulmod in-word layers / dot-product in-word layers|39,085 / 30,890|

## DESIGN

The three verifiers run on a packed layout of four 64-bit lanes per word end
to end: z decoded packed from the calldata with its norm check and without a
byte reversal, the key used in place from the calldata, A.z - c.t1 with two
products per multiply on lane-split operands and the first pass of the inverse
NTT folded into it, both NTT directions with their two in-word layers as dot
products read off the top lane of one 256-bit multiplication, and the last
three layers of the inverse composed with 1/256 into fixed-point fractions of
r/q from which UseHint and the w1 encoding read HighBits directly
(DECISIONS.md ADR-001, ADR-002, ADR-008, ADR-011, ADR-013, ADR-015).

| File | Content |
|-|-|
| `src/dilithium{44,65,87}/` | one directory per parameter set (`*` below is 44, 65 or 87) |
| `src/dilithium*/ZKNOX_dilithium*.sol` | the verifier contracts |
| `src/dilithium*/ZKNOX_dilithium*_core_dot.sol` | the kernels the verifiers run (generated, `tools/gen/gen_core_dot.py`) |
| `src/dilithium*/ZKNOX_dilithium*_core_packed.sol` | key and signature decoding, hints, w1, and the reference forms of the kernels, which the tests hold the dot kernels to |
| `src/dilithium*/ZKNOX_dilithium*_core.sol`, `src/ZKNOX_hint.sol`, `ZKNOX_SampleInBall.sol`, `ZKNOX_NTT_dilithium.sol`, `ZKNOX_shake.sol` | scalar references of the tests |
| `src/dilithium{65,87}/ZKNOX_dilithium{65,87}_utils.sol`, `src/ZKNOX_dilithium_utils.sol` | parameters of the 65 and 87; q, the key and signature structs, the scalar helpers shared by the three |
| `src/ZKNOX_NTT_dilithium_mont.sol`, `ZKNOX_NTT_dilithium_dot.sol` | the packed NTT kernels, shared (`nttInvPhaseTailTb`: the inverse tail ending in fixed point, generated, `tools/gen/gen_ntt_dot.py`) |
| `src/ZKNOX_dilithium_phase_hint.sol` | UseHint and w1 encoding on the fixed-point inverse output, shared (ADR-015) |
| `src/ZKNOX_shake_fast.sol`, `ZKNOX_shake_compact.sol` | SHAKE256 and SampleInBall on the Keccak-f[1600] helper, shared |

SHAKE256 runs on an external Keccak-f[1600] helper contract bound by code hash
(`src/ZKNOX_shake_fast.sol`, sponge glue and helper bytecode from
fireblocks-labs/evm-ml-dsa-verifier, MIT): it is deployed once per chain (raw
runtime `test/f1600_170.hex`, 21,622 bytes, ~4.32M gas) and its address is
passed to the verifiers' constructors, which check its code hash. The tests
create it themselves. See `VERSION.md` and `DECISIONS.md` for the history
and the reasons of each choice (both are written in French).

## KEYS

The verifiers hold no state. A public key is given to them expanded, in the
calldata of every verification:

    aHat[i][j] = ExpandA(rho)[i][j]     t1[i] = NTT(t1_i * 2^13)     tr = SHAKE256(pk, 64)

as one flat run of polynomials, each `[32][32 words]` of eight 32-bit fields
(A row by row, then t1), then tr as `[64][64 bytes]`. `setKey` checks the
length and returns the key, which the caller binds to an account with
keccak256; nothing is stored on chain and there is nothing to install per key.

| | ML-DSA-44 | ML-DSA-65 | ML-DSA-87 |
|-|-|-|-|
| k x l | 4 x 4 | 6 x 5 | 8 x 7 |
| Polynomials (A + t1) | 16 + 4 | 30 + 6 | 56 + 8 |
| Expanded key | 21,216 bytes | 38,112 bytes | 67,680 bytes |
| From a FIPS 204 public key | `js/mldsa44.js` `publicKeyToBlob44` | `js/mldsa65.js` `publicKeyToBlob65` | `js/mldsa87.js` `publicKeyToBlob87` |
| Runtime size (EIP-170 margin) | 21,302 (3,274) | 21,638 (2,938) | 21,830 (2,746) |

`verify(pk, m, signature, ctx)` is FIPS 204 Alg. 3 (pure mode, context of 0 to
255 bytes); `verify(pk, bytes32 hash, signature)` is the `ISigVerifier` entry,
the same with the 32-byte hash as message and an empty context.

## SIGNERS

* **JavaScript**: `js/mldsa{44,65,87}.js` and `node js/sign{44,65,87}.js` on
  `@noble/post-quantum`, see [js/README.md](js/README.md).
* **Hardware**: the ECML-Signer Ledger app
  ([ZKNoxHQ/ecml-signer](https://github.com/ZKNoxHQ/ecml-signer), ML-DSA-65
  with P2 = `0x01`) signs a 32-byte hash in pure mode with an empty context,
  which is what `verify(pk, bytes32 hash, sig)` checks; its public key goes
  through `publicKeyToBlob65` like any other.
  `test/ecml_signer_compat.t.sol` verifies signatures of its v2.4.0 release
  binary.
* **C**: `c-ref/`, the reference implementation, see
  [c-ref/README.md](c-ref/README.md).

## TEST VECTORS

`test/KAT/`, as given by NIST:

* `PQCsignKAT_Dilithium{2,3,5}.rsp`: 100 vectors each of the reference
  implementation's `PQCgenKAT_sign` (FIPS 204 ML-DSA-44 / 65 / 87), regenerated
  identically by `c-ref` (`make test_cref_kat`). Count 0 is the literal test
  `test/dilithium*/dilithium*KATS.t.sol` and the benchmark vector, the first 10
  counts go through `test/dilithium*/dilithium*_vectors.t.sol`, all 100 through
  `make test_kat100_*`.
* `ACVP_ML-DSA-{44,65,87}_{keyGen,sigGen,sigVer}-FIPS204.json`: the groups of
  each parameter set from `ML-DSA-{keyGen,sigGen,sigVer}-FIPS204/internalProjection.json`
  (usnistgov/ACVP-Server `975de31`). The 15 sigVer vectors of the external /
  pure interface (contexts of 0..255 bytes, corrupted z, hints, commitment,
  modified messages) are checked on-chain with NIST's expected verdicts.
* `mldsa{44,65,87}_kat0.json`, `mldsa{44,65,87}_vectors.json`: the same
  vectors with their public keys expanded to the on-chain form, written by
  `js/gen_test_vectors{44,65,87}.js`.
* `ecml_device_vectors.json`: signatures of the ECML-Signer Ledger app.

## SCOPE OF THIS BRANCH

`for-audit` follows `perf/dot-kernels` (`ec2f7e6`, whose last commit is the
fixed-point inverse tail of ADR-015) and removes what the NIST verifiers do not
use (DECISIONS.md ADR-014):

* ETHDilithium (`ZKNOX_ethdilithium`, the variant with a Keccak-based XOF), its
  KeccakPRNG, samplers, SSTORE2 key blob, tests and scripts;
* the Python implementation and signer (`pythonref/`): the ML-DSA-44 tests that
  called it now read NIST vectors like the ML-DSA-65 and -87 ones, and fresh
  signatures come from noble;
* `dilizkium/` and `c-lowram/` (the low-RAM C code now lives in the Ledger app);
* the deployment scripts (`script/*.s.sol`, `script/*.sh`), which are not part
  of this work; `script/` keeps the two awk filters of `make bench`;
* `ZKNOX_shake4x.sol`, four Keccak-f[1600] in parallel by SWAR in pure
  Solidity, an experiment nothing imports, with its test. The three SHAKE files
  left each have a role: `ZKNOX_shake.sol` is the scalar reference of the
  tests, `ZKNOX_shake_fast.sol` the sponge on the external helper, whose
  `shake256Batch` the verifiers run, `ZKNOX_shake_compact.sol` the compact
  sponge they call for the rare paths.

It also gives the ML-DSA-44 contract and files the suffix of the two others
(`ZKNOX_dilithium` is `ZKNOX_dilithium44`) and puts each parameter set in its
own directory, `src/dilithium{44,65,87}/` and `test/dilithium{44,65,87}/`. File
and contract names only; what the three share stays at the root: in `src/`,
`ZKNOX_dilithium_utils.sol` and the NTT, hint, SampleInBall and SHAKE files; in
`test/`, their tests, `benchmarks.t.sol`, `onthefly.t.sol`,
`ecml_signer_compat.t.sol`, `F1600Helper.sol` and `KAT/`.

The runtime bytecode of the three verifiers is the one of `perf/dot-kernels`
at `ec2f7e6`, byte for byte (metadata hash aside); the renames and moves of
this branch change import paths, comments and contract names only.

----

_Acknowledgements._ fireblocks-labs for the packed layout and the Keccak-f[1600]
helper of [evm-ml-dsa-verifier](https://github.com/fireblocks-labs/evm-ml-dsa-verifier);
the pq-crystals team for the [reference implementation](https://github.com/pq-crystals/dilithium);
Paul Miller for [noble-post-quantum](https://github.com/paulmillr/noble-post-quantum);
Giacomo Pope for [dilithium-py](https://github.com/GiacomoPope/dilithium-py),
on which the first signer of this repository was built.
