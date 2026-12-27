/- SPDX-License-Identifier: MIT
   Kernel checks of rounds 12 to 17 of the helper against the templates with memory [544, 552) zero (see T/RoundS8.lean). -/
import MLDSA.KS.Helper.T.RoundS8
namespace MLDSA.KS.Helper
theorem roundS8_12_ok : roundOKS8 12 = true := by decide +kernel
theorem roundS8_13_ok : roundOKS8 13 = true := by decide +kernel
theorem roundS8_14_ok : roundOKS8 14 = true := by decide +kernel
theorem roundS8_15_ok : roundOKS8 15 = true := by decide +kernel
theorem roundS8_16_ok : roundOKS8 16 = true := by decide +kernel
theorem roundS8_17_ok : roundOKS8 17 = true := by decide +kernel
end MLDSA.KS.Helper
