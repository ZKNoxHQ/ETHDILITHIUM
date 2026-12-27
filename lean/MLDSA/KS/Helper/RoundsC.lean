/- SPDX-License-Identifier: MIT
   Kernel checks of rounds 12 to 17 of the helper (see Round.lean). -/
import MLDSA.KS.Helper.Round
namespace MLDSA.KS.Helper
theorem round12_ok : roundOK 12 = true := by decide +kernel
theorem round13_ok : roundOK 13 = true := by decide +kernel
theorem round14_ok : roundOK 14 = true := by decide +kernel
theorem round15_ok : roundOK 15 = true := by decide +kernel
theorem round16_ok : roundOK 16 = true := by decide +kernel
theorem round17_ok : roundOK 17 = true := by decide +kernel
end MLDSA.KS.Helper
