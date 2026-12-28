/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/PathChecks.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of the raw route before and after the rounds (see L4e/Entry.lean). -/
import L16i.HK.Entry

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
theorem entry_ok : entryOK = true := by decide +kernel
theorem exit_ok : exitOK = true := by decide +kernel
end MLDSA.KS.Helper.GS
