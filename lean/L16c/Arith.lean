/- SPDX-License-Identifier: MIT
   L16c: arithmetic of the S layout (sring, DFS44G3) on EVM words.

   A word U < 2^256 has four 56-bit digits (lanes) dg t U, t < 4, and 32 bits above them. The
   lemmas of this file are the facts the interval analysis of L16c/Abs.lean rests on:
   - `dg_add`, `dg_sub`: the digits of a sum (difference) modulo 2^256 are the sums (differences)
     of the digits plus a carry (minus a borrow) of 0 or 1, none in lane 0;
   - `dg_red`: the digits of an integer reduced modulo 2^224 + 1 that is congruent to
     Σ Λ_t 2^(56 t) follow the lane sums Λ_t with carries bounded by the lane sums below;
   - `phase_lane`: Plantard's phase on one lane (AND with bits 23..55, MUL by q, AND with the 23
     bits above the lane) returns the canonical residue when the lane is in its window. -/
import MLDSA.KS.Arith

set_option autoImplicit false
set_option linter.unusedSimpArgs false

namespace L16c

/-- 2^56: one lane. -/
abbrev BB : Nat := 72057594037927936
/-- 2^224 + 1: the modulus of the MULMODs of the S layout. -/
abbrev NP : Nat := 26959946667150639794667015087019630673637144422540572481103610249217
abbrev Wd : Nat := 115792089237316195423570985008687907853269984665640564039457584007913129639936
abbrev Qn : Nat := 8380417

theorem BB_eq : BB = 2^56 := by decide
theorem NP_eq : NP = 2^224 + 1 := by decide
theorem Wd_eq : Wd = 2^256 := by decide

/-- Digit t (t < 4) of a word: bits 56 t .. 56 t + 55. -/
def dg : Nat → Nat → Nat
  | 0, U => U % 72057594037927936
  | 1, U => U / 72057594037927936 % 72057594037927936
  | 2, U => U / 5192296858534827628530496329220096 % 72057594037927936
  | _, U => U / 374144419156711147060143317175368453031918731001856 % 72057594037927936

theorem dg0 (U : Nat) : dg 0 U = U % 72057594037927936 := rfl
theorem dg1 (U : Nat) : dg 1 U = U / 72057594037927936 % 72057594037927936 := rfl
theorem dg2 (U : Nat) : dg 2 U = U / 5192296858534827628530496329220096 % 72057594037927936 := rfl
theorem dg3 (U : Nat) : dg 3 U = U / 374144419156711147060143317175368453031918731001856 % 72057594037927936 := rfl

/-- Weight of lane t. -/
def pw : Nat → Int
  | 0 => 1
  | 1 => 72057594037927936
  | 2 => 5192296858534827628530496329220096
  | _ => 374144419156711147060143317175368453031918731001856

/-! Digits of a sum and of a difference modulo 2^256. -/

theorem dg_add (U V : Nat) (t : Nat) (ht : t < 4) :
    ∃ c : Int, 0 ≤ c ∧ c ≤ (if t = 0 then 0 else 1) ∧
      (72057594037927936 : Int) ∣ (dg t ((U + V) % Wd) : Int) - dg t U - dg t V - c := by
  match t, ht with
  | 0, _ => exact ⟨0, by omega, by simp, by simp only [dg0, dg1, dg2, dg3, Wd] at *; omega⟩
  | 1, _ =>
    refine ⟨((U % 72057594037927936 + V % 72057594037927936) / 72057594037927936 : Nat), by omega, by simp; omega, ?_⟩
    simp only [dg0, dg1, dg2, dg3, Wd] at *; omega
  | 2, _ =>
    refine ⟨((U % 5192296858534827628530496329220096 + V % 5192296858534827628530496329220096) /
      5192296858534827628530496329220096 : Nat), by omega, by simp; omega, ?_⟩
    simp only [dg0, dg1, dg2, dg3, Wd] at *; omega
  | 3, _ =>
    refine ⟨((U % 374144419156711147060143317175368453031918731001856 +
      V % 374144419156711147060143317175368453031918731001856) /
      374144419156711147060143317175368453031918731001856 : Nat), by omega, by simp; omega, ?_⟩
    simp only [dg0, dg1, dg2, dg3, Wd] at *; omega

theorem dg_sub (U V : Nat) (hV : V < Wd) (t : Nat) (ht : t < 4) :
    ∃ c : Int, 0 ≤ c ∧ c ≤ (if t = 0 then 0 else 1) ∧
      (72057594037927936 : Int) ∣ (dg t ((U + (Wd - V % Wd)) % Wd) : Int) - dg t U + dg t V + c := by
  obtain ⟨c, h0, h1, h2⟩ := dg_add ((U + (Wd - V % Wd)) % Wd) V t ht
  refine ⟨c, h0, h1, ?_⟩
  have e : ((U + (Wd - V % Wd)) % Wd + V) % Wd = U % Wd := by
    rw [Nat.mod_eq_of_lt hV]; simp only [Wd] at *; omega
  rw [e] at h2
  have e2 : (dg t (U % Wd) : Int) = dg t U := by
    match t, ht with
    | 0, _ => simp only [dg0, dg1, dg2, dg3, Wd] at *; omega
    | 1, _ => simp only [dg0, dg1, dg2, dg3, Wd] at *; omega
    | 2, _ => simp only [dg0, dg1, dg2, dg3, Wd] at *; omega
    | 3, _ => simp only [dg0, dg1, dg2, dg3, Wd] at *; omega
  rw [e2] at h2
  omega

/-! Digits of an integer reduced modulo 2^224 + 1. -/

/-- U < 2^224 + 1 congruent to L0 + 2^56 L1 + 2^112 L2 + 2^168 L3 modulo 2^224 + 1, with lane sums
    lL_t 2^56 ≤ L_t ≤ lH_t 2^56 (|lL_t|, |lH_t| ≤ 2^40): digit t of U is L_t plus a carry δ_t, with
    δ_0 between −lH_3 − 2 and −lL_3 + 2 and δ_t between lL_(t−1) − 2 and lH_(t−1) + 2. -/
theorem dg_red (U : Nat) (hU : U < NP) (L0 L1 L2 L3 : Int)
    (hc : (NP : Int) ∣ L0 + 72057594037927936 * L1 + 5192296858534827628530496329220096 * L2 +
      374144419156711147060143317175368453031918731001856 * L3 - U)
    (a0 b0 a1 b1 a2 b2 a3 b3 : Int)
    (hb : -1099511627776 ≤ a0 ∧ b0 ≤ 1099511627776 ∧ -1099511627776 ≤ a1 ∧ b1 ≤ 1099511627776 ∧
      -1099511627776 ≤ a2 ∧ b2 ≤ 1099511627776 ∧ -1099511627776 ≤ a3 ∧ b3 ≤ 1099511627776)
    (h0 : a0 * 72057594037927936 ≤ L0 ∧ L0 ≤ b0 * 72057594037927936)
    (h1 : a1 * 72057594037927936 ≤ L1 ∧ L1 ≤ b1 * 72057594037927936)
    (h2 : a2 * 72057594037927936 ≤ L2 ∧ L2 ≤ b2 * 72057594037927936)
    (h3 : a3 * 72057594037927936 ≤ L3 ∧ L3 ≤ b3 * 72057594037927936) :
    ∃ e0 e1 e2 e3 : Int,
      (-b3 - 2 ≤ e0 ∧ e0 ≤ -a3 + 2) ∧ (a0 - 2 ≤ e1 ∧ e1 ≤ b0 + 2) ∧ (a1 - 2 ≤ e2 ∧ e2 ≤ b1 + 2) ∧
      (a2 - 2 ≤ e3 ∧ e3 ≤ b2 + 2) ∧
      (72057594037927936 : Int) ∣ (dg 0 U : Int) - L0 - e0 ∧
      (72057594037927936 : Int) ∣ (dg 1 U : Int) - L1 - e1 ∧
      (72057594037927936 : Int) ∣ (dg 2 U : Int) - L2 - e2 ∧
      (72057594037927936 : Int) ∣ (dg 3 U : Int) - L3 - e3 := by
  obtain ⟨N, hN⟩ := hc
  simp only [NP] at hN hU
  simp only [dg0, dg1, dg2, dg3]
  generalize hd0 : U % 72057594037927936 = d0
  generalize hd1 : U / 72057594037927936 % 72057594037927936 = d1
  generalize hd2 : U / 5192296858534827628530496329220096 % 72057594037927936 = d2
  generalize hd3 : U / 374144419156711147060143317175368453031918731001856 % 72057594037927936 = d3
  have hU4 : (U : Int) = d0 + 72057594037927936 * d1 + 5192296858534827628530496329220096 * d2 +
      374144419156711147060143317175368453031918731001856 * d3 +
      26959946667150639794667015087019630673637144422540572481103610249216 *
        (U / 26959946667150639794667015087019630673637144422540572481103610249216 : Nat) := by omega
  have hu4 : U / 26959946667150639794667015087019630673637144422540572481103610249216 ≤ 1 := by omega
  have hdb : d0 < 72057594037927936 ∧ d1 < 72057594037927936 ∧ d2 < 72057594037927936 ∧ d3 < 72057594037927936 := by
    omega
  generalize hu : (U / 26959946667150639794667015087019630673637144422540572481103610249216 : Nat) = u4 at hU4 hu4
  -- N is about L3 / 2^56.
  have hN1 : a3 - 1 ≤ N ∧ N ≤ b3 + 1 := by omega
  refine ⟨-N, (L0 - N - d0) / 72057594037927936,
    (L0 - N - d0 + (L1 - d1) * 72057594037927936) / 5192296858534827628530496329220096,
    (L0 - N - d0 + (L1 - d1) * 72057594037927936 + (L2 - d2) * 5192296858534827628530496329220096) /
      374144419156711147060143317175368453031918731001856, ?_⟩
  refine ⟨by omega, by omega, by omega, by omega, ?_, ?_, ?_, ?_⟩ <;> omega

/-! The phase on one lane. -/

/-- Plantard's phase on a lane D: if D q ≡ F + d q (mod 2^56) with F ≡ −2^56 m (mod q) and
    0 ≤ F + (d − τ) q < 2^56 for every τ < 2^23, then ⌊q (D − D mod 2^23) / 2^56⌋ = m mod q. -/
theorem phase_core (D : Nat) (hD : D < 72057594037927936) (F d m : Int)
    (h1 : (72057594037927936 : Int) ∣ (D : Int) * 8380417 - F - d * 8380417)
    (h2 : (8380417 : Int) ∣ F + 72057594037927936 * m)
    (w1 : 0 ≤ F + (d - 8388607) * 8380417) (w2 : F + d * 8380417 < 72057594037927936) :
    ((8380417 * (D / 8388608 * 8388608) / 72057594037927936 : Nat) : Int) = m % 8380417 := by
  obtain ⟨j, hj⟩ := h1
  obtain ⟨k, hk⟩ := h2
  have hj' : (8380417 * (D / 8388608 * 8388608) / 72057594037927936 : Nat) = j := by omega
  have hlt : (8380417 * (D / 8388608 * 8388608) / 72057594037927936 : Nat) < 8380417 := by
    apply Nat.div_lt_of_lt_mul; omega
  have hj0 : 0 ≤ j ∧ j < 8380417 := by omega
  rw [hj']
  have e1 : 72057594037927936 * (j - m) = 8380417 * ((D : Int) - d - k) := by
    rw [Int.mul_sub, ← hj, Int.mul_sub, Int.mul_sub, ← hk]; omega
  have hjm : (8380417 : Int) ∣ j - m := by
    generalize j - m = x at e1
    generalize (D : Int) - d - k = y at e1
    exact ⟨8044825 * y - 69172063151054847 * x, by omega⟩
  clear hj hk hj' hlt w1 w2 e1
  omega

/-! The phase on a word: AND with bits 23..55 of the lanes, MUL by q, AND with the 23 bits above each lane. -/

theorem and_split56 (a m r s : Nat) (ha : a < 2^56) (hm : m < 2^56) :
    (a + 2^56 * r) &&& (m + 2^56 * s) = (a &&& m) + 2^56 * (r &&& s) := by
  apply Nat.eq_of_testBit_eq
  intro i
  have hand : a &&& m < 2^56 := Nat.lt_of_le_of_lt Nat.and_le_left ha
  rw [Nat.testBit_and, Nat.add_comm a, Nat.add_comm m, Nat.add_comm (a &&& m),
    Nat.testBit_two_pow_mul_add _ ha, Nat.testBit_two_pow_mul_add _ hm,
    Nat.testBit_two_pow_mul_add _ hand, Nat.testBit_and, Nat.testBit_and]
  split <;> rfl

theorem and_hi23 (a : Nat) (ha : a < 2^56) : a &&& (2^56 - 2^23) = a / 2^23 * 2^23 := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_and, show (2^56 - 2^23 : Nat) = 2^23 * (2^33 - 1) + 0 by decide,
    show a / 2^23 * 2^23 = 2^23 * (a / 2^23) + 0 by omega,
    Nat.testBit_two_pow_mul_add _ (by decide : 0 < 2^23), Nat.testBit_two_pow_mul_add _ (by decide : 0 < 2^23)]
  split
  · simp
  · rw [Nat.testBit_two_pow_sub_one, Nat.testBit_div_two_pow, show i - 23 + 23 = i by omega]
    by_cases hi : i - 23 < 33
    · simp [hi]
    · simp only [hi, decide_false, Bool.and_false]
      exact (Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le ha (Nat.pow_le_pow_right (by decide) (by omega)))).symm

theorem and_lo23 (a : Nat) : a &&& (2^23 - 1) = a % 2^23 := Nat.and_two_pow_sub_one_eq_mod a 23

/-- Bits 23..55 of the four lanes. -/
def HIGH : Nat := 26959946664012089301118093818256745248593362996910688820299764334592
/-- The 23 bits above each lane: residues one lane up. -/
def LOU : Nat := 226156397331686530174572778976999751769172690206716229728876773465682608128

theorem HIGH_eq : HIGH = (2^56 - 2^23) + 2^56 * ((2^56 - 2^23) + 2^56 * ((2^56 - 2^23) + 2^56 * ((2^56 - 2^23) + 2^56 * 0))) := by
  decide
theorem LOU_eq : LOU = 0 + 2^56 * ((2^23 - 1) + 2^56 * ((2^23 - 1) + 2^56 * ((2^23 - 1) + 2^56 * (2^23 - 1)))) := by
  decide

theorem and_splitL (a m r s : Nat) (ha : a < 72057594037927936) (hm : m < 72057594037927936) :
    (a + 72057594037927936 * r) &&& (m + 72057594037927936 * s) = (a &&& m) + 72057594037927936 * (r &&& s) :=
  and_split56 a m r s ha hm
theorem and_lo23L (a : Nat) : a &&& 8388607 = a % 8388608 := and_lo23 a
theorem and_hi23L (a : Nat) (ha : a < 72057594037927936) : a &&& 72057594029539328 = a / 8388608 * 8388608 :=
  and_hi23 a ha
theorem HIGH_eqL : HIGH = 72057594029539328 + 72057594037927936 * (72057594029539328 + 72057594037927936 *
    (72057594029539328 + 72057594037927936 * (72057594029539328 + 72057594037927936 * 0))) := by decide
theorem LOU_eqL : LOU = 0 + 72057594037927936 * (8388607 + 72057594037927936 * (8388607 + 72057594037927936 *
    (8388607 + 72057594037927936 * 8388607))) := by decide

theorem lane_split' (x : Nat) (hx : x < 72057594037927936) (hm : x % 8388608 = 0) :
    8380417 * x = 8380417 * x % 72057594037927936 + 72057594037927936 * (8380417 * x / 72057594037927936) ∧
    8380417 * x % 72057594037927936 % 8388608 = 0 ∧
    8380417 * x % 72057594037927936 ≤ 72057594029539328 ∧
    8380417 * x / 72057594037927936 < 8380417 := by
  refine ⟨by omega, by omega, by omega, by omega⟩

theorem mulq_and_v (x0 x1 x2 x3 a0 a1 a2 a3 b0 b1 b2 b3 : Nat)
    (e0 : 8380417 * x0 = a0 + 72057594037927936 * b0)
    (e1 : 8380417 * x1 = a1 + 72057594037927936 * b1)
    (e2 : 8380417 * x2 = a2 + 72057594037927936 * b2)
    (e3 : 8380417 * x3 = a3 + 72057594037927936 * b3)
    (m0 : a0 % 8388608 = 0) (m1 : a1 % 8388608 = 0) (m2 : a2 % 8388608 = 0) (m3 : a3 % 8388608 = 0)
    (u0 : a0 ≤ 72057594029539328) (u1 : a1 ≤ 72057594029539328) (u2 : a2 ≤ 72057594029539328)
    (u3 : a3 ≤ 72057594029539328)
    (r0 : b0 < 8380417) (r1 : b1 < 8380417) (r2 : b2 < 8380417) (r3 : b3 < 8380417) :
    8380417 * (x0 + 72057594037927936 * (x1 + 72057594037927936 * (x2 + 72057594037927936 * x3))) % 115792089237316195423570985008687907853269984665640564039457584007913129639936 &&& LOU =
    b0 * 72057594037927936 + b1 * 5192296858534827628530496329220096 +
      b2 * 374144419156711147060143317175368453031918731001856 +
      b3 * 26959946667150639794667015087019630673637144422540572481103610249216 := by
  have hP : 8380417 * (x0 + 72057594037927936 * (x1 + 72057594037927936 * (x2 + 72057594037927936 * x3))) % 115792089237316195423570985008687907853269984665640564039457584007913129639936 =
      a0 + 72057594037927936 * ((b0 + a1) + 72057594037927936 * ((b1 + a2) + 72057594037927936 * ((b2 + a3) + 72057594037927936 * b3))) := by
    omega
  rw [hP, LOU_eqL, and_splitL _ _ _ _ (by omega) (by decide), and_splitL _ _ _ _ (by omega) (by decide),
    and_split56 _ _ _ _ (by omega) (by decide), and_splitL _ _ _ _ (by omega) (by decide), Nat.and_zero,
    and_lo23L, and_lo23L, and_lo23L, and_lo23L]
  have f1 : (b0 + a1) % 8388608 = b0 := by omega
  have f2 : (b1 + a2) % 8388608 = b1 := by omega
  have f3 : (b2 + a3) % 8388608 = b2 := by omega
  have f4 : b3 % 8388608 = b3 := by omega
  rw [f1, f2, f3, f4]
  clear e0 e1 e2 e3 hP
  omega

theorem mulq_and {x0 x1 x2 x3 : Nat} (h0 : x0 < 72057594037927936 ∧ x0 % 8388608 = 0)
    (h1 : x1 < 72057594037927936 ∧ x1 % 8388608 = 0) (h2 : x2 < 72057594037927936 ∧ x2 % 8388608 = 0)
    (h3 : x3 < 72057594037927936 ∧ x3 % 8388608 = 0) :
    8380417 * (x0 + 72057594037927936 * (x1 + 72057594037927936 * (x2 + 72057594037927936 * x3))) % 115792089237316195423570985008687907853269984665640564039457584007913129639936 &&& LOU =
    8380417 * x0 / 72057594037927936 * 72057594037927936 +
      8380417 * x1 / 72057594037927936 * 5192296858534827628530496329220096 +
      8380417 * x2 / 72057594037927936 * 374144419156711147060143317175368453031918731001856 +
      8380417 * x3 / 72057594037927936 * 26959946667150639794667015087019630673637144422540572481103610249216 :=
  mulq_and_v x0 x1 x2 x3 _ _ _ _ _ _ _ _ (lane_split' x0 h0.1 h0.2).1 (lane_split' x1 h1.1 h1.2).1
    (lane_split' x2 h2.1 h2.2).1 (lane_split' x3 h3.1 h3.2).1 (lane_split' x0 h0.1 h0.2).2.1
    (lane_split' x1 h1.1 h1.2).2.1 (lane_split' x2 h2.1 h2.2).2.1 (lane_split' x3 h3.1 h3.2).2.1
    (lane_split' x0 h0.1 h0.2).2.2.1 (lane_split' x1 h1.1 h1.2).2.2.1 (lane_split' x2 h2.1 h2.2).2.2.1
    (lane_split' x3 h3.1 h3.2).2.2.1 (lane_split' x0 h0.1 h0.2).2.2.2 (lane_split' x1 h1.1 h1.2).2.2.2
    (lane_split' x2 h2.1 h2.2).2.2.2 (lane_split' x3 h3.1 h3.2).2.2.2

/-- The value of the phase on lane t. -/
def phl (t U : Nat) : Nat := 8380417 * (dg t U / 8388608 * 8388608) / 72057594037927936

theorem hi_lane' (d : Nat) (h : d < 72057594037927936) :
    d / 8388608 * 8388608 < 72057594037927936 ∧ d / 8388608 * 8388608 % 8388608 = 0 := by omega

theorem andH (d0 d1 d2 d3 e : Nat) (b0 : d0 < 72057594037927936) (b1 : d1 < 72057594037927936)
    (b2 : d2 < 72057594037927936) (b3 : d3 < 72057594037927936) :
    (d0 + 72057594037927936 * (d1 + 72057594037927936 * (d2 + 72057594037927936 * (d3 + 72057594037927936 * e)))) &&& HIGH =
    d0 / 8388608 * 8388608 + 72057594037927936 * (d1 / 8388608 * 8388608 +
      72057594037927936 * (d2 / 8388608 * 8388608 + 72057594037927936 * (d3 / 8388608 * 8388608 + 72057594037927936 * 0))) := by
  rw [HIGH_eqL, and_splitL _ _ _ _ b0 (by decide), and_splitL _ _ _ _ b1 (by decide),
      and_splitL _ _ _ _ b2 (by decide), and_splitL _ _ _ _ b3 (by decide), Nat.and_zero,
      and_hi23L _ b0, and_hi23L _ b1, and_hi23L _ b2, and_hi23L _ b3]

theorem hUe_t (U : Nat) (hU : U < Wd) : U = dg 0 U + 72057594037927936 * (dg 1 U + 72057594037927936 * (dg 2 U +
    72057594037927936 * (dg 3 U + 72057594037927936 *
      (U / 26959946667150639794667015087019630673637144422540572481103610249216)))) := by
  simp only [dg0, dg1, dg2, dg3]; simp only [Wd] at hU
  omega

theorem dg_lt (t U : Nat) : dg t U < 72057594037927936 := by
  match t with
  | 0 => simp only [dg0]; omega
  | 1 => simp only [dg1]; omega
  | 2 => simp only [dg2]; omega
  | t + 3 => simp only [dg]; omega

theorem wand_eq (a b : Nat) : MLDSA.KS.wand a b = a &&& b := rfl
theorem wmul_eq (a b : Nat) : MLDSA.KS.wmul a b = a * b % MLDSA.KS.W := rfl

theorem phase_word (U : Nat) (hU : U < Wd) :
    MLDSA.KS.wand LOU (MLDSA.KS.wmul 8380417 (MLDSA.KS.wand HIGH U)) =
      phl 0 U * 72057594037927936 + phl 1 U * 5192296858534827628530496329220096 +
      phl 2 U * 374144419156711147060143317175368453031918731001856 +
      phl 3 U * 26959946667150639794667015087019630673637144422540572481103610249216 := by
  have b := fun t => dg_lt t U
  have hA : U &&& HIGH = dg 0 U / 8388608 * 8388608 + 72057594037927936 * (dg 1 U / 8388608 * 8388608 +
      72057594037927936 * (dg 2 U / 8388608 * 8388608 + 72057594037927936 * (dg 3 U / 8388608 * 8388608))) := by
    have h := andH (dg 0 U) (dg 1 U) (dg 2 U) (dg 3 U) (U / 26959946667150639794667015087019630673637144422540572481103610249216)
      (b 0) (b 1) (b 2) (b 3)
    rw [← hUe_t U hU, Nat.mul_zero, Nat.add_zero] at h
    exact h
  have hW : MLDSA.KS.W = 115792089237316195423570985008687907853269984665640564039457584007913129639936 := by
    unfold MLDSA.KS.W; rfl
  rw [wand_eq, wand_eq, wmul_eq, hW, Nat.and_comm HIGH U, hA, Nat.and_comm LOU]
  exact mulq_and (hi_lane' _ (b 0)) (hi_lane' _ (b 1)) (hi_lane' _ (b 2)) (hi_lane' _ (b 3))

end L16c
