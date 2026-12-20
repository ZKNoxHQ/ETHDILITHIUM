-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Std

/-! Local bounds for two-term fixed-point recovery in gen_matrix65.py.
    The input to a lane is the sum of two lifted products and an incoming
    carry. This file reasons about the recovery step. It does not model
    the bytecode scheduler, the final octet or the full verifier. -/
namespace MLDSA87.Inverse

-- For t = ceil(2^64 * root / q) + 2048, the scaled error
-- q*t - 2^64*root lies between 2048*q and 2049*q.
theorem multiplier (root : Nat) :
    let t := (18446744073709551616 * root + 8380416) / 8380417 + 2048
    18446744073709551616 * root + 2048 * 8380417 ≤ 8380417 * t ∧
    8380417 * t < 18446744073709551616 * root + 2049 * 8380417 := by
  dsimp
  omega

-- x and y are nonnegative lifted differences. Their sum lies in
-- (q,24q). Multiplying each bound by its own operand and adding
-- gives the two hypotheses below on the untruncated sum of products.
theorem recovery (total raw target carry : Nat)
    (lo : 8380417 < total) (hi : total < 24 * 8380417)
    (carryBound : carry ≤ 24 * 8380417)
    (lower : 18446744073709551616 * target + 2048 * 8380417 * total ≤ 8380417 * raw)
    (upper : 8380417 * raw ≤ 18446744073709551616 * target + 2049 * 8380417 * total) :
    let lane := (raw + carry) % 18446744073709551616
    let masked := lane / 4294967296 * 4294967296
    (8380417 * masked) / 18446744073709551616 = target % 8380417 := by
  dsimp
  have blocks : (raw + carry) / 18446744073709551616 = target / 8380417 := by
    omega
  omega

def factor (r : Nat) := (18446744073709551616 * r + 8380416) / 8380417 + 2048

theorem weighted (x r : Nat) :
    18446744073709551616 * (r*x) + 2048 * 8380417 * x ≤ 8380417 * (factor r * x) ∧
    8380417 * (factor r * x) ≤ 18446744073709551616 * (r*x) + 2049 * 8380417 * x := by
  obtain ⟨hl,hu⟩ := multiplier r
  constructor
  · simpa only [factor, Nat.add_mul, Nat.mul_assoc] using Nat.mul_le_mul_right x hl
  · simpa only [factor, Nat.add_mul, Nat.mul_assoc] using Nat.mul_le_mul_right x (Nat.le_of_lt hu)

/-- Each of the two products uses the same fixed-point encoding.
    Carries are bounded inductively from initial carry zero. -/
theorem fusedPair (x y a b carry : Nat)
    (lo : 8380417 < x + y) (hi : x + y < 24 * 8380417)
    (carryBound : carry ≤ 24 * 8380417) :
    let lane := (factor a * x + factor b * y + carry) % 18446744073709551616
    let masked := lane / 4294967296 * 4294967296
    (8380417 * masked) / 18446744073709551616 = (a*x + b*y) % 8380417 := by
  obtain ⟨ha, ha'⟩ := weighted x a
  obtain ⟨hb, hb'⟩ := weighted y b
  apply recovery (x+y) _ _ _ lo hi carryBound <;> omega

theorem carryStep (x y a b carry : Nat)
    (ha : a < 8380417) (hb : b < 8380417)
    (hi : x + y < 24 * 8380417) (hc : carry ≤ 24 * 8380417) :
    (factor a*x + factor b*y + carry) / 18446744073709551616 ≤ 24 * 8380417 := by
  have fa : factor a ≤ 18446744073709551616 := by
    unfold factor
    omega
  have fb : factor b ≤ 18446744073709551616 := by
    unfold factor
    omega
  have qa := Nat.mul_le_mul_right x fa
  have qb := Nat.mul_le_mul_right y fb
  omega

/-- The dot stage reduces even unrestricted input words modulo q.
    For the six (44/65) or seven (87) fused blocks, these are the
    three pairs entering fusedPair. The strict lower bounds exclude
    a borrow across packed lanes in each input subtraction. -/
theorem storedPairs (q x₀ y₀ x₁ y₁ x₂ y₂ x₃ y₃ : Nat)
    (h₀ : x₀ < q) (k₀ : y₀ < q) (h₁ : x₁ < q) (k₁ : y₁ < q)
    (h₂ : x₂ < q) (k₂ : y₂ < q) (h₃ : x₃ < q) (k₃ : y₃ < q) :
    let l₀ := 12*q + x₀
    let l₁ := 2*q + x₁
    let l₂ := 6*q + x₂
    let l₃ := 2*q + x₃
    let d₀ := l₀ - y₀
    let d₁ := l₁ - y₁
    let d₂ := l₂ - y₂
    let d₃ := l₃ - y₃
    let a := l₀ + y₀ - (l₁ + y₁)
    let b := l₂ + y₂ - (l₃ + y₃)
    (q < d₀ ∧ q < d₁ ∧ d₀ + d₁ < 24*q) ∧
    (q < d₂ ∧ q < d₃ ∧ d₂ + d₃ < 24*q) ∧
    (q < a ∧ q < b ∧ a+b < 24*q) := by
  dsimp
  omega

/-- After two separate products in the live block 1 of levels 44/65,
    a 6q and a 2q lift give the same total 8q as a fused block.
    Keeping their difference above q is also necessary. -/
theorem liveDifference (q a b c d : Nat)
    (ha : a < q) (hb : b < q) (hc : c < q) (hd : d < q) :
    let left := a + 6*q + b
    let right := c + 2*q + d
    left + right = 8*q + (a+b+c+d) ∧ q < left - right ∧ left - right < 6*q := by
  dsimp
  omega

#print axioms storedPairs
#print axioms liveDifference
#print axioms weighted
#print axioms fusedPair
#print axioms carryStep
#print axioms multiplier
#print axioms recovery
end MLDSA87.Inverse
