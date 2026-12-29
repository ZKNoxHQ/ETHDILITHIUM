/- SPDX-License-Identifier: MIT
   L23a: non-vacuity of the hypothesis structure `HelperCallV20` (L23a/H/Main.lean): it holds in a concrete world
   whose account 1 holds V20 (L12f's `X170`, every creation at 1), and so does L12f's `Helper170Spec` for V20. -/
import L23a.H.Main

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L23a

/-- A world with V20 at address 1 and no other code. -/
def wV20 : L15.World := fun a => if a = 1 then ⟨MLDSA.KS.Helper.V.imgV20, fun _ => 0⟩ else ⟨[], fun _ => 0⟩

theorem wV20_code : (wV20 1).code = MLDSA.KS.Helper.V.imgV20 := by simp [wV20]

/-- `HelperCallV20` is satisfiable (its hypotheses hold in a concrete world). -/
theorem helperCallV20_nonvacuous :
    MLDSA.KS.Helper.V.HelperCallV20 (L15.frame L12f.X170 wV20 (L15.callI L12f.X170 wV20 1) 1 [] 0) 1
      (fun K => L15.frame L12f.X170 wV20 (L15.callI L12f.X170 wV20 0) 1 K 0) :=
  MLDSA.KS.Helper.V.helperCallV20_world L12f.X170 wV20 1 0 wV20_code

/-- `Helper170Spec` (L12f) is satisfied by the ideal calls of a world holding V20. -/
theorem helperV20Spec_nonvacuous : ∃ (Q : Nat → List Nat → Option (List Nat)) (hp : Nat), L12f.Helper170Spec Q hp :=
  ⟨_, 1, MLDSA.KS.Helper.V.helperV20_world L12f.X170 wV20 1 0 wV20_code⟩

end L23a
