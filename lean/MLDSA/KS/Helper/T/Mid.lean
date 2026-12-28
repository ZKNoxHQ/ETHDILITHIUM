/- SPDX-License-Identifier: MIT
   L2c: round 0 in two parts, and the rounds after round 0. `mid0` is the symbolic state of round 0 at
   pc 1070 (THETA48), computed by its first two pieces from the template `inStateS 0`; the kernel check
   of round 0 (`roundS0_ok`) then covers the rest of round 0 from `mid0` (`round0_rest`). The 48-byte
   path of the helper jumps to 1070 directly. `rounds_after`: from the state after round j, the rounds
   j + 1 to 23 reach pc 12397. -/
import MLDSA.KS.Helper.T.RevalG
import MLDSA.KS.Helper.S.ChainS

namespace MLDSA.KS.Helper
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

def mid0Run : Option (Nat × SState) := pRun C0 rawJds ((roundPieces 0).take 2) 1026 (inStateS 0)

/-- The state of round 0 at pc 1070, on the template of the sponge path. -/
def mid0 : SState := match mid0Run with
  | some (_, s) => s
  | none => ⟨[], []⟩

/-- `mid0` with memory bits [896, 1920) (bytes 112 to 239) unknown: the rest of round 0 writes them
    before it reads them, and the 48-byte path leaves other values there. -/
def mid0w : SState := ⟨mid0.stack, mergeS (takeS 896 mid0.mem ++ [(1024, none)] ++ dropS 1920 mid0.mem)⟩

/-- **The rounds after round j.** -/
theorem rounds_after (a0 : Array UInt64) (G : Nat → Nat) (E : Env3) (hE : HCode E rawJds) (rds : Nat)
    (buf : List Nat) : ∀ d j, j + d = 23 → ∀ (st : List Nat) (mem : Nat → Nat),
      StOK (ρA (extL (aK a0 (j + 1)) G)) st mem ⟨stateK atomF 0 (rotK (j + 1)) (ordOut j) ++ lowStackS, memS⟩ →
      ∃ st' mem', StOK (ρA (extL (kRC.foldl kRound a0) G)) st' mem' finStateS ∧
        Run E ⟨roundEnd j, st, mem, rds⟩ buf ⟨12397, st', mem', rds⟩ buf
  | 0, j, hj, st, mem, hs => by
    obtain rfl : j = 23 := by omega
    rw [aK_24] at hs
    exact ⟨st, mem, hs, fun m => ⟨m, reach4_refl _ _⟩⟩
  | d + 1, j, hj, st, mem, hs => by
    have hin : StOK (ρA (extL (aK a0 (j + 1)) G)) st mem (inStateS (j + 1)) := by
      have e : ordOut j = ordIn := by unfold ordOut; rw [if_neg (by omega)]
      rw [e] at hs; exact hs
    obtain ⟨st2, mem2, h2, r2⟩ := roundOKS_run (j + 1) (roundOKS_all (j + 1) (by omega)) _ E hE st mem rds buf hin
    have h3 := state_transS (aK a0 (j + 1)) G (kRC.toList.getD (j + 1) 0) (rotK (j + 1 + 1)) (rotK_lt _)
      (ordOut (j + 1)) (by unfold ordOut ordIn; split <;> decide) st2 mem2 (by rw [rc_eq (j + 1) (by omega)]; exact h2)
    rw [← aK_succ a0 (j + 1) (by omega)] at h3
    obtain ⟨st3, mem3, h4, r3⟩ := rounds_after a0 G E hE rds buf d (j + 1) (by omega) st2 mem2 h3
    refine ⟨st3, mem3, h4, run_trans ?_ r3⟩
    rw [start_end j (by omega)]; exact r2

/-- From the state after round 0 to the end of the rounds. -/
theorem rounds_from0 (a0 : Array UInt64) (G : Nat → Nat) (E : Env3) (hE : HCode E rawJds) (rds : Nat)
    (buf : List Nat) (st : List Nat) (mem : Nat → Nat) (hs : StOK (ρA (extL a0 G)) st mem ⟨outStackS 0, memS⟩) :
    ∃ st' mem', StOK (ρA (extL (kRC.foldl kRound a0) G)) st' mem' finStateS ∧
      Run E ⟨roundEnd 0, st, mem, rds⟩ buf ⟨12397, st', mem', rds⟩ buf := by
  have h2 := state_transS a0 G (kRC.toList.getD 0 0) (rotK 1) (rotK_lt 1) (ordOut 0) (by decide) st mem
    (by rw [rc_eq 0 (by decide)]; exact hs)
  have e : aK a0 (0 + 1) = kRound a0 (kRC.toList.getD 0 0) := aK_succ a0 0 (by decide)
  rw [← e] at h2
  exact rounds_after a0 G E hE rds buf 23 0 rfl st mem h2

end MLDSA.KS.Helper
