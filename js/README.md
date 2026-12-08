# Deploy a PKContract

## Prerequisites
Deploying a PKContract requires the installation of `noble` library
```
npm install @noble/hashes
npm install @noble/post-quantum
```

## Deploying a generated public key
In order to deploy an ERC4337 account using MLDSA (NIST version) and ECDSA on-chain using javascript, simply run
```
node execute.js <wallet_private_key>
```
Note that for now, this deploys a dummy MLDSA key whose seed is `deadbeef...deadbeef`, on Arbitrum Sepolia.

The key is stored in the expanded form the verifier reads
(`expandPublicKey` in `utils_mldsa.js`): `A_hat = ExpandA(rho)`,
`t1 = NTT(t1 * 2^13)` (FIPS 204 NTT of `ntt_mldsa.js`), `tr = SHAKE256(pk, 64)`.
A key stored with the raw `t1` rejects every signature (issue #41).
`node js/gen_test_vectors44.js` writes `test/KAT/mldsa44_vectors.json`
(noble keys and signatures, keys expanded by this helper, plus the wrong
expansions), replayed on-chain by `test/dilithium44_vectors.t.sol`.

## Deploying a signed transaction
TODO