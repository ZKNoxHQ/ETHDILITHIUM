/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/U/ChecksT6.lean to the helper V20.
   L2d: kernel checks of the generic absorb loop of the helper (U/Defs.lean). -/
import L23a.H.U.Defs

set_option autoImplicit false

namespace MLDSA.KS.Helper.V

/-- The last block of r bytes, r = 102 to 118. -/
theorem chkTail102_ok : chkTail 102 = true := by decide +kernel
theorem chkTail103_ok : chkTail 103 = true := by decide +kernel
theorem chkTail104_ok : chkTail 104 = true := by decide +kernel
theorem chkTail105_ok : chkTail 105 = true := by decide +kernel
theorem chkTail106_ok : chkTail 106 = true := by decide +kernel
theorem chkTail107_ok : chkTail 107 = true := by decide +kernel
theorem chkTail108_ok : chkTail 108 = true := by decide +kernel
theorem chkTail109_ok : chkTail 109 = true := by decide +kernel
theorem chkTail110_ok : chkTail 110 = true := by decide +kernel
theorem chkTail111_ok : chkTail 111 = true := by decide +kernel
theorem chkTail112_ok : chkTail 112 = true := by decide +kernel
theorem chkTail113_ok : chkTail 113 = true := by decide +kernel
theorem chkTail114_ok : chkTail 114 = true := by decide +kernel
theorem chkTail115_ok : chkTail 115 = true := by decide +kernel
theorem chkTail116_ok : chkTail 116 = true := by decide +kernel
theorem chkTail117_ok : chkTail 117 = true := by decide +kernel
theorem chkTail118_ok : chkTail 118 = true := by decide +kernel

end MLDSA.KS.Helper.V
