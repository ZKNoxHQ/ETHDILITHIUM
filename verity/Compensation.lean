-- SPDX-License-Identifier: MIT
import Std

/-! Arithmetic checks for the proposed removal of SHR 128 from two row products.
    The canonical condition is essential. Two unrestricted EVM words suffice
    to refute equivalence for every possible replacement multiplier. -/
namespace Compensation

def Q : Nat := 8380417
def B : Nat := 2^128
def N : Nat := B*B

def hi (d p : Nat) := (d*p % N / B) % Q
def full (d p : Nat) := (d*p % N) % Q

theorem product (x y a b : Nat)
    (hx : x < 2^65) (hy : y < 2^65) (ha : a < Q) (hb : b < Q) :
    (x+B*y)*(a+B*b) % N = x*a+B*(x*b+y*a) := by
  have rep : (x+B*y)*(a+B*b) = x*a+B*(x*b+y*a)+N*(y*b) := by
    unfold N
    simp only [Nat.left_distrib, Nat.right_distrib]
    ac_rfl
  rw [rep, Nat.add_mul_mod_self_left]
  apply Nat.mod_eq_of_lt
  have xa := Nat.mul_lt_mul_of_lt_of_lt hx ha
  have xb := Nat.mul_lt_mul_of_lt_of_lt hx hb
  have ya := Nat.mul_lt_mul_of_lt_of_lt hy ha
  unfold N B Q at *
  omega

theorem canonical (x y a b l h : Nat)
    (hx : x < 2^65) (hy : y < 2^65) (ha : a < Q) (hb : b < Q)
    (hl : l < Q) (hh : h < Q) (c0 : (l+B*h) % Q = b) (c1 : (B*l) % Q = a) :
    hi (x+B*y) (a+B*b) = full (x+B*y) (l+B*h) := by
  unfold hi full
  rw [product x y a b hx hy ha hb, product x y l h hx hy hl hh]
  have small : x*a < B := by
    have := Nat.mul_lt_mul_of_lt_of_lt hx ha
    unfold B Q at *
    omega
  rw [Nat.add_mul_div_left _ _ (by decide : B > 0), Nat.div_eq_of_lt small, Nat.zero_add]
  have rep : x*l+B*(x*h+y*l) = x*(l+B*h)+y*(B*l) := by
    simp only [Nat.left_distrib]
    ac_rfl
  rw [rep, ← c0, ← c1]
  rw [Nat.add_mod, Nat.mul_mod_mod, Nat.mul_mod_mod, ← Nat.add_mod]

def p1 : Nat := 0xb292a000000000000000000000000006fc8f3

-- At +1 and -1 the old high half gives two values adding to B-1 modulo q.
theorem oldPair : (hi 1 p1 + hi (N-1) p1) % Q = 7838416 := by decide

theorem replacementPair (k : Nat) (positive : 0 < k) (bounded : k < N) :
    (full 1 k + full (N-1) k) % Q = 5242899 := by
  have neg : (N-1)*k % N = N-k := by
    have repr : (N-1)*k = N-k + N*(k-1) := by
      rw [Nat.sub_mul, Nat.mul_sub, Nat.one_mul, Nat.mul_one]
      unfold N B at *
      omega
    rw [repr, Nat.add_mul_mod_self_left]
    apply Nat.mod_eq_of_lt
    omega
  unfold full
  rw [Nat.one_mul, Nat.mod_eq_of_lt bounded, neg, ← Nat.add_mod, Nat.add_sub_of_le (Nat.le_of_lt bounded)]
  decide

theorem impossible (k : Nat) (bounded : k < N) :
    ¬ (hi 1 p1 = full 1 k ∧ hi (N-1) p1 = full (N-1) k) := by
  intro eq
  have h := oldPair
  rw [eq.1, eq.2] at h
  by_cases zero : k = 0
  · subst k
    exact (by decide : (full 1 0 + full (N-1) 0) % Q ≠ 7838416) h
  · rw [replacementPair k (Nat.pos_of_ne_zero zero) bounded] at h
    contradiction

#print axioms canonical
#print axioms impossible
end Compensation
