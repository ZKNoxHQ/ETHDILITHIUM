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

-- Layout of OUTPUT in gen_f1600_65.py, in eight-byte lanes. Track
-- source indices only. 25 denotes a zero or an unused slot in G.
private def squeezeStores : List (Nat × List Nat) :=
  let g := [25, 6, 25, 5]
  let e := [19, 11, 23, 0]
  let a := [15, 12, 24, 1]
  let d := [18, 10, 22, 4]
  let c := [17, 14, 21, 3]
  let f := [7, 9, 6, 8]
  let b := [16, 13, 20, 2]
  let shl64 := fun (w : List Nat) => w.drop 1 ++ [25]
  [(8,g), (5,g), (4,d), (3,c), (2,b), (1,a), (0,e),
   (10,f), (14,f), (11,f), (16,shl64 d), (17,shl64 e),
   (18,a), (20,shl64 b), (21,shl64 c), (22,a), (23,b)]

private def squeezedIndex (i : Nat) : Nat :=
  squeezeStores.foldl (fun old p =>
    if p.1 ≤ i ∧ i < p.1 + 4 then p.2[i - p.1]! else old) 25

-- Each transformed window writes to [4*j, 4+4*j). The next
-- source starts after every earlier write. load_grev masks both
-- neighbouring bytes. Only one lane of the fifth word is returned.
theorem squeezeWindows : ∀ i : Fin 17,
    let base := [3, 7, 14, 19, 23][i.val / 4]!
    4 * (i.val / 4) ≤ base ∧ squeezedIndex (base + i.val % 4) = i.val := by
  decide

#print axioms squeezeWindows

-- V19 stores each 32-byte reversed word in an independent slot.
-- The phase repeats every four blocks because 17 = 1 mod 4.
private def blockSlot (b j : Nat) : Nat :=
  [[160, 72, 120, 216, 320], [320, 160, 72, 120, 288],
   [288, 160, 72, 120, 320], [320, 160, 72, 216, 120]][b % 4]![j]!

-- None of the five windows alias. The theta sentinel at 64..71
-- survives, and any split window uses the spill from preservedWindow.
theorem distinctSlots : ∀ (b : Fin 8) (i j : Fin 5),
    let x := blockSlot b.val i.val
    let y := blockSlot b.val j.val
    let w := 17*b.val / 4 + i.val
    72 ≤ x ∧ x + 32 ≤ 352 ∧
    (i ≠ j → x + 32 ≤ y ∨ y + 32 ≤ x) ∧
    (4*w < 17*b.val ∨ 17*b.val+13 < 4*w → x = spill w) := by
  decide

-- In phase zero, MLOAD(96) supplies slots 0 and 3 of F.
-- MLOAD(240) supplies slot 0 of A. The other lanes are zero on
-- entry or explicitly cleared at 104 and 248 before block four.
theorem phaseZeroGaps : ∀ (b : Fin 2) (j : Fin 5),
    let slot := blockSlot (4*b.val)
    slot 1 + 24 = 96 ∧ slot 2 = 120 ∧ slot 3 + 24 = 240 ∧
    (slot j.val + 32 ≤ 104 ∨ 120 ≤ slot j.val) ∧
    (slot j.val + 32 ≤ 248 ∨ 272 ≤ slot j.val) := by
  decide

-- A load shared by two slots is equivalent to independent XORs
-- even when the unselected lanes contain arbitrary other data.
theorem pairedXor (a x : Word) (i j : Fin 4) (h : i ≠ j) :
    let lane := fun (t : Fin 4) => 0xffffffffffffffff#256 <<< (192 - 64*t.val)
    a ^^^ (x &&& (lane i ||| lane j)) =
      (a ^^^ (x &&& lane i)) ^^^ (x &&& lane j) := by
  have separate : ∀ (u v : Fin 4), u ≠ v →
      (0xffffffffffffffff#256 <<< (192 - 64*u.val)) &&&
      (0xffffffffffffffff#256 <<< (192 - 64*v.val)) = 0 := by decide
  generalize he : (0xffffffffffffffff#256 <<< (192 - 64*i.val)) = u
  generalize hf : (0xffffffffffffffff#256 <<< (192 - 64*j.val)) = v
  have huv := separate i j h
  rw [he, hf] at huv
  bv_decide

#print axioms distinctSlots
#print axioms phaseZeroGaps
#print axioms pairedXor
end MLDSA.ShakePacking
