/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/UChecksT0.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of the generic absorb loop of the inlined helper (L4e/UDefs.lean). -/
import L16i.HK.UDefs

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS

/-- The last block of r bytes, r = 0 to 16. -/
theorem chkTail0_ok : chkTail 0 = true := by decide +kernel
theorem chkTail1_ok : chkTail 1 = true := by decide +kernel
theorem chkTail2_ok : chkTail 2 = true := by decide +kernel
theorem chkTail3_ok : chkTail 3 = true := by decide +kernel
theorem chkTail4_ok : chkTail 4 = true := by decide +kernel
theorem chkTail5_ok : chkTail 5 = true := by decide +kernel
theorem chkTail6_ok : chkTail 6 = true := by decide +kernel
theorem chkTail7_ok : chkTail 7 = true := by decide +kernel
theorem chkTail8_ok : chkTail 8 = true := by decide +kernel
theorem chkTail9_ok : chkTail 9 = true := by decide +kernel
theorem chkTail10_ok : chkTail 10 = true := by decide +kernel
theorem chkTail11_ok : chkTail 11 = true := by decide +kernel
theorem chkTail12_ok : chkTail 12 = true := by decide +kernel
theorem chkTail13_ok : chkTail 13 = true := by decide +kernel
theorem chkTail14_ok : chkTail 14 = true := by decide +kernel
theorem chkTail15_ok : chkTail 15 = true := by decide +kernel
theorem chkTail16_ok : chkTail 16 = true := by decide +kernel

end MLDSA.KS.Helper.GS
