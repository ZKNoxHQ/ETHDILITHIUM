/- SPDX-License-Identifier: MIT
   L4e: kernel checks of rounds 6 to 11 of the helper inlined in DFQ65G2/G3, raw route templates (see L4e/Round.lean). -/
import L4e.Round

set_option autoImplicit false

namespace MLDSA.KS.Helper.G
theorem round6_ok : roundOK 6 = true := by decide +kernel
theorem round7_ok : roundOK 7 = true := by decide +kernel
theorem round8_ok : roundOK 8 = true := by decide +kernel
theorem round9_ok : roundOK 9 = true := by decide +kernel
theorem round10_ok : roundOK 10 = true := by decide +kernel
theorem round11_ok : roundOK 11 = true := by decide +kernel
end MLDSA.KS.Helper.G
