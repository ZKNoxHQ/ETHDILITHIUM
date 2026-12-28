/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/RoundsSB.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of rounds 6 to 11 on the sponge-path templates (see L4e/RoundS.lean). -/
import L16i.HK.RoundS

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
theorem roundS6_ok : roundOKS 6 = true := by decide +kernel
theorem roundS7_ok : roundOKS 7 = true := by decide +kernel
theorem roundS8_ok : roundOKS 8 = true := by decide +kernel
theorem roundS9_ok : roundOKS 9 = true := by decide +kernel
theorem roundS10_ok : roundOKS 10 = true := by decide +kernel
theorem roundS11_ok : roundOKS 11 = true := by decide +kernel
end MLDSA.KS.Helper.GS
