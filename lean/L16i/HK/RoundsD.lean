/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/RoundsD.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of rounds 18 to 23 of the helper inlined in DFQ65G2/G3, raw route templates (see L4e/Round.lean). -/
import L16i.HK.Round

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
theorem round18_ok : roundOK 18 = true := by decide +kernel
theorem round19_ok : roundOK 19 = true := by decide +kernel
theorem round20_ok : roundOK 20 = true := by decide +kernel
theorem round21_ok : roundOK 21 = true := by decide +kernel
theorem round22_ok : roundOK 22 = true := by decide +kernel
theorem round23_ok : roundOK 23 = true := by decide +kernel
end MLDSA.KS.Helper.GS
