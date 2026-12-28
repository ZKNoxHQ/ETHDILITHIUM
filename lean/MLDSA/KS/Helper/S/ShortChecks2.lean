/- SPDX-License-Identifier: MIT
   Kernel checks of the first leg of inputs of fewer than 136 bytes (see S/ShortDefs.lean). -/
import MLDSA.KS.Helper.S.ShortDefs
namespace MLDSA.KS.Helper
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
end MLDSA.KS.Helper
