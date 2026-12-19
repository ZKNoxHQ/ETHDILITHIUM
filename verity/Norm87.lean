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

def flags (v bias : Word) : Word :=
  let high := 0xfff87fff87fff870fff87fff87fff870fff87fff87fff870fff87fff87fff87
  let mask : Word := 0x1000010000100000100001000010000010000100001000001000010000100000
  ((v + bias) ^^^ (high - v)) &&& mask

theorem full (a b c d : BitVec 60) :
    let v := d.setWidth 64 ++ c.setWidth 64 ++ b.setWidth 64 ++ a.setWidth 64
    let bias := 0x1fff86fff86fff871fff86fff86fff871fff86fff86fff871fff86fff86fff87
    (flags v bias == 0) = (within3 a && within3 b && within3 c && within3 d) := by
  simp only [flags, within3, within]
  bv_decide

theorem tail (a b c d : Field) :
    let v := d.setWidth 64 ++ c.setWidth 64 ++ b.setWidth 64 ++ a.setWidth 64
    let bias := 0x20000100000fff8720000100000fff8720000100000fff8720000100000fff87
    (flags v bias == 0) = (within a && within b && within c && within d) := by
  simp only [flags, within]
  bv_decide

#print axioms full
#print axioms tail
end MLDSA87.Norm
