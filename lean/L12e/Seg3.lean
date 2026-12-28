/- SPDX-License-Identifier: MIT
   L12e: the abstract run of parts [22, 29) of the NTT body of the generic ML-DSA-65 forward kernel ends in the
   materialized state st3 (kernel-checked). -/
import L12e.St3
import L12e.St2

set_option autoImplicit false

namespace L12e

set_option maxRecDepth 1000000 in
theorem seg3_ok : arunP st2 (seg 22 29) = some st3 := by decide +kernel

end L12e
