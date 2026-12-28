/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/RoundsS8A.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of rounds 0 to 5 with memory [544, 552) zero (see L4e/RoundS8.lean). -/
import L16i.HK.RoundS8

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
theorem roundS8_0_ok : roundOKS8 0 = true := by decide +kernel
theorem roundS8_1_ok : roundOKS8 1 = true := by decide +kernel
theorem roundS8_2_ok : roundOKS8 2 = true := by decide +kernel
theorem roundS8_3_ok : roundOKS8 3 = true := by decide +kernel
theorem roundS8_4_ok : roundOKS8 4 = true := by decide +kernel
theorem roundS8_5_ok : roundOKS8 5 = true := by decide +kernel
end MLDSA.KS.Helper.GS
