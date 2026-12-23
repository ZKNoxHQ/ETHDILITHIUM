# Key slabs for ML-DSA-65

Experimental key format for the key-specific ML-DSA-65 verifier, built into the [tail](../tail/README.md) layouts. DFX and the tail layouts compile a public key into one program per row of the matrix. A slab is a program that evaluates 16 consecutive quartets of coefficients for the six rows together. The six inputs of a quartet are loaded once and used by the six rows.

* **DFQ65X2** (Osaka, 24,576-byte code). The X2 layout of tail with four key contracts of one slab. The SHAKE256 helper and the terminal keep their own accounts.
* **DFQ65G2** (Bogota profile, 65,536-byte code under EIP-7954). The G2 layout of tail with two key contracts of two slabs.

In the Bogota profile, [deep](../deep/README.md) adds DFQ65G3: the same layout and the same key contracts as DFQ65G2, with a forward kernel that needs EIP-8024 (478,832.47 gas).

Everything else is shared with tail: the host derived from the committed one, the constant memory map, the tail program in the host frame with the inline inverse, the SHAKE256 marker word of G, the linker and the harness. `layout(65, fork, 'slabs')` of [tail/layout.py](../tail/layout.py) selects the slab key and `tail/build.py` builds both implementations. This directory holds what is specific: the terminal with quartet records, the slab templates and the key compilers. The public ABI is unchanged: `pk` is empty, `setKey` reverts, slot zero of the account holds the root key contract. ML-DSA-44 and ML-DSA-87 are not ported; tail covers them with rows.

## Verification

Mean gas over the 100 keys and signed 32-byte digests of the committed benchmarks, through a cold ERC-1967 proxy. DFX and G are read from [glam/logs](../glam/logs), DFX65X2 and DFX65G2 from [tail/logs](../tail/logs).

| Fork | Layout | Execution | Saved | Receipt | Key contracts | Key code, bytes |
|---|---|---:|---:|---:|---:|---:|
| Osaka | DFX | 517,423.47 | | 592,227.87 | 6 | 109,838 |
| Osaka | DFX65X2 | 511,797.47 | 5,626.00 | 586,601.87 | 5 | 100,400 |
| Osaka | DFQ65X2 | 491,426.47 | 25,997.00 | 566,230.87 | 4 | 88,456 |
| Bogota | DFX | 521,123.47 | | 589,927.87 | 6 | 109,838 |
| Bogota | G | 505,567.47 | 15,556.00 | 574,371.87 | 2 | 109,744 |
| Bogota | DFX65G2 | 499,026.47 | 22,097.00 | 567,830.87 | 2 | 100,208 |
| Bogota | DFQ65G2 | 482,816.47 | 38,307.00 | 551,620.87 | 2 | 88,148 |

The slab key saves 20,371.00 gas against the tail rows on Osaka and 16,210.00 in the Bogota profile. The 484,000 target of [DETAILS.fr.md](../DETAILS.fr.md) is 7,426 gas away on Osaka. In the Bogota profile DFQ65G2 is below it for each of the 100 keys (482,259 to 483,494), and DFQ65G3 of [deep](../deep/README.md) is 3,984.00 lower.

Execution after each step:

| Step | Osaka | Bogota |
|---|---:|---:|
| DFX on Osaka, G in the Bogota profile | 517,423.47 | 505,567.47 |
| Slabs on the committed hosts (slab 1.0.0, no longer built) | 503,947.47 | 496,670.47 |
| Slabs in the tail layouts, each row copied to the work area of the inverse | 502,914.47 | 494,294.47 |
| The inverse reads row 0 where the slabs returned it | 502,674.47 | 494,054.47 |
| Slab outputs by MULMOD, high lane of a pair kept where its product leaves it (slab 1.3.0) | 495,966.47 | 487,342.47 |
| Z lanes of the terminal by MULMOD and overlapping stores (slab 1.3.0) | 491,426.47 | 482,816.47 |

Gas of the first verification by component (`ksbench profile`, key 0). The host frame holds the tail, the six inverse transforms and the first accesses; in DFX65G2 it also holds the terminal.

| Component | DFX65X2 | DFQ65X2 | DFX65G2 | DFQ65G2 |
|---|---:|---:|---:|---:|
| Proxy | 5,435 | 5,435 | 5,835 | 5,835 |
| Host frame | 88,741 | 86,955 | 121,800 | 77,465 |
| Hint parser | 1,710 | 1,710 | 1,716 | 1,716 |
| Forward transform of the five responses | 73,240 | 73,240 | 73,270 | 73,270 |
| Challenge transform | 12,237 | 12,237 | 12,243 | 12,243 |
| Terminal, where it is a call | 46,516 | 40,573 | | 40,703 |
| Rows or slabs | 96,734 | 84,092 | 96,750 | 84,172 |
| SHAKE256 | 187,421 | 187,421 | 187,649 | 187,649 |
| Total | 512,034 | 491,663 | 499,263 | 483,053 |

Cold accounts per verification, besides the account itself: seven for DFQ65X2 (implementation, helper, terminal, four slabs) against eight for DFX65X2, three for DFQ65G2 as for DFX65G2.

## Deployment

Per-key figures are means over the same 100 keys, one creation transaction per contract, children first and then the root with its directory.

| Fork | Layout | Shared contracts | Per key | Against DFX | Largest key creation |
|---|---|---:|---:|---:|---:|
| Osaka | DFX | 13,704,070 | 23,642,277.36 | | 3,980,570 |
| Osaka | DFX65X2 | 13,685,955 | 21,665,872.96 | −8.4 % | 5,282,645 |
| Osaka | DFQ65X2 | 13,485,460 | 19,023,756.56 | −19.5 % | 4,782,113 |
| Bogota | DFX | 100,328,206 | 170,675,015.36 | | 28,734,328 |
| Bogota | G | 99,938,614 | 169,706,764.72 | −0.6 % | 84,928,155 |
| Bogota | DFX65G2 | 100,223,325 | 155,074,163.60 | −9.1 % | 77,612,094 |
| Bogota | DFQ65G2 | 98,406,940 | 136,420,454.48 | −20.1 % | 68,285,166 |

Against the generic verifier, with the committed generic receipts and the method of the root README:

| Fork | Layout | Key-specific tx | Gas saved per tx | Gas per key | Break-even with shared contracts in place |
|---|---|---:|---:|---:|---:|
| Osaka | DFX | 592,228 | 772,653 | 23,642,277 | 31 tx |
| Osaka | DFX65X2 | 586,602 | 778,279 | 21,665,873 | 28 tx |
| Osaka | DFQ65X2 | 566,231 | 798,650 | 19,023,757 | 24 tx |
| Bogota | G | 574,372 | 2,103,284 | 169,706,765 | 81 tx |
| Bogota | DFX65G2 | 567,831 | 2,109,825 | 155,074,164 | 74 tx |
| Bogota | DFQ65G2 | 551,621 | 2,126,035 | 136,420,454 | 65 tx |

A key installed for DFX, G or the tail rows cannot be reused. Compile it with [key.mjs](key.mjs) (DFQ65X2) or [keyg.mjs](keyg.mjs) (DFQ65G2) and deploy it again. The same holds between versions of slab: the directory of the root follows a program whose length changed in 1.2.0 and 1.3.0, and 1.3.0 also changed the records, the pair words and the scale of every constant.

Per key, slab 1.1.0 cost 20,493,388.68 gas on Osaka and 147,250,060.60 in the Bogota profile. Chaining the constants (1.2.0) brought 19,762,136.68 and 141,710,711.60 at the same execution gas. Slab 1.3.0 brings 19,023,756.56 and 136,420,454.48 with 11,248.00 and 11,238.00 gas less per verification. The break-even against the generic verifier went from 27 to 24 transactions on Osaka and from 70 to 65 in the Bogota profile.

## What comes from tail

| Tail step | In the slab layouts |
|---|---|
| 1. Tail in the host frame, inline inverse | Used. The inverse reads row 0 where the slabs returned it; rows 1 to 5 are copied over it, 20 copies of 16 words. |
| 2. Terminal in place (G) | Not used. The terminal is a call in both layouts. See the leads. |
| 3. Marked SHAKE256 (G) | Used as is. |
| 4. Compact rows | Does not apply. The three multipliers are pushed once per quartet for the six rows, and the t1 pair constants need 13 bytes because their products are not masked. |
| 5. Fragments (Osaka) | Does not apply. Four accounts is the floor for 88,456 bytes of slabs. |

## Layout

| Runtime | Bytes | Spare | Content (offset) |
|---|---:|---:|---|
| DFQ65X2 | 24,438 | 138 | host, forward (1,037), tail with the inverse (13,182) |
| Terminal of DFQ65X2 | 21,853 | | own account, built by the constructor from the 4,370-byte seed of [DFQConstants.sol](DFQConstants.sol) |
| DFQ65G2 | 63,588 | 1,948 | host, SHAKE256 helper (1,130), terminal (18,308), forward (40,162), tail with the inverse (52,307) |
| Key contract of DFQ65X2 | 22,074 | | one slab; the root adds three addresses and tr (160 bytes) |
| Key contract of DFQ65G2 | 44,026 | | two slabs; the root adds one address and tr (96 bytes) |

**Records.** The terminal takes the 12,288 bytes of forward outputs at ZS, as the DFX terminal does, and returns 64 records of 207 bytes over them, one per quartet n. A record holds four Z words at offsets 64, 0, 96 and 32 (coefficients 4n to 4n+3; a Z word packs the five responses at a pitch of 49 bits) and two challenge pair words at offsets 143 and 175. A pair word holds c[4n+odd] at bit 0 and c[4n+odd+2] at bit 120, and nothing else. The bytes 128 to 142 are zero.

**Terminal.** An output of a quartet is one constant K applied to the five response words and to the challenge word: four lanes at a pitch of 64 bits in, one residue out. The DFX terminal computes `(word * K mod 2^256) mod q`, shifts the residue to its lane and ORs it into the Z word: MUL, MOD, a shift and an OR per lane, then one store per Z word. Here a lane is `MULMOD(word, K, q*2^H)` and a store. K has four limbs at a pitch of 64 bits. The products of a lane and a limb whose indices add up to three or more are multiples of 2^H. The others lie below 2^H, so the result is zeros, the residue in bits H to H+22, and those products under it. `MSTORE` writes that word a few bytes after the Z word (0, 8, 14, 20 and 26), which puts the residue on its lane. The five lanes are stored from the top one down: each store overwrites what the one before left under its residue. Four things make the lanes land on a pitch of 49 bits, which is not a whole number of bytes:

* the modulus differs by lane: H is 196, 211, 210, 209 and 208;
* a response word is loaded two bytes late for the last four lanes, which shifts it left by 16 bits, and K is shifted by 4 bits;
* a store can only overwrite whole bytes, so up to four bits under a residue must already be zero. The limbs of K are chosen for that: the terminal is free to return any fixed multiple phi of a residue, and phi is taken so that the three low limbs are small (a short vector of a lattice of dimension three, found by reduction and a small enumeration in `gen.py`). The products under the residue then stay at least seven bits below it;
* the last store of a Z word leaves 26 bytes behind it. The next Z word of the record, or the high lane of the even pair, is written over them.

A Z word costs five MULMOD and five stores, 115 gas against 137. The challenge lanes take the same MULMOD and a shift right, then a store as before: 26 gas against 22. The five moduli stay at the bottom of the stack and every read is within DUP16 (the deepest is DUP15), so the same terminal runs on Osaka.

**Scales.** Lane j of a Z word holds 2^j·phi times the residue of the DFX terminal, and a challenge lane holds phi times it. phi depends on the coefficient (256 values). The key compiler divides every constant of that coefficient by phi and lane j of a matrix constant by 2^j ([key.mjs](key.mjs), `transform` in `gen.py`).

**Slab.** Slab s owns the 3,312 bytes of records 16s to 16s+15. For each quartet it takes four constants (the modulus q·2^192, the mask of a dot product, the bias of a difference and the multiplier of output 1), pushes three multipliers, loads the six words of the record and keeps the thirteen values on the stack. The first quartet of a contract pushes the four constants. Every other quartet copies them from the quartet below with DUP13. The stack order keeps every value within 16 slots of the instruction that reads it, so the same template runs on Osaka.

**Pair words.** Each of the six rows costs four Kronecker products for the matrix (a 29-byte key constant times a Z word) and two products for the challenge (a 13-byte pair of t1 times a pair word). A matrix product leaves its dot product in its top lane. For the low coefficient of a pair it is shifted right by 207 bits. For the high coefficient it stays in place: the key constant is shifted by 5 bits instead of 11, the dot product sits at bit 201, and one mask clears the lanes under it and the six bits above it. The t1 pair has its second lane at bit 81 and the challenge pair at bit 120, so their product has lanes at 0 and 201 and two cross terms between bits 81 and 167. A pair word is the sum of the three. Slab 1.2.0 shifted the high dot product down to bit 160 and back up, two instructions more per pair. The key constants carry the factor 2^11 that DFX kept in the Z words.

**Outputs.** The sum S and the difference D of the two pair words hold a low lane, the cross terms J and a high lane at bit 201. An output is `MULMOD(X, k, q·2^192)` with k = ka + kb·2^112 + kc·2^192. Every partial product is either below 2^192, and their sum stays below 2^192, or a multiple of 2^192: lo·ka, J·ka and lo·kb·2^112 are of the first kind, all others of the second. With kb·2^112 + kc·2^192 = 0 modulo q the cross terms get the weight zero, the low lane the weight kc and the high lane the weight 2^9·ka. The result is the residue in bits 192 to 214 over 192 bits of the product. Stored at the first byte of its 8-byte lane, that word writes five zero bytes, the residue, and 24 bytes that the following stores overwrite. The four lanes of a word are therefore stored from the top one down, and the quartets upwards. No mask of D, no separate MOD, and one instruction for the multiplication and the reduction: slab 1.2.0 truncated the product to 256 bits with MUL, which kept the high lane under bit 183, and reduced it with MOD. `gen.py` asserts the bounds.

**Rows.** A slab returns six rows over its own records, 544 bytes apart: a free word, then 16 words of four 64-bit lanes (`return(32, 3232)` for one slab, `return(32, 6544)` for two). The free word takes the 24 bytes that the last store of the row above leaves behind its lane. The host reads the 16 words only. The rows take 3,264 bytes of a region; its last 48 bytes keep the end of the last record and are not read again.

**Tail.** [tail/tailgen.py](../tail/tailgen.py) calls the terminal, then every key contract once. The 64 row loads of the inline inverse are moved to the addresses of row 0 in the four slab regions ([tail/kernels.py](../tail/kernels.py): `inverse_inline` with `rows`); its work area and its hint word stay where tail puts them. Before the inverse of row i, the tail copies the 16 words of row i of each slab over row 0.

## Checks

`check.py` compares the kernels with DF and DFX in pyrevm:

* terminal: 64 inputs (every lane at zero, every lane at its bound, 62 random), every byte of the 64 records: each Z lane and challenge lane is the lane of the DF terminal times its factor, the Z and pair words are clean, nothing else is written (gas 46,428 to 40,573);
* slabs: 16 random keys, six rows, 64 quartets, the lanes of the six DF row programs for the same public matrix, for both shapes (gas 96,564 to 84,092 with four contracts and 84,172 with two). The slabs read the lanes with the factors of the terminal, the DF rows read them without;
* slabs at the bounds: 96 patterns with every key constant at q−1 and the inputs at 0 or q−1, against an integer model of the two inverse stages;
* inverse: 64 rows per layout, the inline inverse with its loads at the slab addresses against the committed inverse, with random bytes in the work area where the committed kernel has the row.

`run.sh` runs the functional suite of glam on both layouts and checks the return value of every call: valid, modified digest, FIPS 204 with and without context, modified and short signature, other key, the boundary transcripts of glam and tail (30, 70 and 64 vectors), `pk` and `setKey` reverts, direct calls to the implementation at 20 lengths. [scen.mjs](scen.mjs) adds three cases that only a slab key has: key contracts 0 and 1 exchanged (every call succeeds, the result is 0xffffffff), a child address without code (revert), and the proxy of one key pointed at the root of another (0xffffffff). [random.mjs](random.mjs) adds 8 fresh keys with 24 transcripts each (message of 0 to 300 bytes, context of 0 to 255 bytes), valid and with one flipped bit anywhere, in c_tilde or in the hint section; the expected results come from `@noble/post-quantum`. The committed logs use a fixed seed and `SEED=os` draws another one.

[mutate.py](mutate.py) changes one instruction or one constant of the generated code at a time: a DUP depth, a SWAP, an opcode, a load or store offset, a shift, one bit of a constant. Terminal: 683 mutants, 670 return other bytes on three inputs, 7 more on 24 other inputs (a wrong modulus changes its lane for about half of the inputs), and 6 read the second copy of the same modulus on the stack. Slab templates of both shapes, filled with a random key: 464 mutants each, all return other bytes. The log is [logs/mutants.txt](logs/mutants.txt).

On Osaka the constructor rebuilds the terminal from its seed and reverts unless the code hash is the one of the unrolled program.

The six tail artifacts are byte for byte those of tail 1.0.0 after the changes to its modules (`sha256sum -c tail/checksums`).

## Trust and limits

Gas figures come from `glam/ksbench` (revm 43, OSAKA and AMSTERDAM rule sets), which reproduces the committed Geth b3564aed figures of the DFX layouts. The slab figures have not been replayed with Geth.

The terminal and the slab arithmetic are new code. `check.py` compares them with the DF programs on random and extreme inputs; nothing is proven, and the Lean artefacts of the repository do not cover them. No audit. The terminal relies on the bound of the forward outputs that the DF terminal relies on (`scale_bounds`): above it, the products under a residue could reach the residue of a lane.

The trust model of the rows is unchanged: nothing on chain authenticates the directory or the slab code against the public key. Bind the code hashes of every key contract to the intended key and protect writes to slot zero. The 65 hosts check return sizes but not the code length of the root.

Kernel mode, the routes and the residual path are those of [tail](../tail/README.md#kernel-mode).

## Leads not taken

* Inverse as a call on a window of the arena, without any copy. Built and measured: 503,859.47 on Osaka and 495,312.47 in the Bogota profile, 1,185 and 1,258 gas more than the copies. A fresh frame pays again for the work area of the inverse at each call.
* Terminal in the host frame for DFQ65G2. The records are longer than their inputs (13,248 bytes for 12,288), so they need their own memory: the call and the copy of its result cost less than that memory. Not built.
* One copy per row and contract in DFQ65G2, with the two slabs of a contract side by side in each row: 120 gas. Not built.
* t1 pair constants of 12 bytes need their second lane at bit 73 or lower. The high dot product sits at bit 196 or higher and the challenge lane at bit 120 or lower, so the second lane of t1 is at bit 76 at least: 13 bytes.
* The four constants of a quartet read with DUPN in the Bogota profile instead of four copies: 12 gas less per quartet for about 26 bytes more. Not built (see [deep](../deep/DECISIONS.md)).
* SHAKE256 is 187,421 of 491,663 gas (nine permutations). The helper is not modified.
* Z lanes on byte boundaries with a modular dot product. The terminal no longer pays for the pitch of 49 bits, and the slabs would pay a MULMOD per matrix product.
* Challenge lanes without their shift. A pair word needs twelve zero bytes between its two lanes; a MULMOD leaves five above a residue and none under it.
* The matrix products of a pair without their shift and their mask (24 gas per row and quartet). The lanes under a dot product would have to fall where the multipliers give the weight zero, 40 bits wide: one lane of four.
* A sixth Kronecker lane for the challenge needs 294 bits.
* Terminal merged into the slabs: about a third more key code, which is what installation pays for.
* Three key contracts on Osaka: 64 quartets take 88,296 bytes.
* 44 and 87. Their rows fold the challenge into the Kronecker word and have no pair products, so they need their own slab generator. In a row program the MULMOD outputs alone do not pay: the gas is the same without a mask to remove, and three 27-byte multipliers per quartet repeat in every row. The high lane kept in place would save 12 gas per row and quartet there too. Not built, not measured. Their terminals pack the lanes with a shift and an OR as the DFX terminal of 65 does: the stores of this terminal would save about 22 gas per word of five lanes by opcode count. Not built: it changes the six tail artifacts.

## Reproduction

From `bench/key-specific`, after the DFX65, levels, glam and tail replays, with the `.venv` of the [replay](../README.md#replay):

```bash
python3 slab/gen.py
python3 tail/build.py
sha256sum -c tail/checksums slab/checksums
python3 slab/check.py | tee slab/logs/check.txt
python3 slab/mutate.py | tee slab/logs/mutants.txt
bash slab/run.sh
```

`gen.py` writes the terminal, the slab templates and the constructor seed of the Osaka terminal. `tail/build.py` builds the six tail implementations and `artifacts/DFQ65X2.bin`, `artifacts/DFQ65G2.bin`. `run.sh` writes one log per configuration in `slab/logs` and [results.py](results.py) prints the tables above and `logs/summary.csv`.
