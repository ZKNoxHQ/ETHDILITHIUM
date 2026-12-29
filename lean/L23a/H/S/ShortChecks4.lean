/- SPDX-License-Identifier: MIT
   L23a (tools/l23a_port.py): kernel checks of the first leg of the inputs of fewer than 136 bytes of the helper V20
   (see S/ShortDefs.lean); 48 bytes is one of them. -/
import L23a.H.S.ShortDefs

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
theorem short4_ok : shortCheck 4 = true := by decide +kernel
theorem short9_ok : shortCheck 9 = true := by decide +kernel
theorem short14_ok : shortCheck 14 = true := by decide +kernel
theorem short19_ok : shortCheck 19 = true := by decide +kernel
theorem short24_ok : shortCheck 24 = true := by decide +kernel
theorem short29_ok : shortCheck 29 = true := by decide +kernel
theorem short34_ok : shortCheck 34 = true := by decide +kernel
theorem short39_ok : shortCheck 39 = true := by decide +kernel
theorem short44_ok : shortCheck 44 = true := by decide +kernel
theorem short49_ok : shortCheck 49 = true := by decide +kernel
theorem short54_ok : shortCheck 54 = true := by decide +kernel
theorem short59_ok : shortCheck 59 = true := by decide +kernel
theorem short64_ok : shortCheck 64 = true := by decide +kernel
theorem short69_ok : shortCheck 69 = true := by decide +kernel
theorem short74_ok : shortCheck 74 = true := by decide +kernel
theorem short79_ok : shortCheck 79 = true := by decide +kernel
theorem short84_ok : shortCheck 84 = true := by decide +kernel
theorem short89_ok : shortCheck 89 = true := by decide +kernel
theorem short94_ok : shortCheck 94 = true := by decide +kernel
theorem short99_ok : shortCheck 99 = true := by decide +kernel
theorem short104_ok : shortCheck 104 = true := by decide +kernel
theorem short109_ok : shortCheck 109 = true := by decide +kernel
theorem short114_ok : shortCheck 114 = true := by decide +kernel
theorem short119_ok : shortCheck 119 = true := by decide +kernel
theorem short124_ok : shortCheck 124 = true := by decide +kernel
theorem short129_ok : shortCheck 129 = true := by decide +kernel
theorem short134_ok : shortCheck 134 = true := by decide +kernel
end MLDSA.KS.Helper.V
