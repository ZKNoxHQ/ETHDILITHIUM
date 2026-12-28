/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/ShortChecks3.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of the first leg of marked inputs of fewer than 136 bytes (see L4e/ShortDefs.lean). -/
import L16i.HK.ShortDefs

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
theorem short3_ok : shortCheck 3 = true := by decide +kernel
theorem short8_ok : shortCheck 8 = true := by decide +kernel
theorem short13_ok : shortCheck 13 = true := by decide +kernel
theorem short18_ok : shortCheck 18 = true := by decide +kernel
theorem short23_ok : shortCheck 23 = true := by decide +kernel
theorem short28_ok : shortCheck 28 = true := by decide +kernel
theorem short33_ok : shortCheck 33 = true := by decide +kernel
theorem short38_ok : shortCheck 38 = true := by decide +kernel
theorem short43_ok : shortCheck 43 = true := by decide +kernel
theorem short53_ok : shortCheck 53 = true := by decide +kernel
theorem short58_ok : shortCheck 58 = true := by decide +kernel
theorem short63_ok : shortCheck 63 = true := by decide +kernel
theorem short68_ok : shortCheck 68 = true := by decide +kernel
theorem short73_ok : shortCheck 73 = true := by decide +kernel
theorem short78_ok : shortCheck 78 = true := by decide +kernel
theorem short83_ok : shortCheck 83 = true := by decide +kernel
theorem short88_ok : shortCheck 88 = true := by decide +kernel
theorem short93_ok : shortCheck 93 = true := by decide +kernel
theorem short98_ok : shortCheck 98 = true := by decide +kernel
theorem short103_ok : shortCheck 103 = true := by decide +kernel
theorem short108_ok : shortCheck 108 = true := by decide +kernel
theorem short113_ok : shortCheck 113 = true := by decide +kernel
theorem short118_ok : shortCheck 118 = true := by decide +kernel
theorem short123_ok : shortCheck 123 = true := by decide +kernel
theorem short128_ok : shortCheck 128 = true := by decide +kernel
theorem short133_ok : shortCheck 133 = true := by decide +kernel
end MLDSA.KS.Helper.GS
