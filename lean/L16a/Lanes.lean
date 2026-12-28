/- SPDX-License-Identifier: MIT -/
import L16a.Spec

set_option autoImplicit false

/-!
# Lanes of words, carries of ADD/SUB, the phase as Plantard's reduction on four lanes
-/

namespace L16a

/-- Lane t of a word, as an integer. -/
def laneI (W t : Nat) : Int := ((W / B ^ t % B : Nat) : Int)

theorem B_pos : 0 < B := by decide

theorem B_eq : B = 72057594037927936 := rfl

theorem lane_mod256 (x t : Nat) (ht : t < 4) : (x % W256) / B ^ t % B = x / B ^ t % B := by
  rw [← Nat.mod_mul_right_div_self, ← Nat.mod_mul_right_div_self x]
  congr 1
  apply Nat.mod_mod_of_dvd
  have : t = 0 ∨ t = 1 ∨ t = 2 ∨ t = 3 := by omega
  rcases this with rfl | rfl | rfl | rfl <;> decide

/-- **ADD modulo 2^256 on lanes**: lane t of the sum is the sum of the lanes plus a carry 0 or 1. -/
theorem lane_add (W1 W2 t : Nat) (ht : t < 4) : ∃ c : Int, 0 ≤ c ∧ c ≤ 1 ∧
    (laneI ((W1 + W2) % W256) t - laneI W1 t - laneI W2 t - c) % (B : Int) = 0 := by
  unfold laneI
  rw [lane_mod256 _ _ ht]
  have hM : 0 < B ^ t := Nat.pow_pos B_pos
  rw [Nat.add_div hM]
  have key : ∀ a b c : Nat, c ≤ 1 →
      ((((a + b + c) % B : Nat) : Int) - ((a % B : Nat) : Int) - ((b % B : Nat) : Int) - (c : Int)) % (B : Int) = 0 := by
    intro a b c hc; rw [B_eq]; omega
  by_cases h : B ^ t ≤ W1 % B ^ t + W2 % B ^ t
  · refine ⟨1, by omega, by omega, ?_⟩; rw [if_pos h]; exact key _ _ 1 (by omega)
  · refine ⟨0, by omega, by omega, ?_⟩; rw [if_neg h]; exact key _ _ 0 (by omega)

/-- **SUB modulo 2^256 on lanes**: a borrow 0 or 1. -/
theorem lane_sub (W1 W2 t : Nat) (ht : t < 4) : ∃ c : Int, 0 ≤ c ∧ c ≤ 1 ∧
    (laneI (sub256 W1 W2) t - laneI W1 t + laneI W2 t + c) % (B : Int) = 0 := by
  obtain ⟨c, h0, h1, h⟩ := lane_add (sub256 W1 W2) W2 t ht
  refine ⟨c, h0, h1, ?_⟩
  have e : (sub256 W1 W2 + W2) % W256 = W1 % W256 := by
    unfold sub256; rw [show W256 = 2 ^ 256 from rfl]; omega
  rw [e] at h
  unfold laneI at h ⊢
  rw [lane_mod256 _ _ ht] at h
  rw [B_eq] at h ⊢
  omega

/-! ## Masks -/

theorem and_split (i a b c d : Nat) (ha : a < 2 ^ i) (hc : c < 2 ^ i) :
    (2 ^ i * b + a) &&& (2 ^ i * d + c) = 2 ^ i * (b &&& d) + (a &&& c) := by
  apply Nat.eq_of_testBit_eq; intro j
  rw [Nat.testBit_and, Nat.testBit_two_pow_mul_add _ ha, Nat.testBit_two_pow_mul_add _ hc,
    Nat.testBit_two_pow_mul_add _ (Nat.and_lt_two_pow _ hc), Nat.testBit_and]
  split <;> simp [Nat.testBit_and]

theorem and_splitB (a b c d : Nat) (ha : a < B) (hc : c < B) :
    (a + B * b) &&& (c + B * d) = (a &&& c) + B * (b &&& d) := by
  rw [Nat.add_comm a, Nat.add_comm c, Nat.add_comm (a &&& c)]
  exact and_split 56 a b c d ha hc

theorem decomp (W : Nat) : W = W % B + B * (W / B % B + B * (W / B ^ 2 % B + B * (W / B ^ 3 % B + B * (W / B ^ 4)))) := by
  rw [B_eq]; omega


/-- Bits 23 to 55 of a lane. -/
theorem and_high_lane (u : Nat) (hu : u < B) : u &&& (B - 2 ^ 23) = u / 2 ^ 23 * 2 ^ 23 := by
  have e1 : u = 2 ^ 23 * (u / 2 ^ 23) + u % 2 ^ 23 := (Nat.div_add_mod u _).symm
  have e2 : B - 2 ^ 23 = 2 ^ 23 * (2 ^ 33 - 1) + 0 := by decide
  rw [e1, e2, and_split 23 _ _ 0 _ (Nat.mod_lt _ (show 2 ^ 23 > 0 by decide)) (show 0 < 2 ^ 23 by decide), Nat.and_zero, Nat.add_zero,
    Nat.and_two_pow_sub_one_eq_mod]
  rw [← e1, Nat.mod_eq_of_lt (by rw [B_eq] at hu; omega), Nat.mul_comm]

theorem and_low_lane (u : Nat) : u &&& (2 ^ 23 - 1) = u % 2 ^ 23 := Nat.and_two_pow_sub_one_eq_mod u 23

/-- `x &&& HIGH`: the lanes with their 23 low bits cleared. -/
theorem and_HIGH (W : Nat) : W &&& HIGH =
    (W % B / 2 ^ 23 * 2 ^ 23) + B * ((W / B % B / 2 ^ 23 * 2 ^ 23) + B * ((W / B ^ 2 % B / 2 ^ 23 * 2 ^ 23) +
      B * (W / B ^ 3 % B / 2 ^ 23 * 2 ^ 23))) := by
  have hH : HIGH = (B - 2 ^ 23) + B * ((B - 2 ^ 23) + B * ((B - 2 ^ 23) + B * ((B - 2 ^ 23) + B * 0))) := by decide
  have m : ∀ x, x % B < B := fun x => Nat.mod_lt _ B_pos
  have hl : B - 2 ^ 23 < B := by decide
  conv => lhs; rw [decomp W, hH]
  rw [and_splitB _ _ _ _ (m _) hl, and_splitB _ _ _ _ (m _) hl, and_splitB _ _ _ _ (m _) hl,
    and_splitB _ _ _ _ (m _) hl, Nat.and_zero, Nat.mul_zero, Nat.add_zero,
    and_high_lane _ (m _), and_high_lane _ (m _), and_high_lane _ (m _), and_high_lane _ (m _)]

/-- The Plantard residue of a lane: floor((u - u mod 2^23) q / 2^56). -/
def pres (u : Nat) : Nat := u / 2 ^ 23 * 2 ^ 23 * q / B

theorem pres_lt (u : Nat) (hu : u < B) : pres u < 2 ^ 23 := by
  unfold pres; rw [B_eq] at hu ⊢; unfold q; omega

theorem lane_piece (h : Nat) (hu : h < B) (hd : h % 2 ^ 23 = 0) :
    h * q % B % 2 ^ 23 = 0 ∧ h * q % B + 2 ^ 23 ≤ B ∧ h * q / B < 2 ^ 23 := by
  rw [B_eq] at hu ⊢; unfold q; omega

theorem word4_lt (h0 h1 h2 h3 : Nat) (b0 : h0 < B) (b1 : h1 < B) (b2 : h2 < B) (b3 : h3 < B) :
    h0 + B * (h1 + B * (h2 + B * h3)) < B ^ 4 := by
  have a : h2 + B * h3 < B ^ 2 := by
    have : h2 + B * h3 ≤ (B - 1) + B * (B - 1) := by
      apply Nat.add_le_add (by omega); apply Nat.mul_le_mul_left; omega
    have : (B - 1) + B * (B - 1) < B ^ 2 := by decide
    omega
  have b : h1 + B * (h2 + B * h3) < B ^ 3 := by
    have : h1 + B * (h2 + B * h3) ≤ (B - 1) + B * (B ^ 2 - 1) := by
      apply Nat.add_le_add (by omega); apply Nat.mul_le_mul_left; omega
    have : (B - 1) + B * (B ^ 2 - 1) < B ^ 3 := by decide
    omega
  have : h0 + B * (h1 + B * (h2 + B * h3)) ≤ (B - 1) + B * (B ^ 3 - 1) := by
    apply Nat.add_le_add (by omega); apply Nat.mul_le_mul_left; omega
  have : (B - 1) + B * (B ^ 3 - 1) < B ^ 4 := by decide
  omega

theorem lt_piece (x y : Nat) (h1 : x % 2 ^ 23 = 0) (h2 : x + 2 ^ 23 ≤ B) (h3 : y < 2 ^ 23) : x + y < B := by
  omega

theorem mod_piece (x y : Nat) (h1 : x % 2 ^ 23 = 0) (h3 : y < 2 ^ 23) : (x + y) % 2 ^ 23 = y := by
  omega

theorem small_lt (y : Nat) (h : y < 2 ^ 23) : y < B := by
  have : 2 ^ 23 < B := by decide
  omega

theorem ring_piece (M c0 c1 c2 c3 a0 a1 a2 a3 : Nat) :
    c0 + M * a0 + M * (c1 + M * a1 + M * (c2 + M * a2 + M * (c3 + M * a3))) =
      c0 + M * ((c1 + a0) + M * ((c2 + a1) + M * ((c3 + a2) + M * (a3 + M * 0)))) := by
  simp only [Nat.mul_add, Nat.mul_zero, Nat.add_zero]; omega

theorem phase_core (h0 h1 h2 h3 : Nat) (b0 : h0 < B) (b1 : h1 < B) (b2 : h2 < B) (b3 : h3 < B)
    (d0 : h0 % 2 ^ 23 = 0) (d1 : h1 % 2 ^ 23 = 0) (d2 : h2 % 2 ^ 23 = 0) (d3 : h3 % 2 ^ 23 = 0) :
    (h0 + B * (h1 + B * (h2 + B * h3))) * q % W256 &&& LOU =
      B * (h0 * q / B + B * (h1 * q / B + B * (h2 * q / B + B * (h3 * q / B)))) := by
  have m : ∀ x, x % B < B := fun x => Nat.mod_lt _ B_pos
  obtain ⟨p0, _, r0⟩ := lane_piece _ b0 d0
  obtain ⟨p1, p1', r1⟩ := lane_piece _ b1 d1
  obtain ⟨p2, p2', r2⟩ := lane_piece _ b2 d2
  obtain ⟨p3, p3', r3⟩ := lane_piece _ b3 d3
  have hLOU : LOU = 0 + B * ((2 ^ 23 - 1) + B * ((2 ^ 23 - 1) + B * ((2 ^ 23 - 1) + B * ((2 ^ 23 - 1) + B * 0)))) := by
    decide
  have hY : (h0 + B * (h1 + B * (h2 + B * h3))) * q % W256 =
      h0 * q % B + B * ((h1 * q % B + h0 * q / B) + B * ((h2 * q % B + h1 * q / B) +
        B * ((h3 * q % B + h2 * q / B) + B * (h3 * q / B + B * 0)))) := by
    have e0 := Nat.mod_add_div (h0 * q) B; have e1 := Nat.mod_add_div (h1 * q) B
    have e2 := Nat.mod_add_div (h2 * q) B; have e3 := Nat.mod_add_div (h3 * q) B
    have hw := word4_lt h0 h1 h2 h3 b0 b1 b2 b3
    have lt : (h0 + B * (h1 + B * (h2 + B * h3))) * q < W256 := by
      have : (h0 + B * (h1 + B * (h2 + B * h3))) * q < B ^ 4 * q := Nat.mul_lt_mul_of_pos_right hw (by decide)
      have : B ^ 4 * q < W256 := by decide
      omega
    rw [Nat.mod_eq_of_lt lt]
    have E : (h0 + B * (h1 + B * (h2 + B * h3))) * q = h0 * q + B * (h1 * q + B * (h2 * q + B * (h3 * q))) := by
      simp only [Nat.add_mul, Nat.mul_assoc]
    rw [E]
    conv => lhs; rw [← e0, ← e1, ← e2, ← e3]
    exact ring_piece _ _ _ _ _ _ _ _ _
  rw [hY, hLOU]
  have L1 : 2 ^ 23 - 1 < B := by decide
  rw [and_splitB _ _ _ _ (m _) B_pos,
    and_splitB _ _ _ _ (lt_piece _ _ p1 p1' r0) L1,
    and_splitB _ _ _ _ (lt_piece _ _ p2 p2' r1) L1,
    and_splitB _ _ _ _ (lt_piece _ _ p3 p3' r2) L1,
    and_splitB _ _ _ _ (small_lt _ r3) L1]
  rw [Nat.and_zero, Nat.and_zero, and_low_lane, and_low_lane, and_low_lane, and_low_lane]
  rw [mod_piece _ _ p1 r0, mod_piece _ _ p2 r1, mod_piece _ _ p3 r2, Nat.mod_eq_of_lt r3, Nat.mul_zero,
    Nat.add_zero, Nat.zero_add]

/-- **The phase of the kernels** is B times the word of the four Plantard residues of the lanes. -/
theorem phaseU_eq (W : Nat) : phaseU W =
    B * (pres (W % B) + B * (pres (W / B % B) + B * (pres (W / B ^ 2 % B) + B * pres (W / B ^ 3 % B)))) := by
  unfold phaseU pres
  rw [and_HIGH]
  have m : ∀ x, x % B < B := fun x => Nat.mod_lt _ B_pos
  have hb : ∀ u, u < B → u / 2 ^ 23 * 2 ^ 23 < B ∧ u / 2 ^ 23 * 2 ^ 23 % 2 ^ 23 = 0 := by
    intro u hu; constructor
    · exact Nat.lt_of_le_of_lt (Nat.div_mul_le_self u _) hu
    · exact Nat.mul_mod_left _ _
  exact phase_core _ _ _ _ (hb _ (m _)).1 (hb _ (m _)).1 (hb _ (m _)).1 (hb _ (m _)).1
    (hb _ (m _)).2 (hb _ (m _)).2 (hb _ (m _)).2 (hb _ (m _)).2

end L16a
