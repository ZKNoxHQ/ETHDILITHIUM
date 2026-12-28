# Porting log: Lean 4.19.0 → 4.36.0

Each entry: file, error on 4.36.0, fix. No statement is changed; only proofs, lemma names and options
(`git diff 4904da4 -- MLDSA` removes no `theorem`/`def` line). The 759 theorems of `Axioms.lean` and
`KSAxioms.lean` keep their names and depend only on `propext`, `Quot.sound`, `Classical.choice`.

- `vendor/standards` (000014-standards, Lean 4.34.1 upstream): builds unmodified on 4.36.0, no fix.
- `vendor/verity` (Verity ab64f5c, Lean 4.36.0 upstream) and `MLDSAVerity/` (mldsa-verity 62886bc, Lean 4.36.0):
  unmodified. Only the build changes: one Lake project instead of `verity/rebuild.sh`. Several files write
  `generated/*` from `#eval` at elaboration time, relative to the working directory; Lake runs Lean from the
  project root, hence the directory `generated/` (ignored by git). `Direct87.lean --run` reads
  `src/ZKNOX_NTT_dilithium_dot.sol`, copied unchanged to `MLDSAVerity/inputs/src/`.
- Generated files of formal 2.12.1: the generators of `tools/` (`--check`) still match every file, including
  `Q/GlueG3.lean`, which `ks_g3_gen.py` derives from the ported `Q/GlueG2.lean`.

Reproduce: `bash l0_check.sh KSROOT` (see the header of the script).

## Global lemma renames (tools/../renames, applied by script)

| Old name (4.19) | New name (4.36) | Same statement |
|---|---|---|
| `Int.ofNat_ediv` | `Int.natCast_ediv` | yes |
| `Int.ofNat_emod` | `Int.natCast_emod` | yes |
| `Int.ofNat_add` | `Int.natCast_add` | yes |
| `Int.ofNat_mul` | `Int.natCast_mul` | yes |
| `Int.toNat_ofNat` | `Int.toNat_natCast` | yes |
| `Nat.testBit_to_div_mod` | `Nat.testBit_eq_decide_div_mod_eq` | yes |
| `Array.mkArray` | `Array.replicate` | yes (definition) |
| `Array.push_toList` | `Array.toList_push` | yes |
| `Option.bind_eq_some` | `Option.bind_eq_some_iff` | yes |
| `Option.map_some'` | `Option.map_some` | yes (argument order differs) |
| `Std.Range.forIn_eq_forIn_range'`, `Std.Range.size` | `Std.Legacy.Range.…` | yes |

## Per-file fixes

| File | Error on 4.36 | Fix |
|---|---|---|
| MLDSA/Response.lean `centerQ_small` | `split` cannot split the `if` after `simp only [centerQ, q]` (the decidability instance still mentions `q`) | `simp only [centerQ]; split <;> simp only [q] at * <;> omega` |
| MLDSA/Response.lean `lane_norm`, `lane_bounds` | `simp` leaves `decide (197 ≤ x ∧ …) = true` after instantiating the level, `omega` fails | `simp only [zGoodEvm, decide_eq_true_eq] at *` before `cases` |
| MLDSA/HintRows.lean `wordCounts_iff` (nil case) | `simp` cannot use `decide_eq_true_eq`: the instance of `decide` still mentions `packWords w g []`, not reducible-defeq to the simplified proposition | `unfold wordCounts; rw [decide_eq_true_iff]; simp [packWords, …]` |
| MLDSA/Blob.lean (3×) | `List.drop_append` is now the general `drop i (l₁ ++ l₂) = drop i l₁ ++ drop (i - l₁.length) l₂` | use `List.drop_length_add_append`, the 4.19 statement under its new name |
| MLDSA/PackedNorm.lean `complete_norm` | after unfolding `group`, the inner `∀ l ∈ (group p x g).lanes` has a dependent binder type (`Lane p (group …).tail`) and `List.forall_mem_map` no longer rewrites it (term not type-correct at implicit transparency) | local `have hgroup` that states the same step with `show` on the unfolded list, then `simp only [groups, List.forall_mem_map, hgroup, …]` |
| lakefile.toml, lib MLDSA | (1) `maximum recursion depth` on the large generated list literals (TermData, Q/TermData, Template, Dec/Window…); (2) `(deterministic) timeout at whnf` on the `rfl` proofs of straight-line code (`blk10_run`, `col0_run`…): Meta `isDefEq` on `(f a).i =?= s` became very slow (Inv/Data: 18 s on 4.19, > 10 min on 4.36) | `leanOptions = {maxRecDepth = 200000, maxHeartbeats = 2000000, backward.isDefEq.lazyWhnfCore = false}` for the library MLDSA (Inv/Data back to 8 s). Options only, no source change, generated files unchanged |
| MLDSA/KS/Quartet.lean `quartet_eq` (`have l4`) | `omega`: maximum recursion depth (triggered by the hypothesis `l3`, which mentions the folded `q`) | `unfold q; clear l3; omega` (l3 is still used later) |
| MLDSA/KS/Fwd/Body.lean `fwd_body` | `rw [e]` finds no `s0.vars[k]`: `e` was elaborated with the bound proof `hk64 : k < 64`, the goal with `hk : k < s0.vars.length`; the two index proofs are no longer identified by `kabstract` | state `e` as `s0.vars[k]'hk = inVar k` |
| MLDSA/KS/Q/TermSpec.lean `lane_v0`, `cLane_eq` | `unfold md` leaves `match 0 with …` (4.19 reduced it), the next `rw [h]` fails | `rw [md.eq_1]` instead of unfolding `md` |
| MLDSA/KS/Q/SlabArith.lean | `a private declaration MLDSA.KS.Slab.termQ has already been declared`: `local notation "Q"` now generates a parser named `termQ`, which clashes with the theorem `termQ` | name the two local notations: `local notation (name := slabQInt1)` / `(name := slabQInt2) "Q" => (q : Int)` (theorem names unchanged) |
| MLDSA/KS/Q/SlabArith.lean (`have lj'`) | `omega`: maximum recursion depth, triggered by the hypothesis `l3` with the folded `q * 2^26` (as in Quartet) | `clear l3; omega` |
| MLDSA/KS/Hint/Counts.lean `f1_zero`, `split_ok` | `show 0x808080808080 &&& (Cw cd ||| Dw (Cw cd)) = 0 ↔ _` does not finish (> 10 min; 16 s for the whole file on 4.19): the defeq check of the literal mask against `wand`/`wor` | `unfold wand wor` (resp. `unfold wand`), which produces the same goal |
| MLDSA/KS/Rec/Filter.lean `flags_first` | `Nat.ne_zero_implies_bit_true` removed | `Nat.exists_testBit_of_ne_zero` (same statement) |
| MLDSA/KS/Rec/Filter.lean `low_mask`, `splice` | `show (wadd F (2^256 - 1 - 0)) ^^^ F = _` (and `unfold wxor`, `delta wxor`) exhausts memory (13 GB, OOM; 0.75 GB for the file on 4.19): the defeq/rfl check unfolds `^^^` on symbolic words | `rw [wxor]`, resp. `rw [wxor, wand, wxor]`, which produce the same goals |
| MLDSA/KS/Rec/Loop.lean `flg_zero`, `nxt_bytes` | elaboration does not finish (0.7 GB / 2.5 s for the file on 4.19): unifying `flg B w` with `H80 &&& (w &&& wsub B w)` (passing `hF`, `Nat.and_le_left`, `h0`), and `show wxor (…) w = _` for `nxt` | `rw [flg, wand, wand]` at the start of `flg_zero`; in `nxt_bytes` a local `ef : flg B w = H80 &&& (w &&& wsub B w)` (proved by `rw`), used with `rw` to pass `hF`, `hset`, `hmin` and `hFlt`; `rw [nxt]` in place of the `show` |
| MLDSA/KS/Rec/Words.lean `sign_word`, `sign_word2` | `show`/`rfl`/`simp only [wand, wor]` between `wand`/`wor` and `&&&`/`|||` do not finish (12 GB): the kernel and `isDefEq` try to evaluate `wmul b C0` (symbolic `b`, 256-bit literal `C0`) when they compare Nat bitwise operations | the same steps with `rw` and the equation lemmas (`rw [wand, wand, wand, wand, wor, wor, wor, wor]`, `rw [e, wor, wor]`, `rw [wor.eq_1 …]`, `rw [wand.eq_1 …]`); the closing `rfl` is no longer needed |
| MLDSA/KS/Host/Model.lean | `simp only at this` makes no progress (the `congrArg` term is already beta-reduced) | `try simp only at this` |
| MLDSA/KS/Host/Model.lean `core_cases_x` | `simpa using hl` gives `¬ sig.length = 3309` but the `if` condition keeps `Level.l65.sigBytes` | `simpa [show Level.l65.sigBytes = 3309 from rfl] using hl` |
| MLDSA/KS/Host/Sponge.lean `pack_eq` | `unfold pack wor wshl W` exhausts memory (12 GB) | `rw [pack, wor, wor, wor, wshl, wshl, wshl, W]` (same goal) |
| KSCheck.lean, Replay.lean, tests/ShakeVectors.lean (executables) | `String.trim` removed | `.trimAscii.toString` (the inputs are ASCII lines) |
| MLDSA/KS/Host/RfRun.lean `sr_val`, the refill run | `show (if 3 < 256 then X * 2^3 % 2^256 else 0) &&& 0x7ff…f8 = _` and `show 8 * wand (swar …) 0xff…ff = _` exhaust memory (12 GB) | `rw [wand, wshl, W]`, resp. `rw [← wand]` (same goals) |
| MLDSA/KS/Host/ShakeLink.lean `kRound_size` | with `Id.run` in the simp set the goal stays `Array.size (pure #[…])` (`Id` changed) | drop `Id.run` from the simp set (`Id.run_pure` then applies) |
| MLDSA/KS/Host/ShakeLink.lean `kPadded_fold` | `Id.pure_eq`, `Id.bind_eq` removed; the new `do` elaborator compiles the loop of `kPadded` with state `(state, pos) : Array UInt64 × Nat` instead of `MProd Nat (Array UInt64)`, so `rw [kloop]` no longer matches | new private lemma `kloop_new`, the same induction as `kloop` for the new loop shape; `simp only [Id.run_bind, Id.run_pure]; rw [kloop_new]; rfl`. `kloop` itself is kept and still proved. `shake256_copy` (`rfl` with `smartUnfolding false`) passes unchanged |

## nist-lean 2.0.0 (ZKNOX release, two commits on mldsa-verity 62886bc, Lean 4.19.0)

Imported as released in commit "Import nist-lean 2.0.0" (Lean 4.19 text), then ported. Base modules:
`Shake.lean` and `Hint.lean` are nist's; `Matrix.lean` keeps both appended blocks (nist's Noble butterflies
`nobleStep*`, `nttNobleArray_def`, `dotNoble_def` inside the first `namespace MLDSA`, keyspecific's
lazy schedule after it), no statement changed. `Axioms.lean` is nist's 95-theorem gate (its first 26
lines are the former `Axioms.lean`). The tests read their vectors from `tests/KAT` (see `tests/KAT/SOURCE`).

Global renames (same table as above) applied to the nist modules: `Int.ofNat_emod`, `Int.toNat_ofNat`,
`Nat.testBit_to_div_mod`, `Array.push_toList`, `Option.map_some'`; `NistReplay.lean`: `String.trim` →
`.trimAscii.toString`.

| File | Error on 4.36 | Fix |
|---|---|---|
| MLDSA/Nist/Hint.lean `useHint_eq` | `simp` leaves casts `((95232 : Nat) : Int)` of literals; `omega` treats them as atoms | add `Int.cast_ofNat_Int` to the simp set |
| MLDSA/Nist/Verify.lean `norm_cell` | as in Response.lean: `split` cannot split the `if` of `modpm` once `simp` unfolded `q` (instance), `decide_eq_true_eq` does not fire, and `omega` does not split `natAbs` | `simp only [zGoodEvm, decide_eq_true_eq]` first; `by_cases` on the condition of `modpm`, `rw [if_pos/if_neg]`, `Int.natAbs_eq` as a hypothesis, `simp only [… , Int.cast_ofNat_Int, Nat.reduceDiv] at *`, `omega` |
| MLDSA/Nist/Sponge.lean `size_permute` | `show`/`exact size_round` after `List.foldl_append` time out at `whnf` (Meta `isDefEq` evaluates the symbolic round) | local induction lemma over the list of constants using `rw [List.foldl_cons]`, `cases` on `Shake.rc.toList` (nil case by `decide`); same statement |
| MLDSA/Nist/Budget.lean | `Option.some_bind` removed | `Option.bind_some` (same statement) |
| MLDSA/WireKey.lean `flatMap_chunk`, `take_prefix` | `List.drop_append`, `List.take_append` now general (as in Blob.lean) | `List.drop_length_add_append`, `List.take_length_add_append` (the 4.19 statements) |

Key-specific module adapted to the new `Shake.lean`:

| File | Change |
|---|---|
| MLDSA/KS/Host/ShakeLink.lean | `shake256_copy` was `rfl` (with `smartUnfolding false`) between `shake256` and the text copies `kSponge`/`kPadded`/`kSqueeze`/`kInject`/`kRound` of the private 4.19 definitions. Shake.lean now has public definitions without `do` blocks (`round` via `Array.ofFn` and `getD`, `absorb` by recursion), so `rfl` no longer holds syntactically (a `rfl` on 25 symbolic lanes times out after 4 min). The copies are kept; new bridge lemmas `kRound_eq` (both rounds evaluated by `simp` to the same 25 lanes, `a[i]!` vs `a.getD i 0`; 7 s), `kRC_eq`, `kPermute_eq`, `kInject_eq`, `absorb_kStep`, `kPadded_eq`, `kSqueeze_eq`; `shake256_copy` is moved after `kPadded_fold` and proved by `rw [kSponge, kSqueeze_eq, kPadded_eq]; rfl`. **Statement unchanged; the statement line changes only in its proof part (`:= rfl` → `:= by`).** No other line of formal 2.12.1 changes. |

New: `MLDSA/KS/Host/Nist.lean` (composition with FIPS 204, see REPORT.md) and `L0Axioms.lean` (16 theorems).

## L7: Anthropic's lemmas on FIPS 202 and FIPS 204 (vendored for L7)

L7 (`L7/`, `L7Axioms.lean`) proves that ZKNOX's FIPS 204 transcription (`MLDSA/Fips204.lean`) and
Anthropic's (`vendor/standards/Standards/Fips204.lean`) agree. It uses Anthropic's lemmas, vendored from
`notes/000014-standards/lean/Standards` of the Anthropic notes repository at commit a9d52cd (Lean 4.34.1
upstream): `Pseudocode/Lemmas.lean`, `Basic/Lsb.lean`, `Fips204/Lemmas.lean`, `Fips204/Lemmas/*.lean`
(Ball, Bits, Encoding, External, Hints, Limits, NTT, Norm, Packing, Rounding, Sampling). The files already in
`vendor/standards` (`Fips204.lean`, `Basic/Lemmas.lean`, `Fips202/Lemmas.lean`, `Fips202/Fast.lean`) are
byte-identical to that commit. One porting fix:

| File | Error on 4.36 | Fix |
|---|---|---|
| vendor/standards/Standards/Fips204/Lemmas/Hints.lean `while_eq_some` (case `First < Index`) | `grind` no longer closes the goal after `simp [List.pairwise_append] at rising ⊢` | the same argument by hand: `have hlt : byteAt y (Index - 1) < byteAt y Index := by omega` and `exact ⟨rising.1, hlt, fun a ha => ⟨rising.2 a ha, Nat.lt_trans (rising.2 a ha) hlt⟩⟩` (statement unchanged) |

`L7/HintA.lean` restates, with an `a` prefix, the `private` lemmas of that file (`segment`, `cut`, `rows`,
`Checks`, `while_eq_some`, `unpack_eq_some`) by the same proofs, because a private lemma cannot be used from
another file. Nothing upstream is changed beyond the fix above.
