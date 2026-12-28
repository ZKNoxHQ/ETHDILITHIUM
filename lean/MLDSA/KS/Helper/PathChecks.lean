/- SPDX-License-Identifier: MIT
   Kernel checks of the 800-byte path before and after the rounds (see Entry.lean). -/
import MLDSA.KS.Helper.Entry
namespace MLDSA.KS.Helper
theorem entry_ok : entryOK = true := by decide +kernel
theorem exit_ok : exitOK = true := by decide +kernel
end MLDSA.KS.Helper
