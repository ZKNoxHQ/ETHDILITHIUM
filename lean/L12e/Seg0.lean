/- SPDX-License-Identifier: MIT
   L12e: the abstract run of parts [0, 8) of the NTT body of the generic ML-DSA-65 forward kernel ends in the
   materialized state st0 (kernel-checked). -/
import L12e.St0


set_option autoImplicit false

namespace L12e

set_option maxRecDepth 1000000 in
theorem seg0_ok : arunP s0 (seg 0 8) = some st0 := by decide +kernel

end L12e
