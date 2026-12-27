/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/RoundsS8D.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of rounds 18 to 23 with memory [544, 552) zero (see L4e/RoundS8.lean). -/
import L16i.HK.RoundS8

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
theorem roundS8_18_ok : roundOKS8 18 = true := by decide +kernel
theorem roundS8_19_ok : roundOKS8 19 = true := by decide +kernel
theorem roundS8_20_ok : roundOKS8 20 = true := by decide +kernel
theorem roundS8_21_ok : roundOKS8 21 = true := by decide +kernel
theorem roundS8_22_ok : roundOKS8 22 = true := by decide +kernel
theorem roundS8_23_ok : roundOKS8 23 = true := by decide +kernel
end MLDSA.KS.Helper.GS
