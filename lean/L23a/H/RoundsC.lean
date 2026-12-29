/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/RoundsC.lean to the helper V20.
   Kernel checks of rounds 12 to 17 of the helper (see Round.lean). -/
import L23a.H.Round

set_option autoImplicit false
namespace MLDSA.KS.Helper.V
theorem round12_ok : roundOK 12 = true := by decide +kernel
theorem round13_ok : roundOK 13 = true := by decide +kernel
theorem round14_ok : roundOK 14 = true := by decide +kernel
theorem round15_ok : roundOK 15 = true := by decide +kernel
theorem round16_ok : roundOK 16 = true := by decide +kernel
theorem round17_ok : roundOK 17 = true := by decide +kernel
end MLDSA.KS.Helper.V
