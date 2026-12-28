/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/RoundsC.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of rounds 12 to 17 of the helper inlined in DFQ65G2/G3, raw route templates (see L4e/Round.lean). -/
import L16i.HK.Round

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
theorem round12_ok : roundOK 12 = true := by decide +kernel
theorem round13_ok : roundOK 13 = true := by decide +kernel
theorem round14_ok : roundOK 14 = true := by decide +kernel
theorem round15_ok : roundOK 15 = true := by decide +kernel
theorem round16_ok : roundOK 16 = true := by decide +kernel
theorem round17_ok : roundOK 17 = true := by decide +kernel
end MLDSA.KS.Helper.GS
