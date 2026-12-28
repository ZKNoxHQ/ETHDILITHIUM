/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/T/RoundsS8C.lean to the helper V20.
   Kernel checks of rounds 12 to 17 of the helper against the templates with memory [544, 552) zero (see T/RoundS8.lean). -/
import L23a.H.T.RoundS8

set_option autoImplicit false
namespace MLDSA.KS.Helper.V
theorem roundS8_12_ok : roundOKS8 12 = true := by decide +kernel
theorem roundS8_13_ok : roundOKS8 13 = true := by decide +kernel
theorem roundS8_14_ok : roundOKS8 14 = true := by decide +kernel
theorem roundS8_15_ok : roundOKS8 15 = true := by decide +kernel
theorem roundS8_16_ok : roundOKS8 16 = true := by decide +kernel
theorem roundS8_17_ok : roundOKS8 17 = true := by decide +kernel
end MLDSA.KS.Helper.V
