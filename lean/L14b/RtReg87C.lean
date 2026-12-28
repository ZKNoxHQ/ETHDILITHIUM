/- SPDX-License-Identifier: MIT
   L14b: the NTT body of the forward kernel of DFQ87X2 at 4831, read in the runtime image of the init code. -/
import L14b.RtReg87B

set_option autoImplicit false
set_option linter.deprecated false

namespace L14b

theorem rk_body : regOK 4831 MLDSA.KS.Fwd.bodyB = true := by decide +kernel

end L14b
