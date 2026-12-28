/- SPDX-License-Identifier: MIT
   W4: `spread` of the front end moves bit z of a 64-bit lane to bit 4z of a word. With it the words of the four
   states are `X4.weave`: the lanes of rho are the same in the four states, lane 4 is taken state by state. -/
import W4.Base
import X4.Call

set_option autoImplicit false

namespace W4
open X4 MLDSA.KS

/-- `spread` in the order of the code. -/
def spread (x : Nat) : Nat :=
  spr 6 3 (spr 24 12 (spr 96 48 x 0xffff0000000000000000000000000000ffff 0xffff0000000000000000000000000000ffff0000000000000000)
    0xf0000000f0000000f0000000f0000000f0000000f0000000f0000000f
    0xf0000000f0000000f0000000f0000000f0000000f0000000f0000000f0000)
    0x101010101010101010101010101010101010101010101010101010101010101
    0x1010101010101010101010101010101010101010101010101010101010101010

theorem wshl_or (s x y : Nat) : wshl s (x ||| y) = wshl s x ||| wshl s y := by
  unfold wshl W
  split
  · apply Nat.eq_of_testBit_eq; intro i
    simp only [Nat.testBit_or, Nat.testBit_mod_two_pow, Nat.testBit_mul_two_pow]
    rw [Bool.and_or_distrib_left, Bool.and_or_distrib_left]
  · rfl

theorem spr_or (a b x y m1 m2 : Nat) : spr a b (x ||| y) m1 m2 = spr a b x m1 m2 ||| spr a b y m1 m2 := by
  have h : wor (wshl a (x ||| y)) (x ||| y) = wor (wshl a x) x ||| wor (wshl a y) y := by
    unfold wor; rw [wshl_or]
    apply Nat.eq_of_testBit_eq; intro i
    simp only [Nat.testBit_or]
    cases (wshl a x).testBit i <;> cases x.testBit i <;> cases (wshl a y).testBit i <;> cases y.testBit i <;> rfl
  unfold spr
  rw [h, wshl_or]
  generalize wor (wshl a x) x = u
  generalize wor (wshl a y) y = v
  generalize wshl b u = u'
  generalize wshl b v = v'
  unfold wor wand
  apply Nat.eq_of_testBit_eq; intro i
  simp only [Nat.testBit_or, Nat.testBit_and]
  cases u.testBit i <;> cases v.testBit i <;> cases u'.testBit i <;> cases v'.testBit i <;> cases m1.testBit i <;>
    cases m2.testBit i <;> rfl

theorem spread_or (x y : Nat) : spread (x ||| y) = spread x ||| spread y := by
  unfold spread; rw [spr_or, spr_or, spr_or]

theorem spread_two : ∀ z, z < 64 → spread (2^z) = 2^(4 * z) := by decide +kernel

theorem spread_bits (n : Nat) (hn : n ≤ 64) : ∀ x, x < 2^n → ∀ i,
    (spread x).testBit i = (decide (i % 4 = 0) && x.testBit (i / 4)) := by
  induction n with
  | zero =>
    intro x hx i
    have : x = 0 := by omega
    subst this
    rw [show spread 0 = 0 by decide +kernel, Nat.zero_testBit, Nat.zero_testBit, Bool.and_false]
  | succ n ih =>
    intro x hx i
    have hs : x = (x % 2^n) ||| (if x.testBit n then 2^n else 0) := by
      apply Nat.eq_of_testBit_eq; intro j
      rw [Nat.testBit_or, Nat.testBit_mod_two_pow]
      by_cases h1 : j < n
      · rw [decide_eq_true h1, Bool.true_and]
        split
        · rw [Nat.testBit_two_pow_of_ne (by omega), Bool.or_false]
        · rw [Nat.zero_testBit, Bool.or_false]
      · rw [decide_eq_false h1, Bool.false_and, Bool.false_or]
        by_cases h2 : j = n
        · subst h2
          cases h : x.testBit j
          · rw [if_neg (by decide), Nat.zero_testBit]
          · rw [if_pos rfl, Nat.testBit_two_pow_self]
        · rw [Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hx (Nat.pow_le_pow_right (by decide) (by omega)))]
          split
          · rw [Nat.testBit_two_pow_of_ne (by omega)]
          · rw [Nat.zero_testBit]
    rw [hs, spread_or, Nat.testBit_or, Nat.testBit_or, ih (by omega) _ (Nat.mod_lt _ (Nat.two_pow_pos n)) i, Bool.and_or_distrib_left]
    congr 1
    split
    · rw [spread_two n (by omega), Nat.testBit_two_pow, Nat.testBit_two_pow]
      by_cases h : 4 * n = i
      · rw [decide_eq_true h, decide_eq_true (show i % 4 = 0 by omega), decide_eq_true (show n = i / 4 by omega)]; rfl
      · rw [decide_eq_false h]
        by_cases h4 : i % 4 = 0
        · rw [decide_eq_false (show ¬ n = i / 4 by omega), Bool.and_false]
        · rw [decide_eq_false h4, Bool.false_and]
    · rw [show spread 0 = 0 by decide +kernel, Nat.zero_testBit, Nat.zero_testBit, Bool.and_false]

theorem weave_testBit (L : Nat → Nat) (i : Nat) :
    (weave L).testBit i = (decide (i < 256) && (L (i % 4)).testBit (i / 4)) := by
  by_cases h : i < 256
  · rw [decide_eq_true h, Bool.true_and]
    have := weave_bit L (i / 4) (i % 4) (by omega) (by omega)
    rwa [show 4 * (i / 4) + i % 4 = i by omega] at this
  · rw [decide_eq_false h, Bool.false_and]
    exact Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (weave_lt L) (Nat.pow_le_pow_right (by decide) (by omega)))

/-- One lane, put in the state g and or-ed with the others. -/
theorem weave_add (L : Nat → Nat) (x g : Nat) (hx : x < 2^64) (hg : g < 4) (h0 : L g = 0) :
    wor (wshl g (spread x)) (weave L) = weave (fun k => if k = g then x else L k) := by
  apply Nat.eq_of_testBit_eq; intro i
  unfold wor wshl W
  rw [if_pos (by omega), Nat.testBit_or, weave_testBit, weave_testBit, Nat.testBit_mod_two_pow, Nat.testBit_mul_two_pow,
    spread_bits 64 (Nat.le_refl _) x hx]
  by_cases h : i < 256
  · rw [decide_eq_true h]
    simp only [Bool.true_and]
    by_cases hk : i % 4 = g
    · rw [if_pos hk, hk, h0, Nat.zero_testBit, decide_eq_true (show i ≥ g by omega), decide_eq_true (show (i - g) % 4 = 0 by omega),
        show (i - g) / 4 = i / 4 by omega]
      simp
    · rw [if_neg hk]
      by_cases h1 : i ≥ g
      · rw [decide_eq_false (show ¬ (i - g) % 4 = 0 by omega)]; simp
      · rw [decide_eq_false h1]; simp
  · rw [decide_eq_false h]; simp

/-- A word whose nibbles are 0 or 1, times 15. -/
theorem times15 (n : Nat) : ∀ S, S < 2^(4 * n) → (∀ i, S.testBit i = true → i % 4 = 0) → ∀ i,
    (S * 15).testBit i = S.testBit (4 * (i / 4)) := by
  induction n with
  | zero => intro S h _ i; have : S = 0 := by omega
            subst this; simp
  | succ n ih =>
    intro S h hS i
    have h16 : S = 2^4 * (S / 16) + S % 16 := by omega
    have hlow : S % 16 = 0 ∨ S % 16 = 1 := by
      have hb : ∀ j, j < 4 → j ≠ 0 → (S % 2^4).testBit j = false := fun j h1 h2 => by
        rw [Nat.testBit_mod_two_pow, decide_eq_true h1, Bool.true_and]
        cases hc : S.testBit j
        · rfl
        · have := hS j hc; omega
      have h1 := hb 1 (by decide) (by decide)
      have h2 := hb 2 (by decide) (by decide)
      have h3 := hb 3 (by decide) (by decide)
      have hlt : S % 2^4 < 16 := Nat.mod_lt _ (by decide)
      revert h1 h2 h3 hlt
      show _ → _ → _ → _ → S % 2^4 = 0 ∨ S % 2^4 = 1
      generalize S % 2^4 = e
      intro h1 h2 h3 hlt
      have key : ∀ e, e < 16 → e.testBit 1 = false → e.testBit 2 = false → e.testBit 3 = false → e = 0 ∨ e = 1 := by decide
      exact key e hlt h1 h2 h3
    have hS' : ∀ j, (S / 16).testBit j = true → j % 4 = 0 := fun j hj => by
      have : (S / 2^4).testBit j = S.testBit (j + 4) := Nat.testBit_div_two_pow ..
      rw [this] at hj
      have := hS _ hj; omega
    have hlt' : S / 16 < 2^(4 * n) := by
      rw [show 4 * (n + 1) = 4 * n + 4 by omega, Nat.pow_add] at h; omega
    have e15 : S * 15 = 2^4 * (S / 16 * 15) + S % 16 * 15 := by omega
    have hr : S % 16 * 15 < 2^4 := by rcases hlow with h | h <;> rw [h] <;> decide
    have hr' : S % 16 < 2^4 := Nat.mod_lt _ (by decide)
    have e2 : S.testBit (4 * (i / 4)) = (2^4 * (S / 16) + S % 16).testBit (4 * (i / 4)) := by rw [← h16]
    rw [e15, e2, Nat.testBit_two_pow_mul_add _ hr, Nat.testBit_two_pow_mul_add _ hr']
    by_cases hi : i < 4
    · rw [if_pos hi, if_pos (by omega), show 4 * (i / 4) = 0 by omega]
      have key : ∀ i, i < 4 → (0 * 15).testBit i = (0 : Nat).testBit 0 ∧ (1 * 15).testBit i = (1 : Nat).testBit 0 := by decide
      rcases hlow with h | h <;> rw [h]
      · exact (key i hi).1
      · exact (key i hi).2
    · rw [if_neg hi, if_neg (by omega), ih _ hlt' hS' (i - 4), show 4 * ((i - 4) / 4) = 4 * (i / 4) - 4 by omega]

theorem spread_lt (x : Nat) (hx : x < 2^64) : spread x < 2^256 := by
  apply Nat.lt_pow_two_of_testBit
  intro i hi
  rw [spread_bits 64 (Nat.le_refl _) x hx, Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hx (Nat.pow_le_pow_right (by decide) (by omega))),
    Bool.and_false]

/-- The same lane in the four states. -/
theorem weave_const (x : Nat) (hx : x < 2^64) : wmul (spread x) 15 = weave (fun _ => x) := by
  have ht := times15 64 (spread x) (spread_lt x hx) (fun i hi => by
    rw [spread_bits 64 (Nat.le_refl _) x hx, Bool.and_eq_true, decide_eq_true_eq] at hi; exact hi.1)
  have hb : ∀ i, (spread x * 15).testBit i = (weave fun _ => x).testBit i := fun i => by
    rw [ht, spread_bits 64 (Nat.le_refl _) x hx, weave_testBit, decide_eq_true (show 4 * (i / 4) % 4 = 0 by omega),
      Bool.true_and, show 4 * (i / 4) / 4 = i / 4 by omega]
    by_cases h : i < 256
    · rw [decide_eq_true h, Bool.true_and]
    · rw [decide_eq_false h, Bool.false_and]
      exact Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hx (Nat.pow_le_pow_right (by decide) (by omega)))
  have e := Nat.eq_of_testBit_eq hb
  unfold wmul W
  rw [e]
  exact Nat.mod_eq_of_lt (weave_lt _)

end W4
