/- SPDX-License-Identifier: MIT
   L12e: the abstract run of parts [15, 22) of the NTT body of the generic ML-DSA-65 forward kernel ends in the
   materialized state st2 (kernel-checked). -/
import L12e.St2
import L12e.St1

set_option autoImplicit false

namespace L12e

set_option maxRecDepth 1000000 in
theorem seg2_ok : arunP st1 (seg 15 22) = some st2 := by decide +kernel

end L12e
