/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/S/RoundsSB.lean to the helper V20.
   Kernel checks of rounds 6 to 11 of the helper against the templates of the sponge path (see S/RoundS.lean). -/
import L23a.H.S.RoundS

set_option autoImplicit false
namespace MLDSA.KS.Helper.V
theorem roundS6_ok : roundOKS 6 = true := by decide +kernel
theorem roundS7_ok : roundOKS 7 = true := by decide +kernel
theorem roundS8_ok : roundOKS 8 = true := by decide +kernel
theorem roundS9_ok : roundOKS 9 = true := by decide +kernel
theorem roundS10_ok : roundOKS 10 = true := by decide +kernel
theorem roundS11_ok : roundOKS 11 = true := by decide +kernel
end MLDSA.KS.Helper.V
