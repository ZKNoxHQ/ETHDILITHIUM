/- SPDX-License-Identifier: MIT
   L14b: the dispatch of the forward kernel of DFQ87X2 (L5g: head, selector, kern87A), read in the runtime
   image of the init code (`regOK`, checked by the kernel). -/
import L14b.RtReg87A
import L5g.Raw87

set_option autoImplicit false
set_option linter.deprecated false

namespace L14b

theorem rk_dHead : regOK 33 MLDSA.KS.L5g.head87 = true := by decide +kernel
theorem rk_sel : regOK 989 MLDSA.KS.L5g.sel87 = true := by decide +kernel
theorem rk_kernA : regOK 1009 MLDSA.KS.L5g.kern87A = true := by decide +kernel

end L14b
