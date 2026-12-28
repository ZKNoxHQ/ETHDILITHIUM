/- SPDX-License-Identifier: MIT
   L14b: kern87B (runtime [11002, 15507) of DFQ87X2, with the hint decoder), read in the runtime image of the
   init code. -/
import L14b.RtReg87C

set_option autoImplicit false
set_option linter.deprecated false

namespace L14b

theorem rk_kernB : regOK 11002 MLDSA.KS.L5g.kern87B = true := by decide +kernel

end L14b
