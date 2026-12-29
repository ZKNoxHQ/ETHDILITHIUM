/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/PathChecks.lean to the helper V20.
   Kernel checks of the 800-byte path before and after the rounds (see Entry.lean). -/
import L23a.H.Entry

set_option autoImplicit false
namespace MLDSA.KS.Helper.V
theorem entry_ok : entryOK = true := by decide +kernel
theorem exit_ok : exitOK = true := by decide +kernel
end MLDSA.KS.Helper.V
