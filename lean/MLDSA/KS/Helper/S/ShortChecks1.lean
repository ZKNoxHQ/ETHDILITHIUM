/- SPDX-License-Identifier: MIT
   Kernel checks of the first leg of inputs of fewer than 136 bytes (see S/ShortDefs.lean). -/
import MLDSA.KS.Helper.S.ShortDefs
namespace MLDSA.KS.Helper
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
end MLDSA.KS.Helper
