# slab changelog

## 1.5.0 (2026-12-24)

UseHint and the w1 packing of ML-DSA-44 on 32 coefficients at a time, in the three slab layouts of 44. 65 and 87 do not change: same artifacts, same logs. The key contracts, the terminals and the slab templates of the three levels do not change either.

Added

* `pack44.py`: generator of the last stage of the 44 inverse. A word takes the 32 quotients of eight words, the 256 hint bits are permuted once per row by six delta swaps, the value 88 is folded on 32 coefficients, and the six bytes of two words come from two masked products. 4,192 gas per row by opcode count against 5,213 for the committed stage, which works on eight coefficients at a time. 2,224 bytes against 2,214.
* `check_pack44.py`, `logs/check_pack44.txt`: the generated stage, the committed stage and the integer model of the generator against UseHint and the w1 packing of FIPS 204 on 9,696 rows; the committed transform with the new stage against the committed inverse on 250 rows; what the stage reads, writes and leaves on the stack; every single change of the stage, 7,398 mutants.

Changed

* `DFQ44X2`, `DFQ44G2` and `DFQ44G3` are rebuilt with the new stage. Execution per verification, mean of 100 keys: 420,202.04 gas on Osaka (424,286.04 in 1.4.0), 411,188.04 in the Bogota profile (415,272.04) and 407,964.04 with G3 (412,048.04). That is 4,084.00 gas less in each, 1,021 per row. Against the tail rows: 12,982.00 gas less on Osaka and 12,005.00 in the Bogota profile. Break-even against the generic verifier: 35 transactions on Osaka (36) and 75 in the Bogota profile (76).
* Runtimes: `DFQ44X2` 24,155 bytes with 421 to spare, `DFQ44G2` 60,529 with 5,007. The creation of `DFQ44G2` takes 13,300 gas more. The creation of `DFQ44X2` takes the same 9,277,559 gas: ten more bytes of code deposit are 2,000 gas, and the new creation code has 180 more zero bytes and 170 fewer other bytes, which is 2,000 gas less calldata.
* `check4487.py`: the inverse check of 44 runs the inline inverse that the layout selects. Same output.
* tail: `inverse_inline`, `return_in_memory` and `inverse_depth` take `pack`, and `layout(44, fork, 'slabs')` sets it. See [tail/VERSION.md](../tail/VERSION.md).

Unchanged

* `gen.py`, `gen4487.py`, the slab templates, the terminals and their seeds, `key.mjs`, `keyg.mjs` and `key4487.mjs`: a key installed for 1.4.0 is read as it is. The 65 and 87 artifacts, their logs and their measurements. The six tail artifacts, `DFX44G3` and `DFX87G3`.

Fixed during development

* The first stage subtracted 88 in its fold. The mutation survey found a change that returned the reference bytes: with 87 the field keeps 1, and the packing does not read the low bit of a field. The fold now XORs 88, one instruction less per octet, and the survey accepts 89 in a fold under that rule, stated in the script.
* The first survey drew its mutants at random and left three set bits of masks unexplained. It now applies every single change, and a set bit may return the reference bytes only under a rule of its constant.
* The fourth pair of an octet first took two shifts and a selection by mask, 33 gas. A shift, a mask and a product by 2^16 + 1 take 20.

## 1.4.0 (2026-12-23)

The slab key for ML-DSA-44 and ML-DSA-87, with the MULMOD terminal and the MULMOD outputs of 1.3.0. 65 does not change: same artifacts, same logs.

Added

* `gen4487.py`: terminals and slab templates of 44 and 87. In these levels the challenge is a lane of a Z word, so a quartet has no pair word. 44: one Z word of five lanes per coefficient, the five Z lanes of the 65 terminal. 87: two Z words of four lanes and two products per coefficient; the top lane, at bit 147, takes a modulus q·2^194 and a shift. A slab keeps eleven (44) or fifteen (87) values per quartet, its multipliers have two limbs, and a key contract holds as many quartets as its code limit allows.
* `DFQ44X2`, `DFQ87X2` (Osaka) and `DFQ44G2`, `DFQ87G2` (Bogota profile), built by `tail/build.py`, and `DFQ44G3`, `DFQ87G3` with the forward kernel of [deep](../deep/README.md). Execution per verification, mean of 100 keys: 424,286.04 and 651,511.28 on Osaka, 415,272.04 and 640,408.28 in the Bogota profile, 412,048.04 and 634,904.28 with G3. Against the tail rows: 8,898.00 and 24,034.00 gas less on Osaka, 7,921.00 and 21,745.00 in the Bogota profile.
* Key contracts: three (22, 21 and 21 quartets) and six (four of 11, two of 10) on Osaka, one and three (22, 21, 21) in the Bogota profile. Key code 52,206 and 137,660 bytes on Osaka (58,532 and 162,151 for the tail rows). Per-key installation 11,258,331.36 and 29,640,323.32 gas on Osaka, 80,280,898.40 and 212,354,757.48 in the Bogota profile, 10.9 to 15.3 percent below the tail rows. Break-even against the generic verifier: 36 and 19 transactions on Osaka (41 and 23), 76 and 55 in the Bogota profile (86 and 65).
* 44: records of 136 bytes, the rows of a contract returned over its own records. 87: two blocks of records, the contracts called from the last one down and their outputs placed over Z words already read (`place` of `tail/layout.py`): 1,237.00 gas less on Osaka and 622.00 in the Bogota profile than outputs behind the second block.
* `SlabTerminal.sol`: constructor code that rebuilds a terminal from its seed, for `DFQ44X2` and `DFQ87X2`. `DFQConstants44.sol`, `DFQConstants87.sol`: the seeds (4,326 and 4,169 bytes) and the code hashes.
* `key4487.mjs`: key compiler of both levels and both forks. `key.mjs` and `keyg.mjs` export `compiler(level)` for the three levels.
* `check4487.py`, `mutate4487.py`, `logs/check4487.txt`, `logs/mutants4487.txt`: the checks of 65 for the two levels. The slabs are compared with the committed row programs of `levels/`. `check4487.py` also replays the slab phase of the tail on a memory image: calls in order, outputs where the layout puts them, copies, then the words that the inverse reads.

Changed

* `scen.mjs`: the exchanged contracts are the first two of the same size (0 and 1 for 65, as before); a key in one contract keeps the case of the other root only. `random.mjs`: `LEVEL`. `run.sh` and `results.py`: the three levels.
* `check.py`: the inverse check takes the addresses of row 0 from the layout (`row0`), which no longer exposes the regions of 65. Same output.
* tail: `slab_shape(level, fork)` returns the calls, the copies and the addresses of row 0 for any level; `tailgen.py` follows it and, on Osaka 87, copies the rows with one subroutine; `host.py` writes the constructor of the 44 and 87 terminals; `build.py` builds the new layouts. See [tail/VERSION.md](../tail/VERSION.md).

Unchanged

* `gen.py`, `slab.json`, `DFQConstants.sol`, the three 65 artifacts, their logs and their measurements. The six tail artifacts, `DFX44G3` and `DFX87G3`.

Fixed during development

* DFQ87X2 was 156 bytes over the code limit with its 42 row copies inline. The six contracts now return their rows 384 bytes apart and one subroutine copies them.
* 87 on Osaka: the first placement put the output of the second contract right behind the Z words of the first one in the first block. The first contract loads its Z words seven bytes late and read two bytes of a residue of that output in place of zeros. The products had room for them and every suite passed. Nothing guaranteed it. An output in the first block now starts one word further, `slab_shape` asserts it, and `check4487.py` fills the unused bytes of a contract input with random bytes. The host replay does not see this case, for the same reason; it does see an output over an unread word or over another output.

Not done

* No Geth replay.

## 1.3.0 (2026-12-23)

11,248.00 gas less per verification on Osaka and 11,238.00 in the Bogota profile, with shorter key contracts and a shorter terminal. Two changes, measured one after the other.

Changed, slabs (6,708.00 and 6,712.00 gas)

* `gen.py`, slab: an output is one `MULMOD` by q·2^192 in place of `MUL` and `MOD`. The residue comes out above 192 bits of the product and is stored at the first byte of its lane; the following stores overwrite the rest. The multipliers are k = ka + kb·2^112 + kc·2^192 (27 bytes) and give the cross terms the weight zero for the four outputs: the mask of the difference is gone. Output 1 takes the same multiplier for every quartet, copied like the other constants.
* `gen.py`, slab: the high dot product of a pair stays at the top of its product, at bit 201, under one mask. The shift down to bit 160 and back up is gone. The t1 pair has its second lane at bit 81 and the challenge pair at bit 120 (bit 80 before).
* Quartets are taken upwards and the lanes of a word from the top one down. Thirteen values per quartet in an order that keeps every access within DUP16.
* Slabs 84,092 and 84,172 gas (90,800 and 90,870). Key contracts: 22,074 bytes on Osaka (22,896) and 44,026 in the Bogota profile (45,728).

Changed, terminal (4,540.00 and 4,526.00 gas)

* `gen.py`, terminal: a lane of a Z word is `MULMOD(word, K, q·2^H)` and one `MSTORE`. The shift, the OR and the store of the assembled Z word are gone. H depends on the lane (196, 211, 210, 209, 208); the response words of the last four lanes are loaded two bytes late; K is shifted by 4 bits (28 bytes). The five lanes are stored from the top one down, each over what the one before left under its residue.
* `gen.py`, `multiplier`: the limbs of K for a MULMOD (products counted from the fourth lane up) and a factor phi per coefficient, a short nonnegative vector of a lattice of dimension three, so that the products under a residue stay 7 bits below it (4 are needed). `gen.py` asserts the bound for every K.
* Challenge lanes: the same MULMOD, then a shift right and the store of slab 1.2.0.
* Records of 207 bytes (204): Z words at 64, 0, 96 and 32, pair words at 143 and 175. A slab region is 3,312 bytes (3,264); a slab still returns 3,232 bytes at offset 32 of its region.
* `key.mjs`, `transform`: every constant of a coefficient is divided by phi and lane j of a matrix constant by 2^j (`scales` and `lanes` of `slab.json`).
* Osaka constructor: the seed is the moduli, the code of quartet 0, a table of eight 32-byte words added n times to quartet n, and the 14-byte records of the multipliers (4,370 bytes, 3,958 before). [tail/host.py](../tail/host.py) writes the constructor into `DFQ65X2`.
* Terminal 40,573 gas (45,143), 21,853 bytes (22,406). Shared contracts: 13,485,460 gas on Osaka (13,553,629), 98,406,940 in the Bogota profile (99,265,645).

Both

* Execution: DFQ65X2 491,426.47 gas (502,674.47), DFQ65G2 482,816.47 (494,054.47). Per key 19,023,756.56 and 136,420,454.48 gas (19,762,136.68 and 141,710,711.60). Break-even against the generic verifier: 24 and 65 transactions (26 and 68).
* `check.py`: the records of the new terminal against the DF terminal with the factors; the slabs read scaled lanes; the 24 bytes behind the last lane of a row are allowed in the free word.
* `mutate.py` (new): mutation test of the terminal and of both slab templates, log in `logs/mutants.txt`.
* `artifacts/DFQ65X2.bin`, `artifacts/DFQ65G2.bin`, `generated/terminal.hex`, `DFQConstants.sol`, `slab.json` are rebuilt. Keys of earlier versions must be compiled again.

Unchanged

* The forward kernels, the host, the inline inverse and the format of the rows it reads. The six tail artifacts.

## 1.2.0 (2026-12-23)

Shorter key contracts at the same execution gas.

Changed

* `gen.py`: a quartet copies bias, mask and q from the quartet below with three DUP12. Only the first quartet of a contract pushes them. Same gas as three pushes, 58 bytes less per quartet: 22,896 bytes per key contract on Osaka (23,766) and 45,728 in the Bogota profile (47,526). Key code per key: 91,744 and 91,552 bytes (95,224 and 95,148).
* Per-key installation 19,762,136.68 gas on Osaka and 141,710,711.60 in the Bogota profile (20,493,388.68 and 147,250,060.60), −3.57 % and −3.76 %. Break-even against the generic verifier: 26 and 68 transactions (27 and 70).
* `artifacts/DFQ65X2.bin` and `artifacts/DFQ65G2.bin`: the offset of the root directory follows the new program length (one PUSH2 operand, then the metadata hash). Execution is unchanged: 502,674.47 and 494,054.47.
* A key compiled by 1.1.0 does not fit the implementations of 1.2.0, nor the reverse.

Unchanged

* The terminal, `DFQConstants.sol`, the six tail artifacts, every execution figure and the functional logs.

## 1.1.0 (2026-12-23)

The slab key moves into the tail layouts. One framework builds the eight implementations.

Added

* `DFQ65X2` (Osaka) and `DFQ65G2` (Bogota profile): the X2 and G2 layouts of tail with the key compiled as slabs. Built by `tail/build.py` from `layout(65, fork, 'slabs')`. Execution per verification, mean of 100 keys: 502,674.47 on Osaka and 494,054.47 in the Bogota profile, 9,123.00 and 4,972.00 below the tail rows, 14,749.00 below DFX65 and 11,513.00 below G.
* Per-key installation 20,493,388.68 gas on Osaka and 147,250,060.60 in the Bogota profile (21,665,872.96 and 155,074,163.60 for the tail rows). Break-even against the generic verifier: 27 and 70 transactions (28 and 74).
* `tail/layout.py`: `slab_shape` and the `key` argument of `layout`. `tail/host.py`: names and the constructor constants of the slab terminal. `tail/tailgen.py`: one call per key contract, then the rows. `tail/kernels.py`: `inverse_inline(level, rows)` moves the 64 row loads of the inline inverse. The six tail artifacts are unchanged byte for byte.
* `check.py`: the inline inverse with its loads at the slab addresses against the committed inverse.

Changed

* A row of a slab is a free word followed by its 16 words (`return(32, 3232)`). The hint word of a row no longer sits in the arena: the inline inverse reads it in its work area.
* `run.sh` adds the boundary vectors of tail to the suite.

Removed

* `DFQ` and `DFQG` of 1.0.0, their hosts, `slab/build.py` and the relocated inverse kernel. Their figures stay in the table below.

Measured and rejected

* Inverse as a call on a window of the arena: 503,859.47 and 495,312.47, that is 1,185 and 1,258 gas more than copying rows 1 to 5 over row 0.

Not done

* Terminal in the host frame for DFQ65G2, t1 pair constants of 12 bytes: see the leads of the README.
* No Geth replay. ML-DSA-44 and ML-DSA-87 are not ported. 484,000 gas is not reached on Osaka.

| Step | Osaka | Bogota |
|---|---:|---:|
| DFX on Osaka, G in the Bogota profile | 517,423.47 | 505,567.47 |
| Slabs on the committed hosts (1.0.0) | 503,947.47 | 496,670.47 |
| Slabs in the tail layouts, rows copied to the work area | 502,914.47 | 494,294.47 |
| The inverse reads row 0 in place | 502,674.47 | 494,054.47 |

## 1.0.0 (2026-12-23)

Added

* `gen.py`: generator of the quartet-major terminal (64 records of 204 bytes) and of the slab templates. A slab evaluates 16 quartets for the six rows of the matrix and loads the six inputs of a quartet once. One template with one slab (23,766 bytes, 624 key holes) and one with two slabs (47,526 bytes, 1,248 holes).
* `DFQ` (Osaka): the host of `src/DF.sol` with the forward and inverse kernels, four key contracts of one slab. Runtime 24,373 bytes. Osaka execution 503,947.47 gas per verification, 13,476.00 below DFX65. Per-key installation 20,493,340.68 gas against 23,642,277.36 (−13.3 %). Seven cold accounts per verification against nine.
* `DFQG` (Bogota profile): the single implementation of glam with the slab terminal and the relocated inverse, two key contracts of two slabs. Runtime 63,710 bytes. Bogota execution 496,670.47 gas, 8,897.00 below G and 24,453.00 below DFX. Per-key installation 147,250,036.60 gas against 169,706,764.72 for G (−13.2 %).
* Break-even against the generic verifier, shared contracts in place: 27 transactions on Osaka (31 with DFX), 70 in the Bogota profile (81 with G).
* `key.mjs`, `keyg.mjs`: key compilers for the two shapes, usable as `KEYMOD` of `glam/mkscen.mjs` and `glam/install.mjs`.
* `build.py`: writes `DFQ.sol`, `DFQG.sol`, the linked Yul and `artifacts/DFQ.bin`, `artifacts/DFQG.bin`. DFQ is linked as `fast/build.py` links DFX. DFQG is linked by `glam/common.py`.
* `check.py`: differential checks of the terminal, the slabs (both shapes, random and extreme inputs) and the inverse against DF and DFX.
* `scen.mjs`, `random.mjs`, `run.sh`, `results.py`, `logs/`, `checksums`: the functional suite of glam, three slab cases (exchanged contracts, child without code, root of another key) and random keys and transcripts checked against `@noble/post-quantum`.

Changed

* Inverse kernel: the calldata offsets of quartets 16 to 63 and the offset of the hint word follow the slab layout (49 immediates). Same opcodes, same gas (10,391 per row in isolation).
* Host arena: 14,368 bytes instead of 18,736. The copy of the challenge block (3,080 bytes) disappears.

Development history

Osaka means measured with anvil on the builds that preceded this tree. Only the last one can be rebuilt from it.

| Step | Execution |
|---|---:|
| DFX65 | 517,423.47 |
| Slabs, four contracts, shared loads | 508,189.47 |
| 204-byte records, 544-byte row pitch | 507,783.47 |
| Factor 2^11 in the key constants | 506,247.47 |
| Three-limb multipliers, one mask per row and quartet | 503,947.47 |
