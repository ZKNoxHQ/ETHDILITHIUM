-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import L8Lanes

/-! Local bit-vector proofs for the ML-DSA-87 packed norm check.
    Use full 256-bit additions and subtractions, including any borrow
    between lanes. This is the 20-bit, beta=120 checker used by packedWindow20. -/
namespace MLDSA87.Norm
set_option maxHeartbeats 40000000
abbrev Word := BitVec 256
abbrev Field := BitVec 20

def within (x : Field) : Bool := BitVec.ule 121 x && BitVec.ule x 1048455

def within3 (x : BitVec 60) : Bool :=
  within (x.extractLsb' 0 20) && within (x.extractLsb' 20 20) &&
    within (x.extractLsb' 40 20)

-- Each lane has four unused bits between positions 39 and 44.
def lane (x : BitVec 60) : BitVec 64 :=
  x.extractLsb' 40 20 ++ 0#4 ++ x.extractLsb' 0 40

def flags (v bias high : Word) : Word :=
  let mask : Word := 0x8000008000080000800000800008000080000080000800008000008000080000
  ((v + bias) &&& (high - v)) &&& mask

theorem laneFull0 (x : BitVec 60) (γ δ : Nat) (hO : γ = 0 ∧ δ = 1) :
    ((((lane x + 0xfff86ffff86fff87#64 + BitVec.ofNat 64 γ) &&&
        (0xfff870fff87fff87#64 + ~~~(lane x) + BitVec.ofNat 64 δ)) &&& 0x8000008000080000#64) = 0 ↔
      within3 x = true) ∧
    (within3 x = true → ((lane x).toNat + (0xfff86ffff86fff87#64 : BitVec 64).toNat + γ) / 2^64 = 1 ∧
      ((0xfff870fff87fff87#64 : BitVec 64).toNat + (~~~(lane x)).toNat + δ) / 2^64 = 1) := by
  obtain ⟨rfl, rfl⟩ := hO
  have hX := x.isLt
  have hl : (lane x).toNat = x.toNat % 2^40 + 2^44 * (x.toNat / 2^40) := by
    simp only [lane, L8.toNat_append', BitVec.extractLsb'_toNat, Nat.shiftRight_eq_div_pow, BitVec.toNat_ofNat]
    omega
  have hw : within3 x = true ↔ (121 ≤ x.toNat % 2^20 ∧ x.toNat % 2^20 ≤ 1048455 ∧
      121 ≤ x.toNat / 2^20 % 2^20 ∧ x.toNat / 2^20 % 2^20 ≤ 1048455 ∧
      121 ≤ x.toNat / 2^40 % 2^20 ∧ x.toNat / 2^40 % 2^20 ≤ 1048455) := by
    have e1 : (121 : BitVec 20).toNat = 121 := rfl
    have e2 : (1048455 : BitVec 20).toNat = 1048455 := rfl
    simp only [within3, within, Bool.and_eq_true, BitVec.ule_eq_decide, decide_eq_true_eq, e1, e2,
      BitVec.extractLsb'_toNat, Nat.shiftRight_eq_div_pow]
    simp only [Nat.pow_zero, Nat.div_one]
    omega
  rw [hw, L8.and_mask_zero _ _ [19, 39, 63] (by decide +kernel) (by decide)]
  simp only [List.forall_mem_cons, List.not_mem_nil, false_implies, implies_true, and_true,
    BitVec.getLsbD_and]
  have s4 : (0xfff86ffff86fff87#64 : BitVec 64).toNat = 0xfff86ffff86fff87 := rfl
  have s5 : (0xfff870fff87fff87#64 : BitVec 64).toNat = 0xfff870fff87fff87 := rfl
  simp only [L8.getLsbD_div, L8.toNat_add3 _ _ _ (by decide : (0 : Nat) ≤ 1),
    L8.toNat_add3 _ _ _ (by decide : (1 : Nat) ≤ 1), L8.toNat_not64, s4, s5, hl, L8.and_decide_false]
  generalize x.toNat = X at *
  have e1 : X % 2^40 = X % 2^20 + 2^20 * (X / 2^20 % 2^20) := by omega
  have e2 : X / 2^40 % 2^20 = X / 2^40 := by omega
  rw [e1, e2]
  have b0 : X % 2^20 < 2^20 := by omega
  have b1 : X / 2^20 % 2^20 < 2^20 := by omega
  have b2 : X / 2^40 < 2^20 := by omega
  generalize X % 2^20 = f0 at *
  generalize X / 2^20 % 2^20 = f1 at *
  generalize X / 2^40 = f2 at *
  omega

theorem laneFull (x : BitVec 60) (γ δ : Nat) (hO : γ = 1 ∧ δ = 1) :
    ((((lane x + 0xfff86ffff86fff86#64 + BitVec.ofNat 64 γ) &&&
        (0xfff870fff87fff87#64 + ~~~(lane x) + BitVec.ofNat 64 δ)) &&& 0x8000008000080000#64) = 0 ↔
      within3 x = true) ∧
    (within3 x = true → ((lane x).toNat + (0xfff86ffff86fff86#64 : BitVec 64).toNat + γ) / 2^64 = 1 ∧
      ((0xfff870fff87fff87#64 : BitVec 64).toNat + (~~~(lane x)).toNat + δ) / 2^64 = 1) := by
  obtain ⟨rfl, rfl⟩ := hO
  have hX := x.isLt
  have hl : (lane x).toNat = x.toNat % 2^40 + 2^44 * (x.toNat / 2^40) := by
    simp only [lane, L8.toNat_append', BitVec.extractLsb'_toNat, Nat.shiftRight_eq_div_pow, BitVec.toNat_ofNat]
    omega
  have hw : within3 x = true ↔ (121 ≤ x.toNat % 2^20 ∧ x.toNat % 2^20 ≤ 1048455 ∧
      121 ≤ x.toNat / 2^20 % 2^20 ∧ x.toNat / 2^20 % 2^20 ≤ 1048455 ∧
      121 ≤ x.toNat / 2^40 % 2^20 ∧ x.toNat / 2^40 % 2^20 ≤ 1048455) := by
    have e1 : (121 : BitVec 20).toNat = 121 := rfl
    have e2 : (1048455 : BitVec 20).toNat = 1048455 := rfl
    simp only [within3, within, Bool.and_eq_true, BitVec.ule_eq_decide, decide_eq_true_eq, e1, e2,
      BitVec.extractLsb'_toNat, Nat.shiftRight_eq_div_pow]
    simp only [Nat.pow_zero, Nat.div_one]
    omega
  rw [hw, L8.and_mask_zero _ _ [19, 39, 63] (by decide +kernel) (by decide)]
  simp only [List.forall_mem_cons, List.not_mem_nil, false_implies, implies_true, and_true,
    BitVec.getLsbD_and]
  have s4 : (0xfff86ffff86fff86#64 : BitVec 64).toNat = 0xfff86ffff86fff86 := rfl
  have s5 : (0xfff870fff87fff87#64 : BitVec 64).toNat = 0xfff870fff87fff87 := rfl
  simp only [L8.getLsbD_div, L8.toNat_add3 _ _ _ (by decide : (0 : Nat) ≤ 1),
    L8.toNat_add3 _ _ _ (by decide : (1 : Nat) ≤ 1), L8.toNat_not64, s4, s5, hl, L8.and_decide_false]
  generalize x.toNat = X at *
  have e1 : X % 2^40 = X % 2^20 + 2^20 * (X / 2^20 % 2^20) := by omega
  have e2 : X / 2^40 % 2^20 = X / 2^40 := by omega
  rw [e1, e2]
  have b0 : X % 2^20 < 2^20 := by omega
  have b1 : X / 2^20 % 2^20 < 2^20 := by omega
  have b2 : X / 2^40 < 2^20 := by omega
  generalize X % 2^20 = f0 at *
  generalize X / 2^20 % 2^20 = f1 at *
  generalize X / 2^40 = f2 at *
  omega

theorem full (a b c d : BitVec 60) :
    let v := lane d ++ lane c ++ lane b ++ lane a
    let bias := 0xfff86ffff86fff86fff86ffff86fff86fff86ffff86fff86fff86ffff86fff87
    let high := 0xfff870fff87fff87fff870fff87fff87fff870fff87fff87fff870fff87fff87
    (flags v bias high == 0) = (within3 a && within3 b && within3 c && within3 d) := by
  unfold flags
  dsimp only
  have hB : (0xfff86ffff86fff86fff86ffff86fff86fff86ffff86fff86fff86ffff86fff87 : Word) =
    0xfff86ffff86fff86#64 ++ 0xfff86ffff86fff86#64 ++ 0xfff86ffff86fff86#64 ++ 0xfff86ffff86fff87#64 := by
    decide +kernel
  have hH : (0xfff870fff87fff87fff870fff87fff87fff870fff87fff87fff870fff87fff87 : Word) =
    0xfff870fff87fff87#64 ++ 0xfff870fff87fff87#64 ++ 0xfff870fff87fff87#64 ++ 0xfff870fff87fff87#64 := by
    decide +kernel
  have hM : (0x8000008000080000800000800008000080000080000800008000008000080000 : Word) =
    0x8000008000080000#64 ++ 0x8000008000080000#64 ++ 0x8000008000080000#64 ++ 0x8000008000080000#64 := by
    decide +kernel
  rw [hB, hH, hM, BitVec.sub_eq_add_neg, BitVec.neg_eq_not_add, ← BitVec.add_assoc,
    ← BitVec.add_zero (_ + (_ ++ _ ++ _ ++ _)), L8.append_not, L8.append_not, L8.append_not]
  rw [L8.append_add3 _ _ _ _ 0 (by decide), L8.append_add3 _ _ _ _ 1 (by decide)]
  rw [L8.append_add3, L8.append_add3, L8.append_add3, L8.append_add3]
  simp only [L8.append_and]
  apply Bool.eq_iff_iff.mpr
  rw [beq_iff_eq, L8.append_eq_zero, L8.append_eq_zero, L8.append_eq_zero]
  simp only [Bool.and_eq_true]
  exact L8.chain4 (laneFull0 a 0 1 ⟨rfl, rfl⟩).1 (fun h => (laneFull b _ _ h).1)
    (fun h => (laneFull c _ _ h).1) (fun h => (laneFull d _ _ h).1)
    (fun w => (laneFull0 a 0 1 ⟨rfl, rfl⟩).2 w) (fun h w => (laneFull b _ _ h).2 w)
    (fun h w => (laneFull c _ _ h).2 w)
  all_goals (repeat (first | decide | apply L8.carry_le))

theorem laneTail0 (x : Field) (γ δ : Nat) (hO : γ = 0 ∧ δ = 1) :
    ((((x.setWidth 64 + 0xffffffffffffff87#64 + BitVec.ofNat 64 γ) &&&
        (0x00000000000fff87#64 + ~~~(x.setWidth 64) + BitVec.ofNat 64 δ)) &&& 0x8000008000080000#64) = 0 ↔
      within x = true) ∧
    (within x = true → ((x.setWidth 64).toNat + (0xffffffffffffff87#64 : BitVec 64).toNat + γ) / 2^64 = 1 ∧
      ((0x00000000000fff87#64 : BitVec 64).toNat + (~~~(x.setWidth 64)).toNat + δ) / 2^64 = 1) := by
  obtain ⟨rfl, rfl⟩ := hO
  have hX := x.isLt
  have hl : (x.setWidth 64).toNat = x.toNat := by
    rw [BitVec.toNat_setWidth]; exact Nat.mod_eq_of_lt (by omega)
  have hw : within x = true ↔ (121 ≤ x.toNat ∧ x.toNat ≤ 1048455) := by
    have e1 : (121 : BitVec 20).toNat = 121 := rfl
    have e2 : (1048455 : BitVec 20).toNat = 1048455 := rfl
    simp only [within, Bool.and_eq_true, BitVec.ule_eq_decide, decide_eq_true_eq, e1, e2]
  rw [hw, L8.and_mask_zero _ _ [19, 39, 63] (by decide +kernel) (by decide)]
  simp only [List.forall_mem_cons, List.not_mem_nil, false_implies, implies_true, and_true,
    BitVec.getLsbD_and]
  have s4 : (0xffffffffffffff87#64 : BitVec 64).toNat = 0xffffffffffffff87 := rfl
  have s5 : (0x00000000000fff87#64 : BitVec 64).toNat = 0x00000000000fff87 := rfl
  simp only [L8.getLsbD_div, L8.toNat_add3 _ _ _ (by decide : (0 : Nat) ≤ 1),
    L8.toNat_add3 _ _ _ (by decide : (1 : Nat) ≤ 1), L8.toNat_not64, s4, s5, hl, L8.and_decide_false]
  generalize x.toNat = X at *
  omega

theorem laneTail (x : Field) (γ δ : Nat) (hO : γ = 1 ∧ δ = 1) :
    ((((x.setWidth 64 + 0xffffffffffffff86#64 + BitVec.ofNat 64 γ) &&&
        (0x00000000000fff87#64 + ~~~(x.setWidth 64) + BitVec.ofNat 64 δ)) &&& 0x8000008000080000#64) = 0 ↔
      within x = true) ∧
    (within x = true → ((x.setWidth 64).toNat + (0xffffffffffffff86#64 : BitVec 64).toNat + γ) / 2^64 = 1 ∧
      ((0x00000000000fff87#64 : BitVec 64).toNat + (~~~(x.setWidth 64)).toNat + δ) / 2^64 = 1) := by
  obtain ⟨rfl, rfl⟩ := hO
  have hX := x.isLt
  have hl : (x.setWidth 64).toNat = x.toNat := by
    rw [BitVec.toNat_setWidth]; exact Nat.mod_eq_of_lt (by omega)
  have hw : within x = true ↔ (121 ≤ x.toNat ∧ x.toNat ≤ 1048455) := by
    have e1 : (121 : BitVec 20).toNat = 121 := rfl
    have e2 : (1048455 : BitVec 20).toNat = 1048455 := rfl
    simp only [within, Bool.and_eq_true, BitVec.ule_eq_decide, decide_eq_true_eq, e1, e2]
  rw [hw, L8.and_mask_zero _ _ [19, 39, 63] (by decide +kernel) (by decide)]
  simp only [List.forall_mem_cons, List.not_mem_nil, false_implies, implies_true, and_true,
    BitVec.getLsbD_and]
  have s4 : (0xffffffffffffff86#64 : BitVec 64).toNat = 0xffffffffffffff86 := rfl
  have s5 : (0x00000000000fff87#64 : BitVec 64).toNat = 0x00000000000fff87 := rfl
  simp only [L8.getLsbD_div, L8.toNat_add3 _ _ _ (by decide : (0 : Nat) ≤ 1),
    L8.toNat_add3 _ _ _ (by decide : (1 : Nat) ≤ 1), L8.toNat_not64, s4, s5, hl, L8.and_decide_false]
  generalize x.toNat = X at *
  omega

theorem tail (a b c d : Field) :
    let v := d.setWidth 64 ++ c.setWidth 64 ++ b.setWidth 64 ++ a.setWidth 64
    let bias := 0xffffffffffffff86ffffffffffffff86ffffffffffffff86ffffffffffffff87
    let high := 0x00000000000fff8700000000000fff8700000000000fff8700000000000fff87
    (flags v bias high == 0) = (within a && within b && within c && within d) := by
  unfold flags
  dsimp only
  have hB : (0xffffffffffffff86ffffffffffffff86ffffffffffffff86ffffffffffffff87 : Word) =
    0xffffffffffffff86#64 ++ 0xffffffffffffff86#64 ++ 0xffffffffffffff86#64 ++ 0xffffffffffffff87#64 := by
    decide +kernel
  have hH : (0x00000000000fff8700000000000fff8700000000000fff8700000000000fff87 : Word) =
    0x00000000000fff87#64 ++ 0x00000000000fff87#64 ++ 0x00000000000fff87#64 ++ 0x00000000000fff87#64 := by
    decide +kernel
  have hM : (0x8000008000080000800000800008000080000080000800008000008000080000 : Word) =
    0x8000008000080000#64 ++ 0x8000008000080000#64 ++ 0x8000008000080000#64 ++ 0x8000008000080000#64 := by
    decide +kernel
  rw [hB, hH, hM, BitVec.sub_eq_add_neg, BitVec.neg_eq_not_add, ← BitVec.add_assoc,
    ← BitVec.add_zero (_ + (_ ++ _ ++ _ ++ _)), L8.append_not, L8.append_not, L8.append_not]
  rw [L8.append_add3 _ _ _ _ 0 (by decide), L8.append_add3 _ _ _ _ 1 (by decide)]
  rw [L8.append_add3, L8.append_add3, L8.append_add3, L8.append_add3]
  simp only [L8.append_and]
  apply Bool.eq_iff_iff.mpr
  rw [beq_iff_eq, L8.append_eq_zero, L8.append_eq_zero, L8.append_eq_zero]
  simp only [Bool.and_eq_true]
  exact L8.chain4 (laneTail0 a 0 1 ⟨rfl, rfl⟩).1 (fun h => (laneTail b _ _ h).1)
    (fun h => (laneTail c _ _ h).1) (fun h => (laneTail d _ _ h).1)
    (fun w => (laneTail0 a 0 1 ⟨rfl, rfl⟩).2 w) (fun h w => (laneTail b _ _ h).2 w)
    (fun h w => (laneTail c _ _ h).2 w)
  all_goals (repeat (first | decide | apply L8.carry_le))

#print axioms full
#print axioms tail
end MLDSA87.Norm
