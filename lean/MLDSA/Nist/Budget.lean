/- SPDX-License-Identifier: MIT -/
import MLDSA.Nist.Verify

/-!
# Finite XOF streams and the unbounded standard

FIPS 204 reads its XOFs without a bound. The transcription and the models read
finite streams and answer `none` when a stream ends. This file relates two
streams of different lengths: an answer other than `none` is kept when every
stream is extended. `Extends H H'` says that `H'` has the same hash and that
each stream of `H` is a prefix of the stream of `H'`.
-/

namespace MLDSA.FIPS204

/-- `H'` extends `H`: the same H(str, ℓ), and longer output streams behind
RejNTTPoly and SampleInBall. -/
structure Extends (H H' : Xof) : Prop where
  hash : H.hash = H'.hash
  matrix : ∀ seed, H.matrix seed <+: H'.matrix seed
  ball : ∀ seed, H.ball seed <+: H'.ball seed

theorem Extends.refl (H : Xof) : Extends H H :=
  ⟨rfl, fun _ => List.prefix_refl _, fun _ => List.prefix_refl _⟩

theorem Extends.trans {H H' H'' : Xof} (a : Extends H H') (b : Extends H' H'') : Extends H H'' :=
  ⟨a.hash.trans b.hash, fun s => (a.matrix s).trans (b.matrix s),
    fun s => (a.ball s).trans (b.ball s)⟩

/-! ### RejNTTPoly and ExpandA -/

theorem rejWhile_append (m : Nat) : ∀ (n : Nat) (s t : Bytes) (v : List Nat), s.length ≤ m →
    rejWhile n s = some v → rejWhile n (s ++ t) = some v := by
  induction m with
  | zero =>
    intro n s t v hs h
    have hnil : s = [] := List.eq_nil_of_length_eq_zero (by omega)
    subst hnil
    cases n with
    | zero => simp only [rejWhile] at h ⊢; exact h
    | succ n => simp [rejWhile] at h
  | succ m ih =>
    intro n s t v hs h
    cases n with
    | zero => simp only [rejWhile] at h ⊢; exact h
    | succ n =>
      match s, hs, h with
      | [], _, h => simp [rejWhile] at h
      | [_], _, h => simp [rejWhile] at h
      | [_, _], _, h => simp [rejWhile] at h
      | s0 :: s1 :: s2 :: ctx, hs, h =>
        simp only [List.cons_append, rejWhile] at h ⊢
        have hl : ctx.length ≤ m := by simp only [List.length_cons] at hs; omega
        cases hc : CoeffFromThreeBytes s0 s1 s2 with
        | none =>
          rw [hc] at h
          exact ih (n + 1) ctx t v hl h
        | some a =>
          rw [hc] at h
          dsimp only at h ⊢
          cases hr : rejWhile n ctx with
          | none => rw [hr] at h; simp at h
          | some r =>
            rw [hr] at h
            rw [ih n ctx t r hl hr]
            exact h

theorem RejNTTPoly_mono (H H' : Xof) (ext : Extends H H') (seed : Bytes) (v : List Nat)
    (h : RejNTTPoly H seed = some v) : RejNTTPoly H' seed = some v := by
  obtain ⟨t, ht⟩ := ext.matrix seed
  unfold RejNTTPoly at h ⊢
  rw [← ht]
  exact rejWhile_append _ _ _ _ _ (Nat.le_refl _) h

theorem mapM_mono {α β : Type} (f g : α → Option β) : ∀ (l : List α) (r : List β),
    (∀ x, x ∈ l → ∀ y, f x = some y → g x = some y) → l.mapM f = some r → l.mapM g = some r
  | [], r, _, h => by simpa using h
  | a :: l, r, hfg, h => by
    rw [List.mapM_cons] at h ⊢
    cases ha : f a with
    | none => rw [ha] at h; simp at h
    | some b =>
      rw [ha] at h
      rw [hfg a (List.mem_cons_self ..) b ha]
      cases hl : l.mapM f with
      | none => rw [hl] at h; simp at h
      | some bs =>
        rw [hl] at h
        rw [mapM_mono f g l bs (fun x hx => hfg x (List.mem_cons_of_mem _ hx)) hl]
        exact h

theorem ExpandA_mono (p : Level) (H H' : Xof) (ext : Extends H H') (rho : Bytes)
    (A : List (List (List Nat))) (h : ExpandA p H rho = some A) : ExpandA p H' rho = some A := by
  unfold ExpandA at h ⊢
  refine mapM_mono _ _ _ _ ?_ h
  intro r _ row hrow
  refine mapM_mono _ _ _ _ ?_ hrow
  intro s _ v hv
  exact RejNTTPoly_mono H H' ext _ v hv

/-! ### SampleInBall -/

theorem squeezeIndex_append (i : Nat) : ∀ (s t : Bytes) (j : Nat) (rest : Bytes),
    squeezeIndex i s = some (j, rest) → squeezeIndex i (s ++ t) = some (j, rest ++ t)
  | [], _, _, _, h => by simp [squeezeIndex] at h
  | b :: s, t, j, rest, h => by
    simp only [List.cons_append, squeezeIndex] at h ⊢
    by_cases hb : b.toNat > i
    · rw [if_pos hb] at h ⊢
      exact squeezeIndex_append i s t j rest h
    · rw [if_neg hb] at h ⊢
      simp only [Option.some.injEq, Prod.mk.injEq] at h ⊢
      exact ⟨h.1, by rw [h.2]⟩

theorem ballFor_append (h : List Bool) (tau : Nat) : ∀ (n i : Nat) (s t : Bytes) (c r : Array Int),
    ballFor h tau n i s c = some r → ballFor h tau n i (s ++ t) c = some r
  | 0, _, _, _, _, _, hh => by simp only [ballFor] at hh ⊢; exact hh
  | n + 1, i, s, t, c, r, hh => by
    simp only [ballFor] at hh ⊢
    cases hq : squeezeIndex i s with
    | none => rw [hq] at hh; simp at hh
    | some jr =>
      obtain ⟨j, rest⟩ := jr
      rw [hq] at hh
      rw [squeezeIndex_append i s t j rest hq]
      exact ballFor_append h tau n (i + 1) rest t _ r hh

theorem SampleInBall_mono (p : Level) (H H' : Xof) (ext : Extends H H') (rho : Bytes)
    (c : Array Int) (h : SampleInBall p H rho = some c) : SampleInBall p H' rho = some c := by
  obtain ⟨t, ht⟩ := ext.ball rho
  unfold SampleInBall at h ⊢
  rw [← ht]
  dsimp only at h ⊢
  by_cases hl : (H.ball rho).length < 8
  · rw [if_pos hl] at h
    simp at h
  · rw [if_neg hl] at h
    have hl' : ¬(H.ball rho ++ t).length < 8 := by
      rw [List.length_append]
      omega
    rw [if_neg hl', List.take_append_of_le_length (by omega),
      List.drop_append_of_le_length (by omega)]
    exact ballFor_append _ _ _ _ _ _ _ _ h

/-! ### ML-DSA.Verify and the Noble model -/

/-- A verdict of Algorithm 8 is kept when the XOF streams are extended. -/
theorem Verify_internal_mono (p : Level) (H H' : Xof) (ext : Extends H H')
    (pk M' sigma : Bytes) (b : Bool) (h : Verify_internal p H pk M' sigma = some b) :
    Verify_internal p H' pk M' sigma = some b := by
  rw [verify_internal_def] at h ⊢
  by_cases hlen : pk.length ≠ pkLength p ∨ sigma.length ≠ sigLength p
  · rw [if_pos hlen] at h ⊢
    exact h
  · rw [if_neg hlen] at h ⊢
    cases hh : (sigDecode p sigma).2.2 with
    | none =>
      rw [hh] at h
      exact h
    | some hint =>
      rw [hh] at h
      dsimp only at h ⊢
      cases hA : ExpandA p H (pkDecode p pk).1 with
      | none => rw [hA] at h; simp at h
      | some A =>
        rw [hA] at h
        rw [ExpandA_mono p H H' ext _ A hA]
        dsimp only at h ⊢
        cases hc : SampleInBall p H (sigDecode p sigma).1 with
        | none => rw [hc] at h; simp at h
        | some c =>
          rw [hc] at h
          rw [SampleInBall_mono p H H' ext _ c hc, ← ext.hash]
          exact h

/-- A verdict of ML-DSA.Verify is kept when the XOF streams are extended. -/
theorem Verify_mono (p : Level) (H H' : Xof) (ext : Extends H H')
    (pk M sigma ctx : Bytes) (b : Bool) (h : Verify p H pk M sigma ctx = some b) :
    Verify p H' pk M sigma ctx = some b := by
  unfold Verify at h ⊢
  by_cases hctx : ctx.length > 255
  · rw [if_pos hctx] at h
    simp at h
  · rw [if_neg hctx] at h ⊢
    exact Verify_internal_mono p H H' ext pk _ sigma b h

/-- A verdict of the Noble model is kept when the XOF streams are extended. -/
theorem verifyNoble_mono (p : Level) (H H' : Xof) (ext : Extends H H')
    (pk M sigma ctx : Bytes) (b : Bool) (h : verifyNoble p H pk M sigma ctx = some b) :
    verifyNoble p H' pk M sigma ctx = some b := by
  rw [verifyNoble_def] at h ⊢
  by_cases hd : pk.length ≠ p.pkBytes ∨ ctx.length > 255
  · rw [if_pos hd] at h
    simp at h
  · rw [if_neg hd, expandNoble_eq] at h ⊢
    cases hA : ExpandA p H (pk.take 32) with
    | none => rw [hA] at h; simp at h
    | some A =>
      rw [hA] at h
      rw [ExpandA_mono p H H' ext _ A hA, ← ext.hash]
      simp only [Option.map_some, Option.bind_some] at h ⊢
      rw [coreNoble_def] at h ⊢
      by_cases hs : sigma.length ≠ p.sigBytes
      · rw [if_pos hs] at h ⊢
        exact h
      · rw [if_neg hs] at h ⊢
        cases hh : hintsNoble p (indices p sigma) (counts p sigma) with
        | none =>
          rw [hh] at h
          exact h
        | some hint =>
          rw [hh] at h
          dsimp only at h ⊢
          by_cases hg : goodN p (fields p sigma) = false
          · rw [if_pos hg] at h ⊢
            exact h
          · rw [if_neg hg, sampleInBall_eq] at h ⊢
            cases hc : SampleInBall p H (sigma.take p.ct) with
            | none => rw [hc] at h; simp at h
            | some c =>
              rw [hc] at h
              rw [SampleInBall_mono p H H' ext _ c hc, ← ext.hash]
              exact h

end MLDSA.FIPS204
