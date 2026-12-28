/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/S/RoundsSD.lean to the helper V20.
   Kernel checks of rounds 18 to 23 of the helper against the templates of the sponge path (see S/RoundS.lean). -/
import L23a.H.S.RoundS

set_option autoImplicit false
namespace MLDSA.KS.Helper.V
theorem roundS18_ok : roundOKS 18 = true := by decide +kernel
theorem roundS19_ok : roundOKS 19 = true := by decide +kernel
theorem roundS20_ok : roundOKS 20 = true := by decide +kernel
theorem roundS21_ok : roundOKS 21 = true := by decide +kernel
theorem roundS22_ok : roundOKS 22 = true := by decide +kernel
theorem roundS23_ok : roundOKS 23 = true := by decide +kernel
end MLDSA.KS.Helper.V
