# Key slabs

Experimental key format for the key-specific ML-DSA verifiers, built into the [tail](../tail/README.md) layouts. DFX and the tail layouts compile a public key into one program per row of the matrix. A slab key cuts the key code the other way: a key contract evaluates consecutive quartets of coefficients for all the rows together. The inputs of a quartet are loaded once and used by every row.

* **DFQ65X2**, **DFQ44X2**, **DFQ87X2** (Osaka, 24,576-byte code). The X2 layouts of tail with four, three and six key contracts. The SHAKE256 helper and the terminal keep their own accounts.
* **DFQ65G2**, **DFQ44G2**, **DFQ87G2** (Bogota profile, 65,536-byte code under EIP-7954). The G2 layouts of tail with two, one and three key contracts.

In the Bogota profile, [deep](../deep/README.md) adds DFQ65G3, DFQ44G3 and DFQ87G3: the same layouts and the same key contracts with a forward kernel that needs EIP-8024 (478,832.47, 407,964.04 and 634,904.28 gas).

Mean execution gas per verification, against the tail rows of the same fork, and the change of the per-key installation:

| Level | Fork | Tail rows | Execution | Slab key | Execution | Saved | | Per key |
|---|---|---|---:|---|---:|---:|---:|---:|
| 44 | Osaka | DFX44X2 | 433,184.04 | DFQ44X2 | **420,202.04** | 12,982.00 | −3.00 % | −10.9 % |
| 65 | Osaka | DFX65X2 | 511,797.47 | DFQ65X2 | **491,426.47** | 20,371.00 | −3.98 % | −12.2 % |
| 87 | Osaka | DFX87X2 | 675,545.28 | DFQ87X2 | **651,511.28** | 24,034.00 | −3.56 % | −15.0 % |
| 44 | Bogota | DFX44G2 | 423,193.04 | DFQ44G2 | **411,188.04** | 12,005.00 | −2.84 % | −11.3 % |
| 65 | Bogota | DFX65G2 | 499,026.47 | DFQ65G2 | **482,816.47** | 16,210.00 | −3.25 % | −12.0 % |
| 87 | Bogota | DFX87G2 | 662,153.28 | DFQ87G2 | **640,408.28** | 21,745.00 | −3.28 % | −15.3 % |

Everything else is shared with tail: the host derived from the committed one, the constant memory map, the tail program in the host frame with the inline inverse, the SHAKE256 marker word of G, the linker and the harness. `layout(level, fork, 'slabs')` of [tail/layout.py](../tail/layout.py) selects the slab key and `tail/build.py` builds the implementations. This directory holds what is specific: the terminals, the slab templates and the key compilers. The public ABI is unchanged: `pk` is empty, `setKey` reverts, slot zero of the account holds the root key contract.

The format was designed for 65, which the sections Verification to Layout describe. [ML-DSA-44 and ML-DSA-87](#ml-dsa-44-and-ml-dsa-87) gives the same tables for the two other levels and what differs in their arithmetic. The checks, the limits and the reproduction cover the three levels.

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

## ML-DSA-44 and ML-DSA-87

Generated by [gen4487.py](gen4487.py) and compiled by [key4487.mjs](key4487.mjs), which `key.mjs` and `keyg.mjs` export as `compiler(level)`. The forward engines, the hosts, the inverse transform and the tail are those of the tail layouts of each level. The terminal and the key contracts are new, and so is the last stage of the 44 inverse, UseHint and the packing of w1 ([pack44.py](pack44.py), described under Layout).

### Verification

Same keys, digests and proxy as above. X and G are read from [glam/logs](../glam/logs), the tail rows from [tail/logs](../tail/logs). Saved is against X on Osaka and against G in the Bogota profile.

| Level | Fork | Layout | Execution | Saved | Against the rows | Receipt | Key contracts | Key code, bytes |
|---|---|---|---:|---:|---:|---:|---:|---:|
| 44 | Osaka | X | 437,492.04 | | | 498,065.44 | 4 | |
| 44 | Osaka | DFX44X2 | 433,184.04 | 4,308.00 | | 493,757.44 | 3 | 58,532 |
| 44 | Osaka | DFQ44X2 | **420,202.04** | 17,290.00 | 12,982.00 | 480,775.44 | 3 | 52,206 |
| 44 | Bogota | G | 427,629.04 | | | 482,202.44 | 1 | |
| 44 | Bogota | DFX44G2 | 423,193.04 | 4,436.00 | | 477,766.44 | 1 | 58,489 |
| 44 | Bogota | DFQ44G2 | **411,188.04** | 16,441.00 | 12,005.00 | 465,761.44 | 1 | 51,898 |
| 87 | Osaka | X | 681,665.28 | | | 777,452.44 | 8 | |
| 87 | Osaka | DFX87X2 | 675,545.28 | 6,120.00 | | 771,332.44 | 7 | 162,151 |
| 87 | Osaka | DFQ87X2 | **651,511.28** | 30,154.00 | 24,034.00 | 747,298.44 | 6 | 137,660 |
| 87 | Bogota | G | 671,477.28 | | | 761,264.44 | 4 | |
| 87 | Bogota | DFX87G2 | 662,153.28 | 9,324.00 | | 751,940.44 | 3 | 161,975 |
| 87 | Bogota | DFQ87G2 | **640,408.28** | 31,069.00 | 21,745.00 | 730,195.44 | 3 | 137,198 |

Gas of the first verification by component (`ksbench profile`, key 0). The host frame holds the tail, the inverse transforms and the first accesses; in DFX44G2 it also holds the terminal.

| Component, 44 | DFX44X2 | DFQ44X2 | DFX44G2 | DFQ44G2 |
|---|---:|---:|---:|---:|
| Proxy | 5,257 | 5,257 | 5,657 | 5,657 |
| Host frame | 75,846 | 72,155 | 104,016 | 62,302 |
| Hint parser | 1,776 | 1,776 | 1,782 | 1,782 |
| Forward transform of the four responses | 59,084 | 59,084 | 59,108 | 59,108 |
| Challenge transform | 11,787 | 11,787 | 11,793 | 11,793 |
| Terminal, where it is a call | 38,851 | 32,921 | | 33,051 |
| Rows with their fragments, or slabs | 52,686 | 49,325 | 52,712 | 49,370 |
| SHAKE256 | 187,409 | 187,409 | 187,637 | 187,637 |
| Total | 432,696 | 419,714 | 422,705 | 410,700 |

| Component, 87 | DFX87X2 | DFQ87X2 | DFX87G2 | DFQ87G2 |
|---|---:|---:|---:|---:|
| Proxy | 5,702 | 5,702 | 6,102 | 6,102 |
| Host frame | 117,224 | 116,788 | 102,930 | 104,804 |
| Hint parser | 2,056 | 2,056 | 2,062 | 2,062 |
| Forward transform of the seven responses | 102,536 | 102,536 | 102,578 | 102,578 |
| Challenge transform | 12,737 | 12,737 | 12,743 | 12,743 |
| Terminal, two calls | 65,670 | 56,236 | 65,930 | 56,496 |
| Rows with their fragments, or slabs | 140,272 | 126,108 | 140,232 | 126,047 |
| SHAKE256 | 228,916 | 228,916 | 229,144 | 229,144 |
| Total | 675,113 | 651,079 | 661,721 | 639,976 |

The terminal gives 5,930 gas for 44 and 9,434 for 87, the key contracts 3,361 and 14,164 on Osaka. For 44 the host frame holds the four inverses with their new UseHint and packing stage, 1,021 gas less per row. The host frame also pays for the copies of the rows (below) and, for 87, for memory that the rows did not use: DFQ87G2 spends 1,874 gas more there than DFX87G2.

Cold accounts per verification, besides the account itself: six for DFQ44X2 (implementation, helper, terminal, three key contracts) as for DFX44X2, nine for DFQ87X2 against ten for DFX87X2, two for DFQ44G2 and four for DFQ87G2 as for the tail rows.

### Deployment

Per-key figures are means over the same 100 keys, one creation transaction per contract. Break-even is against the generic verifier with the shared contracts in place, as in the root README.

| Level | Fork | Layout | Shared contracts | Per key | Against the rows | Largest key creation | Generic tx | Key-specific tx | Break-even |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| 44 | Osaka | X | 13,080,463 | 14,106,377.28 | | 3,552,756 | 805,695 | 498,065 | 46 tx |
| 44 | Osaka | DFX44X2 | 13,126,692 | 12,631,503.52 | | 5,256,932 | 805,695 | 493,757 | 41 tx |
| 44 | Osaka | DFQ44X2 | 12,865,122 | 11,258,331.36 | −10.9 % | 3,886,057 | 805,695 | 480,775 | 35 tx |
| 44 | Bogota | G | 94,844,730 | 100,990,006.04 | | 100,990,820 | 1,538,968 | 482,202 | 96 tx |
| 44 | Bogota | DFX44G2 | 95,512,981 | 90,476,157.56 | | 90,476,990 | 1,538,968 | 477,766 | 86 tx |
| 44 | Bogota | DFQ44G2 | 93,683,608 | 80,280,898.40 | −11.3 % | 80,281,652 | 1,538,968 | 465,761 | 75 tx |
| 87 | Osaka | X | 12,733,697 | 37,772,505.76 | | 4,775,717 | 2,355,696 | 777,452 | 24 tx |
| 87 | Osaka | DFX87X2 | 12,846,371 | 34,888,239.00 | | 5,237,938 | 2,355,696 | 771,332 | 23 tx |
| 87 | Osaka | DFQ87X2 | 12,601,252 | 29,640,323.32 | −15.0 % | 5,132,138 | 2,355,696 | 747,298 | 19 tx |
| 87 | Bogota | G | 92,246,522 | 271,988,942.00 | | 68,183,195 | 4,653,976 | 761,264 | 70 tx |
| 87 | Bogota | DFX87G2 | 93,216,016 | 250,569,990.12 | | 94,060,514 | 4,653,976 | 751,940 | 65 tx |
| 87 | Bogota | DFQ87G2 | 91,878,368 | 212,354,757.48 | −15.3 % | 73,115,306 | 4,653,976 | 730,195 | 55 tx |

A key installed for DFX, X, G or the tail rows cannot be reused: compile it with `compiler(level)` of [key.mjs](key.mjs) on Osaka or of [keyg.mjs](keyg.mjs) in the Bogota profile and deploy it again.

### Layout

| Runtime | Bytes | Spare | Content (offset) |
|---|---:|---:|---|
| DFQ44X2 | 24,155 | 421 | host, engine (1,010), tail with the inverse (13,267) |
| Terminal of DFQ44X2 | 19,037 | | own account, built by the constructor from the 4,326-byte seed of [DFQConstants44.sol](DFQConstants44.sol) |
| DFQ44G2 | 60,529 | 5,007 | host, SHAKE256 helper (1,130), terminal (18,308), engine (37,346), tail with the inverse (49,603) |
| Key contracts of DFQ44X2 | 17,898, 17,090, 17,090 | | 22, 21 and 21 quartets; the root adds two addresses and tr (128 bytes) |
| Key contract of DFQ44G2 | 51,834 | | 64 quartets; the root adds tr (64 bytes) |
| DFQ87X2 | 24,464 | 112 | host, engine (1,010), tail with the inverse (15,507) |
| Terminal of DFQ87X2 | 17,470 | | own account, built from the 4,169-byte seed of [DFQConstants87.sol](DFQConstants87.sol), called twice |
| DFQ87G2 | 59,359 | 6,177 | host, SHAKE256 helper (1,130), terminal (18,308), engine (35,779), tail with the inverse (50,276) |
| Key contracts of DFQ87X2 | four of 23,618, two of 21,482 | | 11, 11, 11, 11, 10 and 10 quartets; the root adds five addresses and tr (224 bytes) |
| Key contracts of DFQ87G2 | 47,114, 44,978, 44,978 | | 22, 21 and 21 quartets; the root adds two addresses and tr (128 bytes) |

**Z words.** In 44 and 87 the challenge is one more lane of a Z word, and the key lane that meets it holds −t1. A quartet has no pair word and a row has no pair product. 44 has one Z word of five lanes per coefficient (the four responses and the challenge). 87 has two Z words of four lanes (responses 0 to 3, then responses 4 to 6 and the challenge) and two Kronecker products per coefficient, which are added. The lanes sit at a pitch of 49 bits with the lowest one at bit 0. The committed terminal of 87 returns its Z words shifted by 60 bits; here a late load of the slabs and their key constants carry that shift.

**Terminal.** The lanes are those of the 65 terminal: `MULMOD(word, K, q·2^H)` and a store, from the top lane down, with the factor phi of each coefficient in the key constants. 44 takes the five Z lanes of 65 as they are: H is 196, 211, 210, 209 and 208, the last four words are loaded two bytes late, K is shifted by 4 bits and the stores fall 0, 8, 14, 20 and 26 bytes after the Z word. For 87 the top lane is at bit 147, lower than a modulus can put a residue in a word stored at the Z word itself, because the products under a residue take up to 185 bits. That lane takes H = 194 and a shift right by 47 bits, 6 gas more. The three others take H = 210, 209 and 208 with K shifted by 2 bits, and stores 14, 20 and 26 bytes after the Z word. From the top lane down, the lanes of a Z word carry 1, 2, 4, 8 and 16 times phi for 44 and 1, 1, 2 and 4 times phi for 87. Gas: 32,921 against 38,851 for 44, 28,118 per call against 32,835 for 87. Both run on Osaka, where the constructor rebuilds them from a seed with [SlabTerminal.sol](SlabTerminal.sol) and checks the code hash.

**Slab.** Per quartet the stack holds four constants (the modulus q·2^192, the mask of a dot product, the bias of a difference and the multiplier 2^192 of output 1), three multipliers of 27 bytes and the Z words of the quartet, four for 44 and eight for 87: eleven or fifteen values. The first quartet of a contract pushes the constants and every other quartet copies them from the quartet below with DUP11 or DUP15. Every read stays within DUP16, so the templates run on Osaka.

For each pair of a row, the dot product of the high coefficient stays where its product leaves it, under one mask, and the dot product of the low coefficient is shifted right by 207 bits. For 44 the key constants (29 bytes) are shifted by 5 and 11 bits, which puts the high dot product at bit 201 as for 65. For 87 a Z word is loaded seven bytes late, which shifts it left by 56 bits; the constants (22 bytes) are shifted by 0 and 4 bits and the high dot product is at bit 203. The seven bytes that such a load takes behind its Z word are the top of the next one, which is zero. The sum S and the difference D of the two pairs have a low lane and a high lane and no cross term, so a multiplier has two limbs, k = ka + kc·2^192, and an output is `MULMOD(X, k, q·2^192)` stored at the first byte of its lane, as for 65. Slabs: 49,325 gas with three contracts and 49,370 with one against 52,560 for the four rows of 44, and 126,108 with six contracts and 126,047 with three against 139,936 for the eight rows of 87.

**Quartets per contract.** A contract holds as many quartets as its code limit allows: 808 bytes per quartet for 44 and 2,136 for 87.

**Records and rows, 44.** The terminal returns 64 records of 136 bytes over the 10,240 bytes of its input: four Z words at offsets 64, 0, 96 and 32, then eight bytes that take what the last store of the record leaves. A key contract owns the records of its quartets and returns its four rows over them, a free word and then one word per quartet for each row: 128 bytes per quartet and 96 more, in the 136 bytes per quartet that it owns. Nothing is written beyond the forward outputs.

**Records and rows, 87.** The two terminal calls return 64 records of 128 bytes each, in two blocks of 8,192 bytes. A key contract reads from its first word of the first block to its last word of the second. It returns eight rows, 256 bytes per quartet and at least seven free words, which is more than its 256 bytes per quartet of input. The contracts are called from the last one down. A call hands its input over before its output comes back, so an output may cover any Z word that has been read, its own included. `place` of [tail/layout.py](../tail/layout.py) tries every choice of the outputs that stay in the first block and packs each area by increasing offset, which gives the lowest end: 20,288 bytes after ZS on Osaka and 22,208 in the Bogota profile, against 26,560 and 25,344 when the outputs follow each other behind the second block. That is 1,237.00 and 622.00 gas of memory. An output placed in the first block leaves the first Z word of its own contract alone: the contract below reads the top bytes of that word, which are zero, behind its own last word. `slab_shape` asserts it, with the rule that an output covers no unread word and no other output.

**Row copies.** As for 65, the inline inverse reads row 0 where the contracts returned it and the words of the other rows are copied over it: 9 copies for DFQ44X2, 3 for DFQ44G2, 21 for DFQ87G2 and 42 for DFQ87X2. On Osaka the 42 copy sequences of 87 do not fit: with them the runtime is 24,732 bytes for a limit of 24,576. The six contracts of DFQ87X2 therefore return their rows the same distance apart, 384 bytes (the two contracts of ten quartets get one more free word per row), and the tail copies the six runs of a row with one subroutine that takes the distance of the row: 268 bytes less, about 65 gas more per row by opcode count.

**UseHint and packing, 44.** The inverse of 44 ends with UseHint and the packing of w1 at six bits per coefficient. The committed stage, from the Verity matrix tail of `levels/`, works on two words at a time, eight coefficients. [pack44.py](pack44.py) emits the same stage on eight words at a time. Run alone behind a copy of the row (`check_pack44.py`), the committed stage takes 5,625 gas and the new one 4,604: 1,021 less per row, which is the 4,084.00 gas per verification of the tables above. The six inverse layers before it are the committed code, byte for byte.

* Gather. A word V takes the 32 quotients of eight words, one per byte. As in the committed stage, a word is loaded four bytes early, which brings the top 32 bits f of each lane to its low half, and multiplied by 88: the quotient is floor(88 f / 2^32). The multiplier 88·2^e puts it at a byte of the lane, one mask keeps its seven bits, and the eight words are added. Four of them go through a second accumulator that is shifted right by 32 bits.
* Hints. The 256 hint bits of the row are permuted once, by six delta swaps, so that the hints of an octet of words are the low bits of its 32 bytes, one octet per bit of the byte. `x = (v xor h) + 1` then runs on 32 coefficients.
* Fold. w1 is `(x >> 1) mod 44` and 88 is the only value of x to reduce. `x + 40` carries into bit 7 of its byte for that value alone, and 88 times that bit is XORed into x.
* Pack. Two consecutive words give six bytes. When the first word sits 24 bits above the second in every lane, two masked products put the eight fields at their bits and one XOR joins them. A search over the distances found two products for this one only. Three pairs of an octet are 8 bits apart and come out by shifting V. The words of the fourth pair are 8 bits apart: a shift, a mask and a product by 2^16 + 1 put them 24 bits apart, with two more copies in bytes that the products do not read. Each pair is stored six bytes after the one before.

By opcode count the stage takes 4,192 gas per row against 5,213: 1,880 for the gather, 384 for the hints, 256 for the fold, 1,631 for the packing and 41 for its constants and its return. It keeps twelve constants and the permuted mask on the stack and leaves 16 words per row where the committed stage leaves 9; every read is within DUP16, so it runs on Osaka. It takes 2,224 bytes against 2,214. `layout(44, fork, 'slabs')` selects it (`pack`), and `inverse_inline` of [tail/kernels.py](../tail/kernels.py) links it behind the committed transform. The tail rows DFX44X2 and DFX44G2 keep the committed stage. 65 and 87 pack four bits per coefficient and read the quotient from the top five bits of a lane, which a load at an odd address puts at its byte: 1,664 and 1,673 gas per row by the same count. Their stage is unchanged. The key contracts and the terminal do not change: a key installed for slab 1.4.0 is read as it is.

## Checks

`check.py` compares the kernels of 65 with DF and DFX in pyrevm:

* terminal: 64 inputs (every lane at zero, every lane at its bound, 62 random), every byte of the 64 records: each Z lane and challenge lane is the lane of the DF terminal times its factor, the Z and pair words are clean, nothing else is written (gas 46,428 to 40,573);
* slabs: 16 random keys, six rows, 64 quartets, the lanes of the six DF row programs for the same public matrix, for both shapes (gas 96,564 to 84,092 with four contracts and 84,172 with two). The slabs read the lanes with the factors of the terminal, the DF rows read them without;
* slabs at the bounds: 96 patterns with every key constant at q−1 and the inputs at 0 or q−1, against an integer model of the two inverse stages;
* inverse: 64 rows per layout, the inline inverse with its loads at the slab addresses against the committed inverse, with random bytes in the work area where the committed kernel has the row.

[check4487.py](check4487.py) does the same for 44 and 87, against the committed terminals and row programs of `levels/` ([logs/check4487.txt](logs/check4487.txt)):

* terminal: 64 inputs per level (every lane at zero, every lane at its bound, 62 random), every Z word: each lane is the lane of the committed terminal times its factor and every other bit of the word is zero;
* slabs: 16 keys per level (all-zero and all-maximal tables and inputs first), every row and quartet, for every contract of both forks: the word of the committed row program compiled from the same key table. The input of a contract holds random bytes wherever it has no Z word of its own, the padding of the 44 records and for 87 everything between its two blocks, except the seven bytes that the layout guarantees to be zero;
* slabs at the bounds: every lane of every key constant at q−1, which no key table gives, with the lanes of each coefficient of a quartet at 0 or q−1 (16 patterns, the two pair words at their extremes in turn), then random lanes and a random table. An integer model of the two inverse layers must return the same words; its intermediate values stay below 2^256 and its outputs are the residues that the weights of the committed rows give (9,728 words for 44, 19,456 for 87);
* inverse: 64 rows per level and fork, the inline inverse with its loads where the tail leaves row 0;
* host: the slab phase of the tail replayed on a memory image, 4 keys per level and fork. The key contracts are called in the order and on the windows of `tail/layout.py`, their outputs are written where it puts them, over random bytes behind the Z words, and the rows are copied as the tail copies them. The 64 words that the inverse reads must be those of the committed row, for every row. For 87 the assertions of the layout must also reject five wrong placements of the outputs, each for its rule.

`run.sh` runs the functional suite of glam on the six layouts and checks the return value of every call: valid, modified digest, FIPS 204 with and without context, modified and short signature, other key, the boundary transcripts of glam and tail (30 and 64 vectors per level, and 70 of glam for 65), `pk` and `setKey` reverts, direct calls to the implementation at 20 lengths. [scen.mjs](scen.mjs) adds three cases that only a slab key has: two key contracts of the same size exchanged (every call succeeds, the result is 0xffffffff), a child address without code (revert), and the proxy of one key pointed at the root of another (0xffffffff). The key of DFQ44G2 is one contract and has the last case only. [random.mjs](random.mjs) adds 8 fresh keys per level with 24 transcripts each (message of 0 to 300 bytes, context of 0 to 255 bytes), valid and with one flipped bit anywhere, in c_tilde or in the hint section; the expected results come from `@noble/post-quantum`. The committed logs use a fixed seed and `SEED=os` draws another one.

[mutate.py](mutate.py) changes one instruction or one constant of the generated code at a time: a DUP depth, a SWAP, an opcode, a load or store offset, a shift, one bit of a constant. Terminal of 65: 683 mutants, 670 return other bytes on three inputs, 7 more on 24 other inputs (a wrong modulus changes its lane for about half of the inputs), and 6 read the second copy of the same modulus on the stack. Slab templates of both shapes, filled with a random key: 464 mutants each, all return other bytes. The log is [logs/mutants.txt](logs/mutants.txt). [mutate4487.py](mutate4487.py) applies the same mutants to the terminals of 44 and 87 (644 and 684 mutants, 3 and 5 of them need the 24 other inputs) and to the seven templates of their key contracts (474 to 484 mutants each, the multipliers included). None returns the reference bytes ([logs/mutants4487.txt](logs/mutants4487.txt)).

[check_pack44.py](check_pack44.py) runs the stage of `pack44.py` and the stage of the committed 44 inverse alone, on the same 64 words and hint mask ([logs/check_pack44.txt](logs/check_pack44.txt)). Both must return the bytes that UseHint and the w1 packing of FIPS 204 give on the quotients, and so must the integer model of the generator:

* every quotient from 0 to 87 on the 256 coefficients, hints all clear and all set, the fraction at the low end, at the high end and inside the interval of its quotient (528 rows);
* one coefficient at a time, for the 256 positions, at the quotients 0, 1, 42, 43, 85, 86 and 87, with and without its hint, the 255 others at 0 or at 87 (7,168 rows);
* 2,000 random rows and masks;
* the committed transform followed by the new stage against the committed inverse, on 250 canonical rows: in calldata form, inline, and inline with its 64 loads where the slabs of both forks return row 0;
* memory and stack: both stages read the 64 words and the mask and write the bytes 0 to 217;
* every single change of the stage on 40 inputs. 1,846 changes of an instruction (a DUP depth, a SWAP, an opcode, a one-byte operand, an address): 1,838 return other bytes, and 8 put 89 in place of 88 in a fold, which leaves a low bit that no product reads. 1,026 cleared bits of the constants: all return other bytes. 4,526 set bits of the constants: 858 return the same bytes, each one under a rule written in the script (a mask bit over a bit that is always zero or that nothing reads, a copy that the rule of the generator accepts).

On Osaka the constructor rebuilds the terminal from its seed and reverts unless the code hash is the one of the unrolled program.

The six tail artifacts are byte for byte those of tail 1.0.0 after the changes to its modules, the 65 artifacts are those of slab 1.3.0, and the 87 artifacts, the terminals and the slab templates of the three levels are those of slab 1.4.0 (`sha256sum -c tail/checksums slab/checksums deep/checksums`).

## Trust and limits

Gas figures come from `glam/ksbench` (revm 43, OSAKA and AMSTERDAM rule sets), which reproduces the committed Geth b3564aed figures of the DFX layouts. The slab figures have not been replayed with Geth.

The terminals, the slab arithmetic and the UseHint and packing stage of 44 are new code. `check.py`, `check4487.py` and `check_pack44.py` compare them with the committed programs on random and extreme inputs; nothing is proven, and the Lean artefacts of the repository do not cover them. No audit. In the slab layouts of 44 the last 2,214 bytes of the inverse no longer come from the Verity matrix tail. The new stage takes the quotient of a lane from its top 32 bits, as the committed stage does, and relies on the same accuracy of the transform outputs. The terminals rely on the bound of the forward outputs that the committed terminals rely on (`scale_bounds`): above it, the products under a residue could reach the residue of a lane.

The correctness of the 87 layouts also rests on where the host puts the outputs of the key contracts, since they cover Z words. The rules are assertions of `tail/layout.py`: no unread word, no other output, zeros behind the last word of the first block of each contract. The host replay of `check4487.py` fails when an output covers an unread word or another output. It does not fail when an output starts on the first word of its own contract in the first block: the contract below then reads two bytes of a residue in place of zeros, and these stay under the lanes it uses. That third rule is held by its assertion only.

The trust model of the rows is unchanged: nothing on chain authenticates the directory or the slab code against the public key. Bind the code hashes of every key contract to the intended key and protect writes to slot zero. The 65 hosts check return sizes but not the code length of the root; the 44 and 87 hosts check both, as their tail layouts do.

Kernel mode, the routes and the residual path are those of [tail](../tail/README.md#kernel-mode). In the Bogota profile the slab layouts call their terminal, so a direct call to the implementation whose first three bytes are zero and whose length is exactly 12,288 (65), 10,240 (44) or 8,192 (87) bytes reaches it, and one of 800 bytes reaches the raw permutation. Both are pure functions of their input.

## Leads not taken

* Inverse as a call on a window of the arena, without any copy. Built and measured: 503,859.47 on Osaka and 495,312.47 in the Bogota profile, 1,185 and 1,258 gas more than the copies. A fresh frame pays again for the work area of the inverse at each call.
* Terminal in the host frame for DFQ65G2. The records are longer than their inputs (13,248 bytes for 12,288), so they need their own memory: the call and the copy of its result cost less than that memory. Not built.
* One copy per row and contract in DFQ65G2, with the two slabs of a contract side by side in each row: 120 gas. Not built.
* t1 pair constants of 12 bytes need their second lane at bit 73 or lower. The high dot product sits at bit 196 or higher and the challenge lane at bit 120 or lower, so the second lane of t1 is at bit 76 at least: 13 bytes.
* The four constants of a quartet read with DUPN in the Bogota profile instead of four copies: 12 gas less per quartet for about 26 bytes more. Not built (see [deep](../deep/DECISIONS.md)).
* SHAKE256 is 187,421 of 491,663 gas (nine permutations). The helper is not modified.
* w1 handed to the helper in the byte order of its sponge, each group of four bytes reversed. The helper would read the w1 words without their byte reversal, 53 gas per word by opcode count: 24 words for 44 and 65 (1,272 gas) and 32 for 87 (1,696). The inverse stages would pack in that order. Not built: the absorbing blocks of the Osaka helper are compared byte for byte with the Lean sponge object, and a helper that reads another order is another program.
* Z lanes on byte boundaries with a modular dot product. The terminal no longer pays for the pitch of 49 bits, and the slabs would pay a MULMOD per matrix product.
* Challenge lanes without their shift. A pair word needs twelve zero bytes between its two lanes; a MULMOD leaves five above a residue and none under it.
* The matrix products of a pair without their shift and their mask (24 gas per row and quartet). The lanes under a dot product would have to fall where the multipliers give the weight zero, 40 bits wide: one lane of four.
* A sixth Kronecker lane for the challenge needs 294 bits.
* Terminal merged into the slabs: about a third more key code, which is what installation pays for.
* Three key contracts for 65 on Osaka: 64 quartets take 88,296 bytes.
* The MULMOD outputs in the row programs of tail, for 44 and 87. The gas is the same without a mask to remove, and three 27-byte multipliers per quartet repeat in every row: about 45 bytes more per row and quartet by opcode count. Not built.
* One terminal call for 87, with eight lanes per coefficient: about 25,900 bytes of code by opcode count, for a limit of 24,576 on Osaka. Not built.
* The two blocks of 87 interleaved, so that a contract owns its records as for 44 and returns its rows in place. The terminal returns one contiguous block per call: the host would copy every record or keep a second arena. Not built.
* Two key contracts for 44 on Osaka: a quartet takes 808 bytes and two contracts leave 761. Two for 87 in the Bogota profile: a quartet takes 2,136 bytes and two contracts leave 2,041.
* One product per pair in the 44 stage. In the byte order of w1 the fields of two of the four lanes move by two distances, and their copies would fall on each other. A unit wider than 48 bits takes the copies of the neighbouring lanes.
* The hint permutation of 44 in fewer than six delta swaps, 32 gas per swap and row. A search for a network of five, over the bit given to each octet, reached its limit of twenty minutes without one.
* An inverse that reads row i through a base address, without copies: two instructions more per load, 384 gas per row by opcode count, against 204 to 329 for the copies of a row.
* The 42 copies of DFQ87X2 inline, about 455 gas less per verification by opcode count: the runtime would need 156 bytes that it does not have.

## Reproduction

From `bench/key-specific`, after the DFX65, levels, glam and tail replays, with the `.venv` of the [replay](../README.md#replay):

```bash
python3 slab/gen.py
python3 slab/gen4487.py
python3 tail/build.py
sha256sum -c tail/checksums slab/checksums
python3 slab/check.py | tee slab/logs/check.txt
python3 slab/check4487.py | tee slab/logs/check4487.txt
python3 slab/check_pack44.py | tee slab/logs/check_pack44.txt
python3 slab/mutate.py | tee slab/logs/mutants.txt
python3 slab/mutate4487.py | tee slab/logs/mutants4487.txt
bash slab/run.sh
```

`gen.py` and `gen4487.py` write the terminals, the slab templates and the constructor seeds of the Osaka terminals. `pack44.py` is read by `tail/build.py` and writes nothing; run alone, it prints its constants and checks its integer model against FIPS 204. `tail/build.py` builds the six tail implementations and the six slab implementations, `artifacts/DFQ{65,44,87}X2.bin` and `artifacts/DFQ{65,44,87}G2.bin`. `run.sh` writes one log per configuration in `slab/logs` and [results.py](results.py) prints the tables above and `logs/summary.csv`. `check4487.py` takes about six minutes and `check_pack44.py` about fifteen seconds.
