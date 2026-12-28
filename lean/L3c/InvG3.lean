/- SPDX-License-Identifier: MIT
   L3c: the inlined inverse kernel of the deployed DFQ65G3: `invCode 3296` at 53388. -/
import L3c.ImgG3
import L3c.InvG2

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L3c.G3
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q MLDSA.KS.Deploy

theorem inv_pre : segOK TOP N ps 53389 (invPre 3296) = true ∧ (invPre 3296).length = 2786 := by decide +kernel
theorem inv_col : segOK TOP N ps (53389 + 2786) (invCol 3296) = true ∧ (invCol 3296).length = 2729 := by
  decide +kernel
theorem inv_tail : segOK TOP N ps (53389 + 2786 + 2729) (invTail 3296) = true ∧ (invTail 3296).length = 2294 := by
  decide +kernel
theorem inv_ends : segOK TOP N ps 53388 [0x5b] = true ∧ segOK TOP N ps (53389 + 2786 + 2729 + 2294) [0x96, 0x56] = true := by
  decide +kernel

/-- **The inlined inverse kernel of the deployed DFQ65G3.** -/
theorem deployed_invG3 (s : Nat) (code : Nat → Nat) (hc : ∀ p, code p = (rtO TOP N ps s).getD p 0) :
    CodeAt code 53388 (invCode 3296) := by
  rw [invCode_split']
  apply codeAt_app4
  · exact codeAt_seg TOP N ps s code hc _ _ inv_ends.1
  · exact codeAt_seg TOP N ps s code hc _ _ inv_pre.1
  · rw [inv_pre.2]; exact codeAt_seg TOP N ps s code hc _ _ inv_col.1
  · rw [inv_pre.2, inv_col.2]; exact codeAt_seg TOP N ps s code hc _ _ inv_tail.1
  · rw [inv_pre.2, inv_col.2, inv_tail.2]; exact codeAt_seg TOP N ps s code hc _ _ inv_ends.2

end L3c.G3
