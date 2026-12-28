/- SPDX-License-Identifier: MIT
   L6c: facts for the runs of expandKey on wire keys with derived polynomials: the template as the
   bytecode writes it (`tplMemRaw`), the length word of the calldata, the bits of the mask. -/
import L6c.Model
import MLDSA.KS.Wire.VBase

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host
open MLDSA.KS.Dec (bt)

/-- The template as the bytecode writes it: the lanes are the byte reversals of the word of rho. -/
def tplMemRaw (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a : Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (mstore (writeMem Mpre 0x460 ((List.range 800).map fun i => (cd (cdsize + i)).toNat))
    0x460 (wshr 192 (sw32 (sw16 (sw8 (cdword cd a)))))) 0x480 (wand (wshr 128 (sw32 (sw16 (sw8 (cdword cd a))))) M64))
    0x4a0 (wand (wshr 64 (sw32 (sw16 (sw8 (cdword cd a))))) M64)) 0x4c0 (sw32lo (sw16 (sw8 (cdword cd a)))))
    0x6e0 0x8000000000000000

theorem tplMemRaw_eq (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a : Nat) :
    tplMemRaw Mpre cd cdsize a = tplMem Mpre cd cdsize a := by
  obtain ⟨e0, e1, e2, e3⟩ := lane_rev cd a
  unfold tplMemRaw tplMem
  rw [e0, e1, e2, e3]

theorem expandHead_len (cd : Nat → UInt8) (n : Nat) (hn : n < 2^256)
    (h : ∀ i, i < 68 → (cd i).toNat = (expandHead n).getD i 0) : cdword cd 36 = n := by
  apply Rec.wordAt_bytes _ _ _ hn
  intro j hj
  rw [h (36 + j) (by omega)]
  unfold expandHead
  rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp [wbytes_length]), ← List.getD_eq_getElem?_getD]
  simp only [List.length_append, wbytes_length, List.length_cons, List.length_nil]
  rw [show 36 + j - (0 + 1 + 1 + 1 + 1 + 32) = j by omega, wbytes_getD _ _ hj]

theorem mask_bit (cd : Nat → UInt8) (a : Nat) :
    (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand 23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword cd a)))) 1) ≠ 0)) = mbit ((cd (a + 1)).toNat * 256 + (cd (a + 2)).toNat) := by
  rw [show wsub 256 (wand 23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8) = 240 by decide +kernel,
    cdword_mask2]
  have hM : (cd (a + 1)).toNat * 256 + (cd (a + 2)).toNat < 2^16 := by
    have := (cd (a + 1)).toNat_lt; have := (cd (a + 2)).toNat_lt; omega
  funext g
  unfold mbit
  generalize (cd (a + 1)).toNat * 256 + (cd (a + 2)).toNat = M at hM ⊢
  rw [decide_eq_decide]
  unfold wand wshr
  by_cases hg : g < 256
  · rw [if_pos hg, Nat.and_one_is_mod]
    have := Nat.mod_lt (M / 2^g) (show 0 < 2 by decide)
    omega
  · rw [if_neg hg, Nat.zero_and]
    have : M / 2^g = 0 := Nat.div_eq_of_lt (Nat.lt_of_lt_of_le hM (Nat.pow_le_pow_right (by decide) (by omega)))
    rw [this]
    decide

/-! ### the mask of any level -/

theorem cdword_split (cd : Nat → UInt8) (a M : Nat) (hM : M ≤ 31) : ∃ R, R < 256 ^ (31 - M) ∧
    cdword cd a = (cd a).toNat * 256 ^ 31 + wordN M (fun x => (cd x).toNat) (a + 1) * 256 ^ (31 - M) + R := by
  refine ⟨wordN (31 - M) (fun x => (cd x).toNat) (a + 1 + M), wordN_lt _ _ _ (fun i _ => UInt8.toNat_lt _), ?_⟩
  rw [cdword_eq, show (32 : Nat) = 1 + 31 from rfl, wordN_add, show (31 : Nat) = M + (31 - M) by omega, wordN_add,
    show M + (31 - M) = 31 by omega]
  simp only [wordN, List.range_one, List.foldl_cons, List.foldl_nil, Nat.zero_mul, Nat.zero_add, Nat.add_zero]
  rw [← Nat.add_assoc]

theorem big_cdBytes (cd : Nat → UInt8) (a : Nat) : ∀ M, MLDSA.big (Wire.cdBytes cd a M) = wordN M (fun x => (cd x).toNat) a := by
  intro M
  induction M with
  | zero => rfl
  | succ M ih =>
    rw [cdBytes_add, wordN_succ, ← ih]
    simp only [Wire.cdBytes, List.range_one, List.map_cons, List.map_nil, Nat.add_zero, MLDSA.big,
      List.reverse_append, List.reverse_cons, List.reverse_nil, List.nil_append, List.singleton_append, MLDSA.little]
    omega

theorem mask_bitG (Mw : Nat) (hMw : Mw < 2^256) : (fun g => decide (wand (wshr g Mw) 1 ≠ 0)) = mbit Mw := by
  funext g
  unfold mbit
  rw [decide_eq_decide]
  unfold wand wshr
  by_cases hg : g < 256
  · rw [if_pos hg, Nat.and_one_is_mod]
    have := Nat.mod_lt (Mw / 2^g) (show 0 < 2 by decide)
    omega
  · rw [if_neg hg, Nat.zero_and]
    have : Mw / 2^g = 0 := Nat.div_eq_of_lt (Nat.lt_of_lt_of_le hMw (Nat.pow_le_pow_right (by decide) (by omega)))
    rw [this]
    decide

end L6c
