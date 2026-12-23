# slab changelog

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
