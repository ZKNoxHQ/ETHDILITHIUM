/- SPDX-License-Identifier: MIT
   Bytes of a code given as one number, and their decoding into the instructions of `X4.XOp`. -/
import X4.Abs

set_option autoImplicit false

namespace X4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Deep

/-- The n low bytes of N, most significant first, in front of `acc`. -/
def bytesAcc : Nat → Nat → List Nat → List Nat
  | 0, _, acc => acc
  | n + 1, N, acc => bytesAcc n (N / 256) (N % 256 :: acc)

def bytesOf (n N : Nat) : List Nat := bytesAcc n N []

def bigN (l : List Nat) : Nat := l.foldl (fun acc b => acc * 256 + b) 0

/-- Decoding with fuel. -/
def decX : Nat → List Nat → List XOp
  | 0, _ => []
  | _, [] => []
  | f + 1, b :: rest =>
    if 0x5f ≤ b ∧ b ≤ 0x7f then
      .d (.op (.push (b - 0x5f) (bigN (rest.take (b - 0x5f))))) :: decX f (rest.drop (b - 0x5f))
    else if b = 0x19 then .not :: decX f rest
    else if b = 0xe6 then .d (.dupn (rest.headD 0)) :: decX f rest.tail
    else if b = 0xe7 then .d (.swapn (rest.headD 0)) :: decX f rest.tail
    else if b = 0xe8 then .d (.exch (rest.headD 0)) :: decX f rest.tail
    else .d (.op (decodeByte b)) :: decX f rest

/-- Equality of lists of numbers, for the kernel. -/
def eqL : List Nat → List Nat → Bool
  | [], [] => true
  | a :: as, b :: bs => (a == b) && eqL as bs
  | _, _ => false

theorem eqL_eq : ∀ (a b : List Nat), eqL a b = true → a = b
  | [], [], _ => rfl
  | a :: as, b :: bs, h => by
    simp only [eqL, Bool.and_eq_true, beq_iff_eq] at h
    rw [h.1, eqL_eq as bs h.2]
  | [], _ :: _, h => by cases h
  | _ :: _, [], h => by cases h

/-- The bytes decode to instructions of the subset, and back. -/
def decOK (L : List Nat) : Bool := (decX L.length L).all okX && eqL (asmX (decX L.length L)) L

theorem decOK_sound (L : List Nat) (h : decOK L = true) :
    (decX L.length L).all okX = true ∧ asmX (decX L.length L) = L := by
  simp only [decOK, Bool.and_eq_true] at h
  exact ⟨h.1, eqL_eq _ _ h.2⟩

end X4
