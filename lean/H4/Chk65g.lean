/- SPDX-License-Identifier: MIT
   helper65g: the segments of Segs.lean on its code. -/
import H4.Segs
import H4.Img65g
set_option autoImplicit false

namespace MLDSA.KS.H4.X65g

theorem ka_ok : segOK B J (s65a 339 7200 1593 (natsV K)) = true := by decide +kernel
theorem kb_ok : segOK B J (s65b 1594 7200 3322 (natsV K)) = true := by decide +kernel
theorem kc_ok : segOK B J (s65c 3323 5706 (natsV K)) = true := by decide +kernel

end MLDSA.KS.H4.X65g
