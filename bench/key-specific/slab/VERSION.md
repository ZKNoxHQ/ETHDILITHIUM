# slab changelog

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
