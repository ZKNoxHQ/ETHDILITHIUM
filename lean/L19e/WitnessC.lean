/- SPDX-License-Identifier: MIT
   L19e: non-vacuity of the self-call layer of DFQ44G3: the deployed runtime (`env44g3_nonvacuous`, a world
   with the ACVP ML-DSA-44 key) has a self-call frame that holds `KC44`, and its terminal, SHAKE helper and
   raw permutation facts all fire. -/
import L19e.Calls
import L19e.Witness

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L19e.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Host (PermEnv keccakF)
open L3c (selfOfG)

/-- `KC44` is satisfiable: a self-call frame of the deployed DFQ44G3 holds it. -/
theorem kc44_nonvacuous : ∃ F : Env3, L19e.KC44 F := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := env44g3_nonvacuous
  exact ⟨_, L19e.selfKC V []⟩

/-- The self-call facts of the deployed DFQ44G3 hold together in one environment with the ACVP key. -/
theorem calls44g3_nonvacuous :
    ∃ (E : Env3) (s : Nat), (∀ I, I.length = 10240 → Dec.selector (cdOfL I) < 256 →
        E.toEnv.call s I = runCode QT44.termImage I) ∧
      L16i.HelperCallM E s L16i.hS ∧ PermEnv E s keccakF := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := env44g3_nonvacuous
  exact ⟨E, s, L19e.term_env V, L19e.helperCallM_env V, L19e.permEnv_env V⟩

end L19e.W
