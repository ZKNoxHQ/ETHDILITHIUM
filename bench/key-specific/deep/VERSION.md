# deep changelog

## 1.1.1 (2026-12-24)

Changed

* `DFQ44G3` is rebuilt with the UseHint and packing stage of slab 1.5.0: 407,964.04 gas per verification (412,048.04), 3,224.00 below `DFQ44G2` as before. Runtime 61,082 bytes, 4,454 to spare. Creation 94,538,937 gas.

Unchanged

* The kernels, `forward.json`, the four other artifacts and their logs.

## 1.1.0 (2026-12-23)

Added

* `DFQ44G3` and `DFQ87G3`: the slab layouts of 44 and 87 (slab 1.4.0) with the forward kernels of this directory, built by `tail/build.py` when they are named. Execution per verification, mean of 100 keys: 412,048.04 and 634,904.28 gas, 3,224.00 and 5,504.00 below `DFQ44G2` and `DFQ87G2`, and 7,921.00 and 21,745.00 below `DFX44G3` and `DFX87G3`. Key contracts and per-key installation are those of the G2 layouts.
* `run.sh`: the suite of `slab/scen.mjs` and the random transcripts for the three slab layouts. `results.py`: five layouts.

Fixed

* README: `DFQ65G3` is 64,127 bytes with 1,409 to spare since the terminal of slab 1.3.0. The table of 1.0.1 still gave 64,680 and 856.

Unchanged

* The kernels, `gen.py`, `resident.py`, `forward.py`, the three artifacts of 1.0.1 and their logs. The kernel comparison and the mutants still use `DFX44G3` and `DFX87G3` for 44 and 87: the slab layouts link the same kernel bytes.

## 1.0.1 (2026-12-23)

Measured again with the key contracts and the terminal of slab 1.3.0. No change of code in this directory.

* `DFQ65G3`: 478,832.47 gas per verification (490,070.47 with slab 1.2.0), 3,984.00 below `DFQ65G2`. The artifact follows the terminal and the key template of slab. `DFX44G3` and `DFX87G3` are unchanged.

## 1.0.0 (2026-12-23)

First version. Bogota profile only.

Added

* `resident.py`: stack residency for straight EVM programs with constant memory addresses. A word stored once and read back whole stays on the stack; its loads become DUP, DUPN, SWAPN or EXCHANGE (EIP-8024); the stack shuffles are derived again from the values each instruction consumes. `check` compares source and result as expression DAGs.
* `forward.py`, `gen.py`: the forward kernel of 65 and the 44 and 87 engines with their 116 temporaries per response on the stack. Response path 14,371 to 13,611 gas (65, 87) and 14,494 to 13,734 (44). The challenge path keeps its memory image and loads its 64 words before the transform. Kernels in `generated/forward{44,65,87}.hex`, 539 to 553 bytes longer.
* `DFQ65G3`, `DFX44G3`, `DFX87G3`: the G2 layouts with these kernels, built by `tail/build.py` (`gen=3`). Execution per verification, mean of 100 keys: 490,070.47 (65), 419,969.04 (44) and 656,649.28 (87), which is 3,984.00, 3,224.00 and 5,504.00 below the G2 layouts. Key contracts and per-key installation are those of G2. Implementation creation costs 833,690 to 855,401 gas more.
* `diff.mjs`, `diff.py`: the kernels of G3 against those of G2 in revm, 1,211 calls per level, with the range check tried at every coefficient position. `mutate.py`: 60 mutants per level, all killed.
* `run.sh`, `results.py`, `logs`, `checksums`.
