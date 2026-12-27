/- SPDX-License-Identifier: MIT
   L4e: kernel checks of rounds 0 to 5 on the sponge-path templates (see L4e/RoundS.lean). -/
import L4e.RoundS

set_option autoImplicit false

namespace MLDSA.KS.Helper.G
theorem roundS0_ok : roundOKS 0 = true := by decide +kernel
theorem roundS1_ok : roundOKS 1 = true := by decide +kernel
theorem roundS2_ok : roundOKS 2 = true := by decide +kernel
theorem roundS3_ok : roundOKS 3 = true := by decide +kernel
theorem roundS4_ok : roundOKS 4 = true := by decide +kernel
theorem roundS5_ok : roundOKS 5 = true := by decide +kernel
end MLDSA.KS.Helper.G
