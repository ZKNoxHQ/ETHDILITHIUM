/- SPDX-License-Identifier: MIT
   Kernel checks of rounds 6 to 11 of the helper (see Round.lean). -/
import MLDSA.KS.Helper.Round
namespace MLDSA.KS.Helper
theorem round6_ok : roundOK 6 = true := by decide +kernel
theorem round7_ok : roundOK 7 = true := by decide +kernel
theorem round8_ok : roundOK 8 = true := by decide +kernel
theorem round9_ok : roundOK 9 = true := by decide +kernel
theorem round10_ok : roundOK 10 = true := by decide +kernel
theorem round11_ok : roundOK 11 = true := by decide +kernel
end MLDSA.KS.Helper
