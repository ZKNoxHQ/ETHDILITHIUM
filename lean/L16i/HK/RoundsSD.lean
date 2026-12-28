/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/RoundsSD.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of rounds 18 to 23 on the sponge-path templates (see L4e/RoundS.lean). -/
import L16i.HK.RoundS

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
theorem roundS18_ok : roundOKS 18 = true := by decide +kernel
theorem roundS19_ok : roundOKS 19 = true := by decide +kernel
theorem roundS20_ok : roundOKS 20 = true := by decide +kernel
theorem roundS21_ok : roundOKS 21 = true := by decide +kernel
theorem roundS22_ok : roundOKS 22 = true := by decide +kernel
theorem roundS23_ok : roundOKS 23 = true := by decide +kernel
end MLDSA.KS.Helper.GS
