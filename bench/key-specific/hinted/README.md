# Hinted SHAKE256

Six key-specific verifiers that read 600 more bytes behind the signature and hash 832 to 1,088 bytes with two or three calls of a four-way Keccak-f instead of a chain of seven or nine permutations. They are derived from the committed DFQ and DFS layouts and read **the same key contracts**: an account that has registered a key changes its implementation, not its key.

| Fork | 44 | 65 | 87 | Limit |
|---|---|---|---|---:|
| Osaka | `DFQ44X2H` | `DFQ65X2H` | `DFQ87X2H` | 24,576 bytes |
| Bogota profile (EIP-7954, EIP-8024) | `DFS44G3H` | `DFQ65G3H` | `DFQ87G3H` | 65,536 bytes |

The result of `verify` is the one of FIPS 204 on `pk, message, signature, context`. The hint is not part of the signature and adds no assumption: the contract recomputes all of it. This is [proved in Lean](../../../lean/STATUS.md) on the bytecode of the six runtimes and of their helpers, for `verify(bytes,bytes32,bytes)`: the contract accepts if and only if FIPS 204 accepts the signature and the 600 bytes are its hint. The entry with a context, the constructors and the gas are not proved, and there is no audit.

## Gas

`revm`, cold ERC-1967 proxy, same 100 keys and signed 32-byte digests as [slab](../slab/README.md) and [sring](../sring/README.md). The receipt is the whole transaction, calldata of the hint included (about 9,600 gas).

| Level | Fork | Layout | Execution | With hint | Saved | | Receipt | With hint | Saved | |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 44 | Osaka | DFQ44X2H | 420,202.04 | **354,614.04** | 65,588.00 | -15.6 % | 480,775.44 | **424,789.20** | 55,986.24 | -11.6 % |
| 65 | Osaka | DFQ65X2H | 491,426.47 | **425,749.47** | 65,677.00 | -13.4 % | 566,230.87 | **510,158.63** | 56,072.24 | -9.9 % |
| 87 | Osaka | DFQ87X2H | 651,511.28 | **574,352.28** | 77,159.00 | -11.8 % | 747,298.44 | **679,745.40** | 67,553.04 | -9.0 % |
| 44 | Bogota | DFS44G3H | 363,468.04 | **288,340.04** | 75,128.00 | -20.7 % | 418,041.44 | **352,515.20** | 65,526.24 | -15.7 % |
| 65 | Bogota | DFQ65G3H | 478,832.47 | **403,612.47** | 75,220.00 | -15.7 % | 547,636.87 | **482,021.63** | 65,615.24 | -12.0 % |
| 87 | Bogota | DFQ87G3H | 634,904.28 | **542,383.28** | 92,521.00 | -14.6 % | 724,691.44 | **641,776.40** | 82,915.04 | -11.4 % |

A digest signed without a context makes a transcript of 98 bytes. The gain is the same for any transcript below 128 bytes. A longer one (`verify(bytes,bytes,bytes,bytes)`: 66 bytes, the context and the message) goes through its own sponge first. The plain layouts pay about 20,900 gas per full block of 136 bytes there. On Osaka the helper of 44 and 65 embeds the same one-way permutation. The other helpers run the four-way one for a single state:

| | First full block | Each further block | Transaction dearer than plain from |
|---|---:|---:|---|
| Osaka 44, 65 | 32,700 | 25,100 | 1,632 bytes of transcript |
| Osaka 87 | 50,700 | 47,100 | 408 bytes |
| Bogota 44, 65, 87 | 44,700 | 41,100 | 544 bytes |

Mean over messages of 0 to 300 bytes with contexts of 0 to 255 bytes:

| Level | Fork | Layout | Execution | With hint | Saved | | Receipt | With hint | Saved | |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 44 | Osaka | DFQ44X2H | 457,631.51 | **406,135.64** | 51,495.87 | -11.3 % | 522,243.03 | **480,350.98** | 41,892.05 | -8.0 % |
| 65 | Osaka | DFQ65X2H | 529,253.63 | **477,718.97** | 51,534.66 | -9.7 % | 608,119.00 | **566,189.33** | 41,929.67 | -6.9 % |
| 87 | Osaka | DFQ87X2H | 690,100.45 | **663,271.31** | 26,829.14 | -3.9 % | 790,008.58 | **772,783.06** | 17,225.52 | -2.2 % |
| 44 | Bogota | DFS44G3H | 400,899.21 | **364,137.71** | 36,761.50 | -9.2 % | 459,510.73 | **432,353.05** | 27,157.68 | -5.9 % |
| 65 | Bogota | DFQ65G3H | 516,660.85 | **480,167.89** | 36,492.96 | -7.1 % | 589,526.22 | **562,638.24** | 26,887.98 | -4.6 % |
| 87 | Bogota | DFQ87G3H | 673,494.64 | **620,465.79** | 53,028.85 | -7.9 % | 767,402.78 | **723,977.54** | 43,425.24 | -5.7 % |

Creation of the shared contracts, once per chain. The helper of 44 and 65 is the same contract. The Bogota profile prices the state of new code.

| Level | Fork | Helper | Implementation | With hint: helper | Implementation |
|---|---|---:|---:|---:|---:|
| 44 | Osaka | 3,587,563 | 9,277,559 | 5,295,034 | 9,225,764 |
| 65 | Osaka | 3,587,563 | 9,897,897 | 5,295,034 | 9,844,706 |
| 87 | Osaka | 3,587,563 | 9,013,689 | 4,233,830 | 8,981,122 |
| 44 | Bogota | none | 79,104,031 | 38,342,295 | 78,890,506 |
| 65 | Bogota | none | 99,240,693 | 38,342,295 | 99,021,000 |
| 87 | Bogota | none | 92,712,072 | 53,504,395 | 92,567,777 |

## How it works

mu || w1' has seven blocks of 136 bytes for ML-DSA-44 and 65, nine for 87. Write B_k for the padded block k and I_k for the sponge state that enters permutation k: I_1 = B_1 and I_(k+1) = f(I_k) xor B_(k+1). The hint is I_2, I_4, I_6 (44, 65) or I_3, I_6, I_9 (87).

| ML-DSA-44, 65 | state 0 | state 1 | state 2 | state 3 |
|---|---|---|---|---|
| Pass 1 | transcript, gives mu | I_2 | I_4 | I_6 |
| Pass 2 | I_1, with mu | f(I_2) xor B_3 | f(I_4) xor B_5 | f(I_6) xor B_7 |
| Result | f(I_1) xor B_2 = I_2 ? | f(I_3) xor B_4 = I_4 ? | f(I_5) xor B_6 = I_6 ? | f(I_7), the digest |

| ML-DSA-87 | state 0 | state 1 | state 2 | state 3 |
|---|---|---|---|---|
| Pass 1 | transcript, gives mu | I_3 | I_6 | c_tilde, gives the SampleInBall block |
| Pass 2 | I_1, with mu | f(I_3) xor B_4 | f(I_6) xor B_7 | |
| Pass 3 | f(I_1) xor B_2 | f(I_4) xor B_5 | f(I_7) xor B_8 | I_9 |
| Result | f(I_2) xor B_3 = I_3 ? | f(I_5) xor B_6 = I_6 ? | f(I_8) xor B_9 = I_9 ? | f(I_9), the digest |

**Why a wrong hint cannot help.** The 1,600 bits of each state are compared. If the first comparison holds, the first hinted state is the one of the sponge, because it was reached from mu, itself computed in pass 1, and w1'. Then the second one is, for the same reason, then the third, and the digest comes from the third. So the value compared with c_tilde is SHAKE256(mu || w1') whenever the reply is positive. No property of Keccak-f is used. A wrong hint makes `verify` return its failure word.

**Interleaved states.** Bit z of state k is bit 4 z + k of a word, one word per lane ([keccak4x](../keccak4x/keccak4x.py)). Since 4 times 64 is 256, rotating the four lanes is rotating the word, without masks. Going from bytes to that layout only permutes index bits: eight masked swaps for four words of message, byte order and transposition included ([lanes.py](lanes.py)). The hint comes interleaved.

**Calls.** For 44 and 65 the verifier makes one call at the end, with w1', the hint and the transcript. For 87 it makes one before SampleInBall and one at the end; the state of the first is kept in the memory of the verifier. The layouts of the calldata are at the top of [helper.py](helper.py). The constructor takes the address of the helper and pins its code hash.

| Runtime | Bytes | Spare |
|---|---:|---:|
| helper65x | 24,487 | 89 |
| helper65g | 24,667 | 40,869 |
| helper87x | 19,445 | 5,131 |
| helper87g | 34,477 | 31,059 |
| DFQ44X2H | 23,964 | 612 |
| DFQ65X2H | 24,246 | 330 |
| DFQ87X2H | 24,365 | 211 |
| DFS44G3H | 50,949 | 14,587 |
| DFQ65G3H | 63,981 | 1,555 |
| DFQ87G3H | 59,801 | 5,735 |

## Prior work

Supplying the intermediate states of a sequential computation, so that its steps can be rechecked side by side, is a known technique. It is applied here to the last SHAKE256 of ML-DSA in the EVM.

* The closest precedent we know is the Keccak library of Cairo, [`cairo_keccak/keccak.cairo`](https://github.com/starkware-libs/cairo-lang/blob/082af75faa8e3a099bae8183e017398e211121f5/src/starkware/cairo/common/cairo_keccak/keccak.cairo#L334-L471) (StarkWare, 2022): a hint supplies the output of each permutation of the sponge, and `finalize_keccak` then checks the pairs of input and output three at a time, packed in one field element.
* D. Boneh, J. Bonneau, B. Bünz and B. Fisch, [Verifiable Delay Functions](https://www.doi.org/10.1007/978-3-319-96884-1_25), CRYPTO 2018: l intermediate points of an iterated function serve as a proof that is checked in parallel time Θ(t/l).
* Four Keccak states in one EVM word: [`src/ZKNOX_shake4x.sol`](../../../src/ZKNOX_shake4x.sol) of this repository (commit `4b2fd43`, February 2026).

## Making the hint

The hint is a function of public data. A wallet or a relayer adds it to a signature of any FIPS 204 signer, in 2 to 3 ms:

```js
import {appendHint} from './hinted/hint.mjs'
const signatureArgument = appendHint(65, publicKey, signature, message, context)
```

`appendHint` verifies the signature on the way and throws if it is not valid. The signature argument is then 3,020 bytes for ML-DSA-44, 3,909 for 65 and 5,227 for 87. Any other length is refused, so a plain signature has to go to the plain layouts. Exactly one value is accepted for a signature. A third party that damages the hint of a pending transaction makes `verify` fail, as with any byte of the signature itself.

The format of the 600 bytes is in [hint.py](hint.py), a second implementation written from FIPS 202 and 204 for the tests.

## Replay

With the setup of the [parent README](../README.md) (npm ci, solc 0.8.30, eth-utils, `cargo build --release` in glam/ksbench, inputs in `out/inputs`):

```bash
cd bench/key-specific
python3 hinted/build.py      # artifacts/*H.bin and artifacts/hinted-helper*.bin
sha256sum -c hinted/checksums
bash hinted/run.sh           # everything below, about two minutes on four cores
```

* [scen.mjs](scen.mjs): the suite of slab/scen.mjs with hints (100 keys, both overloads, boundary sets, wrong messages, signatures, keys and key contracts) and each of the 4,800 bits of a hint flipped, a zero hint, the hint of another signature or message, wrong lengths.
* [random.mjs](random.mjs): fresh keys, random messages and contexts, one bit of the signature flipped, against @noble/post-quantum.
* [refill.mjs](refill.mjs): SampleInBall when one block of SHAKE256 is not enough, with a mocked stream, since no signature reaches it in practice.
* [check.py](check.py): the two hint generators against each other, the helpers against hashlib for transcripts of 66 to 1,360 bytes.

Results in [logs](logs), tables in [results.txt](logs/results.txt).
