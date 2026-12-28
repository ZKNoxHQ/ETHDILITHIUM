/- SPDX-License-Identifier: MIT
   Kernel checks of rounds 0 to 5 of the helper against the templates of the sponge path (see S/RoundS.lean). -/
import MLDSA.KS.Helper.S.RoundS
namespace MLDSA.KS.Helper
theorem roundS0_ok : roundOKS 0 = true := by decide +kernel
theorem roundS1_ok : roundOKS 1 = true := by decide +kernel
theorem roundS2_ok : roundOKS 2 = true := by decide +kernel
theorem roundS3_ok : roundOKS 3 = true := by decide +kernel
theorem roundS4_ok : roundOKS 4 = true := by decide +kernel
theorem roundS5_ok : roundOKS 5 = true := by decide +kernel
end MLDSA.KS.Helper
