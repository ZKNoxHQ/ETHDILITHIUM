# ML-DSA verification in Lean 4

This project compares the external, pure verification mode of `@noble/post-quantum@0.5.4` with the optimized Solidity verifier at three levels. The theorem relates **two executable Lean models**. [Runtime checks](../bench/mldsa/validation/README.md) connect them to the published JavaScript package and the compiled contracts. The JavaScript and EVM semantics themselves have no machine-checked translation here.

## Check the theorem

Use the pinned Lean 4.19.0 toolchain. The Lean project imports only Std and has no external Lake dependency. From the repository root, run

```bash
cd formal
lake build MLDSA
lake env lean Axioms.lean
```

For a clean proof check, build in a newly extracted directory. The archive excludes all compiled Lean objects. The command `bash formal/check.sh` from the repository root also builds a native replay program, rejects undeclared axiom dependencies, checks 778 SHAKE outputs against Python hashlib and replays the three detailed fixtures. It needs Python 3.12 and no npm installation. The accepted Lean dependencies are `propext`, `Quot.sound` and `Classical.choice`. The axiom report covers 26 named theorems, including the transitive dependencies of the main result.

## Main statement

[Public.lean](MLDSA/Public.lean) contains the following theorem.

```lean
theorem serialized_fips (p : Level) (blocksA blocksC : Nat)
    (pk msg sig ctx : Bytes) (err : PhaseError) (padA padB : Nat) :
    verifySerialized p (fips blocksA blocksC) pk msg sig ctx err padA padB =
    verifyNoble p (fips blocksA blocksC) pk msg sig ctx
```

The left side expands the compact public key, serializes it in the frontend format, checks its headers, decodes its words and applies the packed norm test. The right side starts with the same compact key and follows the scalar verification equations. Both functions return `Option Bool`. Equality covers acceptance, rejection and absence of a decision. Inputs and phase errors are quantified, independently of any test fixture.

| Level | Compact bytes | Extended bytes | Signature bytes | Challenge bytes | Matrix |
|---|---:|---:|---:|---:|---:|
| 44 | 1,312 | 21,216 | 2,420 | 32 | 4 × 4 |
| 65 | 1,952 | 38,112 | 3,309 | 48 | 6 × 5 |
| 87 | 2,592 | 67,680 | 4,627 | 64 | 8 × 7 |

- The key relation is exact expansion from the same compact key. Length and header checks alone cannot establish that an arbitrary caller-supplied matrix, transformed public vector and tr come from that key. The frontend and the account must preserve this binding.
- The model uses a common SHAKE implementation and arbitrary finite numbers of blocks for rejection sampling. `none` denotes a wrong compact-key length, an out-of-domain context or a prefix too short to finish. Both models attempt key expansion before signature decoding. Prefix exhaustion can therefore precede a rejection that JavaScript would report earlier. No bound on the number of blocks consumed by every input is claimed. In the runtime checks each matrix entry gets six SHAKE128 blocks and the ball sampler gets three SHAKE256 blocks. Any exhaustion fails the test.
- The modeled phase error, measured in units of 2⁻⁶⁴, lies in [−2³⁰, 2³⁰ + 1] for every row and coefficient. [Phase.lean](MLDSA/Phase.lean) derives the necessary accuracy and hint equality for the factored last octet under its explicit operand bounds. Writing q = 8,380,417, the first signed operand is centred at 32q for output 0 and 80q otherwise. Other operands are centred at zero. Radii are 32q for outputs 0 and 4, 16q for 2 and 6, and 8q for the odd outputs. The proof covers carries across four lanes and the special rounding of output 6. The stronger `Phase.octet_eq` derives those intervals from four octets whose inputs after removal of column offsets lie in [0, 8q]. Connecting earlier packed instructions to these stripped octets remains an implementation obligation.
- `fips_call_eq` and `wallet_call_eq` in [Interface.lean](MLDSA/Interface.lean) give the return conventions when expansion succeeds. The pure call reverts on signature length or context length errors. The wallet overload processes a 32-byte message with empty context and returns `0x024ad318` or `0xffffffff`. The normalized theorem uses false for a wrong signature length after successful expansion. The interface model assumes a functioning helper and sufficient gas.

## What is proved at each step

| Module | Key statements and scope |
|---|---|
| [Key](MLDSA/Key.lean), [Blob](MLDSA/Blob.lean) | `chunks_eq` preserves accepted triples across 192-byte frontend and 168-byte Noble batches. `expand_eq` covers the transformed t1, `expanded_layout` gives dimensions and canonical lanes, and `blob_decode` proves that the serialized key reads back exactly. |
| [Response](MLDSA/Response.lean), [PackedNorm](MLDSA/PackedNorm.lean) | Equality of signed decoding modulo q and the lazy lane representation. `packed_evm_eq` proves the accumulated guard-bit test, including the short last group, for every response bit pattern under the stated slot mapping. |
| [HintRows](MLDSA/HintRows.lean) | `hints_eq` covers invalid counts, non-increasing indices, padding, empty rows and bit masks. |
| [Sample](MLDSA/Sample.lean) | `sample_eq` relates scalar SampleInBall to batched selection, rejection order, sign handling, the dummy draw at level 44 and stream restart. |
| [Matrix](MLDSA/Matrix.lean) | `ntt_residue_eq` relates eager and delayed reductions for a common butterfly schedule. `packedDot_eq` separately proves the packed two-product lane result for canonical terms and the permitted number of columns. |
| [Hint](MLDSA/Hint.lean), [Phase](MLDSA/Phase.lean) | `hint_eq_with_error` covers both hint values for every canonical residue. `Phase.factored_packed_eq` applies the concrete last-stage coefficients and bias modulo 2²⁵⁶ to four input tuples. |
| [Codec](MLDSA/Codec.lean), [Verify](MLDSA/Verify.lean) | Packing, transcript framing, recomputed challenge and exact word comparison. `compareWords_eq` treats the two ignored 16-byte tails independently. No collision-freedom premise is required. |
| [Shake](MLDSA/Shake.lean), [Concrete](MLDSA/Concrete.lean) | Executable Keccak-f and SHAKE, proof of squeeze length and instantiation of the theorem over the common hash functions. |
| [Public](MLDSA/Public.lean), [Interface](MLDSA/Interface.lean) | Byte-level key interface, composition of verification and the two return conventions. |

## Where testing takes over

The Lean models share parameters, byte helpers, parts of the matrix expansion, the butterfly schedule and SHAKE. The source-level equations are manually transcribed. The proofs do not cover a JavaScript engine, solc, Yul instruction scheduling, the physical routing of every SWAR multiplication, memory aliasing, the deployed permutation helper or proxy execution. In particular, the arithmetic proofs for the packed dot product and last inverse stage are separate refinements. The end-to-end theorem uses the logical dot product and the stated phase-error type. Signing, key generation, prehash, external mu and the ETHDilithium variant are outside this theorem.

The replay includes the 312 external pure verification cases in `test/KAT/oracle` from commit `7cf3811`. For those cases the Python FIPS 204 oracle independently recomputes the expanded public key and the expected decision. The reproducible bridge uses the same public keys, messages, contexts and signatures in four paths. [cross.py](tests/cross.py) requires identical decisions from unmodified Noble, the compiled EVM verifier, the Lean compact model and the Lean packed path. It checks every extended-key byte. For speed the large replay reuses the key value after comparing its serialization, as justified by `public_core_eq`. The detailed fixtures also run the decoder on the actual frontend bytes. See [the trace harness](../bench/mldsa/trace/README.md) for the independent intermediate comparisons.

```bash
# From the repository root with the documented tooling installed
(cd js && npm ci --ignore-scripts)
node bench/mldsa/wallet_all.mjs
bash formal/check.sh
(cd formal && python3 tests/check_models.py && python3 tests/cross.py)
```
