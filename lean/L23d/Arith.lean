/- SPDX-License-Identifier: MIT
   L23d: L21d's arithmetic obligation `ArithOK` for every environment, from lots L22d (tables, forward NTT) and
   L22e (matvec, inverse NTT): L22e's copy `TW` of the `_TW_DOT` literal is L22d's `twDot`. -/
import L22d.Fwd
import L22d.Tab
import L22e.IvMain
set_option autoImplicit false

namespace L23d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm3 L21d

theorem TW_eq : L22e.TW = L22d.twDot := by decide

theorem tabM_eq (mem : Nat → Nat) (F : Nat) : L22d.TabM mem F → L22e.TabM mem F := by
  intro h; unfold L22e.TabM; rw [TW_eq]; exact h

theorem splitM_eq (mem : Nat → Nat) (d : Nat) (v : Array Nat) : L22d.SplitM mem d v → L22e.SplitM mem d v :=
  fun h => h

/-- **L21d's `ArithOK`, for every environment.** -/
theorem arithOK (E : Env3) : ArithOK E :=
  L22e.arithOK_of E (fun mem F h => tabM_eq mem F (L22d.arith_tables E mem F h))
    (fun mem d v h => splitM_eq mem d v (L22d.arith_fwd E mem d v h))

end L23d
