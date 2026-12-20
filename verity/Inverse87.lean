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
    For the six fused blocks of levels 44 and 65, these are the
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

private abbrev q87 : Int := 8380417
private abbrev b87 : Int := 18446744073709551616
private def weight87 (r : Int) := (b87*r + q87 - 1) / q87 + 2048

private theorem product87 (r z : Int) (hz : 0 ≤ z) :
    b87*(r*z)+2048*q87*z ≤ q87*(weight87 r*z) ∧
    q87*(weight87 r*z) ≤ b87*(r*z)+2049*q87*z := by
  have ha : b87*r + 2048*q87 ≤ q87 * weight87 r := by
    unfold weight87 b87 q87
    omega
  have hb : q87 * weight87 r ≤ b87*r + 2049*q87 := by
    unfold weight87 b87 q87
    omega
  constructor
  · simpa only [Int.add_mul, Int.mul_assoc] using Int.mul_le_mul_of_nonneg_right ha hz
  · simpa only [Int.add_mul, Int.mul_assoc] using Int.mul_le_mul_of_nonneg_right hb hz

/-- In a signed pair x stays positive while y may be negative.
    Propagating the signed carry between lanes models subtraction
    and multiplication in the 256-bit ring. -/
theorem signedPair (x y r s carry : Int)
    (hx : 5*q87 < x ∧ x < 98*q87) (hy : -q87 < y ∧ y < 8*q87)
    (hc : -q87 ≤ carry ∧ carry ≤ 106*q87) :
    let raw := weight87 r*x + weight87 s*y + carry
    let lane := raw % b87
    let masked := lane / 4294967296 * 4294967296
    (q87*masked) / b87 = (r*x+s*y) % q87 := by
  dsimp only [q87, b87] at *
  have ha := product87 r x (by omega)
  have hb := product87 s (y+8380417) (by omega)
  have hd := product87 s 8380417 (by omega)
  simp only [Int.mul_add, q87, b87] at ha hb hd
  have block : (weight87 r*x + weight87 s*y + carry) / 18446744073709551616 =
      (r*x+s*y) / 8380417 := by omega
  omega

theorem signedCarry (x y r s carry : Int)
    (hx : 5*q87 < x ∧ x < 98*q87) (hy : -q87 < y ∧ y < 8*q87)
    (hr : 0 ≤ r ∧ r < q87) (hs : 0 ≤ s ∧ s < q87)
    (hc : -q87 ≤ carry ∧ carry ≤ 106*q87) :
    let cOut := (weight87 r*x + weight87 s*y + carry) / b87
    (-q87) ≤ cOut ∧ cOut ≤ 106*q87 := by
  dsimp only [q87, b87] at *
  have ha : 0 ≤ weight87 r ∧ weight87 r ≤ b87 := by unfold weight87 b87 q87; omega
  have hb : 0 ≤ weight87 s ∧ weight87 s ≤ b87 := by unfold weight87 b87 q87; omega
  have ax := Int.mul_nonneg ha.1 (show 0 ≤ x by omega)
  have bx := Int.mul_le_mul_of_nonneg_right ha.2 (show 0 ≤ x by omega)
  have ay := Int.mul_le_mul_of_nonneg_left (show 1-8380417 ≤ y by omega) hb.1
  have by' := Int.mul_le_mul_of_nonneg_left (show y ≤ 8*8380417 by omega) hb.1
  unfold b87 at ha hb bx
  omega
/-- Bounds for the three weighted pairs in every ML-DSA-87 block.
    V16 used the extra 80q on block zero. V17 takes extra = 0 throughout. -/
theorem signedInputs (extra : Int) (he : extra = 0 ∨ extra = 80*q87) (x₀ y₀ x₁ y₁ x₂ y₂ x₃ y₃ : Int)
    (h₀ : 0 ≤ x₀ ∧ x₀ < q87) (k₀ : 0 ≤ y₀ ∧ y₀ < q87)
    (h₁ : 0 ≤ x₁ ∧ x₁ < q87) (k₁ : 0 ≤ y₁ ∧ y₁ < q87)
    (h₂ : 0 ≤ x₂ ∧ x₂ < q87) (k₂ : 0 ≤ y₂ ∧ y₂ < q87)
    (h₃ : 0 ≤ x₃ ∧ x₃ < q87) (k₃ : 0 ≤ y₃ ∧ y₃ < q87) :
    let a := 16*q87 + extra + x₀
    let b := 6*q87 + x₂
    let valid := fun x y => (5*q87 < x ∧ x < 98*q87) ∧ (-q87 < y ∧ y < 8*q87)
    valid (a-y₀) (x₁-y₁) ∧ valid (b-y₂) (x₃-y₃) ∧
    valid (a+y₀-(x₁+y₁)) (b+y₂-(x₃+y₃)) ∧
    a+x₁+b+x₃ = 22*q87 + extra + x₀+x₁+x₂+x₃ := by
  dsimp only [q87] at *
  omega

#print axioms signedInputs

#print axioms signedPair
#print axioms signedCarry

/-- Terminal dot products have one term of width 64q (sum), two of
    width 16q or four of width 8q. A signed term with absolute value
    at most w, scaled by a rounded twiddle, contributes at most w*q
    units of scaled rounding error and w*(B-1) to the raw product. -/
theorem terminalTerm (w x k r : Int)
    (hx : -w ≤ x ∧ x ≤ w)
    (hk : 0 ≤ k ∧ k < b87)
    (hr : -q87 ≤ q87*k - b87*r ∧ q87*k - b87*r ≤ q87) :
    -(w*(b87-1)) ≤ x*k ∧ x*k ≤ w*(b87-1) ∧
    -(w*q87) ≤ x*(q87*k - b87*r) ∧ x*(q87*k - b87*r) ≤ w*q87 := by
  have hw : 0 ≤ w := by omega
  have hl := Int.mul_le_mul_of_nonneg_right hx.1 hk.1
  have hu := Int.mul_le_mul_of_nonneg_right hx.2 hk.1
  have hm := Int.mul_le_mul_of_nonneg_left (show k ≤ b87-1 by omega) hw
  rw [Int.neg_mul] at hl
  constructor
  · omega
  refine ⟨by omega, ?_⟩
  by_cases h : 0 ≤ x
  · have l := Int.mul_le_mul_of_nonneg_left hr.1 h
    have u := Int.mul_le_mul_of_nonneg_left hr.2 h
    rw [Int.mul_neg] at l
    dsimp only [q87] at *
    omega
  · have h' : 0 ≤ -x := by omega
    have l := Int.mul_le_mul_of_nonneg_left hr.1 h'
    have u := Int.mul_le_mul_of_nonneg_left hr.2 h'
    rw [Int.mul_neg, Int.neg_mul, Int.neg_mul] at l
    rw [Int.neg_mul, Int.neg_mul] at u
    dsimp only [q87] at *
    omega

/-- The first lane starts at carry zero. The same signed interval
    propagates through all four lanes. Modulo B, the lane is at most
    128q+1 phase units away from the floor for the target residue.
    In particular, terminal recovery does not require the 80q lift. -/
theorem terminalCarry (raw target carry : Int)
    (hx : -(64*q87*(b87-1)) ≤ raw ∧ raw ≤ 64*q87*(b87-1))
    (hr : -(64*q87*q87) ≤ q87*raw - b87*target ∧ q87*raw - b87*target ≤ 64*q87*q87)
    (hc : -(64*q87) ≤ carry ∧ carry ≤ 64*q87) :
    let x := raw + carry
    let delta := x - b87*(target / q87) - (b87*(target % q87)) / q87
    (-(64*q87) ≤ x / b87 ∧ x / b87 ≤ 64*q87 ∧
    -(128*q87) ≤ delta ∧ delta ≤ 128*q87+1) := by
  dsimp only [q87, b87] at *
  omega

#print axioms terminalTerm
#print axioms terminalCarry
end MLDSA87.Inverse
