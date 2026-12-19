-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Std.Tactic.BVDecide

/-! Local bit-vector proofs for the ML-DSA-87 packed norm check.
    Use full 256-bit additions and subtractions, including any borrow
    between lanes. This is the 20-bit, beta=120 checker used by packedWindow20. -/
namespace MLDSA87.Norm
abbrev Word := BitVec 256
abbrev Field := BitVec 20

def within (x : Field) : Bool := BitVec.ule 121 x && BitVec.ule x 1048455

def within3 (x : BitVec 60) : Bool :=
  within (x.extractLsb' 0 20) && within (x.extractLsb' 20 20) &&
    within (x.extractLsb' 40 20)

-- Each lane has four unused bits between positions 39 and 44.
def lane (x : BitVec 60) : BitVec 64 :=
  x.extractLsb' 40 20 ++ 0#4 ++ x.extractLsb' 0 40

def flags (v bias high : Word) : Word :=
  let mask : Word := 0x8000008000080000800000800008000080000080000800008000008000080000
  ((v + bias) &&& (high - v)) &&& mask

theorem full (a b c d : BitVec 60) :
    let v := lane d ++ lane c ++ lane b ++ lane a
    let bias := 0xfff86ffff86fff86fff86ffff86fff86fff86ffff86fff86fff86ffff86fff87
    let high := 0xfff870fff87fff87fff870fff87fff87fff870fff87fff87fff870fff87fff87
    (flags v bias high == 0) = (within3 a && within3 b && within3 c && within3 d) := by
  simp only [flags, lane, within3, within]
  bv_decide

theorem tail (a b c d : Field) :
    let v := d.setWidth 64 ++ c.setWidth 64 ++ b.setWidth 64 ++ a.setWidth 64
    let bias := 0xffffffffffffff86ffffffffffffff86ffffffffffffff86ffffffffffffff87
    let high := 0x00000000000fff8700000000000fff8700000000000fff8700000000000fff87
    (flags v bias high == 0) = (within a && within b && within c && within d) := by
  simp only [flags, within]
  bv_decide

#print axioms full
#print axioms tail
end MLDSA87.Norm
