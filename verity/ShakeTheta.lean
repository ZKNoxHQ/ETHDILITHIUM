-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Std.Tactic.BVDecide

/-! Local arithmetic of gen_f1600_65.py's fifth theta correction.
    The memory window contains two zero lanes, a high sentinel bit
    and a 64-bit parity lane. The round uses the high product lane. -/
namespace MLDSA.ShakeTheta

abbrev Word := BitVec 256
abbrev Lane := BitVec 64

def operand (x : Lane) : Word := 0#128 ++ 0x8000000000000000#64 ++ x

-- MLOAD(48) spans the low 8 bytes of the MSTORE at 24, the
-- preserved 16-byte suffix of MSTORE(40, 2^63), and the top lane
-- of MSTORE(72, parity). The first region starts zero in a fresh call.
theorem scratchWindow (rho parity : Word) :
    let tail := (rho <<< 101).extractLsb' 0 64
    let sentinel := (0x8000000000000000#256).extractLsb' 0 128
    let x := parity.extractLsb' 192 64
    tail ++ sentinel ++ x = operand x := by
  simp only [operand]
  bv_decide

def multiplier : Word :=
  0xfffffffffffffffdfffffffffffffffdffffffffffffffffffffffffffffffff

theorem correctedLane (x : Lane) :
    let high : Word := 0xffffffffffffffff000000000000000000000000000000000000000000000000
    (operand x * multiplier) &&& high = (~~~ (x.rotateLeft 1)) ++ 0#192 := by
  have negMul : multiplier = -(0x2000000000000000200000000000000000000000000000001#256) := by decide
  simp only [negMul, BitVec.mul_neg, operand]
  bv_decide

#print axioms scratchWindow
#print axioms correctedLane
end MLDSA.ShakeTheta
