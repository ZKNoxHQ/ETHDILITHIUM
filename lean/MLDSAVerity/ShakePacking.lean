-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import L8Bits

/-! Local equivalence for load_grev in pythonref/gen_f1600_65.py.
    The two overlapping MLOADs can touch arbitrary data immediately
    before and after the word, including already transformed neighbours. -/
namespace MLDSA.ShakePacking
set_option maxRecDepth 100000
set_option maxHeartbeats 10000000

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
  bit_ext

#print axioms equalToV9

def swapHalves (x : Word) : Word :=
  x ^^^ (((x ^^^ (x >>> 16)) &&& ~~~highHalves) * 0x10001)

-- V8 exchanged adjacent bytes via XOR and disjoint shifted differences.
-- V9 performs the same operation before the unchanged half-word swap.
theorem equalToV8 (left right : Octet) (x : Word) :
    pairedReads left x right =
    x ^^^ (((x ^^^ (x >>> 8)) &&& ~~~highBytes) * 0x101) := by
  simp only [pairedReads, highBytes]
  simp only [BitVec.ofNat_eq_ofNat, BitVec.natCast_eq_ofNat]
  rw [L8.mul_lit_one _ 0x101 8 rfl]
  all_goals bit_ext

-- The two passes reverse bytes independently in each 32-bit subword.
theorem reverse32 (left right : Octet) (x : Word) :
    swapHalves (pairedReads left x right) =
    ((x &&& 0x000000ff000000ff000000ff000000ff000000ff000000ff000000ff000000ff) <<< 24)
    ||| ((x &&& 0x0000ff000000ff000000ff000000ff000000ff000000ff000000ff000000ff00) <<< 8)
    ||| ((x &&& 0x00ff000000ff000000ff000000ff000000ff000000ff000000ff000000ff0000) >>> 8)
    ||| ((x &&& 0xff000000ff000000ff000000ff000000ff000000ff000000ff000000ff000000) >>> 24) := by
  simp only [swapHalves, pairedReads, highBytes, highHalves]
  simp only [BitVec.ofNat_eq_ofNat, BitVec.natCast_eq_ofNat]
  rw [L8.mul_lit_one _ 0x10001 16 rfl]
  all_goals bit_ext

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
  simp only [BitVec.ofNat_eq_ofNat, BitVec.natCast_eq_ofNat]
  refine ⟨?_, ?_, ?_⟩
  · rw [L8.mul_lit_one _ 0x101 8 rfl]
    all_goals bit_ext
  · rw [L8.mul_lit_one _ 0x10001 16 rfl]
    all_goals bit_ext
  · rw [L8.mul_lit_one _ 0x100000001 32 rfl]
    all_goals bit_ext

#print axioms compactSwaps
-- The 832-byte path loads only 16 fresh bytes for the final absorb.
-- Reverse each 32-bit subword as usual. The two retained 64-bit lanes
-- are independent of every byte left behind by the previous block.
theorem tail16 (left right : Octet) (data stale : BitVec 128) :
    swapHalves (maskedDifference left (data ++ stale) right) >>> 128 =
    swapHalves (maskedDifference 0 (data ++ (0 : BitVec 128)) 0) >>> 128 := by
  simp only [swapHalves, maskedDifference, highBytes, highHalves]
  simp only [BitVec.ofNat_eq_ofNat, BitVec.natCast_eq_ofNat]
  rw [L8.mul_lit_one _ 0x10001 16 rfl, L8.mul_lit_one _ 0x10001 16 rfl]
  all_goals bit_ext

-- The two padding bytes enter the low and high lanes of B in the
-- rotated representation. The old path XORed them independently.
theorem tail16Padding (b : Word) :
    b ^^^ (((1 : Word) <<< 223) ||| (0x1f <<< 32)) =
    (b ^^^ (0x80 <<< (192 + 24))) ^^^ (0x1f <<< 32) := by
  bit_ext

#print axioms tail16
#print axioms tail16Padding

-- The 98-byte transcript leaves two bytes in lane 12. Multiplication
-- creates two disjoint copies of a ++ b. Their middle bytes are b ++ a.
-- The delimiter 0x1f immediately precedes those bytes in the packed word.
theorem short98Lane (a b : Octet) :
    ((((a ++ b).zeroExtend 256 * (0x10001#256 <<< 152)) &&&
        (0xffff#256 <<< 160)) ||| (0x1f#256 <<< 176)) =
    ((0x1f#8 ++ b ++ a).zeroExtend 256 <<< 160) := by
  have hc : (0x10001#256 <<< 152) = BitVec.twoPow 256 168 + BitVec.twoPow 256 152 := by decide
  rw [hc, BitVec.mul_add, BitVec.mul_twoPow_eq_shiftLeft, BitVec.mul_twoPow_eq_shiftLeft,
    L8.add_disjoint _ _ (by bit_ext)]
  bit_ext

#print axioms short98Lane

-- At the start of calldata there is no byte to the left. The
-- zero-extended read used by read_grev gives the same selected bytes.
theorem calldataStart (x : Word) (right : Octet) :
    let minus := x >>> 8
    let plus := x.extractLsb' 0 248 ++ right
    minus ^^^ ((minus ^^^ plus) &&& highBytes) =
      maskedDifference 0 x right := by
  simp only [maskedDifference, highBytes]
  bit_ext

-- The final read of each full rate block at offset 128 straddles
-- the next block. Only lane 16 belongs to this permutation.
theorem rateLane16 (left right : Octet) (data : BitVec 64) (nextBlock : BitVec 192) :
    (swapHalves (maskedDifference left (data ++ nextBlock) right) &&&
       (0xffffffffffffffff#256 <<< 192)) =
    swapHalves (maskedDifference 0 (data ++ (0 : BitVec 192)) 0) := by
  simp only [swapHalves, maskedDifference, highBytes, highHalves]
  simp only [BitVec.ofNat_eq_ofNat, BitVec.natCast_eq_ofNat]
  rw [L8.mul_lit_one _ 0x10001 16 rfl, L8.mul_lit_one _ 0x10001 16 rfl]
  all_goals bit_ext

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
  dsimp only
  generalize he : (0xffffffffffffffff#256 <<< (192 - 64*i.val)) = u
  generalize hf : (0xffffffffffffffff#256 <<< (192 - 64*j.val)) = v
  have huv := separate i j h
  rw [he, hf] at huv
  apply BitVec.eq_of_getLsbD_eq
  intro k hk
  have e := congrArg (fun z => z.getLsbD k) huv
  simp only [BitVec.getLsbD_and] at e
  simp only [BitVec.getLsbD_xor, BitVec.getLsbD_and, BitVec.getLsbD_or]
  revert e
  cases a.getLsbD k <;> cases x.getLsbD k <;> cases u.getLsbD k <;> cases v.getLsbD k <;> simp

#print axioms distinctSlots
#print axioms phaseZeroGaps
#print axioms pairedXor

-- V20 models the stack with its top at the head. In the last chi
-- the D load precedes A. No operation on the packed words changes.
private def exch {α : Type} [Inhabited α] (k : Nat) (s : List α) : List α :=
  (s.set 0 s[k]!).set k s[0]!

private inductive Term
  | input (i : Nat)
  | inv (x : Term)
  | shr64 (x : Term)
  | bor (x y : Term)
  | xor (x y : Term)
  deriving Inhabited, DecidableEq

private def copyTerm (n : Nat) (s : List Term) := s[n-1]! :: s
private def unary (op : Term → Term) (s : List Term) := op s[0]! :: s.drop 1
private def binary (op : Term → Term → Term) (s : List Term) :=
  op s[1]! s[0]! :: s.drop 2

-- Inputs 0..4 are A..E, 5..7 the three wrapped edge words,
-- and 8 the rotated round constant. Compare expression trees, so
-- the equivalence does not depend on specific numerical inputs.
private def chiRoute (last : Bool) : List Term :=
  let s := (if last then [7,6,5,0,3,4] else [7,3,6,5,0,4]).map Term.input
  let s := unary .inv (copyTerm (if last then 2 else 3) s)
  let s := binary .xor (binary .bor (copyTerm (if last then 4 else 5) s))
  let s := copyTerm (if last then 6 else 7) (.input 2 :: .input 1 :: s)
  let s := binary .xor (binary .bor (copyTerm 3 (unary .inv (copyTerm 3 s))))
  let s := copyTerm 4 (exch (if last then 5 else 6) s)
  let s := copyTerm 11 (copyTerm (if last then 9 else 6) s)
  let s := copyTerm 7 (copyTerm (if last then 9 else 10) s)
  let s := binary .xor (binary .bor s)
  let s := binary .xor (.input 8 :: copyTerm 1 s)
  let s := binary .xor (binary .bor (exch (if last then 10 else 11) s))
  let s := binary .xor (unary .shr64 (binary .bor (exch (if last then 6 else 7) s)))
  let s := binary .xor (binary .bor (copyTerm (if last then 5 else 6) (exch 8 s)))
  binary .xor (binary .bor (exch (if last then 7 else 4) (copyTerm 1 s)))

theorem lastChiOrder : chiRoute true =
    [0,1,3,4,5,2,6].map (fun i => (chiRoute false)[i]!) := by
  decide

-- Represent each untouched word by its original slot i in G,E,A,D,C,F,B.
-- Mark an XOR into the top word by adding 7. A completed block must
-- update each word exactly once and leave the return label (14) below G.
private def absorbSlot (s : List Nat) (i : Nat) : List Nat :=
  let s := if i == 6 then exch 7 (14 :: s) else exch (s.idxOf i) s
  let s := s.set 0 (s[0]! + 7)
  if i == 5 || i == 6 then s else exch (5-i) s

private def absorbOrder (b : Nat) : List Nat :=
  [[5,4,3,2,1,0,6], [5,3,2,1,4,0,6],
   [5,1,0,4,3,2,6], [4,3,2,1,5,0,6]][b%4]!

theorem cyclicAbsorb : ∀ b : Fin 4,
    (absorbOrder b.val).foldl absorbSlot [5,3,2,1,4,0,6] =
      [13,12,11,10,9,8,7,14] := by
  decide

theorem restoreOrder :
    [5,2,3,4,5].foldl (fun s i => exch i s) [6,5,3,2,1,4,0] =
      [6,5,4,3,2,1,0] := by
  decide

-- Both the complete 17-lane path and the three-lane suffix complete
-- the same rotation. The seven-lane prefix restores each temporary.
private def cycleSlot (prefixOnly : Bool) (s : List Nat) (i : Nat) : List Nat :=
  let j := s.idxOf i
  exch (if prefixOnly then j else 6-i) (exch j s)

theorem genericRestore :
    let initial := [6,5,3,2,1,4,0]
    let target := [6,5,4,3,2,1,0]
    [1,4,3,2,0,5,6].foldl (cycleSlot false) initial = target ∧
    [0,3,4,5].foldl (cycleSlot true) initial = initial ∧
    [4,3,2,1,6].foldl (cycleSlot false) initial = target := by
  decide

#print axioms genericRestore
#print axioms lastChiOrder
#print axioms cyclicAbsorb
#print axioms restoreOrder
end MLDSA.ShakePacking
