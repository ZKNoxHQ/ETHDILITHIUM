/- SPDX-License-Identifier: MIT
   L16f: the ACVP compact key contract bytes, chunks 0..3 (atoms 0..52) against the template with `acvpC`. -/
import L16f.SlabCT
import L16f.SlabCK
import L16c.SlabAcvp
set_option autoImplicit false

namespace L16f
open MLDSA.KS.Deep L16c

theorem acvp_ch0 : asmD (((slabCAtoms.drop 0).take 14).flatten.map (TI.inst acvpC)) = acvpCB0 := by decide +kernel
theorem acvp_ch1 : asmD (((slabCAtoms.drop 14).take 13).flatten.map (TI.inst acvpC)) = acvpCB1 := by decide +kernel
theorem acvp_ch2 : asmD (((slabCAtoms.drop 27).take 13).flatten.map (TI.inst acvpC)) = acvpCB2 := by decide +kernel
theorem acvp_ch3 : asmD (((slabCAtoms.drop 40).take 13).flatten.map (TI.inst acvpC)) = acvpCB3 := by decide +kernel

end L16f
