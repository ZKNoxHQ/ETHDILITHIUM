/- SPDX-License-Identifier: MIT -/
import L16a.Spec

set_option autoImplicit false

/-! # Z_q as `Fin q` (core `grind` ring), sums, casts -/

namespace L16a

open Fin.IntCast Fin.NatCast

abbrev F := Fin 8380417

/-- Sum of `f t` for `t < n` in Z_q. -/
def sumF : Nat → (Nat → F) → F
  | 0, _ => 0
  | n + 1, f => sumF n f + f n

theorem sumF_zero (f : Nat → F) : sumF 0 f = 0 := rfl
theorem sumF_succ (n : Nat) (f : Nat → F) : sumF (n + 1) f = sumF n f + f n := rfl

theorem sumF_congr (n : Nat) (f g : Nat → F) (h : ∀ t, t < n → f t = g t) : sumF n f = sumF n g := by
  induction n with
  | zero => rfl
  | succ n ih => rw [sumF_succ, sumF_succ, ih (fun t ht => h t (by omega)), h n (by omega)]

theorem sumF_add (n : Nat) (f g : Nat → F) : sumF n (fun t => f t + g t) = sumF n f + sumF n g := by
  induction n with
  | zero => simp [sumF_zero]
  | succ n ih => rw [sumF_succ, sumF_succ, sumF_succ, ih]; grind

theorem sumF_mul (n : Nat) (c : F) (f : Nat → F) : sumF n (fun t => c * f t) = c * sumF n f := by
  induction n with
  | zero => simp only [sumF_zero]; grind
  | succ n ih => rw [sumF_succ, sumF_succ, ih]; grind

theorem sumF_zero_fun (n : Nat) : sumF n (fun _ => (0 : F)) = 0 := by
  induction n with
  | zero => rfl
  | succ n ih => rw [sumF_succ, ih]; grind

/-- Sums commute. -/
theorem sumF_comm (n m : Nat) (f : Nat → Nat → F) :
    sumF n (fun i => sumF m (fun j => f i j)) = sumF m (fun j => sumF n (fun i => f i j)) := by
  induction n with
  | zero => simp only [sumF_zero]; exact (sumF_zero_fun m).symm
  | succ n ih => rw [sumF_succ, ih, ← sumF_add]; rfl

/-- A sum of 2N terms is the sum of its even and its odd terms. -/
theorem sumF_split (N : Nat) (f : Nat → F) :
    sumF (2 * N) f = sumF N (fun t => f (2 * t)) + sumF N (fun t => f (2 * t + 1)) := by
  induction N with
  | zero => simp [sumF_zero]
  | succ N ih =>
    rw [show 2 * (N + 1) = 2 * N + 1 + 1 by omega, sumF_succ, sumF_succ, ih, sumF_succ, sumF_succ]
    rw [show 2 * N + 1 = 2 * N + 1 from rfl]
    grind

theorem pow_mulF (a : F) (m n : Nat) : a ^ (m * n) = (a ^ m) ^ n := by
  induction n with
  | zero => simp [Lean.Grind.Semiring.pow_zero]
  | succ n ih => rw [Nat.mul_succ, Lean.Grind.Semiring.pow_add, ih, Lean.Grind.Semiring.pow_succ]

theorem pow_addF (a : F) (m n : Nat) : a ^ (m + n) = a ^ m * a ^ n := Lean.Grind.Semiring.pow_add a m n

/-- The residue of an integer. -/
theorem intCast_emod (a : Int) : (((a % (8380417 : Int)) : Int) : F) = (a : F) := by grind

theorem intCast_val (a : Int) : ((a : F) : Fin 8380417).val = (a % 8380417).toNat := by grind

theorem natCast_val (a : Nat) : ((a : F) : Fin 8380417).val = a % 8380417 := by grind

theorem intCast_natCast (a : Nat) : (((a : Int)) : F) = ((a : Nat) : F) := by grind

theorem intCast_addF (a b : Int) : (((a + b : Int)) : F) = (a : F) + (b : F) := by grind
theorem intCast_subF (a b : Int) : (((a - b : Int)) : F) = (a : F) - (b : F) := by grind
theorem intCast_mulF (a b : Int) : (((a * b : Int)) : F) = (a : F) * (b : F) := by grind
theorem natCast_addF (a b : Nat) : (((a + b : Nat)) : F) = (a : F) + (b : F) := by grind
theorem natCast_mulF (a b : Nat) : (((a * b : Nat)) : F) = (a : F) * (b : F) := by grind
theorem natCast_modF (a : Nat) : (((a % 8380417 : Nat)) : F) = (a : F) := by grind
theorem natCast_powF (a n : Nat) : (((a ^ n : Nat)) : F) = (a : F) ^ n := by
  induction n with
  | zero => simp [Lean.Grind.Semiring.pow_zero]; rfl
  | succ n ih => rw [Nat.pow_succ, natCast_mulF, ih, Lean.Grind.Semiring.pow_succ]

theorem eq_of_natCast (a b : Nat) (ha : a < 8380417) (hb : b < 8380417) (h : (a : F) = (b : F)) : a = b := by
  have := congrArg Fin.val h
  rw [natCast_val, natCast_val, Nat.mod_eq_of_lt ha, Nat.mod_eq_of_lt hb] at this
  exact this

end L16a
