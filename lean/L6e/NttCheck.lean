/- SPDX-License-Identifier: MIT
   L6e: the kernel evaluates the abstract run of one turn (Ntt0.lean) and its final checks. -/
import L6e.Ntt0

set_option autoImplicit false

namespace L6e

set_option maxRecDepth 1000000 in
theorem nttOK_true : nttOK = true := by decide +kernel

end L6e
