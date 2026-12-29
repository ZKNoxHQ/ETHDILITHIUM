/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/U/ChecksT4.lean to the helper V20.
   L2d: kernel checks of the generic absorb loop of the helper (U/Defs.lean). -/
import L23a.H.U.Defs

set_option autoImplicit false

namespace MLDSA.KS.Helper.V

/-- The last block of r bytes, r = 68 to 84. -/
theorem chkTail68_ok : chkTail 68 = true := by decide +kernel
theorem chkTail69_ok : chkTail 69 = true := by decide +kernel
theorem chkTail70_ok : chkTail 70 = true := by decide +kernel
theorem chkTail71_ok : chkTail 71 = true := by decide +kernel
theorem chkTail72_ok : chkTail 72 = true := by decide +kernel
theorem chkTail73_ok : chkTail 73 = true := by decide +kernel
theorem chkTail74_ok : chkTail 74 = true := by decide +kernel
theorem chkTail75_ok : chkTail 75 = true := by decide +kernel
theorem chkTail76_ok : chkTail 76 = true := by decide +kernel
theorem chkTail77_ok : chkTail 77 = true := by decide +kernel
theorem chkTail78_ok : chkTail 78 = true := by decide +kernel
theorem chkTail79_ok : chkTail 79 = true := by decide +kernel
theorem chkTail80_ok : chkTail 80 = true := by decide +kernel
theorem chkTail81_ok : chkTail 81 = true := by decide +kernel
theorem chkTail82_ok : chkTail 82 = true := by decide +kernel
theorem chkTail83_ok : chkTail 83 = true := by decide +kernel
theorem chkTail84_ok : chkTail 84 = true := by decide +kernel

end MLDSA.KS.Helper.V
