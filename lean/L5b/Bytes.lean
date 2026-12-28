/- SPDX-License-Identifier: MIT
   Words as little-endian byte sums, and the bits of such sums. -/
import MLDSA.KS.Arith

set_option autoImplicit false

namespace MLDSA.KS.L5b
open MLDSA MLDSA.KS

/-- Σ_{b < n} 256^b · f b. -/
def bsum (f : Nat → Nat) : Nat → Nat
  | 0 => 0
  | n + 1 => bsum f n + 256 ^ n * f n

theorem bsum_lt (f : Nat → Nat) (n : Nat) (h : ∀ b, b < n → f b < 256) : bsum f n < 256 ^ n := by
  induction n with
  | zero => simp [bsum]
  | succ n ih =>
    simp only [bsum]
    have h1 := ih (fun b hb => h b (by omega))
    have h2 := h n (by omega)
    have : 256 ^ n * f n ≤ 256 ^ n * 255 := Nat.mul_le_mul_left _ (by omega)
    rw [Nat.pow_succ]; omega

theorem testBit_bsum (f : Nat → Nat) (n : Nat) (h : ∀ b, b < n → f b < 256) (i : Nat) :
    (bsum f n).testBit i = (decide (i < 8 * n) && (f (i / 8)).testBit (i % 8)) := by
  induction n generalizing i with
  | zero =>
    simp only [bsum, Nat.zero_testBit, Nat.mul_zero]; simp
  | succ n ih =>
    simp only [bsum]
    have hl := bsum_lt f n (fun b hb => h b (by omega))
    have e : (256 : Nat) ^ n = 2 ^ (8 * n) := by rw [Nat.pow_mul]
    rw [e] at hl ⊢
    rw [Nat.add_comm, Nat.testBit_two_pow_mul_add _ hl, ih (fun b hb => h b (by omega))]
    by_cases hi : i < 8 * n
    · rw [if_pos hi]; simp [hi, show i < 8 * (n + 1) by omega]
    · rw [if_neg hi]
      have hf := h n (by omega)
      by_cases hi2 : i < 8 * (n + 1)
      · simp only [hi2, decide_true, Bool.true_and]
        rw [show i / 8 = n by omega, show i % 8 = i - 8 * n by omega]
      · simp only [hi2, decide_false, Bool.false_and]
        exact Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hf (by
          rw [show (256 : Nat) = 2 ^ 8 by rfl]; exact Nat.pow_le_pow_right (by decide) (by omega)))

theorem bsum_add (f g : Nat → Nat) (n : Nat) : bsum f n + bsum g n = bsum (fun b => f b + g b) n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    simp only [bsum]
    rw [← ih, Nat.mul_add]; omega

theorem bsum_congr (f g : Nat → Nat) (n : Nat) (h : ∀ b, b < n → f b = g b) : bsum f n = bsum g n := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [bsum]; rw [ih (fun b hb => h b (by omega)), h n (by omega)]

theorem xor_lt256 (a b : Nat) (ha : a < 256) (hb : b < 256) : a ^^^ b < 256 := by
  have := Nat.xor_lt_two_pow (n := 8) ha hb; simpa using this

theorem bsum_xor (f g : Nat → Nat) (n : Nat) (hf : ∀ b, b < n → f b < 256) (hg : ∀ b, b < n → g b < 256) :
    bsum f n ^^^ bsum g n = bsum (fun b => f b ^^^ g b) n := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_xor, testBit_bsum f n hf, testBit_bsum g n hg,
    testBit_bsum _ n (fun b hb => xor_lt256 _ _ (hf b hb) (hg b hb)), Nat.testBit_xor]
  by_cases hi : i < 8 * n <;> simp [hi]

/-- The word with 1 in every byte. -/
def ONES : Nat := bsum (fun _ => 1) 32

theorem ones_eq : ONES = 454086624460063511464984254936031011189294057512315937409637584344757371137 := by
  decide

/-- Bit P of every byte of H, as a byte sum of 0/1. -/
theorem and_ones_shr (H P : Nat) (hP : P < 8) :
    wand ONES (wshr P H) = bsum (fun b => if H.testBit (8 * b + P) then 1 else 0) 32 := by
  unfold wand wshr
  rw [if_pos (by omega)]
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_and, ONES, testBit_bsum _ 32 (fun _ _ => by decide),
    testBit_bsum _ 32 (fun b _ => by split <;> decide), Nat.testBit_div_two_pow]
  by_cases hi : i < 8 * 32
  · simp only [hi, decide_true, Bool.true_and]
    by_cases h0 : i % 8 = 0
    · rw [h0, show i = 8 * (i / 8) + 0 by omega]
      simp only [Nat.testBit_zero]
      rw [show (8 * (i / 8) + 0) / 8 = i / 8 by omega, show 8 * (i / 8) + 0 + P = 8 * (i / 8) + P by omega]
      split <;> simp_all
    · have e1 : (1 : Nat).testBit (i % 8) = false := by
        rw [Nat.testBit_lt_two_pow (show 1 < 2 ^ (i % 8) from Nat.one_lt_two_pow (by omega))]
      rw [e1]
      simp only [Bool.false_and]
      split
      · exact e1.symm
      · simp
  · simp [hi]

end MLDSA.KS.L5b
