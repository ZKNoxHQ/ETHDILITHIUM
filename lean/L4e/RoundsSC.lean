/- SPDX-License-Identifier: MIT
   L4e: kernel checks of rounds 12 to 17 on the sponge-path templates (see L4e/RoundS.lean). -/
import L4e.RoundS

set_option autoImplicit false

namespace MLDSA.KS.Helper.G
theorem roundS12_ok : roundOKS 12 = true := by decide +kernel
theorem roundS13_ok : roundOKS 13 = true := by decide +kernel
theorem roundS14_ok : roundOKS 14 = true := by decide +kernel
theorem roundS15_ok : roundOKS 15 = true := by decide +kernel
theorem roundS16_ok : roundOKS 16 = true := by decide +kernel
theorem roundS17_ok : roundOKS 17 = true := by decide +kernel
end MLDSA.KS.Helper.G
