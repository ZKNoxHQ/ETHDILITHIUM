-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import L8Bits

/-! Local arithmetic of gen_f1600_65.py's fifth theta correction.
    The memory window contains two zero lanes, a high sentinel bit
    and a 64-bit parity lane. The round uses the high product lane. -/
namespace MLDSA.ShakeTheta
set_option maxHeartbeats 40000000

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
  bit_ext

def multiplier : Word :=
  0xfffffffffffffffdfffffffffffffffdffffffffffffffffffffffffffffffff

theorem correctedLane (x : Lane) :
    let high : Word := 0xffffffffffffffff000000000000000000000000000000000000000000000000
    (operand x * multiplier) &&& high = (~~~ (x.rotateLeft 1)) ++ 0#192 := by
  have negMul : multiplier = -(0x2000000000000000200000000000000000000000000000001#256) := by decide
  simp only [negMul, BitVec.mul_neg]
  rw [show (0x2000000000000000200000000000000000000000000000001#256) =
    BitVec.ofNat 256 (2^193 + 2^129 + 1) from rfl, L8.mul_ofNat_add, L8.mul_ofNat_add,
    L8.mul_ofNat_pow, L8.mul_ofNat_pow, L8.mul_ofNat_one]
  rw [L8.add_disjoint ((_ : BitVec 256) <<< 193) ((_ : BitVec 256) <<< 129) (by simp only [operand]; bit_ext),
    L8.add_disjoint ((_ : BitVec 256) ||| _) (operand x) (by simp only [operand]; bit_ext)]
  generalize hP : (operand x <<< 193 ||| operand x <<< 129) ||| operand x = P
  have hm : ∀ z : Word, z &&& (0xffffffffffffffff000000000000000000000000000000000000000000000000 : Word) =
      (z >>> 192).setWidth 64 ++ 0#192 := by intro z; bit_ext
  have h127 : ((~~~P) >>> 127).setWidth 1 = 0#1 := by subst hP; simp only [operand]; bit_ext
  have hc : (~~~P + 1#256) >>> 192 = (~~~P) >>> 192 := by
    have t := congrArg BitVec.toNat h127
    generalize ~~~P = A at *
    apply BitVec.eq_of_toNat_eq
    have := A.isLt
    simp only [BitVec.toNat_ushiftRight, BitVec.toNat_add, BitVec.toNat_setWidth, BitVec.toNat_ofNat,
      Nat.shiftRight_eq_div_pow] at t ⊢
    omega
  rw [hm, BitVec.neg_eq_not_add, hc, BitVec.rotateLeft_def]
  subst hP
  simp only [operand]
  bit_ext

#print axioms scratchWindow
#print axioms correctedLane
end MLDSA.ShakeTheta
