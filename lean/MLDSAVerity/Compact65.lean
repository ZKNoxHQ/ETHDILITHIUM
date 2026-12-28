-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import L8Bits
import L8Lanes

/-! EVM word arithmetic at the interface between the compact forward
    outputs and one even or odd accumulation of the matrix kernel. -/
namespace MLDSA65.Compact
set_option maxHeartbeats 40000000
abbrev Word := BitVec 256
abbrev low (x : Word) : BitVec 192 := x.setWidth 192

def masked (x : Word) := x &&& 0xffffffffffffffff0000000000000000ffffffffffffffff

theorem overlap (first : BitVec 64) (other : BitVec 64) (payload : BitVec 192) :
    low (first ++ payload) = low (other ++ payload) := by
  unfold low
  bit_ext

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
  have e : ∀ z : Word, masked z = (low z).setWidth 256 &&& masked (BitVec.allOnes 256) := by
    intro z; unfold masked low; bit_ext
  rw [e x, e y, h]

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
  simp only [List.all_cons, List.all_nil, Bool.and_true, Bool.and_eq_true, beq_iff_eq]
  refine ⟨?_, ?_, ?_, ?_⟩ <;> (unfold place; bit_ext)

#print axioms overlap
#print axioms dot_eq
#print axioms phase_offsets
end MLDSA65.Compact

/-! Local bit-vector checks for the two packed decoder rewrites. -/
namespace MLDSA65.Decoder
set_option maxHeartbeats 40000000
abbrev Word := BitVec 256

-- Rewrite the sparse multiplier before bit-blasting the word identity.
private theorem shifted (w : Word) : w * (65537 : Word) = (w <<< 16) + w := by
  rw [show (65537 : Word) = BitVec.twoPow 256 16 + 1#256 by decide, BitVec.mul_add,
      BitVec.mul_twoPow_eq_shiftLeft, BitVec.mul_one]

theorem delta (mid dirtyHi dirtyLo : Word) :
    let a : Word := 0xff0000ff0000ff0000ff0000ff000000ff000000ff0000ff0000ff00
    let b : Word := 0xff0000ff0000ff0000ff0000ff00ff00ff00ff00ff0000ff0000ff00ff
    let left := (mid >>> 16) ||| (dirtyHi <<< 240)
    let right := (mid <<< 16) ||| (dirtyLo >>> 240)
    let swap := ((mid ^^^ left) &&& a) * (65537 : Word)
    (((mid ^^^ swap).setWidth 240) =
      ((left &&& a) + ((mid &&& b) + (right &&& (a <<< 16)))).setWidth 240) := by
  simp only [shifted]
  rw [L8.add_disjoint _ _ (by bit_ext), L8.add_disjoint _ (_ &&& _) (by bit_ext),
    L8.add_disjoint (_ &&& _) _ (by bit_ext)]
  bit_ext

theorem reuse (fields bias hi : Word) :
    hi+bias-(fields+bias) = hi-fields := by
  rw [BitVec.add_comm fields bias, ← BitVec.sub_sub, BitVec.add_sub_cancel]

/-- The gap above the middle field is zero before the two subtractions.
    If no field is invalid, neither subtraction borrows across a lane. -/
theorem range_flag (a b c : BitVec 20) :
    let x := c ++ 0#4 ++ b ++ a
    (((x - 0xc50000c5000c5#64) &&& (0xfff3b0fff3bfff3b#64 - x)) &&& 0x8000008000080000#64 == 0) =
      (BitVec.ule 197 a && BitVec.ule a 1048379 &&
       BitVec.ule 197 b && BitVec.ule b 1048379 &&
       BitVec.ule 197 c && BitVec.ule c 1048379) := by
  intro x
  have hx : x.toNat = a.toNat + 2^20 * b.toNat + 2^44 * c.toNat := by
    simp only [x, L8.toNat_append', BitVec.toNat_ofNat]; omega
  have ha := a.isLt; have hb := b.isLt; have hc := c.isLt
  apply Bool.eq_iff_iff.mpr
  rw [L8.beq_zero_and _ _ [19, 39, 63] (by decide +kernel) (by decide)]
  have e1 : (197 : BitVec 20).toNat = 197 := rfl
  have e2 : (1048379 : BitVec 20).toNat = 1048379 := rfl
  simp only [List.forall_mem_cons, List.not_mem_nil, false_implies, implies_true, and_true,
    Bool.and_eq_true, BitVec.ule_eq_decide, decide_eq_true_eq, BitVec.getLsbD_and, e1, e2]
  have s1 : (x - 0xc50000c5000c5#64).toNat = (x.toNat + (2^64 - 0xc50000c5000c5)) % 2^64 := by
    rw [BitVec.toNat_sub, Nat.add_comm]; rfl
  have s2 : (0xfff3b0fff3bfff3b#64 - x).toNat = (0xfff3b0fff3bfff3b + (2^64 - x.toNat)) % 2^64 := by
    rw [BitVec.toNat_sub, Nat.add_comm]; rfl
  simp only [L8.getLsbD_div, s1, s2, hx, Bool.and_eq_false_iff, decide_eq_false_iff_not]
  generalize a.toNat = A at *
  generalize b.toNat = B at *
  generalize c.toNat = C at *
  omega

#print axioms range_flag
#print axioms delta
#print axioms reuse
end MLDSA65.Decoder
