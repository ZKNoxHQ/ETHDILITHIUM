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

## ADR-KSQ-008: outputs by MULMOD, high lane of a pair kept in place

Status: proposed, experimental (2026-12-23). Replaces the three-limb multipliers of ADR-KSQ-001 and its mask of the difference.

Context. A row and quartet cost 224 gas, 65 of them in nine MUL and four MOD. The rest moved values: each of the two high dot products was shifted right by 207 bits and left by 160, because a multiplier applied with MUL needs its product whole under bit 256, which keeps the high lane under bit 183. The difference of the two pairs was masked to make one output a plain residue. MULMOD keeps the 512-bit product, so a lane can sit anywhere, and a modulus q·2^h splits the product at bit h: what is below is left alone, what is above is reduced modulo q.

Decision. Outputs are `MULMOD(X, k, q·2^192)`. The limbs of k are placed so that every partial product is entirely below 2^192 or a multiple of 2^192, and so that the ones below cannot carry. The limbs above cancel on the cross terms. The high lane of a pair stays at bit 201, where a key constant shifted by 5 bits leaves its dot product, under one mask. The residue comes out in bits 192 to 214: stored at the first byte of an 8-byte lane it needs no shift, and the 24 bytes behind it are overwritten by the stores that follow, which fixes the order of the lanes and of the quartets.

Consequences. 206 gas per row and quartet: 6,708.00 gas less per verification on Osaka and 6,712.00 in the Bogota profile, without any instruction of a later fork. About 52 bytes less per quartet, since MULMOD replaces two instructions, the mask of the difference is gone and one of the four multipliers is shared: 3,288 and 3,404 bytes per key. The terminal moves the second challenge lane to bit 120 so that both cross terms stay under bit 168. The rows the host reads are unchanged, and the free word of a row now receives 24 bytes of a product. The bounds are asserted in `gen.py` and exercised by the 96 extreme patterns of `check.py`. Keys of earlier versions must be compiled again.

Alternatives. A modulus q·2^160 with multipliers of 23 bytes: the residue would need nine zero bytes above it, which overwrite the lane stored before. The high lane at the very top (bit 207): the sum of two pairs needs 50 bits. The raw products given to MULMOD without extraction: the lanes under a dot product touch it, and a 23-bit limb spreads them across the split. The same outputs in the terminal: a Z word needs clean lanes at a pitch of 49 bits, which a store cannot place.

## ADR-KSQ-009: Z lanes of the terminal by MULMOD and overlapping stores

Status: proposed, experimental (2026-12-23).

Context. After ADR-KSQ-008 the terminal was 45,143 gas, 28 gas per lane of a Z word: three copies, MUL, MOD, a shift to the lane and an OR. The reduction leaves a clean residue, and the pitch of 49 bits forces the shift. A MULMOD by q·2^H leaves the residue at bit H instead, for any H, with the lower products under it. ADR-KSQ-008 stores such words on byte boundaries. Here the lanes are not on byte boundaries.

Decision. A lane is `MULMOD(word, K, q·2^H)` and a store, with H chosen per lane so that the residue falls on its bit once the word is stored a whole number of bytes after the Z word. Lanes are stored from the top one down. A store overwrites whole bytes, so the bits between the last byte boundary and a residue (up to four) must be zero in the word that holds this residue: the products under the residue must stop that many bits short. The terminal may return any fixed multiple of a residue, since the key constants can carry the inverse. That factor is chosen per coefficient so that the three low limbs of K are small: `multiplier` reduces a lattice of dimension three and enumerates 13^3 combinations of the reduced basis for the nonnegative vector with the smallest bound. The worst K leaves 7 zero bits.

Consequences. 23 gas per lane: 4,540.00 gas less per verification on Osaka and 4,526.00 in the Bogota profile, and 553 bytes less of terminal. Records grow from 204 to 207 bytes, because a Z word needs its 32 bytes and the 26 bytes behind it until the next store, and the regions of the slabs from 3,264 to 3,312 bytes. Every key constant changes: keys must be compiled again. The challenge lanes cost 4 gas more each (a shift right after the MULMOD), 1,024 gas that the figures above include. The Osaka constructor is no longer the one of `src/DFX.sol`: `tail/host.py` writes its own, and the code hash is still checked on chain. The argument for the zero bits is an assertion of `gen.py` on the bound of the forward outputs; `check.py` runs every lane at that bound, and `mutate.py` changes the moduli, the shifts and the store offsets.

Alternatives. A common shift of the response words in place of the per-lane moduli: the offset inside a byte differs by lane. K without its shift of 4 bits: the worst lane would need 8 zero bits and the worst K leaves 7. A scan of phi in place of the lattice (the third limb counts from 1 to 2^17): 17 seconds against 0.3 in the generator, a smaller bound for 4 of the 256 constants and the same worst case of 7 bits. Lanes on byte boundaries (pitch 48 or 56): the dot product of the slabs needs 49 bits below bit 256. The challenge lanes stored the same way: see the leads of the README.

## ADR-KSQ-010: the slab key for 44 and 87, with as many quartets per contract as the code limit allows

Status: proposed, experimental (2026-12-23).

Context. After slab 1.3.0 the three ideas that paid for 65 (inputs of a quartet loaded once for all the rows, outputs by MULMOD, Z lanes by MULMOD and overlapping stores) existed for 65 only. 44 and 87 kept the rows of tail and the terminals of `levels/`. Their arithmetic differs from 65 in one point: the challenge is a lane of the Z words (five lanes in one word for 44, eight lanes in two words for 87), so there is no pair word and no pair product. Applying the MULMOD outputs to their row programs was examined first and does not pay: without a mask to remove the gas is the same, and the 27-byte multipliers repeat in every row.

Decision. A second generator, `gen4487.py`, for both levels, which reuses the multipliers and the factors phi of `gen.py`. The terminal of 44 is the Z part of the 65 terminal on five inputs. The terminal of 87 has four lanes; its top lane, at bit 147, takes a modulus q·2^194 and a shift right, because a stored word cannot bring a residue that low. A slab keeps the Z words of a quartet and seven constants and multipliers on the stack, eleven values for 44 and fifteen for 87, and computes each row as for 65 without the pair products: one mask for the high dot product of a pair, one shift for the low one, four MULMOD outputs with two-limb multipliers. A contract is not a fixed number of slabs of 16 quartets: it holds as many quartets as fit, 22, 21 and 21 for 44 on Osaka and 64 in the Bogota profile, four times 11 and twice 10 for 87 on Osaka and 22, 21 and 21 in the Bogota profile.

Consequences. 8,898.00 gas less per verification for 44 on Osaka and 7,921.00 in the Bogota profile, 24,034.00 and 21,745.00 for 87, against the tail rows. Key code falls by 10.8 to 15.3 percent, and 87 on Osaka has six key contracts in place of seven. The Z words lose the shifts of the committed terminals, which move into the key constants (44) or into a late load (87). Two more terminals and seven more templates to check: `check4487.py` compares them with the committed programs of `levels/`, `mutate4487.py` mutates them. Keys must be compiled again. `gen.py` and the 65 artifacts are untouched.

Alternatives. One generator for the three levels: the pair words of 65 shape its records, its stack and its multipliers (three limbs), and the 65 artifacts would have had to be reproduced byte for byte through a rewrite. One terminal call for 87 with eight lanes: about 25,900 bytes, over the Osaka limit. Slabs of 16 quartets as for 65: four contracts for 44 on Osaka where three are enough.

## ADR-KSQ-011: where the key contracts of 44 and 87 return their rows

Status: proposed, experimental (2026-12-23).

Context. For 65 a slab returns its six rows over its own records, which are long enough (ADR-KSQ-002). A contract of 44 or 87 returns its rows a free word apart, 32·K bytes per quartet and 32·(K−1) more. For 44 that is 128 bytes per quartet against four Z words of 32 bytes. For 87 it is 256 bytes per quartet, and the Z words of a contract are in two places: the terminal is called twice and returns two blocks of 8,192 bytes.

Decision. 44: records of 136 bytes, the eight extra bytes taking what the last store of a record leaves anyway, and the rows of a contract in place over its records. 87: records of 128 bytes in the two blocks. A contract reads one window, from its first word of the first block to its last word of the second. The contracts are called from the last one down, and the output of a contract may cover any Z word of that contract or of the ones above, which have been read. `place` chooses the offsets with the lowest end under three rules: an output covers no Z word of the contracts below, no other output, and, in the first block, not the first word of its own contract, whose top bytes the contract below reads as zeros behind its last word (the 87 slabs load their Z words seven bytes late). `slab_shape` asserts the three rules on the result.

Consequences. 44 writes nothing beyond the forward outputs. 87 ends 20,288 bytes after ZS on Osaka and 22,208 in the Bogota profile; with the outputs one after the other behind the second block it was 26,560 and 25,344, that is 1,237.00 and 622.00 gas more, measured. The inverse reads row 0 at 64 addresses that are no longer regular, which `inverse_inline` already allowed. The correctness of 87 depends on the placement: the rules are assertions, and `check4487.py` replays the calls, the outputs and the copies on a memory image. An output over an unread word or over another output corrupts rows for every input, which the replay and the suites see. The first placement broke the third rule on Osaka without failing any test, because the two bytes read in place of zeros stay under the lanes that are used (see VERSION.md): that rule is held by its assertion.

Alternatives. The two blocks interleaved so that 87 works in place as 44: the terminal returns one contiguous block per call. Outputs behind the second block: simpler, 1,237.00 and 622.00 gas more. A contract of 87 with 30 quartets in the Bogota profile, which would lower the end to 21,184 bytes: about 200 gas for a creation transaction of 64,330 bytes.

## ADR-KSQ-012: Osaka 87 copies its rows with one subroutine

Status: proposed, experimental (2026-12-23). Amends ADR-KSQ-006 for DFQ87X2.

Context. The inverse reads row 0 in place and the other rows are copied over it, one copy per row and key contract (ADR-KSQ-006). 87 on Osaka has seven such rows and six contracts: 42 sequences of 10 bytes. With them the runtime of DFQ87X2 is 24,732 bytes for a limit of 24,576.

Decision. The six contracts return their rows the same distance apart, 384 bytes: the two contracts of ten quartets get one more free word per row. The run of row i is then the same distance behind the run of row 0 in every contract, and one subroutine of the tail copies the six runs for a distance given on the stack.

Consequences. 268 bytes less: 24,464 bytes, 112 to spare. About 65 gas more per row than the inline copies, 455 per verification, by opcode count; the inline version does not fit and was not measured. The two short contracts return 224 bytes more, which costs 14 words of host memory. The other layouts keep their inline copies and the natural distance of 32 bytes per quartet and 32 more.

Alternatives. Five rows by the subroutine and two inline: 14 bytes to spare for 130 gas. Shortening the host by 156 bytes: not found.

## ADR-KSQ-013: UseHint and the w1 packing of 44 on 32 coefficients at a time

Status: proposed (2026-12-24).

Context. With the slab key of 1.4.0 the four inverses of 44 take 55,012 of 423,798 gas, 13,753 per row against 10,195 for 65. The six inverse layers cost about the same in the three levels, 8,540 to 8,670 gas. The difference is the last stage, 5,213 gas per row by opcode count for 44 against 1,664 for 65. In 65 the quotient is the top five bits of a lane, a load at an odd address puts it at its byte and a nibble needs no reduction. In 44 the quotient is floor(88 f / 2^32), w1 is reduced modulo 44 and its six bits do not fall on byte boundaries. The committed stage of 44 handles two words at a time.

Decision. Generate the stage on eight words at a time (`pack44.py`) and link it behind the committed transform in the slab layouts of 44. The product by 88 stays per word, since it needs the four fractions of a word alone in their lanes. What follows runs on one word that holds 32 quotients: the hints, permuted once per row, the fold of 88 and the packing. The pack keeps the pair of words as its unit.

Consequences. 1,021 gas less per row and 4,084.00 per verification: 420,202.04 gas on Osaka, 411,188.04 in the Bogota profile, 407,964.04 with G3. Ten more bytes of runtime. In the slab layouts of 44 the last stage no longer comes from the Verity matrix tail. `check_pack44.py` compares it with the committed stage and with FIPS 204, and nothing about it is proven. The tail rows of 44 keep the committed stage, so the two families of 44 no longer share their whole inverse. Keys do not change.

Alternatives. One product per pair: in the byte order of w1 the fields of two lanes move by two distances, and their copies fall on each other. Units of 96 bits: the copies of the neighbouring lanes, 52 or 70 bits away, fall inside the unit. The product by 88 on fractions gathered first: a product takes 39 bits and a lane has 64. The same stage for the tail rows of 44: possible and not built. A generated stage for 65 and 87: theirs is one load and one mask per word, and the packing is one product per 16 coefficients.
