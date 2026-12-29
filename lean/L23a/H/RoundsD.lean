/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/RoundsD.lean to the helper V20.
   Kernel checks of rounds 18 to 23 of the helper (see Round.lean). -/
import L23a.H.Round

set_option autoImplicit false
namespace MLDSA.KS.Helper.V
theorem round18_ok : roundOK 18 = true := by decide +kernel
theorem round19_ok : roundOK 19 = true := by decide +kernel
theorem round20_ok : roundOK 20 = true := by decide +kernel
theorem round21_ok : roundOK 21 = true := by decide +kernel
theorem round22_ok : roundOK 22 = true := by decide +kernel
theorem round23_ok : roundOK 23 = true := by decide +kernel
end MLDSA.KS.Helper.V
