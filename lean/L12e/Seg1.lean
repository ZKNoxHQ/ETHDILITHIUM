/- SPDX-License-Identifier: MIT
   L12e: the abstract run of parts [8, 15) of the NTT body of the generic ML-DSA-65 forward kernel ends in the
   materialized state st1 (kernel-checked). -/
import L12e.St1
import L12e.St0

set_option autoImplicit false

namespace L12e

set_option maxRecDepth 1000000 in
theorem seg1_ok : arunP st0 (seg 8 15) = some st1 := by decide +kernel

end L12e
