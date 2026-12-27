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

/-! Byte model of the sliding input window. The caller supplies the rejected
    index r. This lemma covers the overlapping store and load independently
    of the packed detection of that index. -/
abbrev Bytes := Nat → UInt8

def storeWindow (m w : Bytes) (p i : Nat) : UInt8 :=
  if p ≤ i ∧ i < p + 32 then w (i-p) else m i

def dropAt (m w : Bytes) (p r i : Nat) : UInt8 :=
  if i < r then w i else storeWindow m w p (p+1+i)

/-- Initially the entire window comes from memory. Each rejection preserves
    the final eight bytes at the new pointer and all unread bytes in memory.
    Reading one byte later implements a shift with one fresh trailing byte. -/
theorem slide (m w : Bytes) (p r : Nat) (hr : r < 24)
    (tail : ∀ i, 24 ≤ i → i < 32 → w i = m (p+i)) :
    (∀ i, i < 32 → dropAt m w p r i =
      (if i < r then w i else if i < 31 then w (i+1) else m (p+32))) ∧
    (∀ i, p+24 ≤ i → storeWindow m w p i = m i) ∧
    (∀ i, 24 ≤ i → i < 32 → dropAt m w p r i = m (p+1+i)) := by
  have unread : ∀ i, p+24 ≤ i → storeWindow m w p i = m i := by
    intro i hi
    unfold storeWindow
    split
    · rw [tail (i-p) (by omega) (by omega)]
      congr 1
      omega
    · rfl
  refine ⟨?_, unread, ?_⟩
  · intro i hi
    unfold dropAt storeWindow
    split
    · rfl
    · split
      · rw [ite_eq_left (show i < 31 by omega)]
        congr 1
        omega
      · rw [ite_eq_right (show ¬i < 31 by omega)]
        congr 1
        omega
  · intro i hi _
    unfold dropAt
    rw [ite_eq_right (show ¬i < r by omega)]
    exact unread _ (by omega)

/-- For draws 0..44 each accepted index is at most 251. Adding two
    to its physical index does not carry into its neighbour and points
    past the 16-byte sign table. The other four draws add 16 after scaling. -/
theorem drawOffset :
    (List.range 252).all (fun j =>
      let ix := Nat.xor j 3
      decide (ix + 2 < 256) && 8 * ((ix + 2) % 256) == 16 + 8 * ix) = true := by
  decide +kernel

/-- The extra draw in the second window is unbounded (i = 255).
    By the suffix invariant of slide, its byte is already present in w.
    A refill is required exactly when that byte would be outside the rate. -/
theorem lastDraw (m w : Nat → Nat) (p pos : Nat)
    (tail : ∀ i, 24 ≤ i → i < 32 → w i = m (pos+i)) :
    w 24 = m (pos+24) ∧ (pos > p+111 ↔ pos+24 ≥ p+136) :=
  ⟨tail 24 (by decide) (by decide), by omega⟩

#print axioms lastDraw
#print axioms drawOffset
end MLDSA65.SamplePrefix
#print axioms MLDSA65.SamplePrefix.clear52
#print axioms MLDSA65.SamplePrefix.slide
