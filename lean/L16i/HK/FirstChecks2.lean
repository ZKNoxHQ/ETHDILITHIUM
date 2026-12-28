/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/FirstChecks2.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of the legs of the FIRST chain (see L4e/FirstDefs.lean): block 5 and the last legs. -/
import L16i.HK.FirstDefs

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
theorem chkB5a_ok : chkB (some 832) 640 legB5a BLOCK5 frame5 TAIL16 frame6a = true := by decide +kernel
theorem chkB5b_ok : chkB (some 1088) 640 legB5b BLOCK5 frame5 BLOCK6 frame6b = true := by decide +kernel
theorem chkT16_ok : chkLast 832 776 16 legT16 TAIL16 frame6a = true := by decide +kernel
theorem chkB6_ok : chkB (some 1088) 776 legB6 BLOCK6 frame6b BLOCK7 frame7 = true := by decide +kernel
theorem chkB7_ok : chkB (some 1088) 912 legB7 BLOCK7 frame7 BLOCK8 frame8 = true := by decide +kernel
theorem chkB8_ok : chkLast 1088 1048 0 legB8 BLOCK8 frame8 = true := by decide +kernel
end MLDSA.KS.Helper.GS
