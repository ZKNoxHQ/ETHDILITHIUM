/- SPDX-License-Identifier: MIT
   L18e: non-vacuity of what L18e introduces.

   * `FwdRaw87G` (the one new Prop, a hypothesis of `refillSpec87G_of` and of the R headlines): it holds for L18a's
     code predicate of DFQ87G3 (`fwdRaw87G_of`) and of DFQ87G2 (`fwdRaw87G2_of`); `fwdRaw87G_nonvacuous` shows that
     predicate and every antecedent of `FwdRaw87G` hold together in L18a's witness world (`envG87 kern87G3`, the raw
     calldata `cdRaw`), and that the conclusion is then inhabited.
   * The other hypotheses of the new theorems are existing structures: `PermEnv E helper keccakF` holds jointly with
     DFQ87X2's host environment in L14c's deployed witness world (`permEnv_nonvacuous`), and `Link800 L16i.hS` is
     L16m's `link800_hS`. `HostEnv87G3` / `FwdSpec87G` are L18b's (non-vacuity: L18b/Witness.lean, REPORT.md). -/
import L18e.Spec
import L18a.Witness
import L14c.Witness87F

set_option autoImplicit false

namespace L18e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Fwd
open MLDSA.KS.L18a (Disp87G Kern87G3 Kern87G2 envG87 kern87G3 kern87G2 disp_kern87G3_nonvacuous
  disp_kern87G2_nonvacuous raw87g_world_nonvacuous)

/-- **Non-vacuity of `FwdRaw87G`** for the code predicate of DFQ87G3: in L18a's witness world on the raw calldata,
    the predicate and every antecedent of `FwdRaw87G` hold, and `fwdRaw87G_of` yields a returned block. -/
theorem fwdRaw87G_nonvacuous (s : Nat) (hs : s < 2^256) :
    let E := envG87 kern87G3 s L5g.cdRaw 2080
    (Disp87G E ∧ Kern87G3 E.toEnv) ∧ Dec.selector E.toEnv.cd = 0xface6501 ∧ E.cdsize ≠ 644 ∧ E.cdsize ≠ 115 ∧
      E.cdsize ≠ 160 ∧ (∀ k, k < 256 → (fun _ => 0 : Nat → Nat) k < 8380417) ∧
      (∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) = Inv.pk 0 0 0 0) ∧
      ∃ B m', Reach3 E (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') ∧ BlockOK (fun _ => 0) B := by
  intro E
  obtain ⟨h1, h2, h3, h4, h5, h6⟩ := raw87g_world_nonvacuous kern87G3 s
  have K := disp_kern87G3_nonvacuous s hs L5g.cdRaw 2080
  exact ⟨K, h1, h2, h3, h4, h5, h6, fwdRaw87G_of E K h1 h2 h3 h4 _ h5 h6 _ _⟩

/-- The same for DFQ87G2. -/
theorem fwdRaw87G2_nonvacuous (s : Nat) (hs : s < 2^256) :
    let E := envG87 kern87G2 s L5g.cdRaw 2080
    (Disp87G E ∧ Kern87G2 E.toEnv) ∧
      ∃ B m', Reach3 E (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') ∧ BlockOK (fun _ => 0) B := by
  intro E
  obtain ⟨h1, h2, h3, h4, h5, h6⟩ := raw87g_world_nonvacuous kern87G2 s
  have K := disp_kern87G2_nonvacuous s hs L5g.cdRaw 2080
  exact ⟨K, fwdRaw87G2_of E K h1 h2 h3 h4 _ h5 h6 _ _⟩

/-- `PermEnv E helper keccakF` (the hypothesis that replaces `RefillSpec87G`/`Mu800Spec87G` in the R headlines) is
    satisfiable: it holds in L14c's deployed witness world. -/
theorem permEnv_nonvacuous : ∃ (E : Env3) (helper : Nat), Host.PermEnv E helper Host.keccakF := by
  obtain ⟨E, -, -, helper, -, -, -, -, -, -, -, -, P⟩ := L14c.deployed_full87_nonvacuous
  exact ⟨E, helper, P⟩

/-- `Link800` holds for the helper function of the code (L16m). -/
theorem link800_nonvacuous : L16m.Link800 L16i.hS := L16m.link800_hS

end L18e
