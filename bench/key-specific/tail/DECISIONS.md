# tail decisions

## ADR-KST-001: the tail runs in the host frame

Status: proposed, experimental (2026-12-23).

Context. After the challenge transform a verification makes one terminal call, then one row call and one inverse call per row, then one hash. Each kernel call costs about 400 gas beyond its work: a warm call, the dispatch, memory of a fresh frame, glue in Solidity. glam listed inlining as a lead.

Decision. Emit everything after the challenge transform as raw bytecode linked into the implementation and jump to it from Solidity. The inverse becomes a subroutine that reads the row output where the row call returned it, at [0, 2072), with the hint mask at 2072. All working addresses are constants and the signature copy sits inside the forward area. The forward calls stay calls: inlined, they would save about 130 gas per polynomial once the relocation is paid.

Consequences. 3,671 (65), 2,051 (44) and 4,488 (87) gas saved on Osaka, 3,926, 2,172 and 8,100 in the Bogota profile, where 87 also drops an account through the row packing of ADR-KST-004. The Solidity code no longer sees the result: the tail returns one of two words that the host stored. The inverse route 0xface6502 disappears. The implementations depend on a link step that replaces a placeholder in the optimized IR; the build asserts that Solidity kept no variable in memory.

## ADR-KST-002: terminal in place for G65 and G44

Status: proposed (2026-12-23).

Context. The terminal reads six (65) or five (44) forward outputs and writes the row input. As a call it pays 1,302 gas of memory for its own frame, then the call and the dispatch. Inline with a separate output area, the quadratic memory cost of the host frame exceeds that.

Decision. Run it in the host frame and write Z word 4n + t over word n of forward output t, which quartet n has just read. Only addresses of the committed code change. The builder proves the read and write order on the store sequence. G87 keeps its two terminal calls: two inline copies do not fit in 65,536 bytes. The Osaka terminals stay separate accounts.

Consequences. 1,485 (65) and 1,192 (44) gas saved. The row programs of G65 and G44 read scattered Z words, so they differ from the Osaka ones by their offsets.

## ADR-KST-003: SHAKE256 inputs behind a marker word

Status: proposed (2026-12-23). Replaces the trampoline of ADR-KSG-002.

Context. In G a SHAKE256 input starts with data, so it reached the helper through a trampoline frame that made CALLER equal ADDRESS: three frames, about 1,100 gas.

Decision. Build the helper with a calldata base of 32 bytes. A SHAKE256 input follows a word that starts with 0xface6504; the raw permutation keeps its unmarked 800-byte input and gets its own entry. The marker sits in a word that is dead at each call.

Consequences. 1,095 (65), 1,072 (44) and 1,224 (87) gas saved. The helper inside G differs from `fast/f1600_65.hex`: same emitter, every calldata access moved by 32. It is tested against hashlib and against the committed permutation, and it is not compared with the Lean sponge object. The exposure of direct calls is that of ADR-KSG-002: a marker or three zero leading bytes with an exact size.

## ADR-KST-004: rows selected by calldata size, three rows of 87 per contract

Status: proposed (2026-12-23).

Context. G rows took a selector byte that the host wrote before each call. Three rows of 87 were 312 bytes over the limit.

Decision. A 13-byte prologue jumps to row k for an input of the row size plus k. The 44 and 87 rows keep their two shift amounts in stack registers.

Consequences. 380 bytes less per 44 and 87 row. 87 in three contracts (3, 3, 2) instead of four, one cold account less. Keys compiled for G do not fit: `key.mjs` replaces `glam/key.mjs` and `glam/keylevels.mjs`.

## ADR-KST-005: high lane of the row words at bit 183

Status: proposed (2026-12-23).

Context. A row byte costs about 216 gas to install on Osaka and about 1,547 in the Bogota profile, where a key of 65 costs 170 million gas. Half of a row is key-independent: opcodes, offsets and the three 19-byte constants of each quartet.

Decision. Keep the instruction sequence and move the high lane of the two-lane words from bit 128 to bit 183, the highest position that keeps the wanted products below 2^256. The constants then take 12 bytes. For 65 the challenge term follows: pair words with residues at bits 0 and 136, t1 pair constants at bits 0 and 47 (9 bytes), 58-byte challenge records written by the same terminal instructions at other addresses.

Consequences. Rows of 16,680 (65), 14,593 (44) and 20,225 (87) bytes against 18,269, 16,311 and 21,943. Rows per key fall by 7.64 to 10.46 percent with steps 1 and 5 included. Execution: +88 gas on Osaka 65 (the called terminal returns 635 more bytes), -35 in G65, unchanged elsewhere. The Osaka 65 implementation builds a terminal whose hash differs from K_JOIN_HASH; `Join65.sol` carries its constants and `join65x` replays the constructor expansion against the unrolled code. The row programs no longer match `pre.json` or `levels/generated`: `check_rows.py` compares outputs, with the lane scales of each side.

Alternatives, estimated and not built. Constants read from the row input: 1,728 bytes less per row for 576 gas more per row. Rows as data under a shared row program: about 40 percent fewer bytes per key for 3,000 to 9,000 gas more per verification.

## ADR-KST-006: Osaka, the last row in fragments

Status: proposed (2026-12-23). Replaces ADR-KSG-004 for the tail layouts.

Context. An Osaka contract holds one row and leaves 4,341 to 9,973 bytes. ADR-KSG-004 kept DFX65 at nine accounts because reaching eight needs rows that span contracts.

Decision. Give the last row no contract. Cut it at quartet boundaries into fragments that sit behind the rows of the first child contracts, each selected by one more input byte. A fragment returns the words of its quartets into the work area.

Consequences. 5, 3 and 7 row contracts for 65, 44 and 87. 2,043, 2,257 and 1,632 gas saved: one cold account for two, one or four extra calls and 21 gas of prologue on each carrying row. Osaka 65 is at the eight-account floor. Four row contracts for 65 would need about 365 bytes less per row.

## ADR-KST-007: measurements with the revm harness

Status: accepted for exploration (2026-12-23).

Context. As in ADR-KSG-005. Building the pinned Geth evm from source failed as well: the Go module proxy is not reachable from the development environment.

Decision. Measure with `glam/ksbench`. Before any change it reproduced every figure of `glam/logs` to the unit.

Consequences. The tail figures need a Geth replay before they join the committed tables.
