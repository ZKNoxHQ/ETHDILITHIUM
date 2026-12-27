/- SPDX-License-Identifier: MIT
   Straight-line execution of the inverse kernel segments. -/
import MLDSA.KS.Mem
import MLDSA.KS.Inv.Data

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm

/-- Stack below the octets: the register block of the header, top first. -/
def regStack (l16 mx l6 lo hi sc : Nat) (S : List Nat) : List Nat :=
  sc :: hi :: lo :: l6 :: mx :: l16 :: 0 :: 0 :: 0 :: 0 :: 0 :: 0 :: 0 :: S

set_option maxRecDepth 100000 in
theorem oct_run (cd : Nat → UInt8) (b : Nat) (K : Nat → Nat) (l16 mx l6 lo hi sc : Nat)
    (S : List Nat) (m : Nat → Nat) :
    run cd (octOps b K) (.running ⟨regStack l16 mx l6 lo hi sc S, m⟩) =
      .running ⟨regStack l16 mx l6 lo hi sc S, mstoreAll m (octStores cd b K l16 mx l6 lo hi sc)⟩ := rfl

end MLDSA.KS.Inv
