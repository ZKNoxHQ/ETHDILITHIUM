/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/U/ChecksT3.lean to the helper V20.
   L2d: kernel checks of the generic absorb loop of the helper (U/Defs.lean). -/
import L23a.H.U.Defs

set_option autoImplicit false

namespace MLDSA.KS.Helper.V

/-- The last block of r bytes, r = 51 to 67. -/
theorem chkTail51_ok : chkTail 51 = true := by decide +kernel
theorem chkTail52_ok : chkTail 52 = true := by decide +kernel
theorem chkTail53_ok : chkTail 53 = true := by decide +kernel
theorem chkTail54_ok : chkTail 54 = true := by decide +kernel
theorem chkTail55_ok : chkTail 55 = true := by decide +kernel
theorem chkTail56_ok : chkTail 56 = true := by decide +kernel
theorem chkTail57_ok : chkTail 57 = true := by decide +kernel
theorem chkTail58_ok : chkTail 58 = true := by decide +kernel
theorem chkTail59_ok : chkTail 59 = true := by decide +kernel
theorem chkTail60_ok : chkTail 60 = true := by decide +kernel
theorem chkTail61_ok : chkTail 61 = true := by decide +kernel
theorem chkTail62_ok : chkTail 62 = true := by decide +kernel
theorem chkTail63_ok : chkTail 63 = true := by decide +kernel
theorem chkTail64_ok : chkTail 64 = true := by decide +kernel
theorem chkTail65_ok : chkTail 65 = true := by decide +kernel
theorem chkTail66_ok : chkTail 66 = true := by decide +kernel
theorem chkTail67_ok : chkTail 67 = true := by decide +kernel

end MLDSA.KS.Helper.V
