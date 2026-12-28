/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/RoundsA.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of rounds 0 to 5 of the helper inlined in DFQ65G2/G3, raw route templates (see L4e/Round.lean). -/
import L16i.HK.Round

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
theorem round0_ok : roundOK 0 = true := by decide +kernel
theorem round1_ok : roundOK 1 = true := by decide +kernel
theorem round2_ok : roundOK 2 = true := by decide +kernel
theorem round3_ok : roundOK 3 = true := by decide +kernel
theorem round4_ok : roundOK 4 = true := by decide +kernel
theorem round5_ok : roundOK 5 = true := by decide +kernel
end MLDSA.KS.Helper.GS
