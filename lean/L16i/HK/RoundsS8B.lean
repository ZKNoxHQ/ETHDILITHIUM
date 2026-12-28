/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/RoundsS8B.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of rounds 6 to 11 with memory [544, 552) zero (see L4e/RoundS8.lean). -/
import L16i.HK.RoundS8

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
theorem roundS8_6_ok : roundOKS8 6 = true := by decide +kernel
theorem roundS8_7_ok : roundOKS8 7 = true := by decide +kernel
theorem roundS8_8_ok : roundOKS8 8 = true := by decide +kernel
theorem roundS8_9_ok : roundOKS8 9 = true := by decide +kernel
theorem roundS8_10_ok : roundOKS8 10 = true := by decide +kernel
theorem roundS8_11_ok : roundOKS8 11 = true := by decide +kernel
end MLDSA.KS.Helper.GS
