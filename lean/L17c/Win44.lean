/- SPDX-License-Identifier: MIT
   L17c: the arithmetic steps of one octet of the ML-DSA-44 phase tail, for any constants.

   * `read_lo32`: the unaligned MLOAD at a, masked with four times 2^32 − 1, holds the upper halves of the four
     64-bit lanes of the word at a + 4.
   * `cells_hi`, `cells_lo`: 88 times those halves, masked at bit 32 of each lane (or shifted by 24 and masked at
     bit 8), are the cells ⌊88 t / 2^32⌋ as `fld` fields.
   * `topwin`: if the eight products K · x_k · 2^(offK k) leave a low part below 2^208 and their top 48-bit windows
     lie in pairwise disjoint masks FM k, then the top window of `wmul K (fld x)` masked with FM k is the window of
     product k alone. -/
import L17c.Bits44
set_option autoImplicit false

namespace L17c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-! ### The unaligned read -/

theorem read_split (M : Nat → Nat) (hM : ∀ a, M a < 256) (a : Nat) :
    wordAt M a = wordN 4 M a * 2^224 + wordAt M (a + 4) / 2^32 ∧ wordAt M (a + 4) < 2^256 := by
  have h1 : wordN 32 M a = wordN 4 M a * 256^28 + wordN 28 M (a + 4) := wordN_add 4 28 M a
  have h2 : wordN 32 M (a + 4) = wordN 28 M (a + 4) * 256^4 + wordN 4 M (a + 4 + 28) := wordN_add 28 4 M (a + 4)
  have l4 := wordN_lt 4 M (a + 4 + 28) (fun i _ => hM _)
  have l28 := wordN_lt 28 M (a + 4) (fun i _ => hM _)
  rw [wordAt_eq, wordAt_eq, h1, h2]
  rw [show (256 : Nat) ^ 28 = 2^224 by decide, show (256 : Nat) ^ 4 = 2^32 by decide] at *
  constructor <;> omega

/-- Four times 2^32 − 1 at the bottom of each lane. -/
theorem lo32_pk : (0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff : Nat) =
    pk (2^32 - 1) (2^32 - 1) (2^32 - 1) (2^32 - 1) := by decide

theorem read_lo32 (M : Nat → Nat) (hM : ∀ a, M a < 256) (a : Nat) :
    wand 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff (wordAt M a) =
      pk (wordAt M (a + 4) / 2^32 % 2^32) (wordAt M (a + 4) / 2^96 % 2^32) (wordAt M (a + 4) / 2^160 % 2^32)
        (wordAt M (a + 4) / 2^224 % 2^32) := by
  obtain ⟨e, hW⟩ := read_split M hM a
  rw [e, lo32_pk]
  generalize wordN 4 M a = A
  generalize wordAt M (a + 4) = W at hW
  have hp : A * 2^224 + W / 2^32 = pk (W / 2^32 % 2^64) (W / 2^96 % 2^64) (W / 2^160 % 2^64)
      (W / 2^224 + A * 2^32) := by unfold pk; omega
  rw [hp, and_pk4 _ _ _ _ _ _ _ _ (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide))
    (by decide) (by decide) (by decide)]
  simp only [Nat.and_two_pow_sub_one_eq_mod]
  congr 1 <;> omega

/-! ### Cells -/

/-- The cell of a 32-bit upper half t: ⌊88 t / 2^32⌋ (below 88). -/
def cellOf (t : Nat) : Nat := 88 * t / 2^32

theorem cellOf_lt (t : Nat) (ht : t < 2^32) : cellOf t < 88 := by unfold cellOf; omega

theorem hi7_pk : (0x7f000000000000007f000000000000007f000000000000007f00000000 : Nat) =
    pk ((2^7 - 1) * 2^32) ((2^7 - 1) * 2^32) ((2^7 - 1) * 2^32) ((2^7 - 1) * 2^32) := by decide

theorem lo7_pk : (0x7f000000000000007f000000000000007f000000000000007f00 : Nat) =
    pk ((2^7 - 1) * 2^8) ((2^7 - 1) * 2^8) ((2^7 - 1) * 2^8) ((2^7 - 1) * 2^8) := by decide

theorem mul88_pk (t0 t1 t2 t3 : Nat) (h0 : t0 < 2^32) (h1 : t1 < 2^32) (h2 : t2 < 2^32) (h3 : t3 < 2^32) :
    wmul 88 (pk t0 t1 t2 t3) = pk (88 * t0) (88 * t1) (88 * t2) (88 * t3) := by
  unfold wmul W pk
  rw [Nat.mod_eq_of_lt (by omega)]
  omega

/-- The upper cells (coefficients 0..3 of the octet, lane l holding coefficient ρ(l)). -/
theorem cells_hi (t0 t1 t2 t3 : Nat) (h0 : t0 < 2^32) (h1 : t1 < 2^32) (h2 : t2 < 2^32) (h3 : t3 < 2^32) :
    wand 0x7f000000000000007f000000000000007f000000000000007f00000000 (wmul 88 (pk t0 t1 t2 t3)) =
      fld (fun k => [cellOf t0, cellOf t2, cellOf t1, cellOf t3, 0, 0, 0, 0].getD k 0) := by
  rw [mul88_pk _ _ _ _ h0 h1 h2 h3, hi7_pk, and_pk4 _ _ _ _ _ _ _ _ (by omega) (by omega) (by omega)
    (by decide) (by decide) (by decide)]
  simp only [and_mask_field]
  have e (t : Nat) (ht : t < 2^32) : 88 * t / 2^32 % 2^7 = cellOf t :=
    Nat.mod_eq_of_lt (by have := cellOf_lt t ht; unfold cellOf at this; omega)
  rw [e t0 h0, e t1 h1, e t2 h2, e t3 h3, fld_pk]
  simp only [List.getD_cons_zero, List.getD_cons_succ, Nat.zero_mul, Nat.add_zero]

/-- The lower cells (coefficients 4..7 of the octet, lane l holding coefficient 4 + ρ(l)). -/
theorem cells_lo (u0 u1 u2 u3 : Nat) (h0 : u0 < 2^32) (h1 : u1 < 2^32) (h2 : u2 < 2^32) (h3 : u3 < 2^32) :
    wand 0x7f000000000000007f000000000000007f000000000000007f00 (wshr 24 (wmul 88 (pk u0 u1 u2 u3))) =
      fld (fun k => [0, 0, 0, 0, cellOf u0, cellOf u2, cellOf u1, cellOf u3].getD k 0) := by
  rw [mul88_pk _ _ _ _ h0 h1 h2 h3, lo7_pk]
  have e : wshr 24 (pk (88 * u0) (88 * u1) (88 * u2) (88 * u3)) =
      pk (88 * u0 / 2^24 + 88 * u1 % 2^24 * 2^40) (88 * u1 / 2^24 + 88 * u2 % 2^24 * 2^40)
        (88 * u2 / 2^24 + 88 * u3 % 2^24 * 2^40) (88 * u3 / 2^24) := by
    unfold wshr pk; rw [if_pos (by decide)]; omega
  rw [e, and_pk4 _ _ _ _ _ _ _ _ (by omega) (by omega) (by omega) (by decide) (by decide) (by decide)]
  simp only [and_mask_field]
  have e (u v : Nat) (hu : u < 2^32) : (88 * u / 2^24 + 88 * v % 2^24 * 2^40) / 2^8 % 2^7 = cellOf u := by
    have hc := cellOf_lt u hu
    rw [show 88 * v % 2^24 * 2^40 = (88 * v % 2^24 * 2^32) * 2^8 by rw [Nat.mul_assoc],
      Nat.add_mul_div_right _ _ (by decide), Nat.div_div_eq_div_mul]
    unfold cellOf at hc ⊢
    generalize 88 * u / (2^24 * 2^8) = c at *
    omega
  have e' (u : Nat) (hu : u < 2^32) : 88 * u / 2^24 / 2^8 % 2^7 = cellOf u := by
    have hc := cellOf_lt u hu
    rw [Nat.div_div_eq_div_mul]
    unfold cellOf at hc ⊢
    exact Nat.mod_eq_of_lt (by omega)
  rw [e u0 u1 h0, e u1 u2 h1, e u2 u3 h2, e' u3 h3, fld_pk]
  simp only [List.getD_cons_zero, List.getD_cons_succ, Nat.zero_mul, Nat.zero_add]

/-! ### The top window of a product -/

def S8 (f : Nat → Nat) : Nat := f 0 + f 1 + f 2 + f 3 + f 4 + f 5 + f 6 + f 7

/-- The term of field k of `K * fld x`. -/
def tm (K k x : Nat) : Nat := K * (x * 2 ^ offK k)

/-- Its 48-bit window above bit 208. -/
def hw (K k x : Nat) : Nat := tm K k x / 2^208 % 2^48

theorem mul_fld (K : Nat) (x : Nat → Nat) : K * fld x = S8 (fun k => tm K k (x k)) := by
  unfold fld S8 tm offK
  simp only [List.getD_cons_zero, List.getD_cons_succ, Nat.mul_add]

theorem top_mod (n : Nat) : n % 2^256 / 2^208 % 2^48 = n / 2^208 % 2^48 := by
  apply Nat.eq_of_testBit_eq; intro i
  rw [Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow, Nat.testBit_mod_two_pow, Nat.testBit_mod_two_pow,
    Nat.testBit_div_two_pow]
  by_cases hi : i < 48
  · simp [hi, show i + 208 < 256 by omega]
  · simp [hi]

theorem or_and_zero (a b c : Nat) (ha : a &&& c = 0) (hb : b &&& c = 0) : (a ||| b) &&& c = 0 := by
  rw [Nat.and_or_distrib_right, ha, hb]; rfl

theorem sum8_or (H : Nat → Nat) (hp : ∀ i j, i < 8 → j < 8 → i ≠ j → H i &&& H j = 0) :
    S8 H = H 0 ||| H 1 ||| H 2 ||| H 3 ||| H 4 ||| H 5 ||| H 6 ||| H 7 := by
  unfold S8
  have d (i j : Nat) (hi : i < 8 := by decide) (hj : j < 8 := by decide) (hij : i ≠ j := by decide) :
      H i &&& H j = 0 := hp i j hi hj hij
  rw [add_disj _ _ (d 0 1)]
  rw [add_disj _ _ (or_and_zero _ _ _ (d 0 2) (d 1 2))]
  rw [add_disj _ _ (or_and_zero _ _ _ (or_and_zero _ _ _ (d 0 3) (d 1 3)) (d 2 3))]
  rw [add_disj _ _ (or_and_zero _ _ _ (or_and_zero _ _ _ (or_and_zero _ _ _ (d 0 4) (d 1 4)) (d 2 4)) (d 3 4))]
  rw [add_disj _ _ (or_and_zero _ _ _ (or_and_zero _ _ _ (or_and_zero _ _ _ (or_and_zero _ _ _ (d 0 5) (d 1 5))
    (d 2 5)) (d 3 5)) (d 4 5))]
  rw [add_disj _ _ (or_and_zero _ _ _ (or_and_zero _ _ _ (or_and_zero _ _ _ (or_and_zero _ _ _ (or_and_zero _ _ _
    (d 0 6) (d 1 6)) (d 2 6)) (d 3 6)) (d 4 6)) (d 5 6))]
  rw [add_disj _ _ (or_and_zero _ _ _ (or_and_zero _ _ _ (or_and_zero _ _ _ (or_and_zero _ _ _ (or_and_zero _ _ _
    (or_and_zero _ _ _ (d 0 7) (d 1 7)) (d 2 7)) (d 3 7)) (d 4 7)) (d 5 7)) (d 6 7))]

/-- **The top window of `wmul K (fld x)` restricted to the mask of field k is the window of field k.** -/
theorem topwin (K : Nat) (x FM : Nat → Nat)
    (hlow : S8 (fun k => tm K k (x k) % 2^208) < 2^208)
    (hsup : ∀ k, k < 8 → hw K k (x k) &&& FM k = hw K k (x k))
    (hdisj : ∀ i j, i < 8 → j < 8 → i ≠ j → FM i &&& FM j = 0) (k : Nat) (hk : k < 8) :
    (wmul K (fld x) / 2^208 % 2^48) &&& FM k = hw K k (x k) := by
  have e1 : wmul K (fld x) / 2^208 % 2^48 = S8 (fun k => hw K k (x k)) % 2^48 := by
    unfold wmul W
    rw [top_mod, mul_fld]
    unfold S8 hw at *
    simp only at *
    omega
  have hp : ∀ i j, i < 8 → j < 8 → i ≠ j → hw K i (x i) &&& hw K j (x j) = 0 := by
    intro i j hi hj hij
    rw [← hsup i hi, ← hsup j hj]
    apply disj_of_testBit; intro p hpi
    rw [Nat.testBit_and] at hpi ⊢
    have hfi : (FM i).testBit p = true := by
      cases h : (FM i).testBit p
      · rw [h, Bool.and_false] at hpi; exact hpi
      · rfl
    have h0 := congrArg (fun n => n.testBit p) (hdisj i j hi hj hij)
    simp only [Nat.testBit_and, Nat.zero_testBit, hfi, Bool.true_and] at h0
    rw [h0, Bool.and_false]
  have hlt : ∀ i, hw K i (x i) < 2^48 := fun i => Nat.mod_lt _ (by decide)
  rw [e1, sum8_or _ hp]
  have hor : (hw K 0 (x 0) ||| hw K 1 (x 1) ||| hw K 2 (x 2) ||| hw K 3 (x 3) ||| hw K 4 (x 4) ||| hw K 5 (x 5) |||
      hw K 6 (x 6) ||| hw K 7 (x 7)) < 2^48 := by
    repeat (apply Nat.or_lt_two_pow)
    all_goals exact hlt _
  rw [Nat.mod_eq_of_lt hor]
  apply Nat.eq_of_testBit_eq; intro p
  have supb (i : Nat) (hi : i < 8) (h : (hw K i (x i)).testBit p = true) : (FM i).testBit p = true := by
    have := congrArg (fun n => n.testBit p) (hsup i hi)
    simp only [Nat.testBit_and, h] at this
    cases hF : (FM i).testBit p
    · rw [hF] at this; exact absurd this (by decide)
    · rfl
  have one (i : Nat) (hi : i < 8) (hik : i ≠ k) : ((hw K i (x i)).testBit p && (FM k).testBit p) = false := by
    cases h1 : (hw K i (x i)).testBit p
    · rfl
    · have hf := supb i hi h1
      have := congrArg (fun n => n.testBit p) (hdisj i k hi hk hik)
      simp only [Nat.testBit_and, Nat.zero_testBit, hf, Bool.true_and] at this
      rw [this]; rfl
  have self : ((hw K k (x k)).testBit p && (FM k).testBit p) = (hw K k (x k)).testBit p := by
    cases h1 : (hw K k (x k)).testBit p
    · rfl
    · rw [supb k hk h1]; rfl
  rw [Nat.testBit_and]
  simp only [Nat.testBit_or, Bool.and_or_distrib_right]
  have hk' : k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 ∨ k = 4 ∨ k = 5 ∨ k = 6 ∨ k = 7 := by omega
  rcases hk' with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
  · rw [one 1 (by decide) (by decide), one 2 (by decide) (by decide), one 3 (by decide) (by decide), one 4 (by decide) (by decide), one 5 (by decide) (by decide), one 6 (by decide) (by decide), one 7 (by decide) (by decide), self]
    simp only [Bool.or_false, Bool.false_or]
  · rw [one 0 (by decide) (by decide), one 2 (by decide) (by decide), one 3 (by decide) (by decide), one 4 (by decide) (by decide), one 5 (by decide) (by decide), one 6 (by decide) (by decide), one 7 (by decide) (by decide), self]
    simp only [Bool.or_false, Bool.false_or]
  · rw [one 0 (by decide) (by decide), one 1 (by decide) (by decide), one 3 (by decide) (by decide), one 4 (by decide) (by decide), one 5 (by decide) (by decide), one 6 (by decide) (by decide), one 7 (by decide) (by decide), self]
    simp only [Bool.or_false, Bool.false_or]
  · rw [one 0 (by decide) (by decide), one 1 (by decide) (by decide), one 2 (by decide) (by decide), one 4 (by decide) (by decide), one 5 (by decide) (by decide), one 6 (by decide) (by decide), one 7 (by decide) (by decide), self]
    simp only [Bool.or_false, Bool.false_or]
  · rw [one 0 (by decide) (by decide), one 1 (by decide) (by decide), one 2 (by decide) (by decide), one 3 (by decide) (by decide), one 5 (by decide) (by decide), one 6 (by decide) (by decide), one 7 (by decide) (by decide), self]
    simp only [Bool.or_false, Bool.false_or]
  · rw [one 0 (by decide) (by decide), one 1 (by decide) (by decide), one 2 (by decide) (by decide), one 3 (by decide) (by decide), one 4 (by decide) (by decide), one 6 (by decide) (by decide), one 7 (by decide) (by decide), self]
    simp only [Bool.or_false, Bool.false_or]
  · rw [one 0 (by decide) (by decide), one 1 (by decide) (by decide), one 2 (by decide) (by decide), one 3 (by decide) (by decide), one 4 (by decide) (by decide), one 5 (by decide) (by decide), one 7 (by decide) (by decide), self]
    simp only [Bool.or_false, Bool.false_or]
  · rw [one 0 (by decide) (by decide), one 1 (by decide) (by decide), one 2 (by decide) (by decide), one 3 (by decide) (by decide), one 4 (by decide) (by decide), one 5 (by decide) (by decide), one 6 (by decide) (by decide), self]
    simp only [Bool.or_false, Bool.false_or]

end L17c
