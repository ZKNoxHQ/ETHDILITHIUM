/- SPDX-License-Identifier: MIT
   L4e: kernel checks of rounds 12 to 17 with memory [544, 552) zero (see L4e/RoundS8.lean). -/
import L4e.RoundS8

set_option autoImplicit false

namespace MLDSA.KS.Helper.G
theorem roundS8_12_ok : roundOKS8 12 = true := by decide +kernel
theorem roundS8_13_ok : roundOKS8 13 = true := by decide +kernel
theorem roundS8_14_ok : roundOKS8 14 = true := by decide +kernel
theorem roundS8_15_ok : roundOKS8 15 = true := by decide +kernel
theorem roundS8_16_ok : roundOKS8 16 = true := by decide +kernel
theorem roundS8_17_ok : roundOKS8 17 = true := by decide +kernel
end MLDSA.KS.Helper.G
