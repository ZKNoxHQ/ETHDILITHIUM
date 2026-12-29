/- SPDX-License-Identifier: MIT
   L20d: nist-lean's answer of the context entry on the inputs that reach the challenge (the analogue of L17e's
   `wallet_core` for `fipsCall`). -/
import L19b.Spec
set_option autoImplicit false

namespace L20d
open MLDSA

theorem fips_core (x y : Nat) (err : PhaseError) (a b : Nat) (blob msg sig ctx : Bytes)
    (hs : sig.length = 2420) (hsh : shape .l44 blob = true) (hcl : ctx.length ≤ 255) (hR : Rows)
    (hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hR) (hg : goodN .l44 (fields .l44 sig) = true) :
    fipsCall .l44 (fips x y) blob msg sig ctx err a b =
      ((sampleEvm .l44 (signs (shake256 (sig.take 32) (136 * y))) (draws (shake256 (sig.take 32) (136 * y)))).map
        fun c => Reply.verdict (decide (sig.take 32 = shake256 (shake256 (msgE (decodeBlob .l44 blob).tr ctx msg) 64 ++
          wE .l44 (decodeBlob .l44 blob) (fields .l44 sig) hR c err) 32))) := by
  unfold fipsCall publicCore
  rw [show Level.l44.sigBytes = 2420 by decide, if_neg (by rw [hs]; decide), if_neg (by rw [hsh]; decide),
    if_neg (by omega), if_pos hsh]
  unfold coreWith
  rw [← hints_eq] at hn
  have hct : Level.l44.ct = 32 := rfl
  have hsb : Level.l44.sigBytes = 2420 := rfl
  have hn' : goodPacked .l44 (fields .l44 sig) = true := by rw [packed_evm_eq, good_eq]; exact hg
  cases hc : sampleEvm .l44 (signs (shake256 (sig.take 32) (136 * y))) (draws (shake256 (sig.take 32) (136 * y))) with
  | none => simp [hs, hn, hn', fips, hct, hsb, hc]
  | some c => simp [hs, hn, hn', fips, hct, hsb, hc, exactCheck_eq]

end L20d
