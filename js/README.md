# JavaScript signers

ML-DSA-44, -65 and -87 (FIPS 204) for the Solidity verifiers of `src/`, on
[`@noble/post-quantum`](https://github.com/paulmillr/noble-post-quantum). No
Python anywhere: key generation, signing, the expansion of a public key into
the form the verifiers read, the test vectors of the Solidity suite and the
on-the-fly tests all run on node.

```bash
cd js && npm ci        # or `make install_signer` from the repository root
```

All the commands below are run from the repository root.

Conventions of the three signers (audit F-06, F-07):

* **Hex arguments are checked.** `hexToBytes` accepts an optional `0x` and hex
  digit pairs, nothing else, and throws otherwise. A mistyped message, hash,
  key or seed is an error, never a silently different value.
* **Signing is hedged by default**, as FIPS 204 prescribes where randomness is
  available: `sign()` draws 32 fresh random bytes unless `{ deterministic: true }`
  (rnd = 0^32, what the test vectors need) or an explicit 32-byte `rnd` is
  given. The command lines `sign` and `sign-hash` are hedged unless
  `--deterministic`.
* **Secret keys need not be on the command line.** Wherever a command takes a
  secret key, `@<file>` reads the hex from a file and `env:<NAME>` from an
  environment variable, so that the key appears neither in the shell history
  nor in the process list.

| | ML-DSA-44 | ML-DSA-65 | ML-DSA-87 |
|-|-|-|-|
| Library | `js/mldsa44.js` | `js/mldsa65.js` | `js/mldsa87.js` |
| Command line | `js/sign44.js` | `js/sign65.js` | `js/sign87.js` |
| Checks against the NIST vectors | `js/test_mldsa44.js` | `js/test_mldsa65.js` | `js/test_mldsa87.js` |
| Vectors of the Solidity suite | `js/gen_test_vectors44.js` | `js/gen_test_vectors65.js` | `js/gen_test_vectors87.js` |
| Public key / signature | 1312 / 2420 bytes | 1952 / 3309 bytes | 2592 / 4627 bytes |
| On-chain (expanded) key | 21,216 bytes | 38,112 bytes | 67,680 bytes |

# On-the-fly vectors (`onthefly.js`)

```
node js/onthefly.js <44|65|87> [--seed hex32] [--msg hex] [--ctx hex]
```

One fresh key pair and one hedged signature per call (random seed and message
unless given), checked off-chain, printed as the ABI encoding of
`(bytes key, bytes message, bytes context, bytes signature)` with `key` the
expanded public key. `test/onthefly.t.sol` calls it through `vm.ffi` and
verifies the result with the three verifiers: `make test_onthefly`.

# ML-DSA-44 signer (`mldsa44.js`)

ML-DSA-44 (FIPS 204, security category 2) for the `ZKNOX_dilithium44` verifier,
on `@noble/post-quantum` (`ml_dsa44`), same interface as `mldsa65.js`.

* **Library**: `js/mldsa44.js`: `keygen(seed?)`, `sign(msg, secretKey, opts)`
  (hedged by default), `verify(sig, msg, publicKey, context)`,
  `expandPublicKey44(publicKey)`, `encodePublicKey44(expanded)` → the
  21,216-byte on-chain key (hex), `publicKeyToBlob44(publicKey)` → the same,
  from a 1312-byte public key.
* **Command line**: `js/sign44.js`, the commands of `sign65.js`
  (`keygen`, `pubkey`, `setkey`, `sign`, `sign-hash`, `verify`).
* **On-chain key**: 21,216 bytes, the 16 + 4 polynomials (A row by row, four
  per row, then t1), each a length word of 32 and 32 words of eight 32-bit
  fields, then a length word of 64 and tr. `ZKNOX_dilithium44.setKey(key)`
  validates it (shape, every field < q) and returns `key`. The signature is
  the plain 2420-byte FIPS 204 encoding returned by `sign`.
* **Checks**: `node js/test_mldsa44.js` replays ACVP keyGen (25), sigGen
  external/pure (30), sigVer external/pure (15) and the 100 signatures of
  `PQCsignKAT_Dilithium2.rsp`.
* **Test vectors of the Solidity suite**: `node js/gen_test_vectors44.js [rspCounts]`
  writes `test/dilithium44/dilithium44KATS.t.sol` (KAT count 0, hex literals) and
  `test/KAT/mldsa44_vectors.json` / `mldsa44_kat0.json`.

# ML-DSA-65 signer (`mldsa65.js`)

ML-DSA-65 (FIPS 204, security category 3) for the `ZKNOX_dilithium65` verifier,
on `@noble/post-quantum` (`ml_dsa65`). No Python needed.

* **Library** — `js/mldsa65.js`:
  `keygen(seed?)`, `sign(msg, secretKey, {context, deterministic, rnd})`
  (hedged by default), `verify(sig, msg, publicKey, context)`,
  `expandPublicKey65(publicKey)` (A_hat = ExpandA(rho), t1 = NTT(t1 * 2^13)
  with the FIPS 204 NTT of `js/ntt_mldsa.js`, tr = SHAKE256(pk, 64)),
  `encodePublicKey65(expanded)` → the 38,112-byte on-chain key (hex),
  `publicKeyToBlob65(publicKey)` → the same, from a 1952-byte public key.
* **Command line** — `js/sign65.js`:
  ```
  node js/sign65.js keygen [seedHex]                 # {publicKey, secretKey}
  node js/sign65.js pubkey <sk>                      # {publicKey}
  node js/sign65.js setkey <publicKeyHex>            # {setKeyData}: the pk of verify
  node js/sign65.js sign <sk> <msgHex> [ctxHex] [--deterministic]
  node js/sign65.js sign-hash <sk> <hash32Hex> [--deterministic]   # for verify(pk, bytes32, sig)
  node js/sign65.js verify <pkHex> <msgHex> <sigHex> [ctxHex]
  ```
  (`<sk>`: the hex secret key, `@file` or `env:NAME`; signatures hedged unless
  `--deterministic`.)
* **On-chain key**: the expanded ML-DSA-65 key is passed in the calldata of
  every verification, 38,112 bytes: the 30 + 6 polynomials (A row by row, then
  t1), each a length word of 32 and 32 words of eight 32-bit fields, then a
  length word of 64 and tr. Nothing is deployed per key;
  `ZKNOX_dilithium65.setKey(key)` validates it (shape, every field < q) and
  returns `key`, the `pk` argument of `verify`, which the caller binds to an
  account with keccak256 (see the KEYS section of the main README for what a
  verdict then means). The signature is the plain 3309-byte FIPS 204 encoding
  returned by `sign`.
* **Hardware signer** — the public key returned by the ECML-Signer Ledger app
  (ZKNoxHQ/ecml-signer, ML-DSA-65 with P2 = `0x01`) goes through
  `publicKeyToBlob65` (or `node js/sign65.js setkey`) like any other; its
  signatures of a 32-byte hash are checked by `verify(pk, bytes32, sig)`
  as they come.
* **Checks** — `node js/test_mldsa65.js` (from the repository root) replays the
  NIST vectors of `test/KAT/`: ACVP keyGen (25), sigGen external/pure (30,
  deterministic and hedged), sigVer external/pure (15), and the 100 signatures
  of `PQCsignKAT_Dilithium3.rsp`.
* **Test vectors of the Solidity suite** — `node js/gen_test_vectors65.js [rspCounts]`
  writes `test/dilithium65/dilithium65KATS.t.sol` (KAT count 0, literal) and
  `test/KAT/mldsa65_vectors.json` / `mldsa65_kat0.json` (ACVP sigVer vectors,
  the first `rspCounts` KAT counts, signer vectors, each with its on-chain key).

# ML-DSA-87 signer (`mldsa87.js`)

ML-DSA-87 (FIPS 204, security category 5) for the `ZKNOX_dilithium87`
verifier, on `@noble/post-quantum` (`ml_dsa87`), same interface as
`mldsa65.js`.

* **Library**: `js/mldsa87.js`: `keygen(seed?)`, `sign(msg, secretKey, opts)`
  (hedged by default), `verify(sig, msg, publicKey, context)`,
  `expandPublicKey87(publicKey)`, `encodePublicKey87(expanded)` → the
  67,680-byte on-chain key (hex), `publicKeyToBlob87(publicKey)` → the same,
  from a 2592-byte public key.
* **Command line**: `js/sign87.js`, the commands of `sign65.js`
  (`keygen`, `pubkey`, `setkey`, `sign`, `sign-hash`, `verify`).
* **On-chain key**: 67,680 bytes, the 56 + 8 polynomials (A row by row, seven
  per row, then t1), each a length word of 32 and 32 words of eight 32-bit
  fields, then a length word of 64 and tr. `ZKNOX_dilithium87.setKey(key)`
  validates it (shape, every field < q) and returns `key`. The signature is
  the plain 4627-byte FIPS 204 encoding returned by `sign`.
* **Checks**: `node js/test_mldsa87.js` replays ACVP keyGen (25), sigGen
  external/pure (30), sigVer external/pure (15) and the 100 signatures of
  `PQCsignKAT_Dilithium5.rsp`.
* **Test vectors of the Solidity suite**: `node js/gen_test_vectors87.js [rspCounts]`
  writes `test/dilithium87/dilithium87KATS.t.sol` (KAT count 0, hex literals) and
  `test/KAT/mldsa87_vectors.json` / `mldsa87_kat0.json`.

The former account deployment scripts (`execute.js`, `pkDeploy.js`,
`accountDeploy.js`, the key-in-contract design that preceded the key in
calldata) were removed from this branch: they did not match the verifiers and
handled private keys (audit F-07). They remain in the history and on
`perf/dot-kernels`.
