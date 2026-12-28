/- SPDX-License-Identifier: MIT
   L4e: kernel checks of the raw route before and after the rounds (see L4e/Entry.lean). -/
import L4e.Entry

set_option autoImplicit false

namespace MLDSA.KS.Helper.G
theorem entry_ok : entryOK = true := by decide +kernel
theorem exit_ok : exitOK = true := by decide +kernel
end MLDSA.KS.Helper.G
