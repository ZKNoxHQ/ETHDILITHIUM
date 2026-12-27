/- SPDX-License-Identifier: MIT
   L2d: kernel checks of the generic absorb loop of the helper (U/Defs.lean). -/
import MLDSA.KS.Helper.U.Defs

set_option autoImplicit false

namespace MLDSA.KS.Helper

/-- Leg 0: pc 0 to 254, then pc 681 to 1026. -/
theorem chkG0_ok : chkG0 = true := by decide +kernel

/-- A full block: pc 755 to 1026. -/
theorem chkFull_ok : chkFull = true := by decide +kernel

end MLDSA.KS.Helper
