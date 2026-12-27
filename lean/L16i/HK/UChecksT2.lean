/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/UChecksT2.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of the generic absorb loop of the inlined helper (L4e/UDefs.lean). -/
import L16i.HK.UDefs

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS

/-- The last block of r bytes, r = 34 to 50. -/
theorem chkTail34_ok : chkTail 34 = true := by decide +kernel
theorem chkTail35_ok : chkTail 35 = true := by decide +kernel
theorem chkTail36_ok : chkTail 36 = true := by decide +kernel
theorem chkTail37_ok : chkTail 37 = true := by decide +kernel
theorem chkTail38_ok : chkTail 38 = true := by decide +kernel
theorem chkTail39_ok : chkTail 39 = true := by decide +kernel
theorem chkTail40_ok : chkTail 40 = true := by decide +kernel
theorem chkTail41_ok : chkTail 41 = true := by decide +kernel
theorem chkTail42_ok : chkTail 42 = true := by decide +kernel
theorem chkTail43_ok : chkTail 43 = true := by decide +kernel
theorem chkTail44_ok : chkTail 44 = true := by decide +kernel
theorem chkTail45_ok : chkTail 45 = true := by decide +kernel
theorem chkTail46_ok : chkTail 46 = true := by decide +kernel
theorem chkTail47_ok : chkTail 47 = true := by decide +kernel
theorem chkTail48_ok : chkTail 48 = true := by decide +kernel
theorem chkTail49_ok : chkTail 49 = true := by decide +kernel
theorem chkTail50_ok : chkTail 50 = true := by decide +kernel

end MLDSA.KS.Helper.GS
