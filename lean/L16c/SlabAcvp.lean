/- SPDX-License-Identifier: MIT
   L16c: the key contract of the ACVP ML-DSA-44 key of L5j (sring/key-s.mjs output, tools/l16c_gen.py --check):
   its bytes are the template with the 1280 constants `acvpC`. -/
import L16c.SlabT
import L16c.SlabK
set_option autoImplicit false

namespace L16c
open MLDSA.KS.Deep

def acvpC (n i j : Nat) : Nat := acvpTab.getD (20 * n + 5 * i + j) 0

theorem acvp_pre : asmD (slabPre.map (TI.inst acvpC)) = acvpPreB := by decide +kernel
theorem acvp_c0 : asmD (slabC0.map (TI.inst acvpC)) = acvpB0 := by decide +kernel
theorem acvp_c1 : asmD (slabC1.map (TI.inst acvpC)) = acvpB1 := by decide +kernel
theorem acvp_c2 : asmD (slabC2.map (TI.inst acvpC)) = acvpB2 := by decide +kernel
theorem acvp_c3 : asmD (slabC3.map (TI.inst acvpC)) = acvpB3 := by decide +kernel
theorem acvp_c4 : asmD (slabC4.map (TI.inst acvpC)) = acvpB4 := by decide +kernel
theorem acvp_c5 : asmD (slabC5.map (TI.inst acvpC)) = acvpB5 := by decide +kernel
theorem acvp_c6 : asmD (slabC6.map (TI.inst acvpC)) = acvpB6 := by decide +kernel
theorem acvp_c7 : asmD (slabC7.map (TI.inst acvpC)) = acvpB7 := by decide +kernel
theorem acvp_end : asmD (slabEnd.map (TI.inst acvpC)) = acvpEndB := by decide +kernel

theorem asmD_append (A B : List DOp) : asmD (A ++ B) = asmD A ++ asmD B := List.flatMap_append

/-- **The bytes of the compiled key contract** (key-s.mjs on the ACVP key, without tr) are the template with
    the constants `acvpC`. -/
theorem acvp_code : asmD (slabProg.map (TI.inst acvpC)) = acvpCode := by
  simp only [slabProg, List.map_append, asmD_append, acvp_pre, acvp_c0, acvp_c1, acvp_c2, acvp_c3, acvp_c4,
    acvp_c5, acvp_c6, acvp_c7, acvp_end, acvpCode, List.append_assoc]

theorem acvp_len : acvpCode.length = 53046 := by decide +kernel

end L16c
