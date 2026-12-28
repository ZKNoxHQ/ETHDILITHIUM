/- SPDX-License-Identifier: MIT
   L4e: kernel checks of the legs of the FIRST chain (see L4e/FirstDefs.lean): leg 0 and blocks 1 to 4. -/
import L4e.FirstDefs

set_option autoImplicit false

namespace MLDSA.KS.Helper.G
theorem chkF832_ok : chkF 832 legF832 = true := by decide +kernel
theorem chkF1088_ok : chkF 1088 legF1088 = true := by decide +kernel
theorem chkB1_ok : chkB none 96 legB1 BLOCK1 frame1 BLOCK2 frame2 = true := by decide +kernel
theorem chkB2_ok : chkB none 232 legB2 BLOCK2 frame2 BLOCK3 frame3 = true := by decide +kernel
theorem chkB3_ok : chkB none 368 legB3 BLOCK3 frame3 BLOCK4 frame4 = true := by decide +kernel
theorem chkB4_ok : chkB none 504 legB4 BLOCK4 frame4 BLOCK5 frame5 = true := by decide +kernel
end MLDSA.KS.Helper.G
