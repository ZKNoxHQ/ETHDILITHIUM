# glam changelog

## 1.0.3 (2026-12-23)

Changed

* `mkscen.mjs`: `BOUNDARIES` names the boundary sets of a scenario (default `boundaries,boundaries_glam`, as before). Used by `tail/run.sh`.
* README: pointers to [tail](../tail/README.md), which builds four of the leads not taken, and to [slab](../slab/README.md), which shares the calldata loads of the six rows of 65. ADR-KSG-004 marked as superseded by both. Artifacts and measurements unchanged.

## 1.0.2 (2026-12-22)

Documented

* Root README: the key-specific section reports the layout of this branch for each fork (DFX65, X44 and X87 on Osaka, G in the Bogota profile) against the generic verifier. Break-even with shared contracts in place: 46, 31 and 24 transactions on Osaka, 96, 81 and 70 in the Bogota profile.
* `bench/key-specific/README.md` and `levels/README.md` point to glam.
* `results.py` prints the root README tables from the committed generic receipts and DFX key costs.

## 1.0.1 (2026-12-22)

Documented

* Deployment of the three levels on one chain. In the Bogota profile G costs 51,650,196 more than DFX (287,029,866 against 235,379,670): DFX shares one SHAKE256 helper between the levels, each G implementation embeds its own. Repaid after 54 to 71 keys or 3,144 to 3,437 verifications. On Osaka, DFX65 with X44 and X87 costs 79,522 less than DFX.
* Largest creation transaction in the Bogota profile: 100,990,820 gas with G (44 row contract) against 73,740,071 with DFX (65 implementation).
* `results.py` prints both. Artifacts and measurements unchanged.

## 1.0.0 (2026-12-22)

Added

* `DFXG` (65), `DFX44G`, `DFX87G`: one implementation per level for the 65,536-byte code limit of EIP-7954, holding the host, the forward or engine kernel, the terminal, the inverse and the SHAKE256 helper. Rows packed three per contract (65), four in one contract (44), two per contract (87). Bogota execution per verification: 505,567.47, 427,629.04 and 671,477.28 gas, that is 15,556.00, 15,030.74 and 16,431.68 below DFX.
* `DFX44X`, `DFX87X`: the 44 and 87 engine linked into the Osaka implementation. Osaka execution: 437,492.04 and 681,665.28 gas, 1,767.74 and 1,243.68 below DFX.
* Kernel-mode routing: ADDRESS equal to the implementation, then a marker word (0xface6501, 0xface6502, 0xface6503), CALLER equal to ADDRESS behind the SHAKE256 trampoline, or three zero leading bytes for the terminal and raw permutation inputs.
* `engine_with_word` (levels.py): 32-byte dispatch word on the 44 and 87 challenge entry, as `fast/build.py` does for 65.
* `ksbench`: revm 43 harness (bench, profile, code). It reproduces the committed Geth b3564aed execution, receipt and shared deployment figures of the DFX layouts.
* `mkscen.mjs` (moved from bench/key-specific, `LEVEL`, `KEYMOD`, `DIRECT=revert`), `install.mjs`, `boundaries.mjs`, `rawdiff.mjs` (raw challenge entry against the committed engine), `run.sh`, `results.py`, `logs/`, `checksums`.

Fixed during development

* The first G build routed kernel calls on calldata size. A direct `verify` call to the implementation, padded to a SHAKE256 input size, returned attacker-grindable bytes. Replaced by marker routing (about 1,100 gas per verification for 65) and covered by the `direct` and `direct-sized` tests. That build was never delivered.

Removed

* Size-only linking helpers (`dispatcher`, `link_dispatch`) from `common.py`.
