/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/U/ChecksA.lean to the helper V20.
   L2d: kernel checks of the generic absorb loop of the helper (U/Defs.lean). -/
import L23a.H.U.Defs

set_option autoImplicit false

namespace MLDSA.KS.Helper.V

/-- Leg 0: pc 0 to 254, then pc 655 to 1000. -/
theorem chkG0_ok : chkG0 = true := by decide +kernel

/-- A full block: pc 729 to 1000. -/
theorem chkFull_ok : chkFull = true := by decide +kernel

end MLDSA.KS.Helper.V
