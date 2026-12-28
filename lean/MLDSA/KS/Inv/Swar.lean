/- SPDX-License-Identifier: MIT
   Four 64-bit lanes in one EVM word: the operations of the inverse kernel. -/
import MLDSA.KS.Arith

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS

/-- Lane 0 is the least significant. -/
def pk (a0 a1 a2 a3 : Nat) : Nat := a0 + 2^64*a1 + 2^128*a2 + 2^192*a3

def L (x : Nat) : Prop := x < 2^64

theorem wadd_pk (a0 a1 a2 a3 b0 b1 b2 b3 : Nat)
    (h0 : a0 + b0 < 2^64) (h1 : a1 + b1 < 2^64) (h2 : a2 + b2 < 2^64) (h3 : a3 + b3 < 2^64) :
    wadd (pk a0 a1 a2 a3) (pk b0 b1 b2 b3) = pk (a0+b0) (a1+b1) (a2+b2) (a3+b3) := by
  unfold wadd pk W; omega

/-- EVM SUB with the minuend on top. -/
theorem wsub_pk (a0 a1 a2 a3 b0 b1 b2 b3 : Nat)
    (h0 : b0 ≤ a0 ∧ a0 < 2^64) (h1 : b1 ≤ a1 ∧ a1 < 2^64) (h2 : b2 ≤ a2 ∧ a2 < 2^64)
    (h3 : b3 ≤ a3 ∧ a3 < 2^64) :
    wsub (pk a0 a1 a2 a3) (pk b0 b1 b2 b3) = pk (a0-b0) (a1-b1) (a2-b2) (a3-b3) := by
  unfold wsub pk W; omega

theorem and_split (a m r s : Nat) (ha : a < 2^64) (hm : m < 2^64) :
    (a + 2^64 * r) &&& (m + 2^64 * s) = (a &&& m) + 2^64 * (r &&& s) := by
  apply Nat.eq_of_testBit_eq
  intro i
  have hand : a &&& m < 2^64 := Nat.lt_of_le_of_lt Nat.and_le_left ha
  rw [Nat.testBit_and, Nat.add_comm a, Nat.add_comm m, Nat.add_comm (a &&& m),
    Nat.testBit_two_pow_mul_add _ ha, Nat.testBit_two_pow_mul_add _ hm,
    Nat.testBit_two_pow_mul_add _ hand, Nat.testBit_and, Nat.testBit_and]
  split <;> rfl

theorem and_pk (a0 a1 a2 a3 m : Nat) (h0 : a0 < 2^64) (h1 : a1 < 2^64) (h2 : a2 < 2^64)
    (h3 : a3 < 2^64) (hm : m < 2^64) :
    wand (pk m m m m) (pk a0 a1 a2 a3) = pk (a0 &&& m) (a1 &&& m) (a2 &&& m) (a3 &&& m) := by
  unfold wand pk
  have e (x0 x1 x2 x3 : Nat) : x0 + 2^64*x1 + 2^128*x2 + 2^192*x3 = x0 + 2^64*(x1 + 2^64*(x2 + 2^64*x3)) := by
    omega
  rw [e, e, e, Nat.and_comm, and_split _ _ _ _ h0 hm, and_split _ _ _ _ h1 hm, and_split _ _ _ _ h2 hm]

theorem and_hi (a : Nat) (ha : a < 2^64) : a &&& 0xffffffff00000000 = a / 2^32 * 2^32 := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_and, show (0xffffffff00000000 : Nat) = 2^32 * (2^32 - 1) + 0 by decide,
    show a / 2^32 * 2^32 = 2^32 * (a / 2^32) + 0 by omega,
    Nat.testBit_two_pow_mul_add _ (by decide : 0 < 2^32), Nat.testBit_two_pow_mul_add _ (by decide : 0 < 2^32)]
  split
  · simp
  · rw [Nat.testBit_two_pow_sub_one, Nat.testBit_div_two_pow, show i - 32 + 32 = i by omega]
    by_cases hi : i - 32 < 32
    · simp [hi]
    · simp only [hi, decide_false, Bool.and_false]
      exact (Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le ha (Nat.pow_le_pow_right (by decide) (by omega)))).symm

theorem and_lo (a : Nat) : a &&& 0xffffffff = a % 2^32 := by
  rw [show (0xffffffff : Nat) = 2^32 - 1 by decide, Nat.and_two_pow_sub_one_eq_mod]

/-- MULMOD by q·2^192 modulo 2^256 − 1 rotates the four products by one lane. -/
theorem mulmod_rot (g0 g1 g2 g3 : Nat) (h0 : g0 < 2^32) (h1 : g1 < 2^32) (h2 : g2 < 2^32) (h3 : g3 < 2^32) :
    wmulmod (q * 2^192) (pk (2^32*g0) (2^32*g1) (2^32*g2) (2^32*g3)) (2^256 - 1) =
      pk ((2^32*g1*q) % 2^64 + 2^32*g0*q / 2^64) ((2^32*g2*q) % 2^64 + 2^32*g1*q / 2^64)
        ((2^32*g3*q) % 2^64 + 2^32*g2*q / 2^64) ((2^32*g0*q) % 2^64 + 2^32*g3*q / 2^64) := by
  unfold wmulmod pk q
  rw [if_neg (by decide)]
  omega

end MLDSA.KS.Inv
