/- SPDX-License-Identifier: MIT
   L20a: non-vacuity of the forward kernel and self-call layer of DFQ44G2 (L19e/WitnessC.lean for DFQ44G2): the
   deployed runtime (`L19e.W.env44g2_nonvacuous`, a world with the ACVP ML-DSA-44 key) has a self-call frame that
   holds `KC44G2` (the new Prop `Kern44G2` included), and its terminal, SHAKE helper and raw permutation facts all
   fire. -/
import L20a.Calls2
import L19e.Witness

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20a.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Host (PermEnv keccakF)

/-- `KC44G2` (hence `Kern44G2` and `X2Code44 _ 37346`) is satisfiable: a self-call frame of the deployed
    DFQ44G2 holds it. -/
theorem kc44g2_nonvacuous : ∃ F : Env3, L20a.KC44G2 F := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := L19e.W.env44g2_nonvacuous
  exact ⟨_, L20a.selfKC2 V []⟩

theorem kern44g2_nonvacuous : ∃ F : Env3, L20a.Kern44G2 F := by
  obtain ⟨F, h⟩ := kc44g2_nonvacuous
  exact ⟨F, h.2⟩

theorem x2code44_nonvacuous : ∃ F : Env3, L20a.X2Code44 F 37346 := by
  obtain ⟨F, h⟩ := kern44g2_nonvacuous
  exact ⟨F, h.code⟩

/-- The self-call facts of the deployed DFQ44G2 hold together in one environment with the ACVP key. -/
theorem calls44g2_nonvacuous :
    ∃ (E : Env3) (s : Nat), (∀ I, I.length = 10240 → Dec.selector (cdOfL I) < 256 →
        E.toEnv.call s I = runCode QT44.termImage I) ∧
      L16i.HelperCallM E s L16i.hS ∧ PermEnv E s keccakF := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := L19e.W.env44g2_nonvacuous
  exact ⟨E, s, L20a.term_env2 V, L20a.helperCallM_env2 V, L20a.permEnv_env2 V⟩

end L20a.W
