/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/RoundsSC.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of rounds 12 to 17 on the sponge-path templates (see L4e/RoundS.lean). -/
import L16i.HK.RoundS

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
theorem roundS12_ok : roundOKS 12 = true := by decide +kernel
theorem roundS13_ok : roundOKS 13 = true := by decide +kernel
theorem roundS14_ok : roundOKS 14 = true := by decide +kernel
theorem roundS15_ok : roundOKS 15 = true := by decide +kernel
theorem roundS16_ok : roundOKS 16 = true := by decide +kernel
theorem roundS17_ok : roundOKS 17 = true := by decide +kernel
end MLDSA.KS.Helper.GS
