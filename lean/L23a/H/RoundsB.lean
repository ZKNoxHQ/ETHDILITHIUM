/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/RoundsB.lean to the helper V20.
   Kernel checks of rounds 6 to 11 of the helper (see Round.lean). -/
import L23a.H.Round

set_option autoImplicit false
namespace MLDSA.KS.Helper.V
theorem round6_ok : roundOK 6 = true := by decide +kernel
theorem round7_ok : roundOK 7 = true := by decide +kernel
theorem round8_ok : roundOK 8 = true := by decide +kernel
theorem round9_ok : roundOK 9 = true := by decide +kernel
theorem round10_ok : roundOK 10 = true := by decide +kernel
theorem round11_ok : roundOK 11 = true := by decide +kernel
end MLDSA.KS.Helper.V
