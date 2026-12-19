-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Std.Tactic.BVDecide

/-! Local arithmetic lemma for the specialized hint rows.
    x is a right-aligned big-endian prefix. Word underflow at its high
    end does not affect any observed bit. -/

namespace MLDSA65
def packedOK (n : Nat) (x : BitVec 256) : Bool :=
  let u := BitVec.ofNat 256 ((256^n - 1) / 255)
  let m := u - 1
  let y := x >>> 8
  let d := x - y - u
  ((x ^^^ (y ^^^ d)) &&& m) == m

def adjacent (x : BitVec 256) (i : Nat) : Bool :=
  BitVec.ult (x.extractLsb' (8*(i+1)) 8) (x.extractLsb' (8*i) 8)

def strict (n : Nat) (x : BitVec 256) : Bool :=
  (List.range (n-1)).all (adjacent x)

set_option maxHeartbeats 2000000
theorem validSizes (w : BitVec 256) :
    ([5,6,7,8,9,10,11,12,13] : List Nat).all (fun n =>
      let x := w >>> (256-8*n)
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
