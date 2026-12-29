/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/T/RoundsS8D.lean to the helper V20.
   Kernel checks of rounds 18 to 23 of the helper against the templates with memory [544, 552) zero (see T/RoundS8.lean). -/
import L23a.H.T.RoundS8

set_option autoImplicit false
namespace MLDSA.KS.Helper.V
theorem roundS8_18_ok : roundOKS8 18 = true := by decide +kernel
theorem roundS8_19_ok : roundOKS8 19 = true := by decide +kernel
theorem roundS8_20_ok : roundOKS8 20 = true := by decide +kernel
theorem roundS8_21_ok : roundOKS8 21 = true := by decide +kernel
theorem roundS8_22_ok : roundOKS8 22 = true := by decide +kernel
theorem roundS8_23_ok : roundOKS8 23 = true := by decide +kernel
end MLDSA.KS.Helper.V
