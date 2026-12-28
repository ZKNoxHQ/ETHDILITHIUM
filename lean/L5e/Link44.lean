/- SPDX-License-Identifier: MIT
   The 44 response decoder against the base model.

   The base model reads the response of a signature as one little-endian
   number x (`fields`): field 256 j + k of eighteen bits is coefficient k
   of polynomial j. The forward kernel of DFQ44X2 receives the 576 bytes of
   one polynomial after the selector and two other bytes.

   zfld44_field: the fields of the kernel are the fields of the base model.
   zcoef44_noble: the coefficients of `fwd44_response` are the residues of
   the coefficients `zNoble .l44` of the scalar reference.
   zrange44_noble: the range accepted by the kernel is the bound
   `zGoodNoble .l44` of the reference on the 256 coefficients. -/
import L5e.Kernel44
import MLDSA.KS.Dec.Link

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Dec (little_testBit)

/-- The 576 bytes of polynomial j of the response x, after the selector and two bytes. -/
def PolyOf44 (cd : Nat → UInt8) (bs : Bytes) (j : Nat) : Prop := ∀ i, i < 576 → cd (6 + i) = bs.getD (576 * j + i) 0

theorem zfld44_field (cd : Nat → UInt8) (bs : Bytes) (j : Nat) (h : PolyOf44 cd bs j) (k : Nat) (hk : k < 256) :
    zfld44 cd k = fieldN 18 (little bs) (256 * j + k) := by
  apply Nat.eq_of_testBit_eq
  intro i
  unfold zfld44 fieldN
  rw [Dec.bitsVal_testBit, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  by_cases hi : i < 18
  · simp only [hi, decide_true, Bool.true_and]
    unfold zbit44
    rw [little_testBit, h _ (by omega), show (i + 18 * (256 * j + k)) / 8 = 576 * j + (18 * k + i) / 8 by omega,
      show (i + 18 * (256 * j + k)) % 8 = (18 * k + i) % 8 by omega]
  · simp [hi]

theorem zcoef44_noble (cd : Nat → UInt8) (bs : Bytes) (j : Nat) (h : PolyOf44 cd bs j) (k : Nat) (hk : k < 256) :
    zcoef44 cd k = (zNoble .l44 (fieldN Level.l44.zBits (little bs) (256 * j + k)) % (q : Int)).toNat := by
  have hf := zfld44_lt cd k
  rw [show Level.l44.zBits = 18 from rfl, ← zfld44_field cd bs j h k hk,
    z_decode .l44 _ (by rw [show Level.l44.gamma1 = 131072 from rfl]; omega)]
  unfold zcoef44
  rw [show Level.l44.gamma1 = 131072 from rfl, show q = 8380417 from rfl]
  omega

theorem zrange44_noble (cd : Nat → UInt8) (bs : Bytes) (j : Nat) (h : PolyOf44 cd bs j) :
    ZRange44 cd ↔ ∀ k, k < 256 → zGoodNoble .l44 (fieldN Level.l44.zBits (little bs) (256 * j + k)) = true := by
  have key (k : Nat) (hk : k < 256) :
      InR (zfld44 cd k) ↔ zGoodNoble .l44 (fieldN Level.l44.zBits (little bs) (256 * j + k)) = true := by
    have hf := zfld44_lt cd k
    rw [show Level.l44.zBits = 18 from rfl, ← zfld44_field cd bs j h k hk,
      ← zGood_eq .l44 _ (by rw [show Level.l44.gamma1 = 131072 from rfl]; omega)]
    unfold zGoodEvm InR
    rw [decide_eq_true_eq, show Level.l44.gamma1 = 131072 from rfl, show Level.l44.beta = 78 from rfl]
  constructor
  · intro hz k hk; exact (key k hk).mp (hz k hk)
  · intro hz k hk; exact (key k hk).mpr (hz k hk)

end MLDSA.KS.L5e
