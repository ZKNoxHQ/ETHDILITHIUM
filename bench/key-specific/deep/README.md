# Forward kernels on the stack (G3, EIP-8024)

Experimental. The Bogota profile of this benchmark (Amsterdam rules of Geth `b3564aed`) includes [EIP-8024](https://eips.ethereum.org/EIPS/eip-8024): DUPN, SWAPN and EXCHANGE reach stack items below the sixteenth, DUPN down to depth 235, for 3 gas each. The forward kernels of the G2 layouts were written for a stack of 16 reachable items and keep 116 words per response in memory between two uses. Here those words stay on the stack.

* **DFQ44G3**, **DFQ65G3**, **DFQ87G3** (Bogota profile, 65,536-byte code under EIP-7954). The layouts DFQ44G2, DFQ65G2 and DFQ87G2 of [slab](../slab/README.md) with the forward kernel of this directory. Host, memory map, tail, terminal, SHAKE256, ABI and key contracts are those of the G2 layout. A key installed for the G2 layout is used as it is.
* **DFX44G3**, **DFX87G3**. The same for the layouts DFX44G2 and DFX87G2 of [tail](../tail/README.md), whose keys are rows.

Nothing changes on Osaka, where the three instructions do not exist. The Osaka figures are those of [slab](../slab/README.md), whose key contracts the G3 layouts read as they are.

## Verification

Mean gas over the 100 keys and signed 32-byte digests of the committed benchmarks, through a cold ERC-1967 proxy. The G2 figures are read from [tail/logs](../tail/logs) and [slab/logs](../slab/logs).

| Level | G2 layout | Execution | G3 layout | Execution | Saved | | Receipt |
|---|---|---:|---|---:|---:|---:|---:|
| 44 | DFQ44G2 | 411,188.04 | DFQ44G3 | **407,964.04** | 3,224.00 | −0.78 % | 462,537.44 |
| 65 | DFQ65G2 | 482,816.47 | DFQ65G3 | **478,832.47** | 3,984.00 | −0.83 % | 547,636.87 |
| 87 | DFQ87G2 | 640,408.28 | DFQ87G3 | **634,904.28** | 5,504.00 | −0.86 % | 724,691.44 |
| 44 | DFX44G2 | 423,193.04 | DFX44G3 | **419,969.04** | 3,224.00 | −0.76 % | 474,542.44 |
| 87 | DFX87G2 | 662,153.28 | DFX87G3 | **656,649.28** | 5,504.00 | −0.83 % | 746,436.44 |

The saving is 760 gas per response (four, five and seven responses) and 184 gas on the challenge, whatever the key format. With the slab key and the terminal of slab 1.3.0, DFQ65G2 and DFQ65G3 are below the 484,000 gas target of [DETAILS.fr.md](../DETAILS.fr.md) for each of the 100 keys, in the Bogota profile (DFQ65G3: 478,275 to 479,510).

Gas of the first verification of 65 by component (`ksbench profile`, key 0):

| Component | DFQ65G2 | DFQ65G3 |
|---|---:|---:|
| Proxy | 5,835 | 5,835 |
| Host frame | 77,465 | 77,465 |
| Hint parser | 1,716 | 1,716 |
| Forward transform of the five responses | 73,270 | 69,470 |
| Challenge transform | 12,243 | 12,059 |
| Terminal | 40,703 | 40,703 |
| Slabs | 84,172 | 84,172 |
| SHAKE256 | 187,649 | 187,649 |
| Total | 483,053 | 479,069 |

A response frame costs 13,894 gas for 65 and 87 (14,654 in G2) and 14,017 for 44 (14,777).

## Deployment

| Level | Layout | Implementation creation | Against G2 | Per key, as G2 | Generic tx | Break-even, G2 | Break-even |
|---|---|---:|---:|---:|---:|---:|---:|
| 44 | DFQ44G3 | 94,538,937 | +855,329 | 80,280,898.40 | 1,538,968 | 75 tx | 75 tx |
| 65 | DFQ65G3 | 99,240,693 | +833,753 | 136,420,454.48 | 2,677,656 | 65 tx | 65 tx |
| 87 | DFQ87G3 | 92,712,072 | +833,704 | 212,354,757.48 | 4,653,976 | 55 tx | 55 tx |
| 44 | DFX44G3 | 96,368,382 | +855,401 | 90,476,157.56 | 1,538,968 | 86 tx | 85 tx |
| 87 | DFX87G3 | 94,049,732 | +833,716 | 250,569,990.12 | 4,653,976 | 65 tx | 65 tx |

The implementation is created once for all keys. It grows by 539 bytes (553 for 44). Break-even is the ceiling of the per-key installation divided by the saving per standalone transaction against the generic verifier, as in the root README.

| Runtime | Bytes | Spare | Forward kernel, bytes |
|---|---:|---:|---:|
| DFQ44G3 | 61,082 | 4,454 | 12,810 (12,257 in G2) |
| DFQ65G3 | 64,127 | 1,409 | 12,684 (12,145) |
| DFQ87G3 | 59,898 | 5,638 | 15,036 (14,497) |
| DFX44G3 | 62,261 | 3,275 | 12,810 (12,257) |
| DFX87G3 | 60,758 | 4,778 | 15,036 (14,497) |

## What the kernel keeps on the stack

The forward kernel of 65 ([fast/forward.hex](../fast/forward.hex)) and the 44 and 87 engines process a response in one straight program: the decoder writes 64 words with `MSIZE MSTORE`, the range check jumps out if a coefficient is out of range, the transform reads each word once, spills 52 intermediate words between its passes, reads each of them once, and stores the 64 words it returns. The 116 words written and read back whole are temporaries: a 16-item stack could not hold them.

[resident.py](resident.py) rewrites such a program:

* **Analysis.** The program runs once on symbols. A stored word is resident when every load of its address reads it whole, no unaligned load overlaps it, and it is outside the returned range. For the three kernels: 116 of 180 stores.
* **Translation.** The instruction order is kept. The store of a resident word disappears with the push of its address; a load becomes a copy of the value where it lies. Every stack shuffle of the original is dropped and derived again: before an instruction, the operands are brought to the top by the shortest sequence of at most three moves among SWAP1 to SWAP16, SWAPN, EXCHANGE, DUP and DUPN. Among sequences of the same cost the pass keeps the one that makes the next 16 instructions cheapest. A value is consumed in place at its last use and copied otherwise. Dead values are left on the stack, which peaks at 168 items of the 1,024 allowed.
* **Result.** 745 DUPN, 1 SWAPN and 124 EXCHANGE in the kernel of 65, the deepest item read at depth 127. The response path falls from 14,371 to 13,611 gas for 65 and 87 and from 14,494 to 13,734 for 44. With every store pinned to memory the same pass returns 14,353 gas for 14,371: the gain comes from the 116 words.

**Challenge.** The challenge reaches the same transform from another entry, with its 64 words in memory. [forward.py](forward.py) leaves that path and its memory image as they are and inserts 64 loads before the jump, in the order in which the response path leaves the decoded words on the stack (256 bytes, 384 gas). The challenge still gains 184 gas, since the transform no longer spills.

**Linking.** The immediate of the three instructions cannot be a JUMPDEST or a PUSH, by construction of EIP-8024. `forward.portable` also asserts that no immediate of these kernels reads as JUMP, JUMPI, PC, CODESIZE or CODECOPY, and that the jump operands found by a parser unaware of EIP-8024 are the right ones. [tail/build.py](../tail/build.py) therefore links the new kernels with its own tools: `layout(level, 'G', key, gen=3)` and `build(level, 'G', key, 3)`.

## Checks

`gen.py` proves each translation equal to its source as expression DAGs with hash-consed nodes: same condition on the range-check jump, same bytes returned, for the response path; same bytes returned from the same 64 memory words for the challenge path with its loads.

`run.sh` then checks in revm:

* **Kernels against G2** ([diff.mjs](diff.mjs), [diff.py](diff.py)). The implementation is called directly behind the `0xface6501` word. 1,211 calls per level return the same bytes from the G2 and the G3 implementation: 48 random responses, 1,127 responses with one coefficient at a bound of the range check (every position takes the last value refused and the first one accepted on both sides), 16 draw records, 4 raw challenges, 16 other sizes. The edge responses are transformed exactly when FIPS 204 accepts them: 547 transformed, 580 refused.
* **Mutants** ([mutate.py](mutate.py)). 60 per level: one EIP-8024 immediate moved to the neighbouring item, or two loads of the challenge exchanged. 172 are killed by 15 calls. The 8 others read another constant in place of a bound of the range check and are killed by the full set. None survives.
* **Functional suite**, every return value checked, for the five layouts: valid, modified digest, FIPS 204 with and without context, modified and short signature, other key, the boundary transcripts of glam and tail, `pk` and `setKey` reverts, direct calls to the implementation. For the three slab layouts, the cases of [slab/scen.mjs](../slab/scen.mjs) and 8 fresh keys per level with 24 random transcripts each, valid and with one flipped bit, against `@noble/post-quantum`.

The kernel comparison and the mutants use DFX44G3 and DFX87G3 for 44 and 87. DFQ44G3 and DFQ87G3 link the same kernel bytes at other offsets, and the functional suite runs them.

The six tail artifacts and the six slab artifacts do not depend on `gen`: `sha256sum -c tail/checksums slab/checksums`.

## Trust and limits

EIP-8024 is listed for Glamsterdam in [EIP-7773](https://eips.ethereum.org/EIPS/eip-7773) and its page is in Review. The kernels follow the encoding that Geth `b3564aed` and revm 43 implement, read in both sources: DUPN and SWAPN take `n = (x + 145) mod 256` for an immediate x outside 91 to 127, EXCHANGE a pair of depths with a sum of at most 30. If the opcodes or the encoding change before the fork, `gen.py` has to be adapted and run again. The G2 layouts stay available without EIP-8024.

Gas figures come from `glam/ksbench` (revm 43, AMSTERDAM rule set), which reproduces the committed Geth figures of the DFX layouts. The G3 figures have not been replayed with Geth.

The translation is checked, not proven: the DAG comparison depends on the symbolic machine of `resident.py`, and the revm runs cover what the harness sends. The Lean artefacts of the repository do not cover the new kernels. No audit.

The draw, the lift, the hint parser and the dispatch of the engines are the bytes of G2 at other offsets. The trust model of the key contracts is unchanged (see [slab](../slab/README.md#trust-and-limits)).

## Leads not taken

* SHAKE256, 187,649 gas. The 24 rounds of the permutation make 720 stores and 456 loads, and no load reads back a stored word whole: memory is used there to move lanes. The pass finds nothing to keep on the stack.
* Inline inverse, 60,300 gas for six rows. 131 stores and 180 loads, 119 of them unaligned. No resident word, and the shuffles derived by the pass cost 24 to 33 gas more than the originals. Kept as it is.
* Terminals (those of the 44 and 87 rows and the slab terminal of 65). Every store is returned. No resident word. The slab terminals of 44 and 87 have the same shape and were not run through the pass.
* Constants of the slabs pushed once per contract and read with DUPN. Built and measured on the template of slab 1.2.0: 360.00 gas less per verification for 604 bytes and 933,896.00 gas more per key than its chained copies. 2,595 verifications of one key pay that back. With the template of 1.3.0 the same change is worth 768 gas for about 1,700 bytes. Not taken; the key contracts stay those of G2.
* The lift of the challenge leaving its 64 words on the stack, without store and load: about 200 gas. Estimated, not built.
* The five responses in one frame: the offsets of 20 loads and 64 stores become variables or the data is copied. About 285 gas at best. Estimated, not built.
* A second copy of the transform for the challenge: 6,000 bytes, DFQ65G3 has 1,409 left.
* Osaka. DFQ65X2 is at 491,426.47 gas with slab 1.3.0, 7,426 above the 484,000 target. Its profile for key 0 (491,663 gas): SHAKE256 187,421, host frame 86,955 with the six inverses, slabs 84,092, responses 73,240, terminal 40,573, challenge 12,237. Nothing in this directory applies there.

## Reproduction

From `bench/key-specific`, after the DFX65, levels, glam, tail and slab replays, with the `.venv` of the [replay](../README.md#replay):

```bash
python3 deep/gen.py
python3 tail/build.py DFQ65G3 DFQ44G3 DFQ87G3 DFX44G3 DFX87G3
sha256sum -c deep/checksums
bash deep/run.sh
```

`gen.py` writes the three kernels and `generated/forward.json` (jump operands, facts of each translation). `tail/build.py` builds the five implementations only when they are named. `run.sh` writes one log per configuration in `deep/logs`, and [results.py](results.py) prints the tables above and `logs/summary.csv`.

`resident.translate(code, live_out=..., pinned=...)` applies to any straight program with constant memory addresses; `resident.check` compares the result with its source.
