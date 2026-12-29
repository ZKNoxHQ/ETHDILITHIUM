/- SPDX-License-Identifier: MIT
   L23a (tools/l23a_port.py): kernel checks of the first leg of the inputs of fewer than 136 bytes of the helper V20
   (see S/ShortDefs.lean); 48 bytes is one of them. -/
import L23a.H.S.ShortDefs

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
theorem short1_ok : shortCheck 1 = true := by decide +kernel
theorem short6_ok : shortCheck 6 = true := by decide +kernel
theorem short11_ok : shortCheck 11 = true := by decide +kernel
theorem short16_ok : shortCheck 16 = true := by decide +kernel
theorem short21_ok : shortCheck 21 = true := by decide +kernel
theorem short26_ok : shortCheck 26 = true := by decide +kernel
theorem short31_ok : shortCheck 31 = true := by decide +kernel
theorem short36_ok : shortCheck 36 = true := by decide +kernel
theorem short41_ok : shortCheck 41 = true := by decide +kernel
theorem short46_ok : shortCheck 46 = true := by decide +kernel
theorem short51_ok : shortCheck 51 = true := by decide +kernel
theorem short56_ok : shortCheck 56 = true := by decide +kernel
theorem short61_ok : shortCheck 61 = true := by decide +kernel
theorem short66_ok : shortCheck 66 = true := by decide +kernel
theorem short71_ok : shortCheck 71 = true := by decide +kernel
theorem short76_ok : shortCheck 76 = true := by decide +kernel
theorem short81_ok : shortCheck 81 = true := by decide +kernel
theorem short86_ok : shortCheck 86 = true := by decide +kernel
theorem short91_ok : shortCheck 91 = true := by decide +kernel
theorem short96_ok : shortCheck 96 = true := by decide +kernel
theorem short101_ok : shortCheck 101 = true := by decide +kernel
theorem short106_ok : shortCheck 106 = true := by decide +kernel
theorem short111_ok : shortCheck 111 = true := by decide +kernel
theorem short116_ok : shortCheck 116 = true := by decide +kernel
theorem short121_ok : shortCheck 121 = true := by decide +kernel
theorem short126_ok : shortCheck 126 = true := by decide +kernel
theorem short131_ok : shortCheck 131 = true := by decide +kernel
end MLDSA.KS.Helper.V
