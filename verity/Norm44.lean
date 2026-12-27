-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Std.Tactic.BVDecide

/-! Local bit-vector proofs for the ML-DSA-44 packed norm check.
    Use full 256-bit additions and subtractions, including any borrow
    between lanes. check_packed44.py checks the bit permutation and
    compares the constants with the generated program. -/
namespace MLDSA44.Norm
abbrev Word := BitVec 256
abbrev Field := BitVec 18

def within (x : Field) : Bool := BitVec.ule 79 x && BitVec.ule x 262065

def within3 (x : BitVec 54) : Bool :=
  within (x.extractLsb' 0 18) && within (x.extractLsb' 18 18) &&
    within (x.extractLsb' 36 18)

def flags (v bias : Word) : Word :=
  let high := 0x3ffb1ffec403ffb13ffb1ffec403ffb13ffb1ffec403ffb13ffb1ffec403ffb1
  let mask : Word := 0x4000100000040000400010000004000040001000000400004000100000040000
  ((v + bias) ^^^ (high - v)) &&& mask

-- Keep the low field at bit 0 and the next two at 26 and 44.
def lane (x : BitVec 54) : BitVec 64 :=
  0#2 ++ x.extractLsb' 18 36 ++ 0#8 ++ x.extractLsb' 0 18

theorem full (a b c d : BitVec 54) :
    let v := lane d ++ lane c ++ lane b ++ lane a
    let bias := 0x7ffb0ffec407ffb17ffb0ffec407ffb17ffb0ffec407ffb17ffb0ffec407ffb1
    (flags v bias == 0) = (within3 a && within3 b && within3 c && within3 d) := by
  simp only [lane, flags, within3, within]
  bv_decide

theorem tail (a b c d : Field) :
    let v := d.setWidth 64 ++ c.setWidth 64 ++ b.setWidth 64 ++ a.setWidth 64
    let bias := 0x800010000407ffb1800010000407ffb1800010000407ffb1800010000407ffb1
    (flags v bias == 0) = (within a && within b && within c && within d) := by
  simp only [flags, within]
  bv_decide

-- Two loads at offsets 0 and 2. Only nine triples in the second
-- load are selected. The six earlier bytes need not be zero.
def reverse24 (t : BitVec 24) : BitVec 24 :=
  t.extractLsb' 0 8 ++ t.extractLsb' 8 8 ++ t.extractLsb' 16 8

theorem gather (mid : Word) (dirty : BitVec 16) :
    let left := dirty ++ mid.extractLsb' 16 240
    let mask : Word := 0xff0000ff0000ff0000ff0000ff0000ff0000ff0000ff0000ff00
    let swapped := mid ^^^ (((left ^^^ mid) &&& mask) * (65537 : Word))
    (List.range 9).all (fun i =>
      swapped.extractLsb' (8+24*i) 24 == reverse24 (mid.extractLsb' (8+24*i) 24)) = true := by
  simp [List.range_succ, reverse24]
  all_goals bv_decide

#print axioms gather
#print axioms full
#print axioms tail
end MLDSA44.Norm
