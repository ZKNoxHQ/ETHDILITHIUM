/- SPDX-License-Identifier: MIT
   L14b: the hint decoder of L5i discharges L5k's hypothesis `Hint87Spec`.

   hint87Dests_sub: the 305 jump targets of L5i are in L5k's `hint87JD` (decide).
   hint87Spec: `H87.Hint87Spec` holds (from `L5i.dfq87x2_hints_noble`). -/
import L5i.Hint87Spec
import L5k.Nist87

set_option autoImplicit false

namespace MLDSA.KS.L14b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

/-- Every jump target of L5i's decoder is in L5k's list of the JUMPDESTs of [12514, 15507). -/
theorem hint87Dests_sub : ∀ p, p ∈ L5i.hint87Dests → p ∈ H87.hint87JD := by
  decide

/-- The two lists are in fact equal. -/
theorem hint87Dests_eq : L5i.hint87Dests = H87.hint87JD := by
  decide

/-- L5k's hypothesis on the hint decoder holds. -/
theorem hint87Spec : H87.Hint87Spec := by
  intro E D K hd hsel hsz _ mem rds
  exact L5i.dfq87x2_hints_noble E D K (fun p hp => hd p (hint87Dests_sub p hp)) hsel hsz mem rds

end MLDSA.KS.L14b
