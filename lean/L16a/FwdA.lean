/- SPDX-License-Identifier: MIT -/
import L16a.Zdft

set_option autoImplicit false

/-!
# The intervals of the forward kernel (`fwd.body`), computed
-/

namespace L16a

/-- The Plantard fractions b of an element (`plant_word(w)[0]`). -/
def blOf (w : Elt) : Nat → Int := fun j => (plantB (w j) : Int)

/-- The twist element of input word v (minus rho^v, rho^v for v / 8 in NEG). -/
def twistEl (v : Nat) : Elt := if isNeg (v / 8) then rho v else sneg (rho v)
/-- The twiddle element of (k, b): Y^(k b), negated for b in NEG. -/
def twidEl (k b : Nat) : Elt := if isNeg b then sneg (rho (8 * k * b)) else rho (8 * k * b)

/-- The intervals of `lifted j K (c NP)`. -/
def liftA (j K c : Nat) (A : Abs) : Abs := if j = 0 then addA A (kA K) else if j = 1 then addA A (npA c) else A

/-- Input a of the transform of class b in pass 1. -/
def fwdA1 (b a : Nat) : Abs := liftA a K1 LIFT1 (prodA 0 A_IN (blOf (twistEl (8 * a + b))))

/-- Input b of the transform of index k in pass 2. -/
def fwdA2 (k b : Nat) : Abs := liftA b K2 LIFT1 (prodA 0 (q - 1) (blOf (twidEl k b)))

def windowB (A : Abs) : Bool :=
  (List.range 4).all fun t => decide (0 ≤ A.lo t + (A.dlo t - 2 ^ 23 + 1) * (q : Int)) && decide (A.hi t + A.dhi t * (q : Int) < (B : Int))

def rotB (A : Abs) : Bool :=
  A.rot && decide (0 ≤ A.ilo) && decide (A.ihi * (NP : Int) < (W256 : Int)) &&
    (List.range 4).all fun t => decide (-(2 ^ 40) ≤ A.llo t) && decide (A.lhi t ≤ 2 ^ 40)

def zdftB (A : Nat → Abs) : Bool :=
  rotB (addA (A 2) (A 6)) && rotB (addA (A 3) (A 7)) &&
  rotB (addA (addA (A 1) (A 5)) (rotA (addA (A 3) (A 7)) 2)) &&
  rotB (subA (addA (A 1) (A 5)) (rotA (addA (A 3) (A 7)) 2)) &&
  rotB (subA (subA (A 1) (A 5)) (subA (A 3) (A 7)))

/-- All the checks of one transform: the rotations and the windows of the eight outputs. -/
def transB (inv : Bool) (A : Nat → Abs) : Bool :=
  zdftB A && (List.range 8).all fun k => windowB (zdft8A inv A k)

theorem rotB_ok (A : Abs) (h : rotB A = true) : RotOK A := by
  unfold rotB at h
  simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range] at h
  obtain ⟨⟨⟨h1, h2⟩, h3⟩, h4⟩ := h
  exact ⟨h1, h2, h3, fun t ht => h4 t ht⟩

theorem windowB_ok (A : Abs) (h : windowB A = true) : Window A := by
  unfold windowB at h
  simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range] at h
  exact fun t ht => h t ht

theorem transB_ok (inv : Bool) (A : Nat → Abs) (h : transB inv A = true) :
    Zdft8OK A ∧ ∀ k, k < 8 → Window (zdft8A inv A k) := by
  unfold transB zdftB at h
  simp only [Bool.and_eq_true, List.all_eq_true, List.mem_range] at h
  obtain ⟨⟨⟨⟨⟨h1, h2⟩, h3⟩, h4⟩, h5⟩, h6⟩ := h
  exact ⟨⟨rotB_ok _ h1, rotB_ok _ h2, rotB_ok _ h3, rotB_ok _ h4, rotB_ok _ h5⟩, fun k hk => windowB_ok _ (h6 k hk)⟩

/-- **The checks of `fwd.body` hold** (pass 1: the eight classes; pass 2: the eight indices). -/
theorem fwd1_ok : ∀ b, b < 8 → transB false (fwdA1 b) = true := by decide +kernel
theorem fwd2_ok : ∀ k, k < 8 → transB false (fwdA2 k) = true := by decide +kernel

end L16a
