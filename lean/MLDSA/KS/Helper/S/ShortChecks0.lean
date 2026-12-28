/- SPDX-License-Identifier: MIT
   Kernel checks of the first leg of inputs of fewer than 136 bytes (see S/ShortDefs.lean). -/
import MLDSA.KS.Helper.S.ShortDefs
namespace MLDSA.KS.Helper
theorem short0_ok : shortCheck 0 = true := by decide +kernel
theorem short5_ok : shortCheck 5 = true := by decide +kernel
theorem short10_ok : shortCheck 10 = true := by decide +kernel
theorem short15_ok : shortCheck 15 = true := by decide +kernel
theorem short20_ok : shortCheck 20 = true := by decide +kernel
theorem short25_ok : shortCheck 25 = true := by decide +kernel
theorem short30_ok : shortCheck 30 = true := by decide +kernel
theorem short35_ok : shortCheck 35 = true := by decide +kernel
theorem short40_ok : shortCheck 40 = true := by decide +kernel
theorem short45_ok : shortCheck 45 = true := by decide +kernel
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
theorem out_ok : outCheck = true := by decide +kernel
end MLDSA.KS.Helper
