-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Std.Tactic.BVDecide

/-! Local equivalence for load_grev in pythonref/gen_f1600_65.py.
    The two overlapping MLOADs can touch arbitrary data immediately
    before and after the word, including already transformed neighbours. -/
namespace MLDSA.ShakePacking

abbrev Word := BitVec 256
abbrev Octet := BitVec 8

def highBytes : Word :=
  0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00

def highHalves : Word :=
  0xffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000

def pairedReads (left : Octet) (x : Word) (right : Octet) : Word :=
  let plus := x.extractLsb' 0 248 ++ right
  let minus := left ++ x.extractLsb' 8 248
  (plus &&& highBytes) ||| (minus &&& ~~~highBytes)

-- V10 keeps one byte mask on the EVM stack and selects with XOR.
def maskedDifference (left : Octet) (x : Word) (right : Octet) : Word :=
  let plus := x.extractLsb' 0 248 ++ right
  let minus := left ++ x.extractLsb' 8 248
  minus ^^^ ((minus ^^^ plus) &&& highBytes)

theorem equalToV9 (left right : Octet) (x : Word) :
    maskedDifference left x right = pairedReads left x right := by
  simp only [pairedReads, maskedDifference, highBytes]
  bv_decide

#print axioms equalToV9

def swapHalves (x : Word) : Word :=
  x ^^^ (((x ^^^ (x >>> 16)) &&& ~~~highHalves) * 0x10001)

-- V8 exchanged adjacent bytes via XOR and disjoint shifted differences.
-- V9 performs the same operation before the unchanged half-word swap.
theorem equalToV8 (left right : Octet) (x : Word) :
    pairedReads left x right =
    x ^^^ (((x ^^^ (x >>> 8)) &&& ~~~highBytes) * 0x101) := by
  simp only [pairedReads, highBytes]
  bv_decide

-- The two passes reverse bytes independently in each 32-bit subword.
theorem reverse32 (left right : Octet) (x : Word) :
    swapHalves (pairedReads left x right) =
    ((x &&& 0x000000ff000000ff000000ff000000ff000000ff000000ff000000ff000000ff) <<< 24)
    ||| ((x &&& 0x0000ff000000ff000000ff000000ff000000ff000000ff000000ff000000ff00) <<< 8)
    ||| ((x &&& 0x00ff000000ff000000ff000000ff000000ff000000ff000000ff000000ff0000) >>> 8)
    ||| ((x &&& 0xff000000ff000000ff000000ff000000ff000000ff000000ff000000ff000000) >>> 24) := by
  simp only [swapHalves, pairedReads, highBytes, highHalves]
  bv_decide

#print axioms equalToV8
#print axioms reverse32
-- The compact sponge uses three swaps within each 64-bit lane.
-- Alternating groups are disjoint, so the products introduce no carry.
theorem compactSwaps (x : Word) :
    (let a := x &&& ~~~highBytes
     a * 0x101 = a ^^^ (a <<< 8)) ∧
    (let a := x &&& ~~~highHalves
     a * 0x10001 = a ^^^ (a <<< 16)) ∧
    (let a := x &&& 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff
     a * 0x100000001 = a ^^^ (a <<< 32)) := by
  simp only [highBytes, highHalves]
  bv_decide

#print axioms compactSwaps
end MLDSA.ShakePacking
