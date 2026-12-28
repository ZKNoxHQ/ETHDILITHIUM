/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/S/RoundsSC.lean to the helper V20.
   Kernel checks of rounds 12 to 17 of the helper against the templates of the sponge path (see S/RoundS.lean). -/
import L23a.H.S.RoundS

set_option autoImplicit false
namespace MLDSA.KS.Helper.V
theorem roundS12_ok : roundOKS 12 = true := by decide +kernel
theorem roundS13_ok : roundOKS 13 = true := by decide +kernel
theorem roundS14_ok : roundOKS 14 = true := by decide +kernel
theorem roundS15_ok : roundOKS 15 = true := by decide +kernel
theorem roundS16_ok : roundOKS 16 = true := by decide +kernel
theorem roundS17_ok : roundOKS 17 = true := by decide +kernel
end MLDSA.KS.Helper.V
