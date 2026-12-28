/- SPDX-License-Identifier: MIT
   The bytes of the 44 response decoder: the instructions dec44Ops assemble to dec44B, which is the
   slice [10, 4213) of kern44A (runtime [1019, 5222) of DFQ44X2, checked by tools/l5c_gen.py). -/
import L5e.Dec44Data
import L5c.Raw44

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Inv (eqNL eqNL_eq)

set_option maxRecDepth 1000000 in
theorem dec44_code : eqNL ((assemble dec44Ops).map UInt8.toNat) dec44B = true ∧ seg3OK dec44Ops = true ∧
    dec44B.length = 4203 := by decide +kernel

theorem codeAt_dropTake (code : Nat → Nat) (a : Nat) (L : List Nat) (h : CodeAt code a L) (k n : Nat) :
    CodeAt code (a + k) ((L.drop k).take n) := by
  intro i hi
  simp only [List.length_take, List.length_drop] at hi
  have h1 := h (k + i) (by omega)
  rw [Nat.add_assoc, h1]
  simp only [List.getD_eq_getElem?_getD, List.getElem?_take, List.getElem?_drop]
  rw [if_pos (by omega)]

set_option maxRecDepth 1000000 in
theorem dec44_slice : eqNL ((L5c.kern44A.drop 10).take 4203) dec44B = true := by decide +kernel

theorem dec44_at (code : Nat → Nat) (h : CodeAt code 1009 L5c.kern44A) : CodeAt code 1019 dec44B := by
  have := codeAt_dropTake code 1009 _ h 10 4203
  rwa [eqNL_eq _ _ dec44_slice] at this

end MLDSA.KS.L5e
