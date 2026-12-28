/- SPDX-License-Identifier: MIT
   Vocabulary of the draw-record path of DFQ87X2 (calldata of 160 bytes).
   As in DFQ65X2 (MLDSA/KS/Dec/DrawDefs), with the 60 draws of ML-DSA-87:
   draw i (i < 60) copies the lane of coefficient j to the lane of
   coefficient 196 + i, then a sign lane to the lane of coefficient j. The
   record holds 32 draws in its first half and 28 in its second.

   Sem87 generalizes Dec.Sem: the address of the source lane is any function
   X of the memory (Dec.xw for every draw but the first one, which computes
   it from the stack). -/
import MLDSA.KS.Dec.DrawDefs

set_option autoImplicit false

namespace MLDSA.KS.L5g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Dec (bt mv2)

/-- Byte index of draw i in its calldata word. -/
def dkOf87 (i : Nat) : Nat := if i < 32 then i else i - 32

/-- Address of the lane of coefficient 196 + i. -/
def dstOf87 (i : Nat) : Nat := 32 + 8 * Ball.lane (196 + i)

/-- The last four draws store the lane index without the offset of four lanes. -/
def exOf87 (i : Nat) : Nat := if i < 56 then 0 else 32

/-- The instructions `ops` of one draw, on a stack that starts with the word of signs G: the memory
    after them, for the source address X mem, the byte index k and the destination dst. -/
def Sem87 (E : Env3) (ops : List Op) (R : List Nat) (X : (Nat → Nat) → Nat) (k dst : Nat) : Prop :=
  ∀ (G : Nat) (mem : Nat → Nat) (m : Nat), ∃ m',
    run1 E ops (.running ⟨G :: R, mem⟩, m) = (.running ⟨G :: R, mv2 mem dst (X mem) (bt k G)⟩, m')

end MLDSA.KS.L5g
