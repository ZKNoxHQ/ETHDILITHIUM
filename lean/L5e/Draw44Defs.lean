/- SPDX-License-Identifier: MIT
   Vocabulary of the draw-record path of DFQ44X2 (calldata of 160 bytes).
   As in DFQ65X2 (MLDSA/KS/Dec/DrawDefs), with the 39 draws of ML-DSA-44:
   draw i (i < 39) copies the lane of coefficient j to the lane of
   coefficient 217 + i, then a sign lane to the lane of coefficient j. The
   record holds 24 draws in its first half and 15 in its second. -/
import MLDSA.KS.Dec.DrawDefs

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA

/-- Byte index of draw i in its calldata word. -/
def dkOf44 (i : Nat) : Nat := if i < 24 then i else i - 24

/-- Address of the lane of coefficient 217 + i. -/
def dstOf44 (i : Nat) : Nat := 32 + 8 * Ball.lane (217 + i)

/-- The last four draws store the lane index without the offset of four lanes. -/
def exOf44 (i : Nat) : Nat := if i < 35 then 0 else 32

end MLDSA.KS.L5e
