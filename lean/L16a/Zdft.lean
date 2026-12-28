/- SPDX-License-Identifier: MIT -/
import L16a.Rot

set_option autoImplicit false

/-!
# `zdft8` on deferred sums: no lane overflows, the S-values follow the butterflies

`zdft8A` computes the intervals of `fwd.zdft8` (Python `Sum` arithmetic on `Abs`), `zdft8Z` the S-values
(lane functions mod nothing: exact integers), with the same operations. If the five rotated sums satisfy
the conditions of `Sum.rot` (`zdft8OK`), every output of `zdft8` is a good deferred sum (`good_zdft8`).
-/

namespace L16a

def addZ (σ τ : Nat → Int) : Nat → Int := fun t => σ t + τ t
def subZ (σ τ : Nat → Int) : Nat → Int := fun t => σ t - τ t

/-- The output index of `pair` (inverse: (8 - k) % 8). -/
def outIdx (inv : Bool) (k : Nat) : Nat := if inv then (8 - k) % 8 else k

/-- The butterflies of `zdft8` over any carrier (`add`, `sub`, `rot`). -/
def zdft8G {α : Type} (add sub : α → α → α) (rot : α → Nat → α) (inv : Bool) (x : Nat → α) (k : Nat) : α :=
  let m0 := sub (x 0) (x 4)
  let p0 := add (x 0) (x 4)
  let r2 := rot (add (x 2) (x 6)) 2
  let a2 := add m0 r2
  let a3 := sub m0 r2
  let p2 := sub (x 2) (x 6)
  let a0 := add p0 p2
  let a1 := sub p0 p2
  let p1 := sub (x 1) (x 5)
  let m1 := add (x 1) (x 5)
  let r3 := rot (add (x 3) (x 7)) 2
  let s2 := rot (add m1 r3) 1
  let b3 := sub m1 r3
  let s3 := rot b3 3
  let p3 := sub (x 3) (x 7)
  let b0 := add p1 p3
  let b1 := sub p1 p3
  let s1 := rot b1 2
  match outIdx inv k with
  | 0 => add a0 b0
  | 4 => sub a0 b0
  | 1 => add a2 s2
  | 5 => sub a2 s2
  | 2 => add a1 s1
  | 6 => sub a1 s1
  | 3 => add a3 s3
  | _ => sub a3 s3

theorem zdft8_eq (inv : Bool) (x : Nat → Nat) (k : Nat) :
    zdft8 inv x k = zdft8G add256 sub256 (fun w j => mulmod w (Zr j)) inv x k := rfl

def zdft8A (inv : Bool) (A : Nat → Abs) (k : Nat) : Abs := zdft8G addA subA rotA inv A k
def zdft8Z (inv : Bool) (σ : Nat → Nat → Int) (k : Nat) : Nat → Int := zdft8G addZ subZ rotF inv σ k

/-- The conditions of `Sum.rot` (nonnegative integer below 2^256, lanes within 2^40 units). -/
def RotOK (A : Abs) : Prop :=
  A.rot = true ∧ 0 ≤ A.ilo ∧ A.ihi * (NP : Int) < (W256 : Int) ∧ ∀ t, t < 4 → -(2 ^ 40) ≤ A.llo t ∧ A.lhi t ≤ 2 ^ 40

/-- The five rotated sums of `zdft8` satisfy the conditions of `Sum.rot`. -/
def Zdft8OK (A : Nat → Abs) : Prop :=
  RotOK (addA (A 2) (A 6)) ∧ RotOK (addA (A 3) (A 7)) ∧
  RotOK (addA (addA (A 1) (A 5)) (rotA (addA (A 3) (A 7)) 2)) ∧
  RotOK (subA (addA (A 1) (A 5)) (rotA (addA (A 3) (A 7)) 2)) ∧
  RotOK (subA (subA (A 1) (A 5)) (subA (A 3) (A 7)))

theorem good_rotOK (A : Abs) (W : Nat) (σ : Nat → Int) (j : Nat) (hj : 1 ≤ j ∧ j ≤ 3) (hG : Good A W σ) (h : RotOK A) :
    Good (rotA A j) (mulmod W (Zr j)) (rotF σ j) := good_rot A W σ j hj hG h.1 h.2.1 h.2.2.1 h.2.2.2

/-- The butterflies preserve any relation closed under the three operations. -/
theorem zdft8G_rel {α β γ : Type} (R : α → β → γ → Prop) (OK : α → Prop)
    (addα subα : α → α → α) (rotα : α → Nat → α) (addβ subβ : β → β → β) (rotβ : β → Nat → β)
    (addγ subγ : γ → γ → γ) (rotγ : γ → Nat → γ)
    (hadd : ∀ a b c a' b' c', R a b c → R a' b' c' → R (addα a a') (addβ b b') (addγ c c'))
    (hsub : ∀ a b c a' b' c', R a b c → R a' b' c' → R (subα a a') (subβ b b') (subγ c c'))
    (hrot : ∀ a b c j, 1 ≤ j ∧ j ≤ 3 → R a b c → OK a → R (rotα a j) (rotβ b j) (rotγ c j))
    (inv : Bool) (A : Nat → α) (x : Nat → β) (σ : Nat → γ) (hG : ∀ j, j < 8 → R (A j) (x j) (σ j))
    (o26 : OK (addα (A 2) (A 6))) (o37 : OK (addα (A 3) (A 7)))
    (os2 : OK (addα (addα (A 1) (A 5)) (rotα (addα (A 3) (A 7)) 2)))
    (os3 : OK (subα (addα (A 1) (A 5)) (rotα (addα (A 3) (A 7)) 2)))
    (os1 : OK (subα (subα (A 1) (A 5)) (subα (A 3) (A 7)))) (k : Nat) :
    R (zdft8G addα subα rotα inv A k) (zdft8G addβ subβ rotβ inv x k) (zdft8G addγ subγ rotγ inv σ k) := by
  have g := fun j (h : j < 8) => hG j h
  have m0 := hsub _ _ _ _ _ _ (g 0 (by omega)) (g 4 (by omega))
  have p0 := hadd _ _ _ _ _ _ (g 0 (by omega)) (g 4 (by omega))
  have r2 := hrot _ _ _ 2 (by omega) (hadd _ _ _ _ _ _ (g 2 (by omega)) (g 6 (by omega))) o26
  have a2 := hadd _ _ _ _ _ _ m0 r2
  have a3 := hsub _ _ _ _ _ _ m0 r2
  have p2 := hsub _ _ _ _ _ _ (g 2 (by omega)) (g 6 (by omega))
  have a0 := hadd _ _ _ _ _ _ p0 p2
  have a1 := hsub _ _ _ _ _ _ p0 p2
  have p1 := hsub _ _ _ _ _ _ (g 1 (by omega)) (g 5 (by omega))
  have m1 := hadd _ _ _ _ _ _ (g 1 (by omega)) (g 5 (by omega))
  have r3 := hrot _ _ _ 2 (by omega) (hadd _ _ _ _ _ _ (g 3 (by omega)) (g 7 (by omega))) o37
  have s2 := hrot _ _ _ 1 (by omega) (hadd _ _ _ _ _ _ m1 r3) os2
  have b3 := hsub _ _ _ _ _ _ m1 r3
  have s3 := hrot _ _ _ 3 (by omega) b3 os3
  have p3 := hsub _ _ _ _ _ _ (g 3 (by omega)) (g 7 (by omega))
  have b0 := hadd _ _ _ _ _ _ p1 p3
  have b1 := hsub _ _ _ _ _ _ p1 p3
  have s1 := hrot _ _ _ 2 (by omega) b1 os1
  unfold zdft8G
  generalize outIdx inv k = k'
  match k' with
  | 0 => exact hadd _ _ _ _ _ _ a0 b0
  | 4 => exact hsub _ _ _ _ _ _ a0 b0
  | 1 => exact hadd _ _ _ _ _ _ a2 s2
  | 5 => exact hsub _ _ _ _ _ _ a2 s2
  | 2 => exact hadd _ _ _ _ _ _ a1 s1
  | 6 => exact hsub _ _ _ _ _ _ a1 s1
  | 3 => exact hadd _ _ _ _ _ _ a3 s3
  | n + 7 => exact hsub _ _ _ _ _ _ a3 s3

/-- **Soundness of the interval discipline through `zdft8`**: given good inputs whose rotated sums satisfy
the conditions of `Sum.rot`, each of the eight outputs is a good deferred sum with the intervals `zdft8A`
and the S-value `zdft8Z`. -/
theorem good_zdft8 (inv : Bool) (A : Nat → Abs) (x : Nat → Nat) (σ : Nat → Nat → Int)
    (hG : ∀ j, j < 8 → Good (A j) (x j) (σ j)) (hok : Zdft8OK A) (k : Nat) :
    Good (zdft8A inv A k) (zdft8 inv x k) (zdft8Z inv σ k) := by
  obtain ⟨o26, o37, os2, os3, os1⟩ := hok
  rw [zdft8_eq]
  exact zdft8G_rel (fun A W σ => Good A W σ) RotOK addA subA rotA add256 sub256 (fun w j => mulmod w (Zr j))
    addZ subZ rotF (fun a b c a' b' c' h h' => good_add a a' b b' c c' h h')
    (fun a b c a' b' c' h h' => good_sub a a' b b' c c' h h')
    (fun a b c j hj h ok => good_rotOK a b c j hj h ok) inv A x σ hG o26 o37 os2 os3 os1 k

end L16a
