/- SPDX-License-Identifier: MIT -/
import MLDSA.Interface
import MLDSA.Nist.Budget
import MLDSA.Nist.Sponge

/-!
# The verifier against NIST FIPS 204

`Public.lean` and `Interface.lean` relate the model of the EVM verifier to
`verifyNoble`, a scalar model of `@noble/post-quantum`. `MLDSA/Nist` relates
`verifyNoble` to `FIPS204.Verify`, the transcription of the standard in
`Fips204.lean`, and the SHAKE of the models to the transcription of FIPS 202
in `Fips202.lean`. This file composes them.

In every statement the left-hand side is the model of the verifier, with its
own SHAKE (`fips`), and the right-hand side is made of the two transcriptions
only: ML-DSA.Verify of FIPS 204 on the XOFs `FIPS204.shake`, which are
SHAKE128 and SHAKE256 of FIPS 202. `fips_standard` is the equality of the two
XOFs.

`nist_accept` has no hypothesis. `nist_eq` extends the equality to the
rejections and to `none`, when the finite XOF streams are long enough for
RejNTTPoly and SampleInBall (`FIPS204.Enough`): with a stream that ends
too early, the standard and the verifier need not meet that end at the
same step, and one can answer `none` where the other answers `false`.

The last section removes the budgets from the statement. FIPS 204 reads
its XOFs without a bound, so its verdict is the one reached at any budget
at which its two sampling loops end (`FIPS204.Verdict`). A verdict never
changes when the budgets grow (`nist_stable`, `FIPS204.verify_stable`), and
a verdict of the verifier and a verdict of the standard are equal whatever
the two pairs of budgets (`nist_agree`).
-/
namespace MLDSA

/-- **The XOFs of the models are SHAKE128 and SHAKE256 of FIPS 202**, cut
after the same numbers of blocks. -/
theorem fips_standard (blocksA blocksC : Nat) :
    fips blocksA blocksC = FIPS204.shake blocksA blocksC := by
  have hm : (fips blocksA blocksC).matrix = (FIPS204.shake blocksA blocksC).matrix := by
    funext seed
    exact shake128_eq seed (168 * blocksA)
  have hb : (fips blocksA blocksC).ball = (FIPS204.shake blocksA blocksC).ball := by
    funext seed
    exact shake256_eq seed (136 * blocksC)
  have hh : (fips blocksA blocksC).hash = (FIPS204.shake blocksA blocksC).hash := by
    funext str len
    exact shake256_eq str len
  cases h1 : fips blocksA blocksC
  cases h2 : FIPS204.shake blocksA blocksC
  rw [h1] at hm hb hh
  rw [h2] at hm hb hh
  simp only at hm hb hh
  rw [hm, hb, hh]

/-- **The verifier accepts exactly the signatures that FIPS 204 accepts.**
All three levels, every public key, message, signature and context, every
XOF budget, every phase error within its type and every padding. -/
theorem nist_accept (p : Level) (blocksA blocksC : Nat)
    (pk msg sig ctx : Bytes) (err : PhaseError) (padA padB : Nat) :
    verifySerialized p (fips blocksA blocksC) pk msg sig ctx err padA padB = some true ↔
      FIPS204.Verify p (FIPS204.shake blocksA blocksC) pk msg sig ctx = some true := by
  rw [← fips_standard, serialized_fips, FIPS204.accept_iff]

/-- The verifier and FIPS 204 give the same answer, rejections included, on
a key of the right length when neither sampling loop runs out of stream. -/
theorem nist_eq (p : Level) (blocksA blocksC : Nat)
    (pk msg sig ctx : Bytes) (err : PhaseError) (padA padB : Nat)
    (hpk : pk.length = p.pkBytes)
    (enough : FIPS204.Enough p (FIPS204.shake blocksA blocksC) pk sig) :
    verifySerialized p (fips blocksA blocksC) pk msg sig ctx err padA padB =
      FIPS204.Verify p (FIPS204.shake blocksA blocksC) pk msg sig ctx := by
  rw [← fips_standard] at enough ⊢
  rw [serialized_fips, FIPS204.verify_eq_noble _ _ _ _ _ _ hpk enough]

/-- A signature accepted by the Noble model has the length of its level and
a context of at most 255 bytes. -/
private theorem accepted_shape (p : Level) (H : Xof) (pk msg sig ctx : Bytes)
    (h : verifyNoble p H pk msg sig ctx = some true) :
    sig.length = p.sigBytes ∧ ¬ctx.length > 255 := by
  rw [FIPS204.verifyNoble_def] at h
  by_cases hdom : pk.length ≠ p.pkBytes ∨ ctx.length > 255
  · rw [if_pos hdom] at h
    exact absurd h (by simp)
  · rw [if_neg hdom] at h
    refine ⟨?_, fun hc => hdom (Or.inr hc)⟩
    cases hk : expandNoble p H pk with
    | none => rw [hk] at h; exact absurd h (by simp)
    | some key =>
      rw [hk] at h
      change coreNoble p H key msg sig ctx = some true at h
      rw [FIPS204.coreNoble_def] at h
      apply Decidable.byContradiction
      intro hs
      rw [if_pos hs] at h
      exact absurd h (by simp)

/-- The `verify(bytes,bytes,bytes,bytes)` entry point returns true exactly
when FIPS 204 accepts, on the expanded key of `pk`. -/
theorem nist_fips_call (p : Level) (x y : Nat) (pk msg sig ctx : Bytes) (key : Key)
    (err : PhaseError) (a b : Nat) (hp : pk.length = p.pkBytes)
    (he : expandFront p (fips x y) pk = some key) :
    fipsCall p (fips x y) (serialize key) msg sig ctx err a b = some (.verdict true) ↔
      FIPS204.Verify p (FIPS204.shake x y) pk msg sig ctx = some true := by
  rw [← fips_standard, fips_call_eq p x y pk msg sig ctx key err a b hp he, FIPS204.accept_iff]
  constructor
  · intro h
    by_cases hs : sig.length ≠ p.sigBytes
    · rw [if_pos hs] at h
      exact absurd h (by simp)
    · rw [if_neg hs] at h
      by_cases hc : ctx.length > 255
      · rw [if_pos hc] at h
        exact absurd h (by simp)
      · rw [if_neg hc] at h
        cases hv : verifyNoble p (fips x y) pk msg sig ctx with
        | none => rw [hv] at h; exact absurd h (by simp)
        | some v =>
          rw [hv] at h
          simp only [Option.map_some, Option.some.injEq, Reply.verdict.injEq] at h
          rw [h]
  · intro h
    obtain ⟨hs, hc⟩ := accepted_shape p _ pk msg sig ctx h
    rw [if_neg (not_not_intro hs), if_neg hc, h]
    rfl

/-- The wallet entry point returns its magic value exactly when FIPS 204
accepts the 32-byte message with an empty context. -/
theorem nist_wallet_call (p : Level) (x y : Nat) (pk : Bytes) (digest : Digest) (sig : Bytes)
    (key : Key) (err : PhaseError) (a b : Nat) (hp : pk.length = p.pkBytes)
    (he : expandFront p (fips x y) pk = some key) :
    walletCall p (fips x y) (serialize key) digest sig err a b = some (walletCode true) ↔
      FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true := by
  rw [← fips_standard, wallet_call_eq p x y pk digest sig key err a b hp he, FIPS204.accept_iff]
  cases verifyNoble p (fips x y) pk digest.val sig [] with
  | none => simp
  | some v => cases v <;> simp [walletCode]

/-! ## Without budgets -/

/-- The finite SHAKE prefixes grow with the two budgets. -/
theorem fips_extends {a c a' c' : Nat} (ha : a ≤ a') (hc : c ≤ c') :
    FIPS204.Extends (fips a c) (fips a' c') where
  hash := rfl
  matrix seed := by
    show shake128 seed (168 * a) <+: shake128 seed (168 * a')
    rw [← shake128_take seed (168 * a) (168 * a') (Nat.mul_le_mul_left _ ha)]
    exact List.take_prefix _ _
  ball seed := by
    show shake256 seed (136 * c) <+: shake256 seed (136 * c')
    rw [← shake256_take seed (136 * c) (136 * c') (Nat.mul_le_mul_left _ hc)]
    exact List.take_prefix _ _

/-- A verdict of the standard is kept at every larger pair of budgets. -/
theorem FIPS204.verify_stable (p : Level) {a c a' c' : Nat} (ha : a ≤ a') (hc : c ≤ c')
    (pk M sigma ctx : Bytes) (b : Bool)
    (h : FIPS204.Verify p (FIPS204.shake a c) pk M sigma ctx = some b) :
    FIPS204.Verify p (FIPS204.shake a' c') pk M sigma ctx = some b := by
  rw [← fips_standard] at h ⊢
  exact FIPS204.Verify_mono p _ _ (fips_extends ha hc) pk M sigma ctx b h

/-- The standard has at most one verdict on an input. -/
theorem FIPS204.verdict_unique (p : Level) (pk M sigma ctx : Bytes) (b b' : Bool)
    (h : FIPS204.Verdict p pk M sigma ctx b) (h' : FIPS204.Verdict p pk M sigma ctx b') :
    b = b' := by
  obtain ⟨a, c, h⟩ := h
  obtain ⟨a', c', h'⟩ := h'
  have h1 := FIPS204.verify_stable p (Nat.le_max_left a a') (Nat.le_max_left c c') pk M sigma ctx b h
  have h2 := FIPS204.verify_stable p (Nat.le_max_right a a') (Nat.le_max_right c c') pk M sigma ctx b' h'
  rw [h1] at h2
  exact Option.some.inj h2

/-- A verdict of the verifier is kept at every larger pair of budgets, for
every phase error and every padding. -/
theorem nist_stable (p : Level) {a c a' c' : Nat} (ha : a ≤ a') (hc : c ≤ c')
    (pk msg sig ctx : Bytes) (err err' : PhaseError) (padA padB padA' padB' : Nat) (b : Bool)
    (h : verifySerialized p (fips a c) pk msg sig ctx err padA padB = some b) :
    verifySerialized p (fips a' c') pk msg sig ctx err' padA' padB' = some b := by
  rw [serialized_fips] at h ⊢
  exact FIPS204.verifyNoble_mono p _ _ (fips_extends ha hc) pk msg sig ctx b h

/-- **A verdict of the verifier and a verdict of FIPS 204 are equal**, whatever
the budgets of the two runs. -/
theorem nist_agree (p : Level) (a c a' c' : Nat) (pk msg sig ctx : Bytes)
    (err : PhaseError) (padA padB : Nat) (b b' : Bool)
    (h : verifySerialized p (fips a c) pk msg sig ctx err padA padB = some b)
    (h' : FIPS204.Verify p (FIPS204.shake a' c') pk msg sig ctx = some b') : b = b' := by
  have hm := nist_stable p (Nat.le_max_left a a') (Nat.le_max_left c c') pk msg sig ctx
    err err padA padB padA padB b h
  have hf := FIPS204.verify_stable p (Nat.le_max_right a a') (Nat.le_max_right c c')
    pk msg sig ctx b' h'
  cases b with
  | true =>
    rw [(nist_accept p _ _ pk msg sig ctx err padA padB).mp hm] at hf
    exact Option.some.inj hf
  | false =>
    cases b' with
    | false => rfl
    | true =>
      rw [(nist_accept p _ _ pk msg sig ctx err padA padB).mpr hf] at hm
      exact (Option.some.inj hm).symm

/-- **The verifier accepts at some budget exactly when FIPS 204 accepts.** -/
theorem nist_verdict (p : Level) (pk msg sig ctx : Bytes) (err : PhaseError) (padA padB : Nat) :
    (∃ a c, verifySerialized p (fips a c) pk msg sig ctx err padA padB = some true) ↔
      FIPS204.Verdict p pk msg sig ctx true := by
  constructor
  · rintro ⟨a, c, h⟩
    exact ⟨a, c, (nist_accept p a c pk msg sig ctx err padA padB).mp h⟩
  · rintro ⟨a, c, h⟩
    exact ⟨a, c, (nist_accept p a c pk msg sig ctx err padA padB).mpr h⟩

/-- A signature that the verifier rejects is accepted by FIPS 204 at no budget. -/
theorem nist_reject (p : Level) (a c : Nat) (pk msg sig ctx : Bytes)
    (err : PhaseError) (padA padB : Nat)
    (h : verifySerialized p (fips a c) pk msg sig ctx err padA padB = some false) :
    ¬FIPS204.Verdict p pk msg sig ctx true := by
  rintro ⟨a', c', h'⟩
  exact absurd (nist_agree p a c a' c' pk msg sig ctx err padA padB false true h h') (by decide)

/-- The expanded key does not depend on the budget once the expansion ends. -/
theorem expandFront_stable (p : Level) {a c a' c' : Nat} (ha : a ≤ a') (hc : c ≤ c')
    (pk : Bytes) (key : Key) (h : expandFront p (fips a c) pk = some key) :
    expandFront p (fips a' c') pk = some key := by
  rw [expand_eq, FIPS204.expandNoble_eq] at h ⊢
  cases hA : FIPS204.ExpandA p (fips a c) (pk.take 32) with
  | none => rw [hA] at h; simp at h
  | some A =>
    rw [hA] at h
    rw [FIPS204.ExpandA_mono p _ _ (fips_extends ha hc) _ A hA]
    exact h

/-- A verdict returned by `verify(bytes,bytes,bytes,bytes)` on the expanded
key of `pk` is the verdict of FIPS 204, whatever the budgets of the two runs. -/
theorem nist_fips_call_agree (p : Level) (x y a' c' : Nat) (pk msg sig ctx : Bytes) (key : Key)
    (err : PhaseError) (a b : Nat) (v v' : Bool) (hp : pk.length = p.pkBytes)
    (he : expandFront p (fips x y) pk = some key)
    (h : fipsCall p (fips x y) (serialize key) msg sig ctx err a b = some (.verdict v))
    (h' : FIPS204.Verify p (FIPS204.shake a' c') pk msg sig ctx = some v') : v = v' := by
  rw [fips_call_eq p x y pk msg sig ctx key err a b hp he] at h
  by_cases hs : sig.length ≠ p.sigBytes
  · rw [if_pos hs] at h
    exact absurd h (by simp)
  · rw [if_neg hs] at h
    by_cases hc : ctx.length > 255
    · rw [if_pos hc] at h
      exact absurd h (by simp)
    · rw [if_neg hc] at h
      cases hv : verifyNoble p (fips x y) pk msg sig ctx with
      | none => rw [hv] at h; simp at h
      | some w =>
        rw [hv] at h
        simp only [Option.map_some, Option.some.injEq, Reply.verdict.injEq] at h
        subst h
        rw [← serialized_fips p x y pk msg sig ctx err a b] at hv
        exact nist_agree p x y a' c' pk msg sig ctx err a b w v' hv h'

/-- The magic value returned by the wallet entry point on the expanded key of
`pk` is the verdict of FIPS 204 on the 32-byte message with an empty context,
whatever the budgets of the two runs. -/
theorem nist_wallet_call_agree (p : Level) (x y a' c' : Nat) (pk : Bytes) (digest : Digest)
    (sig : Bytes) (key : Key) (err : PhaseError) (a b : Nat) (v' : Bool)
    (hp : pk.length = p.pkBytes) (he : expandFront p (fips x y) pk = some key)
    (h : walletCall p (fips x y) (serialize key) digest sig err a b = some (walletCode true))
    (h' : FIPS204.Verify p (FIPS204.shake a' c') pk digest.val sig [] = some v') : v' = true := by
  have ht := (nist_wallet_call p x y pk digest sig key err a b hp he).mp h
  exact FIPS204.verdict_unique p pk digest.val sig [] v' true ⟨a', c', h'⟩ ⟨x, y, ht⟩

end MLDSA
