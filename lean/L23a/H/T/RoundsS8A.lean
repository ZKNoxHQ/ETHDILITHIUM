/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/T/RoundsS8A.lean to the helper V20.
   Kernel checks of rounds 0 to 5 of the helper against the templates with memory [544, 552) zero (see T/RoundS8.lean). -/
import L23a.H.T.RoundS8

set_option autoImplicit false
namespace MLDSA.KS.Helper.V
theorem roundS8_0_ok : roundOKS8 0 = true := by decide +kernel
theorem roundS8_1_ok : roundOKS8 1 = true := by decide +kernel
theorem roundS8_2_ok : roundOKS8 2 = true := by decide +kernel
theorem roundS8_3_ok : roundOKS8 3 = true := by decide +kernel
theorem roundS8_4_ok : roundOKS8 4 = true := by decide +kernel
theorem roundS8_5_ok : roundOKS8 5 = true := by decide +kernel
end MLDSA.KS.Helper.V
