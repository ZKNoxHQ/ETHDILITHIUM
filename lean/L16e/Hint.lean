/- SPDX-License-Identifier: MIT
   L16e: the half-step index of L16a (`halfStep`) and Noble's UseHint at level 44: for r < q,
   UseHint(h, r) = ((halfStep r xor h) + 1) mod 88 / 2. With `last_bytes` this makes the 192 bytes of s_inv the
   w1 encoding of UseHint(h, ·) of the coefficients whose half-step indices the extraction gives. -/
import MLDSA.Hint
import L16c.S16a
set_option autoImplicit false

namespace L16e
open MLDSA

theorem xor_one_small : ∀ f, f < 88 → f ^^^ 1 = if f % 2 = 0 then f + 1 else f - 1 := by decide

theorem halfStep_lt (r : Nat) (hr : r < q) : L16c.S16a.halfStep r < 88 := by
  unfold L16c.S16a.halfStep L16c.S16a.GAMMA2 L16c.S16a.q
  unfold q at hr
  split <;> omega

theorem dec44 (r : Nat) (hr : r < q) :
    (decomposeNoble .l44 r).1 = (L16c.S16a.halfStep r + 1) % 88 / 2 ∧
      (decide ((decomposeNoble .l44 r).2 > 0) = decide (L16c.S16a.halfStep r % 2 = 0 ∧ r ≠ 0)) := by
  unfold decomposeNoble L16c.S16a.halfStep L16c.S16a.GAMMA2 L16c.S16a.q
  unfold q at *
  simp only [Level.gamma2, Nat.mod_eq_of_lt hr]
  by_cases h0 : r = 0
  · subst h0; decide
  · simp only [h0, if_false]
    have e : ((95232 : Nat) : Int) = 95232 := rfl
    have e2 : ((8380417 : Nat) : Int) = 8380417 := rfl
    simp only [e, e2]
    by_cases h1 : (r : Int) % (2 * 95232) > 95232
    · simp only [h1, if_true]
      by_cases h2 : (r : Int) - ((r : Int) % (2 * 95232) - 2 * 95232) = 8380417 - 1
      · simp only [h2, if_true]
        constructor
        · omega
        · simp only [decide_eq_decide]; omega
      · simp only [h2, if_false]
        constructor
        · omega
        · simp only [decide_eq_decide]; omega
    · simp only [h1, if_false]
      by_cases h2 : (r : Int) - (r : Int) % (2 * 95232) = 8380417 - 1
      · simp only [h2, if_true]
        constructor
        · omega
        · simp only [decide_eq_decide]; omega
      · simp only [h2, if_false]
        constructor
        · omega
        · simp only [decide_eq_decide]; omega

/-- **UseHint of level 44 through the half-step index.** -/
theorem hint44 (r : Nat) (hr : r < q) (h : Bool) :
    hintNoble .l44 r h = ((L16c.S16a.halfStep r ^^^ h.toNat) + 1) % 88 / 2 := by
  have hl := halfStep_lt r hr
  obtain ⟨d1, d2⟩ := dec44 r hr
  rw [hintNoble_def]
  simp only [Level.m]
  cases h with
  | false => simp [d1]
  | true =>
    simp only [Bool.toNat_true, ite_true]
    rw [xor_one_small _ hl]
    have hz : r = 0 → L16c.S16a.halfStep r = 87 := fun h => by unfold L16c.S16a.halfStep; simp [h]
    by_cases hp : (decomposeNoble .l44 r).2 > 0
    · rw [if_pos hp, d1]
      have : L16c.S16a.halfStep r % 2 = 0 ∧ r ≠ 0 := by
        have := d2; rw [decide_eq_true hp] at this; exact of_decide_eq_true this.symm
      rw [if_pos this.1]; omega
    · rw [if_neg hp, d1]
      have : ¬ (L16c.S16a.halfStep r % 2 = 0 ∧ r ≠ 0) := by
        have := d2; rw [decide_eq_false hp] at this; exact of_decide_eq_false this.symm
      by_cases hr0 : r = 0
      · rw [hz hr0]; decide
      · have h2 : L16c.S16a.halfStep r % 2 = 1 := by omega
        rw [if_neg (by omega)]
        omega

end L16e
