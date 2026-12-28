/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/T/RoundsS8B.lean to the helper V20.
   Kernel checks of rounds 6 to 11 of the helper against the templates with memory [544, 552) zero (see T/RoundS8.lean). -/
import L23a.H.T.RoundS8

set_option autoImplicit false
namespace MLDSA.KS.Helper.V
theorem roundS8_6_ok : roundOKS8 6 = true := by decide +kernel
theorem roundS8_7_ok : roundOKS8 7 = true := by decide +kernel
theorem roundS8_8_ok : roundOKS8 8 = true := by decide +kernel
theorem roundS8_9_ok : roundOKS8 9 = true := by decide +kernel
theorem roundS8_10_ok : roundOKS8 10 = true := by decide +kernel
theorem roundS8_11_ok : roundOKS8 11 = true := by decide +kernel
end MLDSA.KS.Helper.V
