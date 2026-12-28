/- SPDX-License-Identifier: MIT
   L15: pieces shared by the world-level headline theorems.
   * `abi3_frame`, `abi4_frame`: the ABI hypotheses read only the calldata and the value of the frame, so
     they hold for every frame of the same call, whatever its calls.
   * `world_iff`: an iff on the frame of the transaction with the ideal calls (patched on the helper's
     huge inputs) gives the soundness direction and the completeness direction in the bounded model. -/
import L15.Deploy
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L15
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4)
open MLDSA.KS.Deploy (helperImg)

theorem helperImg_ne : helperImg ≠ [] := by
  intro e
  have := L10.helperImg_length
  rw [e] at this
  cases this

theorem abi3_frame (X : Ext) (w : World) (Q Q' : Nat → List Nat → Option (List Nat)) (a : Nat) (I : List Nat)
    (v po so sl : Nat) (A : Abi3 (frame X w Q a I v) po so sl) : Abi3 (frame X w Q' a I v) po so sl :=
  ⟨A.sel, A.value, A.size, A.head, A.hpo, A.hso, A.hpk, A.hsl, A.pob, A.sob⟩

theorem abi4_frame (X : Ext) (w : World) (Q Q' : Nat → List Nat → Option (List Nat)) (a : Nat) (I : List Nat)
    (v po mo so co ml sl cl : Nat) (A : Abi4 (frame X w Q a I v) po mo so co ml sl cl) :
    Abi4 (frame X w Q' a I v) po mo so co ml sl cl :=
  ⟨A.sel, A.value, A.size, A.head, A.hpo, A.hmo, A.hso, A.hco, A.hpk, A.hml, A.hsl, A.hcl, A.pob, A.mob, A.sob, A.cob⟩

/-- From an iff on the frame of the transaction (ideal calls, patched on the helper's huge inputs) to the
    bounded model. -/
theorem world_iff (X : Ext) (w : World) (helper s : Nat) (I : List Nat) (v : Nat) (B : List Nat) (P : Prop)
    (h : Ends5 (topH X w helper s I v) (xsW w) (.ret B) ↔ P) :
    (WRet X w s I v B → P) ∧ (P → WRet X w s I v B ∨ WOut X w s I v) := by
  refine ⟨fun hw => h.1 ?_, fun hp => ?_⟩
  · obtain ⟨m, b, hr⟩ := wret_ideal X w s I v _ (topH_calls_small X w helper) B hw
    exact ⟨m, b, hr⟩
  · obtain ⟨m, b, hr⟩ := h.2 hp
    exact ideal_wret X w s I v _ (topH_calls_small X w helper) B m b hr

end L15
