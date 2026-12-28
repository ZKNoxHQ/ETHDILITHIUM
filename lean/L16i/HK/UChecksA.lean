/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/UChecksA.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of the generic absorb loop of the inlined helper (L4e/UDefs.lean). -/
import L16i.HK.UDefs

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS

/-- Leg 0: pc 1135 to 1389, then pc 1812 to 2161. -/
theorem chkG0_ok : chkG0 = true := by decide +kernel

/-- A full block: pc 1890 to 2161. -/
theorem chkFull_ok : chkFull = true := by decide +kernel

end MLDSA.KS.Helper.GS
