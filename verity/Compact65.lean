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
