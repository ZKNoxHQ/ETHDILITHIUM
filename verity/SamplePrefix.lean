-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Std

/-! Abstract SampleInBall overwrite invariant for the short initial clear.
    This theorem assumes a draw j ≤ i and two sequential element writes.
    It does not model MCOPY or the pointer layout of the packed array. -/
namespace MLDSA65.SamplePrefix

def draw (a : Nat → Nat) (i j sign : Nat) (k : Nat) : Nat :=
  if k = j then sign else if k = i then a j else a k

def agreeBelow (n : Nat) (a b : Nat → Nat) : Prop := ∀ k, k < n → a k = b k

/-- After copying the old value at j to i then assigning the sign at j,
    the initialized prefix extends by one. A self-copy can never expose
    the old uninitialized value to any subsequent draw. -/
theorem draw_agrees (a b : Nat → Nat) (i j sign : Nat) (hj : j ≤ i)
    (h : agreeBelow i a b) :
    agreeBelow (i+1) (draw a i j sign) (draw b i j sign) := by
  intro k hk
  unfold draw
  split
  · rfl
  · split <;> apply h <;> omega

/-- Stream position n uses coefficient 207+n. The result after 49 draws
    equals the zero-initialized result regardless of initial values at 208..255. -/
def run (a : Nat → Nat) (idx sign : Nat → Nat) : Nat → Nat → Nat
  | 0 => a
  | n+1 => draw (run a idx sign n) (207+n) (idx n) (sign n)

theorem clear52 (a idx sign : Nat → Nat)
    (h : ∀ k, k < 52*4 → a k = 0)
    (hj : ∀ n, n < 49 → idx n ≤ 207+n) :
    agreeBelow 256 (run a idx sign 49) (run (fun _ => 0) idx sign 49) := by
  suffices hh : ∀ n, n ≤ 49 →
      agreeBelow (207+n) (run a idx sign n) (run (fun _ => 0) idx sign n) from hh 49 (by decide)
  intro n hn
  induction n with
  | zero =>
    intro k hk
    exact h k (by omega)
  | succ n ih =>
    exact draw_agrees _ _ _ _ _ (hj n (by omega)) (ih (by omega))

end MLDSA65.SamplePrefix
#print axioms MLDSA65.SamplePrefix.clear52
