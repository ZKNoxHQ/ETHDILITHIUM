/- SPDX-License-Identifier: MIT
   The response decoder of DFQ87X2 against the base model (Noble), as Dec/Link.lean for ML-DSA-65.

   zcoef87_noble: the coefficients of `dfq87x2_response` are the residues of the coefficients
   `zNoble .l87` of the scalar reference (γ1 = 2^19 for both levels).
   zrange87_noble: the range accepted by the 87 decoder is the bound `zGoodNoble .l87` (β = 120) on
   the 256 coefficients of the polynomial. -/
import L5g.Spec87
import MLDSA.KS.Dec.Link

set_option autoImplicit false

namespace MLDSA.KS.L5g
open MLDSA.KS.Dec
open MLDSA MLDSA.KS MLDSA.KS.Evm

theorem zcoef87_noble (cd : Nat → UInt8) (bs : Bytes) (j : Nat) (h : PolyOf cd bs j) (k : Nat) (hk : k < 256) :
    zcoef cd k = (zNoble .l87 (fieldN Level.l87.zBits (little bs) (256 * j + k)) % (q : Int)).toNat := by
  have hf := zfld_lt cd k
  rw [show Level.l87.zBits = 20 from rfl, ← zfld_field cd bs j h k hk,
    z_decode .l87 _ (by rw [show Level.l87.gamma1 = 524288 from rfl]; omega)]
  unfold zcoef
  rw [show Level.l87.gamma1 = 524288 from rfl, show q = 8380417 from rfl]
  omega

theorem zrange87_noble (cd : Nat → UInt8) (bs : Bytes) (j : Nat) (h : PolyOf cd bs j) :
    ZRange87 cd ↔ ∀ k, k < 256 → zGoodNoble .l87 (fieldN Level.l87.zBits (little bs) (256 * j + k)) = true := by
  have key (k : Nat) (hk : k < 256) :
      (121 ≤ zfld cd k ∧ zfld cd k ≤ 2 ^ 20 - 121) ↔
        zGoodNoble .l87 (fieldN Level.l87.zBits (little bs) (256 * j + k)) = true := by
    have hf := zfld_lt cd k
    rw [show Level.l87.zBits = 20 from rfl, ← zfld_field cd bs j h k hk,
      ← zGood_eq .l87 _ (by rw [show Level.l87.gamma1 = 524288 from rfl]; omega)]
    unfold zGoodEvm
    rw [decide_eq_true_eq, show Level.l87.gamma1 = 524288 from rfl, show Level.l87.beta = 120 from rfl]
  constructor
  · intro hz k hk; exact (key k hk).mp (hz k hk)
  · intro hz k hk; exact (key k hk).mpr (hz k hk)

end MLDSA.KS.L5g
