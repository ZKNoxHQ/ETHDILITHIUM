# slab decisions

## ADR-KSQ-001: key code by slabs of 16 quartets for ML-DSA-65

Status: proposed, experimental (2026-12-23). Supersedes ADR-KSG-004 of glam (Osaka 65 unchanged).

Context. A DFX65 row program loads six words per quartet, 384 loads per row, and the six rows load the same words. The rows and their directory take 109,838 bytes: six accounts on Osaka. G packs the unchanged rows three per contract.

Decision. Cut the key code the other way. A slab evaluates quartets 16c to 16c+15 for the six rows. It loads the six words of a quartet once, keeps them on the stack with three constants and three twist multipliers, and never pops them: the next quartet pushes its own twelve values. Four slabs cover the 64 quartets.

Consequences. One load per row and quartet instead of six. Key code falls from 109,838 to 95,224 bytes, which fits four accounts on Osaka: seven cold accounts per verification instead of nine. On the committed hosts Osaka execution fell by 13,476.00 gas (slab 1.0.0). In the tail layouts the slab key is 9,123.00 gas below the tail rows on Osaka and 4,972.00 in the Bogota profile. Per-key installation is 13.3 percent below the DFX rows and 5.4 percent below the tail rows on Osaka. Keys compiled for DFX, G or the tail rows cannot be reused. Each key contract is one straight program of 23,766 bytes; a slab cannot be evaluated for one row alone.

Alternatives. Three contracts on Osaka: 95,064 bytes of slabs do not fit. Terminal merged into the slabs: about a third more key code.

## ADR-KSQ-002: quartet records and rows written in place

Status: proposed (2026-12-23), revised in 1.1.0.

Context. The DF terminal returns a 3,080-byte challenge block and 256 Z words, and each row call returns 2,072 bytes.

Decision. The terminal returns 64 records of 204 bytes over its input, each with the six words of one quartet. A slab returns its six rows over its own 16 records, 544 bytes apart: a free word, then 16 words.

Consequences. No copy of the challenge block and no second arena. The terminal is a new program with its own hash (`Q_JOIN_HASH`). The record pitch is fixed by the output: 16 × 204 = 6 × 544. The free word of a row takes the zero bytes of the first lane stores, which is why rows cannot be 512 bytes apart.

## ADR-KSQ-003: three-limb multipliers and one mask per row and quartet

Status: proposed (2026-12-23).

Context. A pair product leaves cross terms between its two lanes. DF clears them with one mask per product, two per row and quartet. The Z words of DF carry a factor 2^11 that costs one shift per word in the terminal.

Decision. A challenge pair word has its lanes at bits 0 and 80, so a pair product has its lanes at bits 0 and 160 and its cross terms at bit 80. The sum S of the two pairs keeps its cross terms; the two multipliers that read S are k0 + k1·2^96 + k2·2^176 with k0 + k1·2^96 = 0 modulo q, so the cross-term limb has the weight zero after truncation to 256 bits and reduction. The difference D is biased and masked once. The key constants absorb the factor 2^11.

Consequences. One mask instead of two per row and quartet and one shift less per Z word: 2,300 and 1,536 gas on Osaka (development measurements of 1.0.0). The key constants grow from 28 to 29 bytes. The multipliers take 25, 25 and 15 bytes and are pushed once per quartet. Correctness rests on bounds that `gen.py` asserts (every partial product is below 2^256 as a whole or a multiple of 2^256) and that `check.py` exercises with all constants at q−1.

## ADR-KSQ-004: the slab key as an option of the tail layouts

Status: proposed (2026-12-23). Replaces the two hosts of 1.0.0 (DFQ on the DF host, DFQG on the G host).

Context. slab 1.0.0 and tail 1.0.0 were written in parallel from the same branch. Each derived its own hosts and linker. tail moves the end of the verification into the host frame, with a constant memory map, an inline inverse and, in G, SHAKE256 inputs behind a marker word. None of that depends on how the key is compiled.

Decision. Keep one framework. `tail/layout.py` takes the key format as an argument, `tail/tailgen.py` emits one call per key contract in place of one call per row, and `tail/build.py` builds DFQ65X2 and DFQ65G2 next to the six tail layouts. slab keeps the terminal, the templates, the key compilers and their checks.

Consequences. 1,273 gas less on Osaka and 2,616 less in the Bogota profile than the hosts of 1.0.0. One dispatcher, one kernel mode and one harness to review. The six tail artifacts do not change. The terminal stays a call in both slab layouts: the in-place terminal of tail writes the row input of the tail rows, and a slab needs its own records.

## ADR-KSQ-005: measurements with the glam harness

Status: accepted for exploration (2026-12-23).

Context. The pinned Geth evm cannot be built or downloaded in the development environment.

Decision. Measure with `glam/ksbench` (revm 43, OSAKA and AMSTERDAM) and reuse the scenarios of glam, so that the DFX, G and slab figures come from one tool and one set of keys.

Consequences. The slab figures need a Geth replay before they join the committed tables. Anvil gave the same Osaka means for DFX and for the DFQ build of 1.0.0.

## ADR-KSQ-006: the inline inverse reads row 0 in place, the other rows are copied

Status: proposed (2026-12-23).

Context. The inline inverse of tail reads one row at constant addresses. A row call of the tail layouts returns its row there for free. A slab returns six rows at once, so five of them are elsewhere when their turn comes.

Decision. Move the 64 row loads of the inline inverse to the addresses of row 0 in the four slab regions and copy the words of rows 1 to 5 over row 0 before their inverse: 20 copies of 16 words, 1,200 gas.

Alternatives measured. Every row copied to the work area of tail: 240 gas more. The inverse as a call that reads a window of the arena as calldata, without any copy: 1,185 gas more on Osaka and 1,258 in the Bogota profile, because each call expands a fresh work area and pays the call and the dispatch.

Consequences. `inverse_inline` takes the addresses as an argument and checks that exactly those 64 loads move. The work area keeps the hint word and the stores of the kernel.

## ADR-KSQ-007: a quartet copies its three constants from the quartet below

Status: proposed, experimental (2026-12-23). Amends ADR-KSQ-001.

Context. Each quartet pushed bias, mask and q again: 61 bytes for 9 gas. The twelve values of the quartet below are still on the stack when the next one starts, with bias, mask and q at depths 12, 11 and 10. Key code is what a key pays for at installation: about 210 gas per byte on Osaka and 1,540 in the Bogota profile.

Decision. The first quartet of a contract pushes the three constants. Every other quartet copies them with three DUP12, which keeps the stack layout and the row code of the quartet unchanged.

Consequences. Same execution gas, by construction and as measured (502,674.47 and 494,054.47). 58 bytes less per quartet: 3,480 bytes per key on Osaka and 3,596 in the Bogota profile. Per-key installation falls by 731,252.00 gas on Osaka and 5,539,349.00 in the Bogota profile. The length of a key contract is a constant of the implementation, which finds the directory of the root behind it: DFQ65X2 and DFQ65G2 are rebuilt with one operand changed, and keys of 1.1.0 must be compiled again.

Alternatives. Shift counts 207 and 160 kept on the stack as well: 32 bytes less per quartet for 6 gas more, 384 gas per verification. Not taken, execution comes first. Bias and mask pushed once per contract and read with DUPN (EIP-8024, Bogota profile only): 6 gas less and 10 bytes more per quartet than the copies. Built and measured in the G3 layout: 489,710.47 gas per verification against 490,070.47, for 604 bytes and 933,896.00 gas more per key, which 2,595 verifications of the same key pay back. Not taken (see [deep](../deep/DECISIONS.md)).
