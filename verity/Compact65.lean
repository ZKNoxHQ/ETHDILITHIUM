-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Std.Tactic.BVDecide

/-! EVM word arithmetic at the interface between the compact forward
    outputs and one even or odd accumulation of the matrix kernel. -/
namespace MLDSA65.Compact
abbrev Word := BitVec 256
abbrev low (x : Word) : BitVec 192 := x.setWidth 192

def masked (x : Word) := x &&& 0xffffffffffffffff0000000000000000ffffffffffffffff

theorem overlap (first : BitVec 64) (other : BitVec 64) (payload : BitVec 192) :
    low (first ++ payload) = low (other ++ payload) := by
  bv_decide

private theorem low_sub (a b : Word) : low (a-b) = low a - low b := by
  have t := congrArg low (BitVec.sub_add_cancel a b)
  rw [low, BitVec.setWidth_add _ _ (by decide)] at t
  rw [← t, BitVec.add_sub_cancel]

/-- Subtract the challenge product and add five response products.
    Keys are arbitrary words. No coefficient bound is needed. -/
def dot (offset : Word) (k x : Nat → Word) : Word :=
  offset - x 5 * k 5 + x 0 * k 0 + x 1 * k 1 + x 2 * k 2 + x 3 * k 3 + x 4 * k 4

private theorem mask_eq (x y : Word) (h : low x = low y) :
    masked x = masked y := by
  unfold low at h
  unfold masked
  bv_decide

theorem dot_eq (offset : Word) (k x y : Nat → Word)
    (h : ∀ i, i < 6 → low (x i) = low (y i)) :
    masked (dot offset k x) = masked (dot offset k y) := by
  apply mask_eq
  have a (v w : Word) : low (v + w) = low v + low w :=
    BitVec.setWidth_add _ _ (by decide)
  have m (v w : Word) : low (v * w) = low v * low w :=
    BitVec.setWidth_mul _ _ (by decide)
  simp only [dot, a, low_sub, m, h 0 (by decide), h 1 (by decide),
    h 2 (by decide), h 3 (by decide), h 4 (by decide), h 5 (by decide)]

def dot44 (offset : Word) (k x : Nat → Word) : Word :=
  offset - x 4 * k 4 + x 0 * k 0 + x 1 * k 1 + x 2 * k 2 + x 3 * k 3

theorem dot44_eq (offset : Word) (k x y : Nat → Word)
    (h : ∀ i, i < 5 → low (x i) = low (y i)) :
    masked (dot44 offset k x) = masked (dot44 offset k y) := by
  apply mask_eq
  have a (v w : Word) : low (v + w) = low v + low w :=
    BitVec.setWidth_add _ _ (by decide)
  have m (v w : Word) : low (v * w) = low v * low w :=
    BitVec.setWidth_mul _ _ (by decide)
  simp only [dot44, a, low_sub, m, h 0 (by decide), h 1 (by decide), h 2 (by decide), h 3 (by decide), h 4 (by decide)]

def dot87 (offset : Word) (k x : Nat → Word) : Word :=
  offset - x 7 * k 7 + x 0 * k 0 + x 1 * k 1 + x 2 * k 2 + x 3 * k 3 + x 4 * k 4 + x 5 * k 5 + x 6 * k 6

theorem dot87_eq (offset : Word) (k x y : Nat → Word)
    (h : ∀ i, i < 8 → low (x i) = low (y i)) :
    masked (dot87 offset k x) = masked (dot87 offset k y) := by
  apply mask_eq
  have a (v w : Word) : low (v + w) = low v + low w :=
    BitVec.setWidth_add _ _ (by decide)
  have m (v w : Word) : low (v * w) = low v * low w :=
    BitVec.setWidth_mul _ _ (by decide)
  simp only [dot87, a, low_sub, m, h 0 (by decide), h 1 (by decide), h 2 (by decide), h 3 (by decide), h 4 (by decide), h 5 (by decide), h 6 (by decide), h 7 (by decide)]

#print axioms dot44_eq
#print axioms dot87_eq

/-- The extra high bits of an early unaligned MLOAD are irrelevant. -/
def place (v prefixWord : Word) (n : Nat) : Word :=
  ((v >>> n) ||| (prefixWord <<< (256-n))) &&&
    ((0x1f000000000000001f000000000000001f000000000000001f : Word) <<< (59-n))

theorem phase_offsets (v prefixWord : Word) :
    ([8,24,40,56] : List Nat).all (fun n =>
      place v prefixWord n == place v 0 n) = true := by
  simp [place]
  all_goals bv_decide

#print axioms overlap
#print axioms dot_eq
#print axioms phase_offsets
end MLDSA65.Compact

/-! Local bit-vector checks for the two packed decoder rewrites. -/
namespace MLDSA65.Decoder
abbrev Word := BitVec 256

-- Rewrite the sparse multiplier before bit-blasting the word identity.
private theorem shifted (w : Word) : w * (65537 : Word) = (w <<< 16) + w := by
  rw [show (65537 : Word) = BitVec.twoPow 256 16 + 1#256 by decide, BitVec.mul_add,
      BitVec.mul_twoPow_eq_shiftLeft, BitVec.mul_one]

theorem delta (mid dirtyHi dirtyLo : Word) :
    let a : Word := 0xff0000ff0000ff0000ff0000ff0000ff0000ff0000000000ff0000ff
    let b : Word := 0xff0000ff0000ff0000ff0000ff0000ff0000ff00ffffff00ff0000ff00
    let left := (mid >>> 16) ||| (dirtyHi <<< 240)
    let right := (mid <<< 16) ||| (dirtyLo >>> 240)
    let swap := ((mid ^^^ left) &&& a) * (65537 : Word)
    (((mid ^^^ swap).setWidth 240) =
      ((left &&& a) + ((mid &&& b) + (right &&& (a <<< 16)))).setWidth 240) := by
  simp only [shifted]
  bv_decide

theorem reuse (fields bias hi : Word) :
    hi+bias-(fields+bias) = hi-fields := by
  rw [BitVec.add_comm fields bias, ← BitVec.sub_sub, BitVec.add_sub_cancel]

#print axioms delta
#print axioms reuse
end MLDSA65.Decoder
