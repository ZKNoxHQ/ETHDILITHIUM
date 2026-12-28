/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/U/ChecksT7.lean to the helper V20.
   L2d: kernel checks of the generic absorb loop of the helper (U/Defs.lean). -/
import L23a.H.U.Defs

set_option autoImplicit false

namespace MLDSA.KS.Helper.V

/-- The last block of r bytes, r = 119 to 135. -/
theorem chkTail119_ok : chkTail 119 = true := by decide +kernel
theorem chkTail120_ok : chkTail 120 = true := by decide +kernel
theorem chkTail121_ok : chkTail 121 = true := by decide +kernel
theorem chkTail122_ok : chkTail 122 = true := by decide +kernel
theorem chkTail123_ok : chkTail 123 = true := by decide +kernel
theorem chkTail124_ok : chkTail 124 = true := by decide +kernel
theorem chkTail125_ok : chkTail 125 = true := by decide +kernel
theorem chkTail126_ok : chkTail 126 = true := by decide +kernel
theorem chkTail127_ok : chkTail 127 = true := by decide +kernel
theorem chkTail128_ok : chkTail 128 = true := by decide +kernel
theorem chkTail129_ok : chkTail 129 = true := by decide +kernel
theorem chkTail130_ok : chkTail 130 = true := by decide +kernel
theorem chkTail131_ok : chkTail 131 = true := by decide +kernel
theorem chkTail132_ok : chkTail 132 = true := by decide +kernel
theorem chkTail133_ok : chkTail 133 = true := by decide +kernel
theorem chkTail134_ok : chkTail 134 = true := by decide +kernel
theorem chkTail135_ok : chkTail 135 = true := by decide +kernel

end MLDSA.KS.Helper.V
