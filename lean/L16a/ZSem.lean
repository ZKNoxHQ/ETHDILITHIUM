/- SPDX-License-Identifier: MIT -/
import L16a.Zdft
import L16a.Forward

set_option autoImplicit false

/-!
# The S-values of the deferred sums: values at the points EPS k, and `zdft8` as a DFT in Z
-/

namespace L16a

open Fin.IntCast Fin.NatCast

/-- The value at Z = EPS k of an element given by integer lanes. -/
def svalZ (τ : Nat → Int) (k : Nat) : F :=
  (τ 0 : F) + (τ 1 : F) * (EPS k : F) + (τ 2 : F) * (EPS k : F) ^ 2 + (τ 3 : F) * (EPS k : F) ^ 3

theorem svalZ_add (σ τ : Nat → Int) (k : Nat) : svalZ (addZ σ τ) k = svalZ σ k + svalZ τ k := by
  unfold svalZ addZ; simp only [intCast_addF]; grind

theorem svalZ_sub (σ τ : Nat → Int) (k : Nat) : svalZ (subZ σ τ) k = svalZ σ k - svalZ τ k := by
  unfold svalZ subZ; simp only [intCast_subF]; grind

theorem neg_castF (a : Int) : ((-a : Int) : F) = -(a : F) := by grind

theorem svalZ_rot (σ : Nat → Int) (j k : Nat) (hj : 1 ≤ j ∧ j ≤ 3) (hk : k < 4) :
    svalZ (rotF σ j) k = (EPS k : F) ^ j * svalZ σ k := by
  have e := eps4 k hk
  unfold svalZ rotF
  generalize ((EPS k : Nat) : F) = x at e ⊢
  have : j = 1 ∨ j = 2 ∨ j = 3 := by omega
  rcases this with rfl | rfl | rfl <;> simp (config := {decide := true}) only [if_true, if_false, neg_castF] <;>
    simp only [Nat.sub_self, Nat.add_sub_cancel] <;> grind

theorem svalZ_smulZ (f g : Nat → Int) (k : Nat) (hk : k < 4) : svalZ (smulZ f g) k = svalZ f k * svalZ g k := by
  have e := eps4 k hk
  unfold svalZ smulZ posP negP
  simp only [intCast_subF, intCast_addF, intCast_mulF]
  generalize ((EPS k : Nat) : F) = x at e ⊢
  rw [← ring4 _ _ _ _ _ _ _ _ x e]; grind

theorem svalZ_nat (x : Elt) (k : Nat) : svalZ (fun i => (x i : Int)) k = ((sval x k : Nat) : F) := by
  unfold svalZ; rw [sval_F]; simp only [intCast_natCast]

theorem sval_red (τ : Nat → Int) (k : Nat) : ((sval (red τ) k : Nat) : F) = svalZ τ k := by
  rw [sval_F]; unfold svalZ red
  simp only [show (q : Int) = 8380417 from rfl, cast_toNat_emod]

theorem red_lt (τ : Nat → Int) (u : Nat) : red τ u < q := by
  unfold red q
  have h1 := Int.emod_nonneg (τ u) (show (8380417 : Int) ≠ 0 by decide)
  have h2 := Int.emod_lt_of_pos (τ u) (show (0 : Int) < 8380417 by decide)
  rw [show ((8380417 : Nat) : Int) = 8380417 from rfl]
  omega

/-- The sign of input j of a transform (inputs 5, 6, 7 hold minus their value). -/
def sgn (j : Nat) : F := if j < 5 then 1 else -1

theorem eps8 (k : Nat) (hk : k < 4) : ((EPS k : Nat) : F) ^ 8 = 1 := by
  have e := eps4 k hk; rw [show (8 : Nat) = 4 + 4 from rfl, pow_addF, e]; decide

/-- **`zdft8` is a DFT of length 8 in Z**: output k is Σ_j ±x_j Z^(j o), o = k (inverse: (8 - k) % 8). -/
theorem svalZ_zdft8 (inv : Bool) (σ : Nat → Nat → Int) (k k' : Nat) (hk : outIdx inv k < 8) (hk' : k' < 4) :
    svalZ (zdft8Z inv σ k) k' =
      sumF 8 (fun j => sgn j * ((EPS k' : Nat) : F) ^ (j * outIdx inv k % 8) * svalZ (σ j) k') := by
  have e := eps4 k' hk'
  have R1 : ∀ τ, svalZ (rotF τ 1) k' = ((EPS k' : Nat) : F) ^ 1 * svalZ τ k' := fun τ => svalZ_rot τ 1 k' (by omega) hk'
  have R2 : ∀ τ, svalZ (rotF τ 2) k' = ((EPS k' : Nat) : F) ^ 2 * svalZ τ k' := fun τ => svalZ_rot τ 2 k' (by omega) hk'
  have R3 : ∀ τ, svalZ (rotF τ 3) k' = ((EPS k' : Nat) : F) ^ 3 * svalZ τ k' := fun τ => svalZ_rot τ 3 k' (by omega) hk'
  unfold zdft8Z zdft8G
  generalize outIdx inv k = o at hk ⊢
  simp only [sumF, sgn]
  have ho : o = 0 ∨ o = 1 ∨ o = 2 ∨ o = 3 ∨ o = 4 ∨ o = 5 ∨ o = 6 ∨ o = 7 := by omega
  rcases ho with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
  · simp (config := {decide := true}) only [svalZ_add, svalZ_sub, R1, R2, R3, if_true, if_false]
    generalize svalZ (σ 0) k' = S0; generalize svalZ (σ 1) k' = S1; generalize svalZ (σ 2) k' = S2
    generalize svalZ (σ 3) k' = S3; generalize svalZ (σ 4) k' = S4; generalize svalZ (σ 5) k' = S5
    generalize svalZ (σ 6) k' = S6; generalize svalZ (σ 7) k' = S7
    generalize ((EPS k' : Nat) : F) = x at e ⊢
    grind

end L16a
