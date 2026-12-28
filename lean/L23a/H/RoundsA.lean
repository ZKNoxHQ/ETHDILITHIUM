/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/RoundsA.lean to the helper V20.
   Kernel checks of rounds 0 to 5 of the helper (see Round.lean). -/
import L23a.H.Round

set_option autoImplicit false
namespace MLDSA.KS.Helper.V
theorem round0_ok : roundOK 0 = true := by decide +kernel
theorem round1_ok : roundOK 1 = true := by decide +kernel
theorem round2_ok : roundOK 2 = true := by decide +kernel
theorem round3_ok : roundOK 3 = true := by decide +kernel
theorem round4_ok : roundOK 4 = true := by decide +kernel
theorem round5_ok : roundOK 5 = true := by decide +kernel
end MLDSA.KS.Helper.V
