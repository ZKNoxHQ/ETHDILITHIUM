/- SPDX-License-Identifier: MIT -/
import L16a.Field

set_option autoImplicit false

/-!
# The ring S = Z_q[Z]/(Z^4 + 1) and its four values

`sval · k` is a ring homomorphism S → Z_q (Z ↦ EPS k), and an element is determined by its four
values (`ext_sval`): `fromValues` and `sval` are inverse (the tables VINV).
-/

namespace L16a

open Fin.IntCast Fin.NatCast

theorem cast_toNat_emod (x : Int) : ((((x % (8380417 : Int)).toNat : Nat)) : F) = (x : F) := by grind

theorem cast_mod (a : Nat) : (((a % q : Nat)) : F) = (a : F) := natCast_modF a

theorem eps4 : ∀ k, k < 4 → ((EPS k : Nat) : F) ^ 4 = -1 := by decide

theorem smulI_eq (a b : Elt) :
    smulI a b 0 = a 0 * b 0 - a 1 * b 3 - a 2 * b 2 - a 3 * b 1 ∧
    smulI a b 1 = a 0 * b 1 + a 1 * b 0 - a 2 * b 3 - a 3 * b 2 ∧
    smulI a b 2 = a 0 * b 2 + a 1 * b 1 + a 2 * b 0 - a 3 * b 3 ∧
    smulI a b 3 = a 0 * b 3 + a 1 * b 2 + a 2 * b 1 + a 3 * b 0 := by
  refine ⟨?_, ?_, ?_, ?_⟩ <;> simp [smulI, List.range_succ] <;> omega

/-- Lanes of a product, in Z_q. -/
theorem smul_F (a b : Elt) :
    ((smul a b 0 : Nat) : F) = (a 0 : F) * (b 0 : F) - (a 1 : F) * (b 3 : F) - (a 2 : F) * (b 2 : F) - (a 3 : F) * (b 1 : F) ∧
    ((smul a b 1 : Nat) : F) = (a 0 : F) * (b 1 : F) + (a 1 : F) * (b 0 : F) - (a 2 : F) * (b 3 : F) - (a 3 : F) * (b 2 : F) ∧
    ((smul a b 2 : Nat) : F) = (a 0 : F) * (b 2 : F) + (a 1 : F) * (b 1 : F) + (a 2 : F) * (b 0 : F) - (a 3 : F) * (b 3 : F) ∧
    ((smul a b 3 : Nat) : F) = (a 0 : F) * (b 3 : F) + (a 1 : F) * (b 2 : F) + (a 2 : F) * (b 1 : F) + (a 3 : F) * (b 0 : F) := by
  obtain ⟨h0, h1, h2, h3⟩ := smulI_eq a b
  simp only [smul, q]
  rw [show ((8380417 : Nat) : Int) = 8380417 from rfl, cast_toNat_emod, cast_toNat_emod, cast_toNat_emod,
    cast_toNat_emod, h0, h1, h2, h3]
  refine ⟨?_, ?_, ?_, ?_⟩ <;> simp only [intCast_subF, intCast_addF, intCast_mulF, intCast_natCast]

theorem sval_F (a : Elt) (k : Nat) :
    ((sval a k : Nat) : F) = (a 0 : F) + (a 1 : F) * (EPS k : F) + (a 2 : F) * (EPS k : F) ^ 2 + (a 3 : F) * (EPS k : F) ^ 3 := by
  unfold sval; rw [cast_mod]; simp only [natCast_addF, natCast_mulF, natCast_powF]

theorem ring4 (a0 a1 a2 a3 b0 b1 b2 b3 x : F) (e : x ^ 4 = -1) :
    (a0 * b0 - a1 * b3 - a2 * b2 - a3 * b1) + (a0 * b1 + a1 * b0 - a2 * b3 - a3 * b2) * x +
      (a0 * b2 + a1 * b1 + a2 * b0 - a3 * b3) * x ^ 2 + (a0 * b3 + a1 * b2 + a2 * b1 + a3 * b0) * x ^ 3 =
    (a0 + a1 * x + a2 * x ^ 2 + a3 * x ^ 3) * (b0 + b1 * x + b2 * x ^ 2 + b3 * x ^ 3) := by
  have ex : (a0 + a1 * x + a2 * x ^ 2 + a3 * x ^ 3) * (b0 + b1 * x + b2 * x ^ 2 + b3 * x ^ 3) =
      a0 * b0 + (a0 * b1 + a1 * b0) * x + (a0 * b2 + a1 * b1 + a2 * b0) * x ^ 2 +
      (a0 * b3 + a1 * b2 + a2 * b1 + a3 * b0) * x ^ 3 + (a1 * b3 + a2 * b2 + a3 * b1) * x ^ 4 +
      (a2 * b3 + a3 * b2) * (x ^ 4 * x) + a3 * b3 * (x ^ 4 * x ^ 2) := by grind
  rw [ex, e]; grind

/-- **The values are multiplicative.** -/
theorem sval_smul (a b : Elt) (k : Nat) (hk : k < 4) :
    ((sval (smul a b) k : Nat) : F) = ((sval a k : Nat) : F) * ((sval b k : Nat) : F) := by
  have e := eps4 k hk
  obtain ⟨h0, h1, h2, h3⟩ := smul_F a b
  rw [sval_F, sval_F, sval_F, h0, h1, h2, h3]
  exact ring4 _ _ _ _ _ _ _ _ _ e

theorem sval_sadd (a b : Elt) (k : Nat) :
    ((sval (fun u => (a u + b u) % q) k : Nat) : F) = ((sval a k : Nat) : F) + ((sval b k : Nat) : F) := by
  rw [sval_F, sval_F, sval_F]; simp only [cast_mod, natCast_addF]; grind

theorem sval_sscale (a : Elt) (w k : Nat) :
    ((sval (sscale a w) k : Nat) : F) = ((sval a k : Nat) : F) * (w : F) := by
  rw [sval_F, sval_F]; simp only [sscale, cast_mod, natCast_mulF]; grind

theorem sval_sneg (a : Elt) (k : Nat) :
    ((sval (sneg a) k : Nat) : F) = -((sval a k : Nat) : F) := by
  rw [sval_F, sval_F]; simp only [sneg, cast_mod, natCast_mulF]
  have : ((q - 1 : Nat) : F) = -1 := by decide
  rw [this]; grind

theorem sval_ssum (n : Nat) (f : Nat → Elt) (k : Nat) :
    ((sval (ssum n f) k : Nat) : F) = sumF n (fun i => ((sval (f i) k : Nat) : F)) := by
  induction n with
  | zero => rw [sval_F]; simp only [ssum, sumN, cast_mod]; simp only [sumF_zero]; grind
  | succ n ih =>
    rw [sumF_succ, ← ih, sval_F, sval_F, sval_F]
    simp only [ssum, sumN, cast_mod, natCast_addF]; grind

/-- VAND · VINV = I. -/
theorem vinv_vand : ∀ k, k < 4 → ∀ j, j < 4 →
    ((VINV j 0 : Nat) : F) + (VINV j 1 : F) * (EPS k : F) + (VINV j 2 : F) * (EPS k : F) ^ 2 +
      (VINV j 3 : F) * (EPS k : F) ^ 3 = if k = j then 1 else 0 := by decide

/-- VINV · VAND = I. -/
theorem vand_vinv : ∀ u, u < 4 → ∀ w, w < 4 →
    ((VINV 0 u : Nat) : F) * (EPS 0 : F) ^ w + (VINV 1 u : F) * (EPS 1 : F) ^ w + (VINV 2 u : F) * (EPS 2 : F) ^ w +
      (VINV 3 u : F) * (EPS 3 : F) ^ w = if u = w then 1 else 0 := by decide

theorem fromValues_F (v : Nat → Nat) (u : Nat) :
    ((fromValues v u : Nat) : F) = (v 0 : F) * (VINV 0 u : F) + (v 1 : F) * (VINV 1 u : F) +
      (v 2 : F) * (VINV 2 u : F) + (v 3 : F) * (VINV 3 u : F) := by
  unfold fromValues; rw [cast_mod]; simp only [natCast_addF, natCast_mulF]

theorem lincomb (v0 v1 v2 v3 V00 V01 V02 V03 V10 V11 V12 V13 V20 V21 V22 V23 V30 V31 V32 V33 x : F) :
    (v0 * V00 + v1 * V10 + v2 * V20 + v3 * V30) + (v0 * V01 + v1 * V11 + v2 * V21 + v3 * V31) * x +
      (v0 * V02 + v1 * V12 + v2 * V22 + v3 * V32) * x ^ 2 + (v0 * V03 + v1 * V13 + v2 * V23 + v3 * V33) * x ^ 3 =
    v0 * (V00 + V01 * x + V02 * x ^ 2 + V03 * x ^ 3) + v1 * (V10 + V11 * x + V12 * x ^ 2 + V13 * x ^ 3) +
      v2 * (V20 + V21 * x + V22 * x ^ 2 + V23 * x ^ 3) + v3 * (V30 + V31 * x + V32 * x ^ 2 + V33 * x ^ 3) := by
  grind

theorem lincomb2 (a0 a1 a2 a3 V0 V1 V2 V3 x0 x1 x2 x3 : F) :
    (a0 + a1 * x0 + a2 * x0 ^ 2 + a3 * x0 ^ 3) * V0 + (a0 + a1 * x1 + a2 * x1 ^ 2 + a3 * x1 ^ 3) * V1 +
      (a0 + a1 * x2 + a2 * x2 ^ 2 + a3 * x2 ^ 3) * V2 + (a0 + a1 * x3 + a2 * x3 ^ 2 + a3 * x3 ^ 3) * V3 =
    a0 * (V0 + V1 + V2 + V3) + a1 * (V0 * x0 + V1 * x1 + V2 * x2 + V3 * x3) +
      a2 * (V0 * x0 ^ 2 + V1 * x1 ^ 2 + V2 * x2 ^ 2 + V3 * x3 ^ 2) + a3 * (V0 * x0 ^ 3 + V1 * x1 ^ 3 + V2 * x2 ^ 3 + V3 * x3 ^ 3) := by
  grind

/-- The values of `fromValues v` are the v k. -/
theorem sval_fromValues (v : Nat → Nat) (k : Nat) (hk : k < 4) :
    ((sval (fromValues v) k : Nat) : F) = (v k : F) := by
  rw [sval_F, fromValues_F, fromValues_F, fromValues_F, fromValues_F, lincomb,
    vinv_vand k hk 0 (by omega), vinv_vand k hk 1 (by omega), vinv_vand k hk 2 (by omega), vinv_vand k hk 3 (by omega)]
  have : k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 := by omega
  rcases this with rfl | rfl | rfl | rfl <;> simp only [if_true, if_false, show (0:Nat) ≠ 1 by decide,
    show (0:Nat) ≠ 2 by decide, show (0:Nat) ≠ 3 by decide, show (1:Nat) ≠ 0 by decide, show (1:Nat) ≠ 2 by decide,
    show (1:Nat) ≠ 3 by decide, show (2:Nat) ≠ 0 by decide, show (2:Nat) ≠ 1 by decide, show (2:Nat) ≠ 3 by decide,
    show (3:Nat) ≠ 0 by decide, show (3:Nat) ≠ 1 by decide, show (3:Nat) ≠ 2 by decide] <;> grind

/-- An element is `fromValues` of its values. -/
theorem fromValues_sval (a : Elt) (u : Nat) (hu : u < 4) :
    ((fromValues (sval a) u : Nat) : F) = (a u : F) := by
  rw [fromValues_F, sval_F, sval_F, sval_F, sval_F, lincomb2]
  have h0 := vand_vinv u hu 0 (by omega)
  have h1 := vand_vinv u hu 1 (by omega)
  have h2 := vand_vinv u hu 2 (by omega)
  have h3 := vand_vinv u hu 3 (by omega)
  simp only [Lean.Grind.Semiring.pow_zero, Lean.Grind.Semiring.pow_one, Lean.Grind.Semiring.mul_one] at h0 h1
  rw [show ((VINV 0 u : Nat) : F) + (VINV 1 u : F) + (VINV 2 u : F) + (VINV 3 u : F) = if u = 0 then 1 else 0 from h0,
    show ((VINV 0 u : Nat) : F) * (EPS 0 : F) + (VINV 1 u : F) * (EPS 1 : F) + (VINV 2 u : F) * (EPS 2 : F) +
      (VINV 3 u : F) * (EPS 3 : F) = if u = 1 then 1 else 0 from h1, h2, h3]
  have : u = 0 ∨ u = 1 ∨ u = 2 ∨ u = 3 := by omega
  rcases this with rfl | rfl | rfl | rfl <;> simp only [if_true, if_false, show (0:Nat) ≠ 1 by decide,
    show (0:Nat) ≠ 2 by decide, show (0:Nat) ≠ 3 by decide, show (1:Nat) ≠ 0 by decide, show (1:Nat) ≠ 2 by decide,
    show (1:Nat) ≠ 3 by decide, show (2:Nat) ≠ 0 by decide, show (2:Nat) ≠ 1 by decide, show (2:Nat) ≠ 3 by decide,
    show (3:Nat) ≠ 0 by decide, show (3:Nat) ≠ 1 by decide, show (3:Nat) ≠ 2 by decide] <;> grind

/-- **Two elements with the same four values have the same lanes** (lanes reduced). -/
theorem ext_sval (a b : Elt) (ha : ∀ u, u < 4 → a u < q) (hb : ∀ u, u < 4 → b u < q)
    (h : ∀ k, k < 4 → ((sval a k : Nat) : F) = ((sval b k : Nat) : F)) (u : Nat) (hu : u < 4) : a u = b u := by
  apply eq_of_natCast _ _ (ha u hu) (hb u hu)
  rw [← fromValues_sval a u hu, ← fromValues_sval b u hu, fromValues_F, fromValues_F,
    h 0 (by omega), h 1 (by omega), h 2 (by omega), h 3 (by omega)]

end L16a
