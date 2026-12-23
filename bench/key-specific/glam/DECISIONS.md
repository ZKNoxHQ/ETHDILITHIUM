# glam decisions

## ADR-KSG-001: one implementation and packed rows under EIP-7954

Status: proposed, experimental (2026-12-22).

Context. In the Bogota profile a first account access costs 3,000 and code may reach 65,536 bytes. DFX65 touches nine cold accounts per verification, DFX44 eight and DFX87 twelve, because EIP-170 forced the split.

Decision. Link the host, the kernels and the SHAKE256 helper into one runtime per level (64,574, 61,274 and 59,590 bytes) and pack the unchanged row programs behind a prologue that jumps to row k: three per contract for 65, four for 44, two for 87.

Consequences. Three, two and five cold accounts. Execution falls by 15,556.00, 15,030.74 and 16,431.68 gas. A level deployed alone costs less: shared deployment −389,592, −617,031 and −519,451, per-key installation −968,250.64, −734,361.24 and −909,905.76. The three levels together cost 51,650,196 more (287,029,866 against 235,379,670) because DFX shares one SHAKE256 helper between them and each G implementation embeds its own; 54 to 71 keys, or 3,144 to 3,437 verifications, repay it. The largest creation transaction grows from 73,740,071 to 100,990,820 gas. G cannot be deployed on Osaka. 65 and 44 are at the account floor; 87 would need three rows per contract, 312 bytes over the limit.

Alternative, not built: leave the helper outside the G implementations. No extra deployment for the three levels, about 1,700 gas less saved per verification (estimate from the profiles).

## ADR-KSG-002: kernel routing by marker, SHAKE256 through a trampoline

Status: proposed (2026-12-22).

Context. A unified implementation exposes its kernels to direct calls. Routing on calldata size let a direct `verify` call reach SHAKE256 and return bytes the caller can grind: about 2^32 trials against a check of the first four returned bytes.

Decision. Kernel mode requires ADDRESS equal to the implementation. A route then requires a marker in the first four bytes (0xface6501 forward or engine, 0xface6502 inverse of 65, 0xface6503 trampoline) or, for the terminal and raw permutation inputs only, three zero leading bytes and an exact size. SHAKE256 inputs, whose first bytes are data, go through a trampoline that strips the marker word and calls the implementation again, so that CALLER equals ADDRESS. Everything else, every ABI selector included, reaches the Solidity dispatcher.

Consequences. Three trampoline frames cost about 1,100 gas per verification. A call with three zero leading bytes and exactly the terminal or 800-byte length still reaches those kernels; only a caller that sends such a selector to the implementation and trusts the result is exposed. The functional suite requires both `verify` overloads to revert on the implementation at 20 lengths.

## ADR-KSG-003: engine linked into the 44 and 87 Osaka implementations

Status: proposed, optional (2026-12-22).

Context. The 44 and 87 engine is a separate 2,600-gas account on Osaka while DFX65 already embeds its forward kernel. The first X build lost most of the access saving to dispatch and a trampoline on the challenge.

Decision. Mark every engine call with 0xface6501, give the challenge entry a dispatch word (`engine_with_word`) and use a one-test dispatcher.

Consequences. 1,767.74 and 1,243.68 gas saved per verification, 694 and 635 bytes left under EIP-170. Rows unchanged.

## ADR-KSG-004: Osaka 65 unchanged

Status: accepted (2026-12-22), superseded on 2026-12-23. ADR-KST-006 of [tail](../tail/DECISIONS.md) reaches eight accounts with the last row in fragments. ADR-KSQ-001 of [slab](../slab/DECISIONS.md) reaches seven with a key of four slab contracts.

Context. The shared DFX65 code (64,766 bytes) needs three accounts and its rows and directory (109,838 bytes) need five, so the floor is eight accounts against nine today.

Decision. Keep DFX65. Reaching eight needs rows that span two contracts and saves at most 2,600 minus an extra call. A looped terminal that could share an account costs about 13,000 more gas.

## ADR-KSG-005: revm harness for the new layouts

Status: accepted for exploration (2026-12-22).

Context. The pinned Geth evm could not be downloaded in the development environment, and the G runtimes need the AMSTERDAM rules.

Decision. Measure with `ksbench` (revm 43, OSAKA and AMSTERDAM). It reproduces the committed Geth figures of the DFX layouts to the unit.

Consequences. The G and X figures still need a Geth replay before they join the committed tables.
