# The tail in the host frame, compact rows

Experimental layouts that continue [glam](../glam/README.md). The public ABI, the validation, the decoding and the arithmetic are those of DFX65, DFX44/DFX87, X and G. Five changes, built one after the other and measured each time:

1. **Tail.** Everything after the challenge transform is one straight-line program linked into the implementation. It runs in the host frame and never returns to Solidity. The inverse is a subroutine of that frame and every working address is a constant.
2. **Terminal in place** (G65, G44). The terminal runs in the host frame and writes each Z word over a forward output it has already read.
3. **Marked SHAKE256** (G). A SHAKE256 input follows a marker word that the helper skips. The trampoline frames of G are gone.
4. **Compact rows.** The constants of the first two inverse layers take 12 bytes instead of 19, the t1 pair constants of 65 take 9 instead of 11. Same instructions, 7.8 to 10.5 percent fewer bytes per row.
5. **Fragments** (Osaka). The last row has no contract of its own. It is cut in pieces that sit behind the rows of the other contracts: one cold account less.

Six implementations: `DFX65X2`, `DFX44X2`, `DFX87X2` for Osaka (24,576-byte code) and `DFX65G2`, `DFX44G2`, `DFX87G2` for the 65,536-byte limit of EIP-7954 in the Bogota profile. Keys are compiled by [key.mjs](key.mjs). The row programs differ from those of DFX, X and G, so a key installed for one of those layouts has to be compiled again.

[slab](../slab/README.md) builds six more implementations from the same modules, `DFQ65X2`, `DFQ44X2`, `DFQ87X2` and `DFQ65G2`, `DFQ44G2`, `DFQ87G2`: these layouts with the key compiled as slabs, which evaluate all the rows together, 12,005 to 24,034 gas below the rows of this directory.

In the Bogota profile, [deep](../deep/README.md) builds the G3 layouts from the same modules (`gen=3`), DFQ65G3, DFQ44G3, DFQ87G3, DFX44G3 and DFX87G3: the G2 layouts with a forward kernel that keeps its temporaries on the stack through EIP-8024, 3,224 to 5,504 gas less per verification with the same key contracts.

## Verification

Mean execution gas over the same 100 keys and signed 32-byte digests as the committed benchmarks, cold ERC-1967 proxy. The reference is the layout this branch reports for each fork: DFX for Osaka 65, X for Osaka 44 and 87, G in the Bogota profile ([glam/logs/summary.csv](../glam/logs/summary.csv), reproduced to the unit before the work started).

| Level | Fork | Reference | Execution | Tail layout | Execution | Saved | |
|---|---|---|---:|---|---:|---:|---:|
| 44 | Osaka | X | 437,492.04 | DFX44X2 | **433,184.04** | 4,308.00 | -0.98 % |
| 65 | Osaka | DFX | 517,423.47 | DFX65X2 | **511,797.47** | 5,626.00 | -1.09 % |
| 87 | Osaka | X | 681,665.28 | DFX87X2 | **675,545.28** | 6,120.00 | -0.90 % |
| 44 | Bogota | G | 427,629.04 | DFX44G2 | **423,193.04** | 4,436.00 | -1.04 % |
| 65 | Bogota | G | 505,567.47 | DFX65G2 | **499,026.47** | 6,541.00 | -1.29 % |
| 87 | Bogota | G | 671,477.28 | DFX87G2 | **662,153.28** | 9,324.00 | -1.39 % |

Receipts fall by the same amounts: calldata is unchanged.

Execution after each step:

| Level | Fork | Reference | 1 tail | 2 terminal | 3 SHAKE256 | 4 rows | 5 fragments |
|---|---|---:|---:|---:|---:|---:|---:|
| 44 | Osaka | 437,492.04 | 435,441.04 | | | 435,441.04 | 433,184.04 |
| 65 | Osaka | 517,423.47 | 513,752.47 | | | 513,840.47 | 511,797.47 |
| 87 | Osaka | 681,665.28 | 677,177.28 | | | 677,177.28 | 675,545.28 |
| 44 | Bogota | 427,629.04 | 425,457.04 | 424,265.04 | 423,193.04 | 423,193.04 | |
| 65 | Bogota | 505,567.47 | 501,641.47 | 500,156.47 | 499,061.47 | 499,026.47 | |
| 87 | Bogota | 671,477.28 | 663,377.28 | 663,377.28 | 662,153.28 | 662,153.28 | |

Step 4 is a deployment step. It costs 88 gas per verification on Osaka 65, where the called terminal returns 635 more bytes, and saves 35 in G65, whose row input is 232 bytes shorter.

Cold accounts per verification, besides the account itself:

| Level | DFX | X | X2 | G | G2 |
|---|---:|---:|---:|---:|---:|
| 65 | 9 | | 8 | 3 | 3 |
| 44 | 8 | 7 | 6 | 2 | 2 |
| 87 | 12 | 11 | 10 | 5 | 4 |

Osaka 65 reaches the floor of eight accounts that [glam](../glam/README.md#osaka-65) computed.

## Installation

Rows per key is the mean over the same 100 keys, one creation transaction per contract, children first and then the root with its directory.

| Level | Fork | Reference | Rows per key | Contracts | Tail layout | Rows per key | Contracts | Saved | |
|---|---|---|---:|---:|---|---:|---:|---:|---:|
| 44 | Osaka | X | 14,106,377.28 | 4 | DFX44X2 | **12,631,503.52** | 3 | 1,474,873.76 | -10.46 % |
| 65 | Osaka | DFX | 23,642,277.36 | 6 | DFX65X2 | **21,665,872.96** | 5 | 1,976,404.40 | -8.36 % |
| 87 | Osaka | X | 37,772,505.76 | 8 | DFX87X2 | **34,888,239.00** | 7 | 2,884,266.76 | -7.64 % |
| 44 | Bogota | G | 100,990,006.04 | 1 | DFX44G2 | **90,476,157.56** | 1 | 10,513,848.48 | -10.41 % |
| 65 | Bogota | G | 169,706,764.72 | 2 | DFX65G2 | **155,074,163.60** | 2 | 14,632,601.12 | -8.62 % |
| 87 | Bogota | G | 271,988,942.00 | 4 | DFX87G2 | **250,569,990.12** | 3 | 21,418,951.88 | -7.87 % |

A row byte costs about 216 gas to install on Osaka and about 1,547 in the Bogota profile, so one installed key of 65 saves in the Bogota profile what 2,237 verifications save.

Break-even against the generic verifier, with the shared contracts in place (ceiling of the installation cost over the saving per standalone transaction, committed generic receipts):

| Level | Fork | Generic tx | Reference tx | Break-even | Tail tx | Break-even |
|---|---|---:|---:|---:|---:|---:|
| 44 | Osaka | 805,695 | 498,065 | 46 tx | 493,757 | **41 tx** |
| 65 | Osaka | 1,364,881 | 592,228 | 31 tx | 586,602 | **28 tx** |
| 87 | Osaka | 2,355,696 | 777,452 | 24 tx | 771,332 | **23 tx** |
| 44 | Bogota | 1,538,968 | 482,202 | 96 tx | 477,766 | **86 tx** |
| 65 | Bogota | 2,677,656 | 574,372 | 81 tx | 567,831 | **74 tx** |
| 87 | Bogota | 4,653,976 | 761,264 | 70 tx | 751,940 | **65 tx** |

Shared contracts (helper where it is separate, implementation, kernels its constructor creates):

| Level | Fork | Reference | Shared contracts | Tail layout | Shared contracts | Difference | Largest row creation |
|---|---|---|---:|---|---:|---:|---:|
| 44 | Osaka | X | 13,080,463 | DFX44X2 | 13,126,692 | +46,229 | 5,256,932 |
| 65 | Osaka | DFX | 13,704,070 | DFX65X2 | 13,685,955 | -18,115 | 5,282,645 |
| 87 | Osaka | X | 12,733,697 | DFX87X2 | 12,846,371 | +112,674 | 5,237,938 |
| 44 | Bogota | G | 94,844,730 | DFX44G2 | 95,512,981 | +668,251 | 90,476,990 |
| 65 | Bogota | G | 99,938,614 | DFX65G2 | 100,223,325 | +284,711 | 77,612,094 |
| 87 | Bogota | G | 92,246,522 | DFX87G2 | 93,216,016 | +969,494 | 94,060,514 |

The tail adds code to five of the six implementations. One installed key repays it. The largest creation transaction of the Bogota profile falls from 100,990,820 gas (the 44 row contract of G) to 100,223,325 (the 65 implementation), and the largest per-key creation to 94,060,514.

## Layouts

| Runtime | Bytes | Spare | Content (offset) |
|---|---:|---:|---|
| DFX65X2 | 24,332 | 244 | host, forward (1,037), tail with the inverse (13,182) |
| DFX44X2 | 24,098 | 478 | host, engine (1,010), tail with the inverse (13,267) |
| DFX87X2 | 24,464 | 112 | host, engine (1,010), tail with the inverse (15,507) |
| DFX65G2 | 64,760 | 776 | host, SHAKE256 helper (1,121), forward (18,299), tail with the terminal and the inverse (30,444) |
| DFX44G2 | 61,708 | 3,828 | host, helper (1,121), engine (18,299), tail with the terminal and the inverse (30,556) |
| DFX87G2 | 60,219 | 5,317 | host, helper (1,130), terminal (18,308), engine (36,728), tail with the inverse (51,225) |

On Osaka the SHAKE256 helper stays a separate account, as does the terminal. The constructor of `DFX65X2` builds its terminal with the code of `src/DFX.sol` from the constants of [Join65.sol](Join65.sol).

### 1. The tail

[host.py](host.py) derives each Solidity host from the committed one (`src/DFX.sol`, `glam/DFX44X.sol`, `glam/DFX87X.sol`, `glam/DFXG.sol`, `glam/DFX44G.sol`, `glam/DFX87G.sol`). Up to the challenge transform the code is theirs, with constant addresses. Then the host stores what the tail needs and jumps to it. [tailgen.py](tailgen.py) emits the tail:

* the terminal: a call, or the in-place code of step 2;
* for each row: the hint mask to 2072, the row call with its output at [0, 2072), the inverse subroutine, the w1 row copied behind mu;
* SHAKE256 of mu and w1, compared with c_tilde;
* the reply: one of two words that the host prepared for the `verify` overload in use.

A kernel call that fails or returns another size reverts with `HelperCallFailed`, as in the committed hosts.

The inverse ([kernels.py](kernels.py): `inverse_inline`) is the committed inverse with every CALLDATALOAD turned back into the MLOAD of the Verity matrix tail it comes from, and its RETURN replaced by a jump to the return address. For 87 the inverse leaves 35 words on the stack, out of SWAP reach, and the return address sits in memory. With `pack`, which the slab layouts of 44 set, the last stage is the one of [slab/pack44.py](../slab/pack44.py) and the inverse leaves 16 words, within SWAP16. The builder checks that the kernel is straight-line, that its 65 loads are the 64 row words and the hint mask, that it never reads below its own stack and that every memory access is a constant inside [0, 2104).

Memory map ([layout.py](layout.py)), the same for both overloads:

| Address | Content |
|---|---|
| [0, 2104) | work area of the inverse: row output, 64 words from 24, hint mask word at 2072 |
| 2104 | return address of the 87 inverse |
| 2144 | terminal, helper, c_tilde, the two reply words, row contract addresses, tr |
| P | preimage of the last hash: mu, then the w1 rows |
| P + 640, 704 or 832 | hint masks, read before the w1 rows overwrite them |
| ZS | forward outputs, 2,048 bytes per response, then the challenge. The terminal writes the row input over them |
| ZS + 5,664, 4,448 or 8,480 | copy of c_tilde and the responses, inside the forward area. Response i is read before forward output i - 1 reaches it |
| T0 | transcript, hashed to mu right after decode |

Step 1 also packs the G rows behind a 13-byte prologue that selects row k by calldata size, input size plus k, so the host writes no selector byte. The 44 and 87 rows keep their two shift amounts in stack registers, 380 bytes less per row, which lets three rows of 87 share a contract: 3, 3 and 2 instead of four contracts of two.

### 2. Terminal in place

`terminal_relocate` ([kernels.py](kernels.py)) keeps the instructions of the committed terminal and moves its addresses. Quartet n reads word n of every forward output, then writes Z word 4n + t over word n of forward output t. The builder proves on the store sequence that no word is read after a store reached it and that no Z word or challenge residue is overwritten. The terminal leaves 320 (65) or 640 (44) dead words on the stack, which the frame never reads again. G87 keeps its two terminal calls: two inline copies do not fit.

### 3. Marked SHAKE256

[shake/gen_f1600_65.py](../shake/gen_f1600_65.py) takes a calldata base. With base 0 it emits `fast/f1600_65.hex` byte for byte. With base 32 a SHAKE256 input starts behind a marker word, 0xface6504, and the raw permutation has its own entry. In G the three SHAKE256 calls carry the marker in a word that was dead (the length word of the transcript, the tr word under the preimage) and reach the helper directly. The trampoline frames, the 0xface6503 route and the test of CALLER against ADDRESS are gone.

### 4. Compact rows

A row word carries the dot products of two coefficients, lo at bit 0 and hi at bit 128 in the committed rows. Each of the three constants k of a quartet has two lanes as well. After the 256-bit MUL and MOD q,

    (lo + 2^s hi)(u + 2^(256-s) v) mod 2^256 mod q = (u + 2^(256-s) v) lo + (2^s u) hi   (mod q)

because the term hi v leaves at 2^256 exactly. Any pair of weights on (lo, hi) has such a constant. With s = 128 the constant takes 19 bytes. With s = 183, the largest value for which 2^s hi u stays below 2^256, it takes 12 ([rows.py](rows.py): `factors`, which reproduces `kronecker/precompose.py` at s = 128). The shift amount and the bias are register values, so the instruction sequence does not change and the gas does not either. The scale of each lane goes into the key constants, as before.

For 65 the challenge term c t1 of two coefficients comes from one product of a t1 pair constant and a challenge pair word, kept by a mask. Moving the high lane to 183 needs the pair word to hold its residues at bits 0 and 136 and the constant at bits 0 and 47 (9 bytes instead of 11). The terminal writes each residue with one MSTORE, so only its store addresses change (`layout.record65`): a record of quartet n takes 58 bytes instead of 48, and a pair word may carry a third residue in its top three bytes only, above every bit the mask keeps. `terminal_relocate` proves this layout on the store sequence. In G65 the records of quartets 0 to 33 fill the fifth forward output, which no Z word replaces, and the others go above the challenge words still to be read. On Osaka the constructor of `src/DFX.sol` rebuilds the relocated terminal from a template with the new addresses and a challenge increment of 58 ([Join65.sol](Join65.sol), checked against the unrolled code as `fusion/generate.py` does).

| Level | Committed row | Step 1 | Step 4 |
|---|---:|---:|---:|
| 65 | 18,269 | 18,269 | 16,680 |
| 44 | 16,311 | 15,931 | 14,593 (14,602 in G) |
| 87 | 21,943 | 21,563 | 20,225 |

### 5. Fragments

On Osaka a row fills most of a contract and leaves 7,886 (65), 9,973 (44) or 4,341 (87) bytes. The last row is cut at quartet boundaries (`rows.plan`), as many quartets per piece as fit:

| Level | Row contracts | Fragments of the last row (contract: quartets) |
|---|---:|---|
| 65 | 5 | 1: 34 to 63, 2: 4 to 33, 3: 0 to 3 |
| 44 | 3 | 1: 21 to 63, 2: 0 to 20 |
| 87 | 7 | 1: 51 to 63, 2: 38 to 50, 3: 25 to 37, 4: 12 to 24, 5: 0 to 11 |

A contract that carries a fragment is a 9-byte prologue, its row, a JUMPDEST and the fragment. The prologue runs the row for a row input and the fragment for one more byte (21 gas on the row path). A fragment is the row program restricted to its quartets. It returns their words, which the host places at 24 + 32 a of the work area. The root carries no fragment.

One cold account less (2,600) for two, one or four extra calls: 2,043, 2,257 and 1,632 gas saved.

### Slab keys

`layout(level, fork, 'slabs')` replaces the row programs by the key contracts of [slab](../slab/README.md): `DFQ65X2`, `DFQ44X2`, `DFQ87X2` and `DFQ65G2`, `DFQ44G2`, `DFQ87G2`, built by `build.py` next to the six layouts above. The host, the memory map, the marker word of SHAKE256 and the dispatcher are the same. The terminal is the one of slab and is a call in the six layouts. `slab_shape` describes what the tail does with the key: one call per key contract after the terminal, then for each row the copy of its words over those of row 0, where the inline inverse reads them (`inverse_inline` with `rows`).

* 65: slabs of 16 quartets, each returning its six rows over its own records. 491,426.47 gas on Osaka and 482,816.47 in the Bogota profile, 20,371.00 and 16,210.00 below the rows of this directory.
* 44: three contracts on Osaka and one in the Bogota profile, each returning its four rows over its own records. The inline inverse ends with the UseHint and packing stage of slab (`pack`, [slab/pack44.py](../slab/pack44.py)). 420,202.04 and 411,188.04 gas, 12,982.00 and 12,005.00 below the rows.
* 87: six contracts on Osaka and three in the Bogota profile, called from the last one down. They return more than they read, and `place` puts each output over Z words that have been read. On Osaka the rows are copied by one subroutine, for the code size. 651,511.28 and 640,408.28 gas, 24,034.00 and 21,745.00 below the rows.

Measurements, checks and limits are in [slab](../slab/README.md).

## Kernel mode

As in glam, a kernel runs only when the implementation is the called account. Routes of the tail layouts:

| Condition | Route | Layouts |
|---|---|---|
| first four bytes 0xface6501 | forward (65) or engine (44, 87) | all |
| first four bytes 0xface6504 | SHAKE256 of the bytes after the marker word | G |
| first three bytes zero, 800 bytes | raw Keccak-f[1600] | G |
| first three bytes zero, 8,192 bytes | terminal | G87 and the slab layout DFQ87G2 |
| first three bytes zero, 12,288 or 10,240 bytes | terminal | the slab layouts DFQ65G2 and DFQ44G2, whose terminal is a call |
| anything else | Solidity dispatcher | all |

The inverse route 0xface6502 and the trampoline 0xface6503 no longer exist. The residual path of glam remains: a call whose first three bytes are zero and whose length is exactly 800 bytes or the size of a called terminal (8,192 for G87 and DFQ87G2, 12,288 for DFQ65G2, 10,240 for DFQ44G2, and the same for their G3 layouts) reaches a kernel. No function of the verifier interface has such a selector.

Row contracts are pure functions of their input. The size-selected prologues expose nothing more than the rows.

## Tests

* [check_inverse.py](check_inverse.py): the inline inverse against the committed inverse, 200 random rows per level.
* [check_rows.py](check_rows.py): every row template against the committed row of the same level. A random key is compiled for each with its own lane scales, both get the same Z words and challenge residues in their own layout on a background of random bytes, and the 2,072 output bytes must be equal. All-zero and all-maximal constants and inputs come first. The 65 challenge residues are written with the terminal's store sequence. Packed contracts are run through their prologue for every row, and every contract that carries a fragment is run both ways.
* [check_terminal.py](check_terminal.py): the in-place terminals and the relocated Osaka terminal against the committed one. Every Z word where the rows read it, every pair word equal to its two residues below bit 232.
* [check_shake.py](check_shake.py): 1,781 marked inputs against hashlib (every length from 0 to 1,199, block boundaries, the ML-DSA sizes), 256 raw permutations against `fast/f1600_65.hex`.
* [run.sh](run.sh): the functional suite of glam on 100 keys per layout, every return value checked: valid, modified digest, FIPS 204 with and without context, modified and short signature, other key, the boundary transcripts of glam, `pk` and `setKey` reverts, direct calls to the implementation at 20 lengths. [boundaries.mjs](boundaries.mjs) adds 64 FIPS vectors per level around the absorbed lengths 104, 136, 768, 800, 832, 864, 1,088 and 1,120. [rawdiff.mjs](rawdiff.mjs) feeds four raw challenges to the committed 44 and 87 engine and to the engine linked here.

A clean rebuild reproduces [checksums](checksums).

## Leads not taken

Estimates, nothing built:

* Constants k read from the row input instead of pushed. 1,728 bytes less per row, 576 gas more per row and a table for the host to place: about 0.9 percent more execution for 10 percent fewer row bytes. In the Bogota profile one key of 65 would save 16 million gas and each verification would cost about 4,700 more.
* Rows as data with one shared row program. About 40 percent fewer bytes per key and fewer accounts, about 3,000 (Osaka) to 9,000 (Bogota) more gas per verification, and 9,600 bytes of shared code that no implementation has room for.
* Osaka 65 with four row contracts. Rows and fragments would need about 365 bytes less per row.
* A root pointer that costs no SLOAD (an address derived from the account, or packed with the implementation slot). About 1,900 gas, and a different registration model.
* An EIP-2930 access list saves 100 gas per listed account and per storage slot. It belongs to the transaction.

## Trust and limits

Gas figures come from [ksbench](../glam/ksbench), the revm 43 harness of glam, which reproduces the committed Geth b3564aed figures of the DFX layouts to the unit. The tail figures have not been replayed with Geth: its module proxy could not be reached from the development environment.

The kernels are the committed ones with addresses moved (inverse, terminal), a calldata base added (SHAKE256 helper) or constants and offsets changed (rows). Each variant is compared with its committed counterpart by the differential tests above. The marked helper is not compared with the Lean sponge object. The linked runtimes have no audit and no Lean proof.

Rows keep the trust model of `levels/`: nothing on chain authenticates the directory or the row code against the public key. Bind the code hashes of every row contract to the intended key and protect writes to slot zero. The 44 and 87 hosts check the code length of the root, which differs from every earlier layout. As in DFX65, the 65 hosts check return sizes only.

## Reproduction

From `bench/key-specific`, after the DFX65, levels and glam replays, with the `.venv` of the [replay](../README.md#replay):

```bash
python3 tail/rows.py
python3 tail/build.py
sha256sum -c tail/checksums
python3 tail/check_inverse.py 200
python3 tail/check_rows.py 64
python3 tail/check_terminal.py 48
python3 tail/check_shake.py
bash tail/run.sh
python3 tail/results.py
```

`run.sh` writes one log per configuration in `tail/logs`. [results.py](results.py) prints the tables above and `logs/summary.csv`.
