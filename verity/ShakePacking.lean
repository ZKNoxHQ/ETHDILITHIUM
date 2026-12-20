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
-- The 832-byte path loads only 16 fresh bytes for the final absorb.
-- Reverse each 32-bit subword as usual. The two retained 64-bit lanes
-- are independent of every byte left behind by the previous block.
theorem tail16 (left right : Octet) (data stale : BitVec 128) :
    swapHalves (maskedDifference left (data ++ stale) right) >>> 128 =
    swapHalves (maskedDifference 0 (data ++ (0 : BitVec 128)) 0) >>> 128 := by
  simp only [swapHalves, maskedDifference, highBytes, highHalves]
  bv_decide

-- The two padding bytes enter the low and high lanes of B in the
-- rotated representation. The old path XORed them independently.
theorem tail16Padding (b : Word) :
    b ^^^ (((1 : Word) <<< 223) ||| (0x1f <<< 32)) =
    (b ^^^ (0x80 <<< (192 + 24))) ^^^ (0x1f <<< 32) := by
  bv_decide

#print axioms tail16
#print axioms tail16Padding

-- The 98-byte transcript leaves two bytes in lane 12. Multiplication
-- creates two disjoint copies of a ++ b. Their middle bytes are b ++ a.
-- The delimiter 0x1f immediately precedes those bytes in the packed word.
theorem short98Lane (a b : Octet) :
    ((((a ++ b).zeroExtend 256 * (0x10001#256 <<< 152)) &&&
        (0xffff#256 <<< 160)) ||| (0x1f#256 <<< 176)) =
    ((0x1f#8 ++ b ++ a).zeroExtend 256 <<< 160) := by
  bv_decide

#print axioms short98Lane

-- At the start of calldata there is no byte to the left. The
-- zero-extended read used by read_grev gives the same selected bytes.
theorem calldataStart (x : Word) (right : Octet) :
    let minus := x >>> 8
    let plus := x.extractLsb' 0 248 ++ right
    minus ^^^ ((minus ^^^ plus) &&& highBytes) =
      maskedDifference 0 x right := by
  simp only [maskedDifference, highBytes]
  bv_decide

-- The final read of each full rate block at offset 128 straddles
-- the next block. Only lane 16 belongs to this permutation.
theorem rateLane16 (left right : Octet) (data : BitVec 64) (nextBlock : BitVec 192) :
    (swapHalves (maskedDifference left (data ++ nextBlock) right) &&&
       (0xffffffffffffffff#256 <<< 192)) =
    swapHalves (maskedDifference 0 (data ++ (0 : BitVec 192)) 0) := by
  simp only [swapHalves, maskedDifference, highBytes, highHalves]
  bv_decide

#print axioms calldataStart
#print axioms rateLane16

-- The 17 rate lanes can intersect five 4-lane words. A word straddling
-- a permutation must be kept above the workspace, at 288 or 320.
private def blockWord (b i : Nat) := (17*b+i)/4
private def spill (w : Nat) := 288 + 32*((w/4)%2)

theorem readWindow (b i : Nat) (hi : i < 17) :
    let w := blockWord b i
    w < (17*b+20)/4 ∧
    (w < (17*b+3)/4 ↔ 4*w < 17*b) ∧
    32*w + 8*((17*b+i)%4) = 136*b + 8*i := by
  unfold blockWord
  omega

-- A partial head is exactly the previous partial tail. The next tail
-- goes to a different word even when the head has yet to be consumed.
theorem preservedWindow : ∀ (b : Fin 7) (i : Fin 17),
    let x := b.val
    let w := blockWord (x+1) i.val
    4*w < 17*(x+1) →
    w = blockWord x 16 ∧ 17*x+13 < 4*w ∧
    288 ≤ spill w ∧ spill w + 32 ≤ 352 ∧
    spill w ≠ spill (blockWord (x+1) 16) := by
  decide

theorem finalHalf :
    let word := blockWord 5 16
    word = 25 ∧ spill word + 16 = 304 ∧ spill word + 24 = 312 := by
  decide

#print axioms readWindow
#print axioms preservedWindow
#print axioms finalHalf
end MLDSA.ShakePacking
