/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/RoundsS8C.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of rounds 12 to 17 with memory [544, 552) zero (see L4e/RoundS8.lean). -/
import L16i.HK.RoundS8

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
theorem roundS8_12_ok : roundOKS8 12 = true := by decide +kernel
theorem roundS8_13_ok : roundOKS8 13 = true := by decide +kernel
theorem roundS8_14_ok : roundOKS8 14 = true := by decide +kernel
theorem roundS8_15_ok : roundOKS8 15 = true := by decide +kernel
theorem roundS8_16_ok : roundOKS8 16 = true := by decide +kernel
theorem roundS8_17_ok : roundOKS8 17 = true := by decide +kernel
end MLDSA.KS.Helper.GS
