/- SPDX-License-Identifier: MIT
   Kernel checks of the first leg of inputs of fewer than 136 bytes (see S/ShortDefs.lean). -/
import MLDSA.KS.Helper.S.ShortDefs
namespace MLDSA.KS.Helper
theorem short3_ok : shortCheck 3 = true := by decide +kernel
theorem short8_ok : shortCheck 8 = true := by decide +kernel
theorem short13_ok : shortCheck 13 = true := by decide +kernel
theorem short18_ok : shortCheck 18 = true := by decide +kernel
theorem short23_ok : shortCheck 23 = true := by decide +kernel
theorem short28_ok : shortCheck 28 = true := by decide +kernel
theorem short33_ok : shortCheck 33 = true := by decide +kernel
theorem short38_ok : shortCheck 38 = true := by decide +kernel
theorem short43_ok : shortCheck 43 = true := by decide +kernel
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
end MLDSA.KS.Helper
