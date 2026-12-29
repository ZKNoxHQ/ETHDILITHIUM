/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/S/RoundsSA.lean to the helper V20.
   Kernel checks of rounds 0 to 5 of the helper against the templates of the sponge path (see S/RoundS.lean). -/
import L23a.H.S.RoundS

set_option autoImplicit false
namespace MLDSA.KS.Helper.V
theorem roundS0_ok : roundOKS 0 = true := by decide +kernel
theorem roundS1_ok : roundOKS 1 = true := by decide +kernel
theorem roundS2_ok : roundOKS 2 = true := by decide +kernel
theorem roundS3_ok : roundOKS 3 = true := by decide +kernel
theorem roundS4_ok : roundOKS 4 = true := by decide +kernel
theorem roundS5_ok : roundOKS 5 = true := by decide +kernel
end MLDSA.KS.Helper.V
