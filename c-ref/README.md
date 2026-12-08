# C reference implementation (ML-DSA-44 / 65 / 87)

The reference implementation of ML-DSA (FIPS 204) in C, from
[pq-crystals/dilithium](https://github.com/pq-crystals/dilithium) `ref/`
(upstream licence of the commit this copy comes from: public domain (CC0) or
Apache 2.0), as it stood on `perf/dot-kernels` with everything specific to the Keccak-PRNG variant removed: the
`ETHDILITHIUM` switch and its branches, `keccak_prng.*`, `keccak256.*`, their
tests, and a debug print of `mu` in the signing function. `sign.c`, `poly.c`,
`polyvec.c` and the headers are the upstream code of commit `779ad33`
(2024-09-06) up to formatting.

```bash
make all        # test/test_dilithium{2,3,5}, test/test_vectors{2,3,5}
make nistkat    # nistkat/PQCgenKAT_sign{2,3,5} (needs OpenSSL's libcrypto)
make speed      # test/test_speed{2,3,5}
make shared     # libpqcrystals_dilithium{2,3,5}_ref.so
make clean
```

From the repository root:

* `make test_cref` builds and runs the self-tests of the three parameter sets.
* `make test_cref_kat` regenerates `PQCsignKAT_Dilithium{2,3,5}.rsp` and
  compares them with the files of `test/KAT/`, the vectors the Solidity
  verifiers and the JS signers are tested against: they are identical.

`DILITHIUM_MODE` 2, 3 and 5 are ML-DSA-44, -65 and -87. Signing is hedged by
default (`DILITHIUM_RANDOMIZED_SIGNING` in `config.h`); the KAT generator
replaces `randombytes` by the NIST DRBG, which is what makes its output
reproducible.

Upstream has moved since `779ad33` (`sign.c` / `sign.h`, among them a stricter
infinity-norm check): this copy has not been rebased on it.
