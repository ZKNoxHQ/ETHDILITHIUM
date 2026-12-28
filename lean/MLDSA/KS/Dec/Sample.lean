/- SPDX-License-Identifier: MIT
   The challenge of a draw record against the scalar SampleInBall.

   `Ball.noble` reads candidate bytes one at a time and accepts a byte x
   when x ≤ i, i being the index of the coefficient that the draw fills.
   `accepted` lists the accepted bytes. noble_fold: the polynomial built
   by `Ball.noble` is the result of the insertions `foldN` for these bytes
   and the successive bits of the sign word.
   draw_sample: when the record of the forward kernel carries the accepted
   bytes and the sign bits of a tape, its challenge `drawC` is the
   challenge `sampleNoble` of the base model. -/
import MLDSA.KS.Dec.Draw

namespace MLDSA.KS.Dec
open MLDSA MLDSA.Ball

/-- The bytes accepted by the first n draws that start at coefficient index i. -/
def accepted : Nat → Nat → List Nat → List Nat
  | 0, _, _ => []
  | _ + 1, _, [] => []
  | n + 1, i, x :: xs => if x ≤ i then x :: accepted n (i + 1) xs else accepted (n + 1) i xs

theorem insertN_mod (i j s : Nat) (p : Signed) : insertN i j (s % 2) p = insertN i j s p := by
  funext k
  simp only [insertN, Nat.mod_mod]

theorem foldN_congr (js js' ss ss' : Nat → Nat) (n : Nat) : ∀ (a : Nat) (p : Signed),
    (∀ i, a ≤ i → i < a + n → js i = js' i ∧ ss i = ss' i) → foldN js ss a n p = foldN js' ss' a n p := by
  induction n with
  | zero => intro a p _; rfl
  | succ n ih =>
    intro a p h
    obtain ⟨h1, h2⟩ := h a (Nat.le_refl _) (by omega)
    show foldN js ss (a + 1) n (insertN (207 + a) (js a) (ss a) p) =
      foldN js' ss' (a + 1) n (insertN (207 + a) (js' a) (ss' a) p)
    rw [h1, h2]
    exact ih (a + 1) _ (fun i hi1 hi2 => h i (by omega) (by omega))

theorem noble_fold : ∀ (xs : List Nat) (n a s : Nat) (p : Signed) (r : Result Signed),
    noble n (207 + a) s p xs = some r →
    r.2.1 = foldN (fun i => (accepted n (207 + a) xs).getD (i - a) 0) (fun i => s / 2 ^ (i - a) % 2) a n p := by
  intro xs
  induction xs with
  | nil =>
    intro n a s p r h
    cases n with
    | zero => simp only [noble, Option.some.injEq] at h; subst h; rfl
    | succ n => simp [noble] at h
  | cons x xs ih =>
    intro n a s p r h
    cases n with
    | zero => simp only [noble, Option.some.injEq] at h; subst h; rfl
    | succ n =>
      simp only [noble] at h
      by_cases hx : x ≤ 207 + a
      · rw [if_pos hx] at h
        have e := ih n (a + 1) (s / 2) (insertN (207 + a) x s p) r h
        rw [e]
        show _ = foldN _ _ (a + 1) n (insertN (207 + a)
          ((accepted (n + 1) (207 + a) (x :: xs)).getD (a - a) 0) (s / 2 ^ (a - a) % 2) p)
        have a0 : (accepted (n + 1) (207 + a) (x :: xs)).getD (a - a) 0 = x := by
          simp only [accepted, if_pos hx, Nat.sub_self]; rfl
        rw [a0, Nat.sub_self, Nat.pow_zero, Nat.div_one, insertN_mod]
        apply foldN_congr
        intro i hi1 hi2
        constructor
        · simp only [accepted, if_pos hx]
          rw [show i - a = i - (a + 1) + 1 by omega]
          rfl
        · rw [show i - a = i - (a + 1) + 1 by omega, Nat.pow_succ, Nat.mul_comm, Nat.div_div_eq_div_mul]
      · rw [if_neg hx] at h
        have e := ih (n + 1) a s p r h
        rw [e]
        simp only [accepted, if_neg hx]

/-- The record that carries the accepted bytes and the sign bits of a tape gives the challenge of
    the scalar reference. -/
theorem draw_sample (signs : Nat) (tape : List Nat) (c : Nat → Nat)
    (h : sampleNoble .l65 signs tape = some c) (k : Nat) :
    drawC (fun i => (accepted 49 207 (tape.map (· % 256))).getD i 0) (fun i => signs / 2 ^ i % 2) k = c k := by
  unfold sampleNoble runN at h
  cases hn : noble Level.l65.tau (256 - Level.l65.tau) signs zero (tape.map (· % 256)) with
  | none => rw [hn] at h; simp at h
  | some r =>
    rw [hn] at h
    simp only [Option.map_some, Option.some.injEq] at h
    subst h
    have e := noble_fold (tape.map (· % 256)) 49 0 signs zero r hn
    rw [draw_noble, e]
    rfl

end MLDSA.KS.Dec
