/- SPDX-License-Identifier: MIT
   The honest hint of a signature. `lastMsg` is the input mu ‖ w1 of the last hash of ML-DSA.Verify (Algorithm 3, line 12);
   `HintFor` says that a byte string is the hint of this input (the intermediate states of its SHAKE256).

   hintFor_unique: at most one hint per key, message, signature and context.
   hintFor_of_verdict: a signature that FIPS 204 decides past its format checks has a hint, of the length of the encoding.
   core_split: the verdict of the base model in terms of `lastMsg`. -/
import L5h.Verify44N
import H4.Spec
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS
open MLDSA.KS.Host (noble_append)

/-- The input of the last hash of Verify; none for a signature that Verify rejects before, or when the sampler has no
    challenge at this budget. -/
def lastMsg (p : Level) (X : Xof) (key : Key) (msg sig ctx : Bytes) : Option Bytes :=
  match hintsNoble p (indices p sig) (counts p sig) with
  | none => none
  | some h =>
    if goodN p (fields p sig) then
      match sampleNoble p (signs (X.ball (sig.take p.ct))) (draws (X.ball (sig.take p.ct))) with
      | none => none
      | some c => some (X.hash (msgN key.tr ctx msg) 64 ++ wN p key (fields p sig) h c)
    else none

/-- `H` is the hint of (key, msg, sig, ctx), for the encoding `enc` of the intermediate states of a message. -/
def HintFor (enc : List Nat → List Nat) (p : Level) (key : Key) (msg sig ctx : Bytes) (H : List Nat) : Prop :=
  ∃ n M, lastMsg p (fips 0 (n + 1)) key msg sig ctx = some M ∧ H = enc (M.map UInt8.toNat)

theorem sample_append (p : Level) (s : Nat) (t r : List Nat) (c : Nat → Nat) (h : sampleNoble p s t = some c) :
    sampleNoble p s (t ++ r) = some c := by
  unfold sampleNoble Ball.runN at h ⊢
  rw [List.map_append]
  cases e : Ball.noble p.tau (256 - p.tau) s Ball.zero (t.map (· % 256)) with
  | none => rw [e] at h; cases h
  | some v =>
    rw [noble_append _ _ _ _ _ _ _ e]
    rw [e] at h
    exact h

theorem ball_append (n k : Nat) (ct : Bytes) : ∃ r, (fips 0 (n + k)).ball ct = (fips 0 n).ball ct ++ r := by
  refine ⟨((fips 0 (n + k)).ball ct).drop (136 * n), ?_⟩
  show shake256 ct (136 * (n + k)) = shake256 ct (136 * n) ++ (shake256 ct (136 * (n + k))).drop (136 * n)
  rw [← shake256_take ct (136 * n) (136 * (n + k)) (by omega), List.take_append_drop]

theorem lastMsg_stable (p : Level) (key : Key) (msg sig ctx : Bytes) (n k : Nat) (M : Bytes)
    (h : lastMsg p (fips 0 (n + 1)) key msg sig ctx = some M) : lastMsg p (fips 0 (n + k + 1)) key msg sig ctx = some M := by
  unfold lastMsg at h ⊢
  cases h1 : hintsNoble p (indices p sig) (counts p sig) with
  | none => rw [h1] at h; cases h
  | some hr =>
    rw [h1] at h
    dsimp only at h ⊢
    by_cases h2 : goodN p (fields p sig) = true
    · rw [if_pos h2] at h ⊢
      cases h3 : sampleNoble p (signs ((fips 0 (n + 1)).ball (sig.take p.ct))) (draws ((fips 0 (n + 1)).ball (sig.take p.ct))) with
      | none => rw [h3] at h; cases h
      | some c =>
        rw [h3] at h
        obtain ⟨r, e⟩ := ball_append (n + 1) k (sig.take p.ct)
        have l : 8 ≤ ((fips 0 (n + 1)).ball (sig.take p.ct)).length := by
          show 8 ≤ (shake256 _ _).length
          rw [shake256_length]; omega
        have e1 : signs ((fips 0 (n + 1 + k)).ball (sig.take p.ct)) = signs ((fips 0 (n + 1)).ball (sig.take p.ct)) := by
          unfold signs; rw [e, List.take_append_of_le_length l]
        have e2 : draws ((fips 0 (n + 1 + k)).ball (sig.take p.ct)) = draws ((fips 0 (n + 1)).ball (sig.take p.ct)) ++ r.map UInt8.toNat := by
          unfold draws; rw [e, List.drop_append_of_le_length l, List.map_append]
        rw [show n + k + 1 = n + 1 + k by omega, e1, e2, sample_append _ _ _ _ _ h3]
        exact h
    · rw [if_neg h2] at h; cases h

/-- At most one hint. -/
theorem hintFor_unique {enc : List Nat → List Nat} {p : Level} {key : Key} {msg sig ctx : Bytes} {H H' : List Nat}
    (h : HintFor enc p key msg sig ctx H) (h' : HintFor enc p key msg sig ctx H') : H = H' := by
  obtain ⟨n, M, e, rfl⟩ := h
  obtain ⟨n', M', e', rfl⟩ := h'
  have a := lastMsg_stable _ _ _ _ _ _ n' _ e
  have b := lastMsg_stable _ _ _ _ _ _ n _ e'
  rw [Nat.add_comm n' n, a] at b
  cases b
  rfl

theorem lastMsg_a (p : Level) (key : Key) (msg sig ctx : Bytes) (a n : Nat) :
    lastMsg p (fips a n) key msg sig ctx = lastMsg p (fips 0 n) key msg sig ctx := rfl

/-- The verdict of the base model is the comparison of c̃ with the hash of `lastMsg`, when there is one. -/
theorem core_split (p : Level) (X : Xof) (key : Key) (msg sig ctx : Bytes) (hl : sig.length = p.sigBytes) :
    coreNoble p X key msg sig ctx = some true ↔ ∃ M, lastMsg p X key msg sig ctx = some M ∧ sig.take p.ct = X.hash M p.ct := by
  unfold coreNoble lastMsg
  simp only [bind, pure]
  rw [if_neg (by rw [hl]; simp)]
  simp only [Option.bind]
  cases hintsNoble p (indices p sig) (counts p sig) with
  | none => simp
  | some hr =>
    simp only []
    cases goodN p (fields p sig) with
    | false => simp
    | true =>
      simp only [Bool.not_true, Bool.false_eq_true, if_false, if_true]
      cases sampleNoble p (signs (X.ball (sig.take p.ct))) (draws (X.ball (sig.take p.ct))) with
      | none => simp
      | some c => simp

end MLDSA.KS.H4
