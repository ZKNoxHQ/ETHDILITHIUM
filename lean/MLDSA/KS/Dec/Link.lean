/- SPDX-License-Identifier: MIT
   The response decoder against the base model.

   The base model reads the response of a signature as one little-endian
   number x (`fields`): field 256 j + k of twenty bits is coefficient k of
   polynomial j. The forward kernel receives the 640 bytes of one polynomial
   after the selector.

   zfld_field: the fields of the kernel are the fields of the base model.
   zcoef_noble: the coefficients of `fwd_response` are the residues of the
   coefficients `zNoble` of the scalar reference.
   zrange_noble: the range accepted by the kernel is the bound `zGoodNoble`
   of the reference on the 256 coefficients of the polynomial. -/
import MLDSA.KS.Dec.Spec
import MLDSA.Verify

namespace MLDSA.KS.Dec
open MLDSA MLDSA.KS MLDSA.KS.Evm

theorem little_testBit : ∀ (bs : Bytes) (t : Nat),
    (little bs).testBit t = (bs.getD (t / 8) 0).toNat.testBit (t % 8)
  | [], t => by simp [little]
  | b :: rest, t => by
    have hb : b.toNat < 2 ^ 8 := UInt8.toNat_lt b
    show (2 ^ 8 * little rest + b.toNat).testBit t = _
    rw [Nat.testBit_two_pow_mul_add _ hb]
    by_cases h : t < 8
    · rw [if_pos h, show t / 8 = 0 by omega, Nat.mod_eq_of_lt h]; rfl
    · rw [if_neg h, little_testBit rest (t - 8), show t / 8 = (t - 8) / 8 + 1 by omega,
        show (t - 8) % 8 = t % 8 by omega]
      rfl

/-- The 640 bytes of polynomial j of the response x, after the four bytes of the selector. -/
def PolyOf (cd : Nat → UInt8) (bs : Bytes) (j : Nat) : Prop := ∀ i, i < 640 → cd (4 + i) = bs.getD (640 * j + i) 0

theorem zfld_field (cd : Nat → UInt8) (bs : Bytes) (j : Nat) (h : PolyOf cd bs j) (k : Nat) (hk : k < 256) :
    zfld cd k = fieldN 20 (little bs) (256 * j + k) := by
  apply Nat.eq_of_testBit_eq
  intro i
  unfold zfld fieldN
  rw [bitsVal_testBit, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  by_cases hi : i < 20
  · simp only [hi, decide_true, Bool.true_and]
    unfold zbit
    rw [little_testBit, h _ (by omega), show (i + 20 * (256 * j + k)) / 8 = 640 * j + (20 * k + i) / 8 by omega,
      show (i + 20 * (256 * j + k)) % 8 = (20 * k + i) % 8 by omega]
  · simp [hi]

theorem zcoef_noble (cd : Nat → UInt8) (bs : Bytes) (j : Nat) (h : PolyOf cd bs j) (k : Nat) (hk : k < 256) :
    zcoef cd k = (zNoble .l65 (fieldN Level.l65.zBits (little bs) (256 * j + k)) % (q : Int)).toNat := by
  have hf := zfld_lt cd k
  rw [show Level.l65.zBits = 20 from rfl, ← zfld_field cd bs j h k hk,
    z_decode .l65 _ (by rw [show Level.l65.gamma1 = 524288 from rfl]; omega)]
  unfold zcoef
  rw [show Level.l65.gamma1 = 524288 from rfl, show q = 8380417 from rfl]
  omega

theorem zrange_noble (cd : Nat → UInt8) (bs : Bytes) (j : Nat) (h : PolyOf cd bs j) :
    ZRange cd ↔ ∀ k, k < 256 → zGoodNoble .l65 (fieldN Level.l65.zBits (little bs) (256 * j + k)) = true := by
  have key (k : Nat) (hk : k < 256) :
      (197 ≤ zfld cd k ∧ zfld cd k ≤ 2 ^ 20 - 197) ↔
        zGoodNoble .l65 (fieldN Level.l65.zBits (little bs) (256 * j + k)) = true := by
    have hf := zfld_lt cd k
    rw [show Level.l65.zBits = 20 from rfl, ← zfld_field cd bs j h k hk,
      ← zGood_eq .l65 _ (by rw [show Level.l65.gamma1 = 524288 from rfl]; omega)]
    unfold zGoodEvm
    rw [decide_eq_true_eq, show Level.l65.gamma1 = 524288 from rfl, show Level.l65.beta = 196 from rfl]
  constructor
  · intro hz k hk; exact (key k hk).mp (hz k hk)
  · intro hz k hk; exact (key k hk).mpr (hz k hk)

end MLDSA.KS.Dec
