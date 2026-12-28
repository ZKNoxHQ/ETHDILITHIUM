/- SPDX-License-Identifier: MIT
   L12e: final checks on the abstract state st3 after the NTT body of the generic ML-DSA-65 forward kernel
   (kernel-checked): every residue store is the coefficient of its address (dotsOK); returned bytes [0, 1540). -/
import L12e.St3

set_option autoImplicit false

namespace L12e

set_option maxRecDepth 1000000 in
theorem dots_ok : dotsOK st3 = true := by decide +kernel

set_option maxRecDepth 1000000 in
theorem bytes_ok0 : bytesOKr st3 0 = true := by decide +kernel

set_option maxRecDepth 1000000 in
theorem bytes_ok1 : bytesOKr st3 1 = true := by decide +kernel

set_option maxRecDepth 1000000 in
theorem bytes_ok2 : bytesOKr st3 2 = true := by decide +kernel

set_option maxRecDepth 1000000 in
theorem bytes_ok3 : bytesOKr st3 3 = true := by decide +kernel
end L12e
