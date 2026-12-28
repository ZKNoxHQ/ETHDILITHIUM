# S layout (DFS44G3, ML-DSA-44, Bogota profile)

Experimental key-specific verifier of ML-DSA-44 for the Bogota profile (EIP-7954 code size, EIP-8024 stack instructions). Same perimeter as `DFQ44G3`: cold ERC-1967 proxy, one implementation, one key contract, SHAKE256 kernel of the tree. Built and measured on `43aef34`.

A word holds the four coefficients v, v + 64, v + 128, v + 192 of a polynomial. With Z = X^64 it is an element of S = Z_q[Z]/(Z^4 + 1), and Z is an eighth root of unity of S whose product is a rotation of the lanes. The transforms of length eight use the powers of Z as roots: they are additions and rotations of sums that are not reduced. A matrix entry costs one MULMOD.

## Verification

Mean of 100 keys, suite of `slab/scen.mjs` with the boundary sets of glam and tail, revm with AMSTERDAM rules (`sring/logs/results.txt`).

| Layout | Execution | min | max | Receipt | Implementation creation | Key contracts | Per key | Break-even |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| DFQ44G3 | 407,964.04 | 407,457 | 408,479 | 462,537.44 | 94,538,937 | 1 | 80,280,898.40 | 75 tx |
| DFS44G3 | 363,468.04 | 362,961 | 363,983 | 418,041.44 | 79,104,031 | 1 | 82,340,331.56 | 74 tx |
| DFS44G3C | 364,140.04 | 363,633 | 364,655 | 418,713.44 | 79,104,031 | 1 | 74,008,630.56 | 67 tx |

`DFS44G3` against `DFQ44G3`: 44,496.00 gas less per verification (10.91 %), 2,059,433.16 gas more per key. `DFS44G3C` against `DFQ44G3`: 43,824.00 gas less per verification (10.74 %), 6,272,267.84 gas less per key.

| Component (key 0) | DFQ44G3 | DFS44G3 | DFS44G3C |
|---|---:|---:|---:|
| Proxy | 5,657 | 5,657 | 5,657 |
| Host frame | 62,302 | 16,406 | 16,406 |
| Decode (4) | 0 | 19,172 | 19,172 |
| Forward transforms (5) | 0 | 45,180 | 45,180 |
| Inverse, hints, w1 (4) | 0 | 43,140 | 43,140 |
| Hint parser | 1,782 | 1,761 | 1,761 |
| Responses (calls) | 56,068 | 0 | 0 |
| Challenge (call) | 11,609 | 0 | 0 |
| Terminal (call) | 33,051 | 0 | 0 |
| Key contracts | 49,370 | 44,027 | 44,699 |
| SHAKE256 | 187,637 | 187,637 | 187,637 |
| Total | 407,476 | 362,980 | 363,652 |

For `DFQ44G3` the host frame includes its inline inverse. For `DFS44G3` the three kernel lines are the static gas of straight-line code (`sring/generated/tail.json`: 4,793 per response, 9,036 per polynomial, 10,785 per row); the host frame keeps the Solidity host, the calls, the stores of the forward outputs, the copies and the memory.

## How it works

Notation: q = 8380417, B = 2^56, a word is four lanes of 56 bits, v = v0 + 8 v1 indexes the 64 words of a polynomial and n = n0 + 8 n1 the 64 points.

**Ring.** Z_q[X]/(X^256 + 1) = S[X]/(X^64 - Z). A product in S is `MULMOD(a, b, 2^224 + 1)` on the words. Take rho in S with rho^64 = Z and Y = rho^8, so Y^8 = Z. The 64 points rho Y^n = rho^(8 n + 1) are the roots of X^64 - Z, and

    E_n = P(rho^(8 n + 1)) = sum over v of P_v rho^v Y^(n0 v0) Z^(n0 v1) Z^(n1 v0)

The four values of E_n at the roots of Z^4 + 1 are four NTT values of FIPS 204 (`smath.POINT`). Polynomials multiply point by point in S.

**Transform.** The formula is a twist by rho^v, a transform of length eight in v1 with root Z, a twiddle by Y^(n0 v0), a transform of length eight in v0 with root Z. The twist and the twiddle are one MULMOD per word by a constant of S. A transform in Z (`fwd.zdft8`) is twelve butterflies and five rotations, each rotation one MULMOD by B, B^2 or B^3. It runs on the products as they come out of the MULMODs, without reduction between them.

**Reduction.** Plantard's on the four lanes at once. A multiplier of w is c = b q^-1 mod 2^56 with b = -w 2^56 mod q; a phase is `AND, MUL by q, AND` and leaves the four residues one lane up, which the next multiplier absorbs (it holds 2^-56). There is one phase per word after each transform: 1,152 per verification. `smath.Sum` keeps, for every sum that is phased, the interval of its lanes and of the carries between lanes, through additions, subtractions and rotations, for any input and any key. Fractions of 2^56 used: 0.075 and 0.073 (forward), 0.449 (key contract), 0.074 (inverse).

**Sign and integer.** A rotation by MULMOD needs a nonnegative integer. The products of inputs 5, 6 and 7 of a transform are negated in their constants, so the differences that are rotated are sums; one multiple of 2^224 + 1 added to input 1 covers the two that remain. The other differences may wrap modulo 2^256: their lanes below bit 224 are unchanged. The lane bias of the phases is added to input 0, which enters the eight outputs without rotation.

**Verification, step by step.**

1. Host (the one of `DFX44G3`, edited by `make.py`): hint parser, one copy of the four responses, mu, SampleInBall draw recorded as slots (`Draw44S.sol`).
2. Decode (`fwd.decode`): for 18 bytes of the four regions of a response, three windows of seven bytes are assembled by four overlapping stores and the three bytes of each field gathered by three loads and three masks. Range check on guard bits, one test for the signature. The field gamma1 - z is lifted to q - z.
3. Forward kernel (`fwd.body`), four responses and the challenge: 128 MULMOD by constants, 16 transforms in Z, 128 phases. The challenge is built by replaying the 39 draws on 7-byte slots with two MCOPYs each.
4. Key contract (`slab.py`): R_n = sum over the five columns of `MULMOD(E, K)`, 1,280 constants, then the first transform of the inverse on the sums R and one phase per word. It returns D_(n0,u) = sum over n1 of R_(n0 + 8 n1) Z^(-n1 u).
5. Inverse kernel (`inv.body`), four rows: one MULMOD of each D by rho^-u Y^(-n0 u) / 64 where it is loaded, the transform in Z, a phase, one MULMOD by Y^-k. That last product is not reduced: 88 times its lane gives the index of the half-step of Decompose exactly (the lane lies in a window of 2^56 / 88 once a constant is added). Then UseHint on 16 coefficients at a time and the bytes of w1 by three masked products.
6. Final SHAKE256 and reply, as `tail/tailgen.py`.

Per verification: 2,432 MULMOD by constants (640 forward, 1,280 key, 512 inverse), 720 rotations, 1,152 phases. The implementation holds 51,091 bytes (14,445 below the limit); the tail 29,367; the stack reaches 162 items.

## Two forms of the key contract

`inline` (`DFS44G3`): the transform is repeated for each of the 32 pairs (class n0, row). Straight-line code, 53,110 bytes with tr. `compact` (`DFS44G3C`, `SRING_SLAB=compact`): one copy of the transform, called 32 times; 47,723 bytes. Same constants, same output. Compact costs 672.00 gas more per verification and 8,331,701.00 gas less per key: the inline form pays back after 12,399 verifications of one key. The two implementations differ by the size of the key contract they accept.

## Checks

`sring/check.py 200`, for each form (`logs/check.txt`, `logs/check-compact.txt`). Each piece runs as the code the tail or the key contract holds, in the interpreter of `evm.py` against a reference computed on integers from `smath.py` and FIPS 204, then in revm, which must return the same bytes.

* math: forward, inverse, junction and key points against the NTT of FIPS 204 and the product of polynomials.
* forward: 119 response frames (random, every field at a bound, one field at a bound or one beyond, all beyond): the 64 elements and the range flag.
* challenge: 36 frames: real draws, records with repeated and extreme samples, the SampleInBall refill, dense refill polynomials.
* slab: 44 inputs on two benchmark keys as `key-s.mjs` compiled them, a key of q - 1 and a key of 0 and q - 1: random forward outputs, all 0, all q - 1, mixed ends.
* inverse: 48 rows around every boundary of Decompose with random, sparse, full and empty hints.
* keys: `key-s.mjs` and the Python model give the same contract for 8 keys.
* mutants: 200 per piece, one bit of a pushed constant. Those that change an element of S (any bit of a rotation, bits 34 to 55 of a lane of a multiplier) are all killed: 111, 109, 128 and 114 for the inline form. The others (low bits of multipliers, masks, biases, lifts, addresses) are counted only: 259 of 338 killed.

The suite of `slab/scen.mjs` passes for both forms: 794 calls with gas per layout, valid, wrong message, wrong signature, other key, other root, short signature, the boundary sets of glam and tail, the FIPS vectors with and without context.

## Limits

* ML-DSA-44 and the Bogota profile only. No Osaka variant: the kernels need DUPN, SWAPN and EXCHANGE, and the implementation exceeds 24,576 bytes.
* Not replayed on Geth, not proved in Lean, not audited.
* The bounds of `smath.Sum` are an interval analysis written for this layout. The pieces run at the ends of their input ranges, which exercises it; nothing proves it mechanically.
* The tail expects memory 128 to 2103 to be zero when it starts (decoder scratch, challenge area). The host writes there nothing before the tail: read in its sources (scratch words 0 to 63, fixed slots from 2144, arena above), and the suite depends on it.
* The key contract of the inline form is 1,212 bytes larger than the one of `DFQ44G3`.

## Not built

* Other levels. The ring and the transforms are the same for 65 and 87. The decoder (20-bit fields), the extraction (gamma2 = (q - 1) / 32) and the key, which no longer fits one contract (k (l + 1) 64 constants of 29 bytes), would have to be written; nothing is measured.
* A decoder that hands each word to its twist where it is made, and a transform that skips the phase of the outputs of index 0: about 1,000 gas each by count, with tighter bounds.
* A hint parser that writes the hint words of the inverse directly.
* UseHint and the packing of w1 on 32 coefficients at a time, as `slab/pack44.py` does for the slab layouts of 44 (4,192 gas per row there). Here the stage after the untwist works on 16 coefficients and takes about 5,100 gas per row by opcode count. The lanes of the S layout hold coefficients 64 apart, so the stage would have to be derived again.

## Reproduce

From `bench/key-specific`, with solc in the PATH and after the tail, slab and deep replays:

    bash sring/run.sh

It builds both forms (`slab.py`, `make.py`), runs the three suites and the three installations, the checks with 200 mutants, and prints the tables above. `sha256sum -c sring/checksums` compares the artifacts and the generated files.
