/- SPDX-License-Identifier: MIT
   L23a (tools/l23a_port.py): kernel checks of the first leg of the inputs of fewer than 136 bytes of the helper V20
   (see S/ShortDefs.lean); 48 bytes is one of them. -/
import L23a.H.S.ShortDefs

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
theorem short2_ok : shortCheck 2 = true := by decide +kernel
theorem short7_ok : shortCheck 7 = true := by decide +kernel
theorem short12_ok : shortCheck 12 = true := by decide +kernel
theorem short17_ok : shortCheck 17 = true := by decide +kernel
theorem short22_ok : shortCheck 22 = true := by decide +kernel
theorem short27_ok : shortCheck 27 = true := by decide +kernel
theorem short32_ok : shortCheck 32 = true := by decide +kernel
theorem short37_ok : shortCheck 37 = true := by decide +kernel
theorem short42_ok : shortCheck 42 = true := by decide +kernel
theorem short47_ok : shortCheck 47 = true := by decide +kernel
theorem short52_ok : shortCheck 52 = true := by decide +kernel
theorem short57_ok : shortCheck 57 = true := by decide +kernel
theorem short62_ok : shortCheck 62 = true := by decide +kernel
theorem short67_ok : shortCheck 67 = true := by decide +kernel
theorem short72_ok : shortCheck 72 = true := by decide +kernel
theorem short77_ok : shortCheck 77 = true := by decide +kernel
theorem short82_ok : shortCheck 82 = true := by decide +kernel
theorem short87_ok : shortCheck 87 = true := by decide +kernel
theorem short92_ok : shortCheck 92 = true := by decide +kernel
theorem short97_ok : shortCheck 97 = true := by decide +kernel
theorem short102_ok : shortCheck 102 = true := by decide +kernel
theorem short107_ok : shortCheck 107 = true := by decide +kernel
theorem short112_ok : shortCheck 112 = true := by decide +kernel
theorem short117_ok : shortCheck 117 = true := by decide +kernel
theorem short122_ok : shortCheck 122 = true := by decide +kernel
theorem short127_ok : shortCheck 127 = true := by decide +kernel
theorem short132_ok : shortCheck 132 = true := by decide +kernel
end MLDSA.KS.Helper.V
