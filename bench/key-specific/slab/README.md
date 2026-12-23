# Key slabs for ML-DSA-65

Experimental key format for the key-specific ML-DSA-65 verifier, built into the [tail](../tail/README.md) layouts. DFX and the tail layouts compile a public key into one program per row of the matrix. A slab is a program that evaluates 16 consecutive quartets of coefficients for the six rows together. The six inputs of a quartet are loaded once and used by the six rows.

* **DFQ65X2** (Osaka, 24,576-byte code). The X2 layout of tail with four key contracts of one slab. The SHAKE256 helper and the terminal keep their own accounts.
* **DFQ65G2** (Bogota profile, 65,536-byte code under EIP-7954). The G2 layout of tail with two key contracts of two slabs.

In the Bogota profile, [deep](../deep/README.md) adds DFQ65G3: the same layout and the same key contracts as DFQ65G2, with a forward kernel that needs EIP-8024 (490,070.47 gas).

Everything else is shared with tail: the host derived from the committed one, the constant memory map, the tail program in the host frame with the inline inverse, the SHAKE256 marker word of G, the linker and the harness. `layout(65, fork, 'slabs')` of [tail/layout.py](../tail/layout.py) selects the slab key and `tail/build.py` builds both implementations. This directory holds what is specific: the terminal with quartet records, the slab templates and the key compilers. The public ABI is unchanged: `pk` is empty, `setKey` reverts, slot zero of the account holds the root key contract. ML-DSA-44 and ML-DSA-87 are not ported; tail covers them with rows.

## Verification

Mean gas over the 100 keys and signed 32-byte digests of the committed benchmarks, through a cold ERC-1967 proxy. DFX and G are read from [glam/logs](../glam/logs), DFX65X2 and DFX65G2 from [tail/logs](../tail/logs).

| Fork | Layout | Execution | Saved | Receipt | Key contracts | Key code, bytes |
|---|---|---:|---:|---:|---:|---:|
| Osaka | DFX | 517,423.47 | | 592,227.87 | 6 | 109,838 |
| Osaka | DFX65X2 | 511,797.47 | 5,626.00 | 586,601.87 | 5 | 100,400 |
| Osaka | DFQ65X2 | 502,674.47 | 14,749.00 | 577,478.87 | 4 | 91,744 |
| Bogota | DFX | 521,123.47 | | 589,927.87 | 6 | 109,838 |
| Bogota | G | 505,567.47 | 15,556.00 | 574,371.87 | 2 | 109,744 |
| Bogota | DFX65G2 | 499,026.47 | 22,097.00 | 567,830.87 | 2 | 100,208 |
| Bogota | DFQ65G2 | 494,054.47 | 27,069.00 | 562,858.87 | 2 | 91,552 |

The slab key saves 9,123.00 gas against the tail rows on Osaka and 4,972.00 in the Bogota profile. The 484,000 target of [DETAILS.fr.md](../DETAILS.fr.md) is not reached on Osaka.

Execution after each step:

| Step | Osaka | Bogota |
|---|---:|---:|
| DFX on Osaka, G in the Bogota profile | 517,423.47 | 505,567.47 |
| Slabs on the committed hosts (slab 1.0.0, no longer built) | 503,947.47 | 496,670.47 |
| Slabs in the tail layouts, each row copied to the work area of the inverse | 502,914.47 | 494,294.47 |
| The inverse reads row 0 where the slabs returned it | 502,674.47 | 494,054.47 |

Gas of the first verification by component (`ksbench profile`, key 0). The host frame holds the tail, the six inverse transforms and the first accesses; in DFX65G2 it also holds the terminal.

| Component | DFX65X2 | DFQ65X2 | DFX65G2 | DFQ65G2 |
|---|---:|---:|---:|---:|
| Proxy | 5,435 | 5,435 | 5,835 | 5,835 |
| Host frame | 88,741 | 86,925 | 121,800 | 77,435 |
| Hint parser | 1,710 | 1,710 | 1,716 | 1,716 |
| Forward transform of the five responses | 73,240 | 73,240 | 73,270 | 73,270 |
| Challenge transform | 12,237 | 12,237 | 12,243 | 12,243 |
| Terminal, where it is a call | 46,516 | 45,143 | | 45,273 |
| Rows or slabs | 96,734 | 90,800 | 96,750 | 90,870 |
| SHAKE256 | 187,421 | 187,421 | 187,649 | 187,649 |
| Total | 512,034 | 502,911 | 499,263 | 494,291 |

Cold accounts per verification, besides the account itself: seven for DFQ65X2 (implementation, helper, terminal, four slabs) against eight for DFX65X2, three for DFQ65G2 as for DFX65G2.

## Deployment

Per-key figures are means over the same 100 keys, one creation transaction per contract, children first and then the root with its directory.

| Fork | Layout | Shared contracts | Per key | Against DFX | Largest key creation |
|---|---|---:|---:|---:|---:|
| Osaka | DFX | 13,704,070 | 23,642,277.36 | | 3,980,570 |
| Osaka | DFX65X2 | 13,685,955 | 21,665,872.96 | −8.4 % | 5,282,645 |
| Osaka | DFQ65X2 | 13,553,641 | 19,762,136.68 | −16.4 % | 4,966,879 |
| Bogota | DFX | 100,328,206 | 170,675,015.36 | | 28,734,328 |
| Bogota | G | 99,938,614 | 169,706,764.72 | −0.6 % | 84,928,155 |
| Bogota | DFX65G2 | 100,223,325 | 155,074,163.60 | −9.1 % | 77,612,094 |
| Bogota | DFQ65G2 | 99,265,645 | 141,710,711.60 | −17.0 % | 70,930,403 |

Against the generic verifier, with the committed generic receipts and the method of the root README:

| Fork | Layout | Key-specific tx | Gas saved per tx | Gas per key | Break-even with shared contracts in place |
|---|---|---:|---:|---:|---:|
| Osaka | DFX | 592,228 | 772,653 | 23,642,277 | 31 tx |
| Osaka | DFX65X2 | 586,602 | 778,279 | 21,665,873 | 28 tx |
| Osaka | DFQ65X2 | 577,479 | 787,402 | 19,762,137 | 26 tx |
| Bogota | G | 574,372 | 2,103,284 | 169,706,765 | 81 tx |
| Bogota | DFX65G2 | 567,831 | 2,109,825 | 155,074,164 | 74 tx |
| Bogota | DFQ65G2 | 562,859 | 2,114,797 | 141,710,712 | 68 tx |

A key installed for DFX, G or the tail rows cannot be reused. Compile it with [key.mjs](key.mjs) (DFQ65X2) or [keyg.mjs](keyg.mjs) (DFQ65G2) and deploy it again. The same holds for a key of slab 1.1.0 under the implementations of 1.2.0 and the reverse: the directory of the root follows a program of another length.

Slab 1.2.0 shortened the key contracts by 870 bytes per slab on Osaka and 1,798 bytes per contract in the Bogota profile, at the same execution gas. Per key: 20,493,388.68 to 19,762,136.68 gas on Osaka (−3.57 %) and 147,250,060.60 to 141,710,711.60 in the Bogota profile (−3.76 %). The break-even against the generic verifier moves from 27 to 26 and from 70 to 68 transactions.

## What comes from tail

| Tail step | In the slab layouts |
|---|---|
| 1. Tail in the host frame, inline inverse | Used. The inverse reads row 0 where the slabs returned it; rows 1 to 5 are copied over it, 20 copies of 16 words. |
| 2. Terminal in place (G) | Not used. The terminal is a call in both layouts. See the leads. |
| 3. Marked SHAKE256 (G) | Used as is. |
| 4. Compact rows | Does not apply. The three twist constants are pushed once per quartet for the six rows, and the t1 pair constants need 13 bytes because one of their two masks is gone. |
| 5. Fragments (Osaka) | Does not apply. Four accounts is the floor for 91,744 bytes of slabs. |

## Layout

| Runtime | Bytes | Spare | Content (offset) |
|---|---:|---:|---|
| DFQ65X2 | 24,438 | 138 | host, forward (1,037), tail with the inverse (13,182) |
| Terminal of DFQ65X2 | 22,406 | | own account, built by the constructor from [DFQConstants.sol](DFQConstants.sol) |
| DFQ65G2 | 64,141 | 1,395 | host, SHAKE256 helper (1,130), terminal (18,308), forward (40,715), tail with the inverse (52,860) |
| Key contract of DFQ65X2 | 22,896 | | one slab; the root adds three addresses and tr (160 bytes) |
| Key contract of DFQ65G2 | 45,728 | | two slabs; the root adds one address and tr (96 bytes) |

**Records.** The terminal takes the 12,288 bytes of forward outputs at ZS, as the DFX terminal does, and returns 64 records of 204 bytes over them, one per quartet n. A record holds four Z words at offsets 96, 32, 160 and 64 (coefficients 4n to 4n+3; a Z word packs the five responses at a pitch of 49 bits) and two challenge pair words at offsets 0 and 128. A pair word holds c[4n+odd] at bit 0 and c[4n+odd+2] at bit 80, and nothing else.

**Slab.** Slab s owns the 3,264 bytes of records 16s to 16s+15. For each quartet it takes three constants, pushes three twist multipliers, loads the six words of the record and keeps the twelve values on the stack. The first quartet of a contract pushes the three constants (bias, mask and q, 61 bytes). Every other quartet copies them from the quartet below with three DUP12: the gas of three pushes, 58 bytes less. Each of the six rows then costs four Kronecker products for the matrix (a 29-byte key constant times a Z word, shifted right by 207 bits), two products for the challenge (a 13-byte pair of t1 times a pair word) and the two inverse stages that DFX already precomposes in its rows. The key constants carry the factor 2^11 that DFX kept in the Z words, so the terminal skips one shift per Z word.

**Three-limb multipliers.** A pair product leaves its cross terms in bits 80 to 127, between the two lanes. DFX and the tail rows mask them after each product. Here the sum S of the two pairs keeps them: the multipliers of the two outputs read from S are k0 + k1·2^96 + k2·2^176 with k0 + k1·2^96 = 0 modulo q, which gives the cross-term limb the weight zero once the product is truncated to 256 bits and reduced. Only the difference D is masked, once per row and quartet. `gen.py` asserts the bounds: every partial product is either below 2^256 as a whole or a multiple of 2^256.

**Rows.** A slab returns six rows over its own records, 544 bytes apart: a free word, then 16 words of four 64-bit lanes (`return(32, 3232)` for one slab, `return(32, 6496)` for two). The free word takes the zero bytes that the first lane stores of the row write below it.

**Tail.** [tail/tailgen.py](../tail/tailgen.py) calls the terminal, then every key contract once. The 64 row loads of the inline inverse are moved to the addresses of row 0 in the four slab regions ([tail/kernels.py](../tail/kernels.py): `inverse_inline` with `rows`); its work area and its hint word stay where tail puts them. Before the inverse of row i, the tail copies the 16 words of row i of each slab over row 0.

## Checks

`check.py` compares the kernels with DF and DFX in pyrevm:

* terminal: 64 inputs, every Z lane and challenge lane equal to the DF terminal, pair words clean, nothing else written (gas 46,428 to 45,143);
* slabs: 16 random keys, six rows, 64 quartets, the lanes of the six DF row programs for the same public matrix, for both shapes (gas 96,564 to 90,800 with four contracts and 90,870 with two);
* slabs at the bounds: 96 patterns with every key constant at q−1 and the inputs at 0 or q−1, against an integer model of the two inverse stages;
* inverse: 64 rows per layout, the inline inverse with its loads at the slab addresses against the committed inverse, with random bytes in the work area where the committed kernel has the row.

`run.sh` runs the functional suite of glam on both layouts and checks the return value of every call: valid, modified digest, FIPS 204 with and without context, modified and short signature, other key, the boundary transcripts of glam and tail (30, 70 and 64 vectors), `pk` and `setKey` reverts, direct calls to the implementation at 20 lengths. [scen.mjs](scen.mjs) adds three cases that only a slab key has: key contracts 0 and 1 exchanged (every call succeeds, the result is 0xffffffff), a child address without code (revert), and the proxy of one key pointed at the root of another (0xffffffff). [random.mjs](random.mjs) adds 8 fresh keys with 24 transcripts each (message of 0 to 300 bytes, context of 0 to 255 bytes), valid and with one flipped bit anywhere, in c_tilde or in the hint section; the expected results come from `@noble/post-quantum`. The committed logs use a fixed seed and `SEED=os` draws another one.

The six tail artifacts are byte for byte those of tail 1.0.0 after the changes to its modules (`sha256sum -c tail/checksums`).

## Trust and limits

Gas figures come from `glam/ksbench` (revm 43, OSAKA and AMSTERDAM rule sets), which reproduces the committed Geth b3564aed figures of the DFX layouts. The slab figures have not been replayed with Geth.

The terminal and the slab arithmetic are new code. `check.py` compares them with the DF programs on random and extreme inputs; nothing is proven, and the Lean artefacts of the repository do not cover them. No audit.

The trust model of the rows is unchanged: nothing on chain authenticates the directory or the slab code against the public key. Bind the code hashes of every key contract to the intended key and protect writes to slot zero. The 65 hosts check return sizes but not the code length of the root.

Kernel mode, the routes and the residual path are those of [tail](../tail/README.md#kernel-mode).

## Leads not taken

* Inverse as a call on a window of the arena, without any copy. Built and measured: 503,859.47 on Osaka and 495,312.47 in the Bogota profile, 1,185 and 1,258 gas more than the copies. A fresh frame pays again for the work area of the inverse at each call.
* Terminal in the host frame for DFQ65G2. Z words in place as in tail, pair words one slot above their inputs with the quartets taken downwards. The first key contract then needs 6,528 bytes of new memory for its rows. About 1,600 gas saved and 700 to 1,000 paid in memory. Estimated, not built.
* One copy per row and contract in DFQ65G2, with the two slabs of a contract side by side in each row: 120 gas. Not built.
* t1 pair constants of 12 bytes with their high lane at bit 73, the lowest bit for which the three-limb multipliers still cancel the cross terms: 576 bytes per key, same gas. Not built.
* t1 pair constants of 9 bytes as in the tail rows, with both masks: 3,072 bytes less per key and 2,304 gas more per verification. Not built.
* SHAKE256 is 187,421 of 502,911 gas (nine permutations). The helper is not modified.
* Z lanes on byte boundaries with a modular dot product. The terminal would save about 3,070 gas and the slabs would lose as much. Estimated from opcode counts.
* A sixth Kronecker lane for the challenge needs 294 bits.
* Terminal merged into the slabs: about a third more key code, which is what installation pays for.
* Three key contracts on Osaka: 64 quartets take 91,584 bytes.
* 44 and 87. Their rows fold the challenge into the Kronecker word and have no pair products, so they need their own slab generator. Not built, not measured.

## Reproduction

From `bench/key-specific`, after the DFX65, levels, glam and tail replays, with the `.venv` of the [replay](../README.md#replay):

```bash
python3 slab/gen.py
python3 tail/build.py
sha256sum -c tail/checksums slab/checksums
python3 slab/check.py
bash slab/run.sh
```

`gen.py` writes the terminal, the slab templates and the constructor constants. `tail/build.py` builds the six tail implementations and `artifacts/DFQ65X2.bin`, `artifacts/DFQ65G2.bin`. `run.sh` writes one log per configuration in `slab/logs` and [results.py](results.py) prints the tables above and `logs/summary.csv`.
