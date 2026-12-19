-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Std.Tactic.BVDecide

/-! Local arithmetic lemma for the specialized hint rows.
    The row is the low n bytes of x, in big-endian order. Arbitrary
    preceding bytes do not affect any observed bit. -/

namespace MLDSA65
def packedOK (n : Nat) (x : BitVec 256) : Bool :=
  let u := BitVec.ofNat 256 ((256^n - 1) / 255)
  let m := u - 1
  let y := x >>> 8
  let d := x - y - u
  ((~~~(x ^^^ (y ^^^ d))) &&& m) == 0

def adjacent (x : BitVec 256) (i : Nat) : Bool :=
  BitVec.ult (x.extractLsb' (8*(i+1)) 8) (x.extractLsb' (8*i) 8)

def strict (n : Nat) (x : BitVec 256) : Bool :=
  (List.range (n-1)).all (adjacent x)

set_option maxHeartbeats 2000000
theorem validSizes (w : BitVec 256) :
    ([5,6,7,8,9,10,11,12,13] : List Nat).all (fun n =>
      let x := w
      packedOK n x == strict n x) = true := by
  simp [packedOK, strict, List.range_succ, adjacent]
  all_goals bv_decide

/-! Each byte of the right-aligned cumulative counters gives the end of
    one row. Byte zero here is the low byte, the final cumulative weight.
    Decode all widths at once and check that all original and decoded
    bytes have their top bit clear. -/
def counter (x : BitVec 256) (i : Nat) := x.extractLsb' (8*i) 8

def validCounts (x : BitVec 256) : Bool :=
  BitVec.ule (counter x 0) 55 &&
    (List.range 5).all fun i => BitVec.ule (counter x (i+1)) (counter x i)

def exactWidths (x d : BitVec 256) : Bool :=
  (List.range 6).all fun i => counter d i == counter x i - counter x (i+1)

set_option maxHeartbeats 3000000
theorem widths_ok (w : BitVec 256) :
    let x := w >>> 208
    let d := x - (x >>> 8)
    (((((x ||| d) &&& 0x808080808080) == 0) && BitVec.ule (counter x 0) 55) = validCounts x) ∧
      (validCounts x = true → exactWidths x d = true) := by
  simp [counter, validCounts, exactWidths, List.range_succ]
  bv_decide
end MLDSA65

namespace MLDSA65
/-- The fallback uses seventeen copies of 1 in the subtraction. Restrict
    the observed carry bits to the live row before testing for zero. -/
def maskedOrder (n : Nat) (x : BitVec 256) : Bool :=
  let u := (0x101010101010101010101010101010101 : BitVec 256)
  let m := ~~~((~~~(0 : BitVec 256)) <<< (8*n))
  let y := x >>> 8
  let d := x - y - u
  ((~~~(x ^^^ (y ^^^ d))) &&& (m &&& (u-1))) == 0

def pad17 (n : Nat) (x : BitVec 256) : BitVec 256 :=
  let u := (0x101010101010101010101010101010101 : BitVec 256)
  let m := ~~~((~~~(0 : BitVec 256)) <<< (8*n))
  (x &&& m) ||| (((x &&& 255) * u) <<< (8*n))

set_option maxHeartbeats 6000000 in
theorem fallbackOrder (w : BitVec 256) :
    ([12,13,14,15,16,17] : List Nat).all (fun n =>
      maskedOrder n w == strict n w) = true := by
  simp [maskedOrder, strict, List.range_succ, adjacent]
  all_goals bv_decide

/- Each extra byte selected by the fallback is the last live index,
    and all original bytes are preserved. Repeated bits are idempotent under OR. -/
set_option maxHeartbeats 6000000 in
theorem fallbackPad (w : BitVec 256) :
    ([12,13,14,15,16,17] : List Nat).all (fun n =>
      (List.range 17).all (fun i =>
        (pad17 n w).extractLsb' (8*i) 8 == w.extractLsb' (if i < n then 8*i else 0) 8)) = true := by
  simp [pad17, List.range_succ]
  all_goals bv_decide

#print axioms fallbackOrder
#print axioms fallbackPad
end MLDSA65

namespace MLDSA65
/-- The fused decoder uses the full-word borrow test and discards all
    except the n low bytes by shifting into the high end of a word. -/
def fusedOrder (n : Nat) (x : BitVec 256) : Bool :=
  let u := (0x0101010101010101010101010101010101010101010101010101010101010101 : BitVec 256)
  let y := x >>> 8
  let d := x - y - u
  (((~~~(x ^^^ (y ^^^ d))) &&& (u-1)) <<< (256 - n*8)) == 0

set_option maxHeartbeats 32000000 in
set_option maxRecDepth 8192 in
theorem fusedOrder_ok (w : BitVec 256) :
    (List.range 32).all (fun n => fusedOrder n w == strict n w) = true := by
  simp [fusedOrder, strict, List.range_succ, adjacent]
  all_goals bv_decide

#print axioms fusedOrder_ok
end MLDSA65
