/- SPDX-License-Identifier: MIT
   Kernel checks of the first leg of inputs of fewer than 136 bytes (see S/ShortDefs.lean). -/
import MLDSA.KS.Helper.S.ShortDefs
namespace MLDSA.KS.Helper
theorem short4_ok : shortCheck 4 = true := by decide +kernel
theorem short9_ok : shortCheck 9 = true := by decide +kernel
theorem short14_ok : shortCheck 14 = true := by decide +kernel
theorem short19_ok : shortCheck 19 = true := by decide +kernel
theorem short24_ok : shortCheck 24 = true := by decide +kernel
theorem short29_ok : shortCheck 29 = true := by decide +kernel
theorem short34_ok : shortCheck 34 = true := by decide +kernel
theorem short39_ok : shortCheck 39 = true := by decide +kernel
theorem short44_ok : shortCheck 44 = true := by decide +kernel
theorem short50_ok : shortCheck 50 = true := by decide +kernel
theorem short55_ok : shortCheck 55 = true := by decide +kernel
theorem short60_ok : shortCheck 60 = true := by decide +kernel
theorem short65_ok : shortCheck 65 = true := by decide +kernel
theorem short70_ok : shortCheck 70 = true := by decide +kernel
theorem short75_ok : shortCheck 75 = true := by decide +kernel
theorem short80_ok : shortCheck 80 = true := by decide +kernel
theorem short85_ok : shortCheck 85 = true := by decide +kernel
theorem short90_ok : shortCheck 90 = true := by decide +kernel
theorem short95_ok : shortCheck 95 = true := by decide +kernel
theorem short100_ok : shortCheck 100 = true := by decide +kernel
theorem short105_ok : shortCheck 105 = true := by decide +kernel
theorem short110_ok : shortCheck 110 = true := by decide +kernel
theorem short115_ok : shortCheck 115 = true := by decide +kernel
theorem short120_ok : shortCheck 120 = true := by decide +kernel
theorem short125_ok : shortCheck 125 = true := by decide +kernel
theorem short130_ok : shortCheck 130 = true := by decide +kernel
theorem short135_ok : shortCheck 135 = true := by decide +kernel
end MLDSA.KS.Helper
