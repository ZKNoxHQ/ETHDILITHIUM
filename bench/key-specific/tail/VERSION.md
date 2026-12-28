# tail changelog

## 1.4.0 (2026-12-24)

Added

* `kernels.inverse_inline(level, rows, pack)`: with `pack`, for ML-DSA-44, the inline inverse ends with the UseHint and packing stage of [slab/pack44.py](../slab/pack44.py) in place of the committed one. The six layers before it are the same bytes. `left(level, pack)` gives the words that the inverse leaves on the stack, 16 with that stage, and `return_in_memory` and `inverse_depth` take the same argument.
* `layout(44, fork, 'slabs')` sets `pack`. `tailgen.py` passes it to the stack bound, to the place of the return address and to the inverse.

Changed

* `DFQ44X2`, `DFQ44G2` and `DFQ44G3` are rebuilt ([slab](../slab/README.md) 1.5.0): 420,202.04, 411,188.04 and 407,964.04 gas, 4,084.00 less each.

Unchanged

* The six tail artifacts, the 65 and 87 slab artifacts, `DFX44G3` and `DFX87G3`, byte for byte (`sha256sum -c tail/checksums slab/checksums deep/checksums`). `check_inverse.py` compares the inline inverse without `pack` with the committed inverse of each level, as before.

## 1.3.0 (2026-12-23)

Added

* Slab keys for 44 and 87 ([slab](../slab/README.md) 1.4.0). `slab_shape(level, fork)` returns, for any level, the terminal calls, the calls of the key contracts in order, the copies of the rows and the 64 addresses of row 0. `tailgen.py` follows that description. `host.py` writes the constructor of the slab terminals of 44 and 87 into the Osaka hosts (`slab/SlabTerminal.sol`). `build.py` builds `DFQ44X2`, `DFQ87X2`, `DFQ44G2`, `DFQ87G2` and, by name, `DFQ44G3` and `DFQ87G3`.
* `layout.place`: the offsets of the outputs of the 87 key contracts, over Z words already read, with the lowest end. `slab_shape` asserts that an output covers no unread word, no other output and no byte that a contract below reads as zero.
* `tailgen.py`: when every key contract returns its rows the same distance apart (87 on Osaka), one subroutine copies the rows, 268 bytes less than 42 inline copies.

Changed

* The 65 slab layouts go through the same description (`calls`, `copies`, `row0`). `DFQ65X2`, `DFQ65G2` and `DFQ65G3` are rebuilt byte for byte.

Unchanged

* The six artifacts of 1.0.0, `DFX44G3` and `DFX87G3`, byte for byte (`sha256sum -c tail/checksums deep/checksums`), and their measurements.

## 1.2.0 (2026-12-23)

Added

* G3 layouts for [deep](../deep/README.md). `layout(level, fork, key, gen)` and `build(level, fork, key, gen)` take `gen=3` for G; `host.name` ends the contract name with the generation; `build.py` links the forward kernels of `deep/generated` and builds `DFQ65G3`, `DFX44G3` and `DFX87G3` when they are named on the command line. The memory map, the tail and the key contracts do not depend on `gen`.

Changed

* `DFQ65X2` and `DFQ65G2` follow slab 1.2.0 and 1.3.0: the length of a key contract, the records and the terminal. `host.py` writes the constructor of the slab terminal into `DFQ65X2` (`SLAB_TERMINAL`); the tail layouts keep the constructor of `src/DFX.sol`.

Unchanged

* The six artifacts of 1.0.0, byte for byte (`sha256sum -c tail/checksums`), and their measurements.

## 1.1.0 (2026-12-23)

Added

* Slab key for 65 ([slab](../slab/README.md)). `layout(level, fork, key)` takes `'slabs'`; `host.py` names the implementations `DFQ65X2` and `DFQ65G2` and imports the constructor constants of the slab terminal; `tailgen.py` calls every key contract once and copies rows 1 to 5 over row 0; `kernels.inverse_inline(level, rows)` moves the 64 row loads of the inline inverse; `build.py` builds both next to the six layouts.

Unchanged

* The six artifacts of 1.0.0, byte for byte (`sha256sum -c tail/checksums`), and their measurements.

## 1.0.0 (2026-12-23)

Added

* `DFX65X2`, `DFX44X2`, `DFX87X2` (Osaka) and `DFX65G2`, `DFX44G2`, `DFX87G2` (EIP-7954, Bogota profile). Execution per verification, mean of 100 keys: 511,797.47, 433,184.04 and 675,545.28 on Osaka, 499,026.47, 423,193.04 and 662,153.28 in the Bogota profile. Against DFX65, X44, X87 and G: 5,626.00, 4,308.00, 6,120.00, 6,541.00, 4,436.00 and 9,324.00 gas less (0.90 to 1.39 percent).
* Rows per key: 21,665,872.96, 12,631,503.52 and 34,888,239.00 on Osaka, 155,074,163.60, 90,476,157.56 and 250,569,990.12 in the Bogota profile, 7.64 to 10.46 percent less. Break-even against the generic verifier: 28, 41 and 23 transactions on Osaka (31, 46, 24 before), 74, 86 and 65 in the Bogota profile (81, 96, 70 before).
* Step 1, tail: the code after the challenge transform as one program in the host frame, inverse inline, constant memory map, signature copy inside the forward area. G rows behind a prologue that selects the row by calldata size. 44 and 87 rows with register shift amounts, three rows of 87 per contract (3, 3, 2).
* Step 2, terminal in place in the host frame for G65 and G44.
* Step 3, SHAKE256 helper built for inputs behind a marker word (0xface6504) in G. `shake/gen_f1600_65.py` takes a calldata base; base 0 is unchanged.
* Step 4, compact rows: high lane of the row words at bit 183, 12-byte constants for the first two inverse layers, 9-byte t1 pair constants and 58-byte challenge records for 65. `Join65.sol` holds the constructor constants of the relocated Osaka terminal.
* Step 5, Osaka: the last row cut in fragments behind the rows of the child contracts. 5, 3 and 7 row contracts instead of 6, 4 and 8.
* `key.mjs` (`key-x.mjs`, `key-g.mjs`), `rows.py`, `layout.py`, `kernels.py`, `tailgen.py`, `host.py`, `build.py`, `asm.py`.
* Tests: `check_inverse.py`, `check_rows.py`, `check_terminal.py`, `check_shake.py`, `boundaries.mjs`, `rawdiff.mjs`, `run.sh`, `results.py`, `logs/`, `checksums`.

Changed outside tail/

* `shake/gen_f1600_65.py`: `build(base)`. Output for base 0 compared with `fast/f1600_65.hex` and `fast/f1600_65_init.hex`.
* `glam/mkscen.mjs`: `BOUNDARIES` names the boundary sets. Default unchanged.

Fixed during development

* ML-DSA-44: the first signature copy inside the forward area let the marker word of the last response fall on the last two bytes of a forward output. Valid signatures were rejected. The copy moved up by 32 bytes and `layout.py` asserts the distance for every response.

Not done

* Geth replay. The figures come from the revm harness of glam.
