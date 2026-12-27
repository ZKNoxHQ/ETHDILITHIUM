-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Std.Tactic.BVDecide

/-! Packed arithmetic used by the Solidity and fused hint decoders.
    Adapted from Order.lean for four and eight rows, up to 32 live bytes.
    Run with Lean 4.36.0 via 'lean verity/Order4487.lean'. -/
namespace MLDSA4487.Hints

abbrev Word := BitVec 256
abbrev Byte := BitVec 8

def byteAt (x : Word) (i : Nat) : Byte := x.extractLsb' (8*i) 8

def countsOK (x : Word) (k : Nat) (omega : Byte) : Bool :=
  BitVec.ule (byteAt x 0) omega &&
    (List.range (k-1)).all fun i => BitVec.ule (byteAt x (i+1)) (byteAt x i)

def exactWidths (x d : Word) (k : Nat) : Bool :=
  (List.range k).all fun i => byteAt d i == byteAt x i - byteAt x (i+1)

def packedCounts (w : Word) (k : Nat) (omega : Byte) : Prop :=
  let x := w >>> (256-8*k)
  let d := x - (x >>> 8)
  (((((x ||| d) &&& 0x8080808080808080) == 0) && BitVec.ule (byteAt x 0) omega) = countsOK x k omega) ∧
    (countsOK x k omega = true → exactWidths x d k = true)

set_option maxHeartbeats 6000000

theorem counts44 (w : Word) : packedCounts w 4 80 := by
  simp [packedCounts, byteAt, countsOK, exactWidths, List.range_succ]
  bv_decide

theorem counts87 (w : Word) : packedCounts w 8 75 := by
  simp [packedCounts, byteAt, countsOK, exactWidths, List.range_succ]
  bv_decide

def ones : Word := 0x0101010101010101010101010101010101010101010101010101010101010101

def bits (n : Byte) : Word := n.zeroExtend 256 <<< 3

def mask (n : Byte) : Word := ~~~((~~~(0 : Word)) <<< bits n)

def packedOrder (n : Byte) (x : Word) : Bool :=
  let y := x >>> 8
  let d := x - y - ones
  ((~~~(x ^^^ (y ^^^ d))) &&& (mask n &&& (ones-1))) == 0

def strict (n : Byte) (x : Word) : Bool :=
  (List.range 31).all fun i =>
    BitVec.ule n (BitVec.ofNat 8 (i+1)) || BitVec.ult (byteAt x (i+1)) (byteAt x i)

theorem order (n : Byte) (w : Word) (h : n ≤ 32) : packedOrder n w = strict n w := by
  simp only [List.all_append, List.all_cons, List.all_nil, List.range_zero, packedOrder, bits, mask, strict, List.range_succ, byteAt, ones]
  bv_decide

def padded (n : Byte) (x : Word) : Word :=
  (x &&& mask n) ||| (((x &&& 255) * ones) <<< bits n)

theorem pad (n : Byte) (x : Word) (h : n ≤ 32) :
    (List.range 32).all (fun i =>
      byteAt (padded n x) i ==
        (if BitVec.ult (BitVec.ofNat 8 i) n then byteAt x i else byteAt x 0)) = true := by
  simp only [List.all_append, List.all_cons, List.all_nil, List.range_zero, padded, bits, mask, byteAt, List.range_succ, ones]
  bv_decide

#print axioms counts44
#print axioms counts87
#print axioms order
#print axioms pad

/-- The fused decoder discards the unused bytes of the ordering
    comparison with a shift, instead of an explicit mask. -/
def fusedOrder (n : Byte) (x : Word) : Bool :=
  let y := x >>> 8
  let d := x - y - ones
  (((~~~(x ^^^ (y ^^^ d))) &&& (ones-1)) <<< (256 - bits n)) == 0

theorem fused_order (n : Byte) (w : Word) (h : n ≤ 32) : fusedOrder n w = strict n w := by
  rw [← order n w h]
  simp only [fusedOrder, bits, packedOrder, mask, ones]
  bv_decide

/-- The last omega bytes are the index array in calldata order.
    Inspect three overlapping words, ignoring the first n indices. -/
def fusedPadding (omega : Nat) (n : Byte) (x : BitVec 640) : Prop :=
  let head := x.extractLsb' ((omega-32)*8) 256
  let middle := x.extractLsb' ((omega-64)*8) 256
  let tail := x.extractLsb' 0 256
  let s := bits n
  let t := (s - 256) * (if s > 255 then 1 else 0)
  let rest := BitVec.ofNat 256 (8*omega) - s
  let padding := (head <<< s) ||| (middle <<< t) ||| (tail &&& ~~~((~~~(0 : Word)) <<< rest))
  (padding == 0) = ((x &&& ~~~((~~~(0 : BitVec 640)) <<< rest)) == 0)

theorem padding44 (n : Byte) (x : BitVec 640) (h : n ≤ 80) : fusedPadding 80 n x := by
  simp only [fusedPadding, bits]
  bv_decide (config := { timeout := 120 })

theorem padding87 (n : Byte) (x : BitVec 640) (h : n ≤ 75) : fusedPadding 75 n x := by
  simp only [fusedPadding, bits]
  bv_decide (config := { timeout := 120 })

#print axioms fused_order
#print axioms padding44
#print axioms padding87
end MLDSA4487.Hints
