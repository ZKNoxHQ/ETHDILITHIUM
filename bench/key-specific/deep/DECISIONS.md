# deep decisions

## ADR-KSD-001: the forward kernels keep their temporaries on the stack, by translation

Status: proposed, experimental (2026-12-23).

Context. In the Bogota profile the forward transform of the responses is 73,270 of 494,291 gas for 65. Its kernel decodes a response into 64 memory words and spills 52 more between the passes of the transform, each word written once and read once, because DUP and SWAP stop at 16 items. EIP-8024 lifts that limit for 3 gas per access. The kernel is a committed artifact with two generators (the Verity decoder and the transform of `pythonref/ntt_mont`), also used on Osaka.

Decision. Leave the generators alone and translate their output. `resident.py` runs the straight program on symbols, keeps on the stack every word that is stored once and only read back whole, and derives all stack shuffles again, with the instruction order unchanged. `forward.py` applies it to the response path of the three kernels.

Consequences. 760 gas less per response and 184 less on the challenge: 3,984.00 gas per verification for 65, 3,224.00 for 44, 5,504.00 for 87. The kernels grow by 539 to 553 bytes, which DFQ65G3 can still hold (856 bytes left then, 1,409 with the terminal of slab 1.3.0). The Osaka kernels and their generators are untouched. The translation is tied to the shape of the program (one range-check jump, one RETURN), which `forward.split` asserts.

Alternatives. Generators that emit stack code directly: two generators to change, the Lean side of the decoder included, for the same schedule. Hand-written schedule: 116 words and 870 deep accesses.

## ADR-KSD-002: EIP-8024 as a dependency of the G3 layouts

Status: proposed, experimental (2026-12-23).

Context. The Bogota profile is defined by Geth `b3564aed`, whose Amsterdam instruction set enables EIP-8024 together with the 65,536-byte code limit that the G layouts already need. revm 43, the harness, enables it in the same rule set. The EIP is listed for Glamsterdam in EIP-7773 and its page is in Review.

Decision. The G3 layouts use DUPN (0xE6), SWAPN (0xE7) and EXCHANGE (0xE8) with the immediate encoding that both implementations share, read in `core/vm/instructions.go` and in `revm-interpreter/src/instructions/stack.rs`. G2 stays in the tree as the layout without them.

Consequences. A G3 implementation runs only where EIP-8024 is active. A change of opcode or encoding before the fork means running `gen.py` again after adapting `encode_single` and `encode_pair`. The immediates cannot be a JUMPDEST or a PUSH. `forward.portable` asserts in addition that none reads as a jump or as code introspection for a parser unaware of the EIP, so that the linker of tail keeps its rules.

Alternatives. Wait for the final specification: the measurement would be missing while the fork is being scoped.

## ADR-KSD-003: the challenge path keeps its memory image

Status: proposed, experimental (2026-12-23).

Context. The transform has two entries: after the decoder, and from the challenge path (draw and lift, or a raw challenge), which writes the 64 words to memory and jumps to the transform. After the translation the transform expects them on the stack, in the order in which the response path leaves them.

Decision. Keep the code of the challenge path and insert 64 loads before its jump, in that order (256 bytes, 384 gas). `gen.py` proves the path equal to the original transform on the same memory words.

Consequences. One transform for both paths. The challenge gains 184 gas instead of 568. The draw, the lift and the hint parser are the committed bytes at new offsets.

Alternatives. A lift that leaves its words on the stack: about 200 gas, new Verity code. A second copy of the transform: 6,000 bytes.

## ADR-KSD-004: G3 takes the key contracts of G2

Status: proposed, experimental (2026-12-23).

Context. The slab key pushes or copies bias and mask for every quartet. With DUPN they can be pushed once per contract and read where they lie: 6 gas less and 10 bytes more per quartet than the chained copies of slab 1.2.0. The implementation holds the length of a key contract as a constant, so it accepts one template only.

Decision. Measure it and keep the chained template. DFQ65G3 reads the keys of DFQ65G2; DFX44G3 and DFX87G3 read those of DFX44G2 and DFX87G2.

Consequences. Switching an account from G2 to G3 changes the implementation address and nothing else. The alternative was measured on the template of slab 1.2.0: 489,710.47 gas per verification against 490,070.47, for 46,030 bytes per key contract instead of 45,728 and 142,644,607.60 gas per key instead of 141,710,711.60. 2,595 verifications of one key pay back 933,896.00 gas.

## ADR-KSD-005: what the pass is not applied to

Status: proposed, experimental (2026-12-23).

Context. The pass could run on every straight kernel of the implementation.

Decision. Apply it to the forward kernels only.

Consequences and measurements. SHAKE256: 720 stores and 456 loads in the 24 rounds, none of them a whole word read back, gain 0. Inline inverse: 131 stores, 180 loads of which 119 unaligned, no resident word, and 24 to 33 gas lost on the derived shuffles. Terminals of 44, 87 and of the slab key: every store is returned, no resident word. These kernels use memory to move lanes, which a deeper stack does not replace.

## ADR-KSD-006: checks of the translation

Status: proposed, experimental (2026-12-23).

Context. The translation rewrites about 10,000 bytes of verified or tested code per kernel. A wrong depth in one access may only show on particular inputs.

Decision. Three independent checks. Symbolic: source and result as hash-consed expression DAGs, equal on the range-check condition and on the returned bytes. Concrete: the G2 and the G3 implementation called directly in revm on the same 1,211 inputs per level, with one coefficient at each bound of the range check at every position and the expected verdict of FIPS 204. Mutants: 60 per level, one immediate moved to a neighbouring item or two challenge loads exchanged; a survivor is accepted only if its DAG equals the kernel's.

Consequences. The first sample of the concrete test missed mutants of the range check, which need their own coefficient at a bound; the full set kills the 180 mutants. The functional suites of the three levels pass with every return value checked. Nothing is proven in Lean.
