/- SPDX-License-Identifier: MIT
   L4e: kernel checks of the generic absorb loop of the inlined helper (L4e/UDefs.lean). -/
import L4e.UDefs

set_option autoImplicit false

namespace MLDSA.KS.Helper.G

/-- Leg 0: pc 1130 to 1384, then pc 1807 to 2156. -/
theorem chkG0_ok : chkG0 = true := by decide +kernel

/-- A full block: pc 1885 to 2156. -/
theorem chkFull_ok : chkFull = true := by decide +kernel

end MLDSA.KS.Helper.G
