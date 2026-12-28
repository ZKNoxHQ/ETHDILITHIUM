-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import L8Bits
import L8Lanes

/-! Local bit-vector proofs for the ML-DSA-44 packed norm check.
    Use full 256-bit additions and subtractions, including any borrow
    between lanes. check_packed44.py checks the bit permutation and
    compares the constants with the generated program. -/
namespace MLDSA44.Norm
set_option maxHeartbeats 40000000
abbrev Word := BitVec 256
abbrev Field := BitVec 18

def within (x : Field) : Bool := BitVec.ule 79 x && BitVec.ule x 262065

def within3 (x : BitVec 54) : Bool :=
  within (x.extractLsb' 0 18) && within (x.extractLsb' 18 18) &&
    within (x.extractLsb' 36 18)

def flags (v bias : Word) : Word :=
  let high := 0x3ffb1ffec403ffb13ffb1ffec403ffb13ffb1ffec403ffb13ffb1ffec403ffb1
  let mask : Word := 0x4000100000040000400010000004000040001000000400004000100000040000
  ((v + bias) ^^^ (high - v)) &&& mask

-- Keep the low field at bit 0 and the next two at 26 and 44.
def lane (x : BitVec 54) : BitVec 64 :=
  0#2 ++ x.extractLsb' 18 36 ++ 0#8 ++ x.extractLsb' 0 18

/-- One lane of `full`: with canonical carries in, the three flag bits vanish iff the
    three fields are in range, and then the carries out are canonical. -/
theorem laneFull (x : BitVec 54) (γ δ : Nat) (hO : γ = 0 ∧ δ = 1) :
    ((((lane x + 0x7ffb0ffec407ffb1#64 + BitVec.ofNat 64 γ) ^^^
        (0x3ffb1ffec403ffb1#64 + ~~~(lane x) + BitVec.ofNat 64 δ)) &&& 0x4000100000040000#64) = 0 ↔
      within3 x = true) ∧
    (within3 x = true → ((lane x).toNat + (0x7ffb0ffec407ffb1#64 : BitVec 64).toNat + γ) / 2^64 = 0 ∧
      ((0x3ffb1ffec403ffb1#64 : BitVec 64).toNat + (~~~(lane x)).toNat + δ) / 2^64 = 1) := by
  obtain ⟨rfl, rfl⟩ := hO
  have hX := x.isLt
  have hl : (lane x).toNat = x.toNat % 2^18 + 2^26 * (x.toNat / 2^18) := by
    simp only [lane, L8.toNat_append', BitVec.extractLsb'_toNat, Nat.shiftRight_eq_div_pow, BitVec.toNat_ofNat]
    omega
  have hw : within3 x = true ↔ (79 ≤ x.toNat % 2^18 ∧ x.toNat % 2^18 ≤ 262065 ∧
      79 ≤ x.toNat / 2^18 % 2^18 ∧ x.toNat / 2^18 % 2^18 ≤ 262065 ∧
      79 ≤ x.toNat / 2^36 % 2^18 ∧ x.toNat / 2^36 % 2^18 ≤ 262065) := by
    have e1 : (79 : BitVec 18).toNat = 79 := rfl
    have e2 : (262065 : BitVec 18).toNat = 262065 := rfl
    simp only [within3, within, Bool.and_eq_true, BitVec.ule_eq_decide, decide_eq_true_eq, e1, e2,
      BitVec.extractLsb'_toNat, Nat.shiftRight_eq_div_pow]
    simp only [Nat.pow_zero, Nat.div_one]
    omega
  rw [hw, L8.and_mask_zero _ _ [18, 44, 62] (by decide +kernel) (by decide)]
  simp only [List.forall_mem_cons, List.not_mem_nil, false_implies, implies_true, and_true,
    BitVec.getLsbD_xor]
  have s4 : (0x7ffb0ffec407ffb1#64 : BitVec 64).toNat = 0x7ffb0ffec407ffb1 := rfl
  have s5 : (0x3ffb1ffec403ffb1#64 : BitVec 64).toNat = 0x3ffb1ffec403ffb1 := rfl
  simp only [L8.getLsbD_div, L8.toNat_add3 _ _ _ (by decide : (0 : Nat) ≤ 1),
    L8.toNat_add3 _ _ _ (by decide : (1 : Nat) ≤ 1), L8.toNat_not64, s4, s5, hl, L8.xor_decide_false]
  generalize x.toNat = X at *
  have e1 : X / 2^18 = X / 2^18 % 2^18 + 2^18 * (X / 2^36) := by omega
  have e2 : X / 2^36 % 2^18 = X / 2^36 := by omega
  rw [e1, e2]
  have b0 : X % 2^18 < 2^18 := by omega
  have b1 : X / 2^18 % 2^18 < 2^18 := by omega
  have b2 : X / 2^36 < 2^18 := by omega
  generalize X % 2^18 = f0 at *
  generalize X / 2^18 % 2^18 = f1 at *
  generalize X / 2^36 = f2 at *
  omega

theorem full (a b c d : BitVec 54) :
    let v := lane d ++ lane c ++ lane b ++ lane a
    let bias := 0x7ffb0ffec407ffb17ffb0ffec407ffb17ffb0ffec407ffb17ffb0ffec407ffb1
    (flags v bias == 0) = (within3 a && within3 b && within3 c && within3 d) := by
  unfold flags
  dsimp only
  have hB : (0x7ffb0ffec407ffb17ffb0ffec407ffb17ffb0ffec407ffb17ffb0ffec407ffb1 : Word) =
    0x7ffb0ffec407ffb1#64 ++ 0x7ffb0ffec407ffb1#64 ++ 0x7ffb0ffec407ffb1#64 ++ 0x7ffb0ffec407ffb1#64 := by
    decide +kernel
  have hH : (0x3ffb1ffec403ffb13ffb1ffec403ffb13ffb1ffec403ffb13ffb1ffec403ffb1 : Word) =
    0x3ffb1ffec403ffb1#64 ++ 0x3ffb1ffec403ffb1#64 ++ 0x3ffb1ffec403ffb1#64 ++ 0x3ffb1ffec403ffb1#64 := by
    decide +kernel
  have hM : (0x4000100000040000400010000004000040001000000400004000100000040000 : Word) =
    0x4000100000040000#64 ++ 0x4000100000040000#64 ++ 0x4000100000040000#64 ++ 0x4000100000040000#64 := by
    decide +kernel
  rw [hB, hH, hM, BitVec.sub_eq_add_neg, BitVec.neg_eq_not_add, ← BitVec.add_assoc,
    ← BitVec.add_zero (_ + (_ ++ _ ++ _ ++ _)), L8.append_not, L8.append_not, L8.append_not]
  rw [L8.append_add3 _ _ _ _ 0 (by decide), L8.append_add3 _ _ _ _ 1 (by decide)]
  rw [L8.append_add3, L8.append_add3, L8.append_add3, L8.append_add3]
  simp only [L8.append_xor, L8.append_and]
  apply Bool.eq_iff_iff.mpr
  rw [beq_iff_eq, L8.append_eq_zero, L8.append_eq_zero, L8.append_eq_zero]
  simp only [Bool.and_eq_true]
  exact L8.chain4 (laneFull a 0 1 ⟨rfl, rfl⟩).1 (fun h => (laneFull b _ _ h).1)
    (fun h => (laneFull c _ _ h).1) (fun h => (laneFull d _ _ h).1)
    (fun w => (laneFull a 0 1 ⟨rfl, rfl⟩).2 w) (fun h w => (laneFull b _ _ h).2 w)
    (fun h w => (laneFull c _ _ h).2 w)
  all_goals (repeat (first | decide | apply L8.carry_le))

/-- One lane of `tail`. -/
theorem laneTail (x : Field) (γ δ : Nat) (hO : γ = 0 ∧ δ = 1) :
    ((((x.setWidth 64 + 0x800010000407ffb1#64 + BitVec.ofNat 64 γ) ^^^
        (0x3ffb1ffec403ffb1#64 + ~~~(x.setWidth 64) + BitVec.ofNat 64 δ)) &&& 0x4000100000040000#64) = 0 ↔
      within x = true) ∧
    (within x = true → ((x.setWidth 64).toNat + (0x800010000407ffb1#64 : BitVec 64).toNat + γ) / 2^64 = 0 ∧
      ((0x3ffb1ffec403ffb1#64 : BitVec 64).toNat + (~~~(x.setWidth 64)).toNat + δ) / 2^64 = 1) := by
  obtain ⟨rfl, rfl⟩ := hO
  have hX := x.isLt
  have hl : (x.setWidth 64).toNat = x.toNat := by
    rw [BitVec.toNat_setWidth]; exact Nat.mod_eq_of_lt (by omega)
  have hw : within x = true ↔ (79 ≤ x.toNat ∧ x.toNat ≤ 262065) := by
    have e1 : (79 : BitVec 18).toNat = 79 := rfl
    have e2 : (262065 : BitVec 18).toNat = 262065 := rfl
    simp only [within, Bool.and_eq_true, BitVec.ule_eq_decide, decide_eq_true_eq, e1, e2]
  rw [hw, L8.and_mask_zero _ _ [18, 44, 62] (by decide +kernel) (by decide)]
  simp only [List.forall_mem_cons, List.not_mem_nil, false_implies, implies_true, and_true,
    BitVec.getLsbD_xor]
  have s4 : (0x800010000407ffb1#64 : BitVec 64).toNat = 0x800010000407ffb1 := rfl
  have s5 : (0x3ffb1ffec403ffb1#64 : BitVec 64).toNat = 0x3ffb1ffec403ffb1 := rfl
  simp only [L8.getLsbD_div, L8.toNat_add3 _ _ _ (by decide : (0 : Nat) ≤ 1),
    L8.toNat_add3 _ _ _ (by decide : (1 : Nat) ≤ 1), L8.toNat_not64, s4, s5, hl, L8.xor_decide_false]
  generalize x.toNat = X at *
  omega

theorem tail (a b c d : Field) :
    let v := d.setWidth 64 ++ c.setWidth 64 ++ b.setWidth 64 ++ a.setWidth 64
    let bias := 0x800010000407ffb1800010000407ffb1800010000407ffb1800010000407ffb1
    (flags v bias == 0) = (within a && within b && within c && within d) := by
  unfold flags
  dsimp only
  have hB : (0x800010000407ffb1800010000407ffb1800010000407ffb1800010000407ffb1 : Word) =
    0x800010000407ffb1#64 ++ 0x800010000407ffb1#64 ++ 0x800010000407ffb1#64 ++ 0x800010000407ffb1#64 := by
    decide +kernel
  have hH : (0x3ffb1ffec403ffb13ffb1ffec403ffb13ffb1ffec403ffb13ffb1ffec403ffb1 : Word) =
    0x3ffb1ffec403ffb1#64 ++ 0x3ffb1ffec403ffb1#64 ++ 0x3ffb1ffec403ffb1#64 ++ 0x3ffb1ffec403ffb1#64 := by
    decide +kernel
  have hM : (0x4000100000040000400010000004000040001000000400004000100000040000 : Word) =
    0x4000100000040000#64 ++ 0x4000100000040000#64 ++ 0x4000100000040000#64 ++ 0x4000100000040000#64 := by
    decide +kernel
  rw [hB, hH, hM, BitVec.sub_eq_add_neg, BitVec.neg_eq_not_add, ← BitVec.add_assoc,
    ← BitVec.add_zero (_ + (_ ++ _ ++ _ ++ _)), L8.append_not, L8.append_not, L8.append_not]
  rw [L8.append_add3 _ _ _ _ 0 (by decide), L8.append_add3 _ _ _ _ 1 (by decide)]
  rw [L8.append_add3, L8.append_add3, L8.append_add3, L8.append_add3]
  simp only [L8.append_xor, L8.append_and]
  apply Bool.eq_iff_iff.mpr
  rw [beq_iff_eq, L8.append_eq_zero, L8.append_eq_zero, L8.append_eq_zero]
  simp only [Bool.and_eq_true]
  exact L8.chain4 (laneTail a 0 1 ⟨rfl, rfl⟩).1 (fun h => (laneTail b _ _ h).1)
    (fun h => (laneTail c _ _ h).1) (fun h => (laneTail d _ _ h).1)
    (fun w => (laneTail a 0 1 ⟨rfl, rfl⟩).2 w) (fun h w => (laneTail b _ _ h).2 w)
    (fun h w => (laneTail c _ _ h).2 w)
  all_goals (repeat (first | decide | apply L8.carry_le))

-- Two loads at offsets 0 and 2. Only nine triples in the second
-- load are selected. The six earlier bytes need not be zero.
def reverse24 (t : BitVec 24) : BitVec 24 :=
  t.extractLsb' 0 8 ++ t.extractLsb' 8 8 ++ t.extractLsb' 16 8

theorem gather (mid : Word) (dirty : BitVec 16) :
    let left := dirty ++ mid.extractLsb' 16 240
    let mask : Word := 0xff0000ff0000ff0000ff0000ff0000ff0000ff0000ff0000ff00
    let swapped := mid ^^^ (((left ^^^ mid) &&& mask) * (65537 : Word))
    (List.range 9).all (fun i =>
      swapped.extractLsb' (8+24*i) 24 == reverse24 (mid.extractLsb' (8+24*i) 24)) = true := by
  dsimp only
  simp only [BitVec.ofNat_eq_ofNat, BitVec.natCast_eq_ofNat]
  rw [L8.mul_lit_one _ 65537 16 rfl (by bit_ext)]
  simp only [List.range_succ, List.range_zero, List.nil_append, List.all_cons, List.all_nil,
    List.all_append, Bool.and_true, Bool.and_eq_true, beq_iff_eq, reverse24]
  refine ⟨⟨⟨⟨⟨⟨⟨⟨?_, ?_⟩, ?_⟩, ?_⟩, ?_⟩, ?_⟩, ?_⟩, ?_⟩, ?_⟩ <;> bit_ext

#print axioms gather
#print axioms full
#print axioms tail
end MLDSA44.Norm
