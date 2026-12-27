/- SPDX-License-Identifier: MIT
   L6f: non-vacuity of the new hypotheses. `Bytes8` (memory holds bytes, the invariant of `nttLoopB`) holds of
   the zero memory; mode-1 transports exist that are valid for every level, XOF and rho (every polynomial of Â
   explicit, t1 in the 10-bit form of FIPS 204), so the hypotheses `plan.fipsT1 = true`, `plan.Valid` of the
   `_mode1_fips`/`_mode1_nist` theorems hold together. The other hypotheses (`ExpandCall`, `SetCall`,
   `VerifyCall`, `WireCode`, `VerifierCallB`, `hperm`, `hz`, `hmem`) are those of L6/L6b/L6c/L6d/L9, with their
   witnesses there. -/
import L6f.Bytes
import MLDSA.KS.Wire.Fips

set_option autoImplicit false

namespace L6f
open MLDSA

theorem bytes8_nonvacuous : Bytes8 (fun _ => 0) := fun _ => Nat.zero_lt_succ 255

/-- The transport of mode 1 with every polynomial of Â explicit. -/
def mode1Plan : Wire.Plan := ⟨true, fun _ => none⟩

theorem mode1Plan_valid (p : Level) (H : Xof) (rho : Bytes) : mode1Plan.Valid p H rho :=
  ⟨fun _ _ h => (nomatch h), fun _ _ h => (nomatch h)⟩

theorem mode1Plan_fipsT1 : mode1Plan.fipsT1 = true := rfl

end L6f
