/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/Chain.lean to the helper V20.
   The 24 rounds of the helper, from the packed state at pc 1000 to pc 12370: the lanes of the packed
   state go from `a0` to `kRC.foldl kRound a0`, the permutation of Host/Keccak.lean. -/
import L23a.H.Trans
import L23a.H.RoundsA
import L23a.H.RoundsB
import L23a.H.RoundsC
import L23a.H.RoundsD

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem roundOK_all (k : Nat) (hk : k < 24) : roundOK k = true := by
  match k, hk with
  | 0, _ => exact round0_ok | 1, _ => exact round1_ok | 2, _ => exact round2_ok | 3, _ => exact round3_ok
  | 4, _ => exact round4_ok | 5, _ => exact round5_ok | 6, _ => exact round6_ok | 7, _ => exact round7_ok
  | 8, _ => exact round8_ok | 9, _ => exact round9_ok | 10, _ => exact round10_ok | 11, _ => exact round11_ok
  | 12, _ => exact round12_ok | 13, _ => exact round13_ok | 14, _ => exact round14_ok | 15, _ => exact round15_ok
  | 16, _ => exact round16_ok | 17, _ => exact round17_ok | 18, _ => exact round18_ok | 19, _ => exact round19_ok
  | 20, _ => exact round20_ok | 21, _ => exact round21_ok | 22, _ => exact round22_ok | 23, _ => exact round23_ok
  | _ + 24, h => exact absurd h (by omega)

/-- The lanes after k rounds. -/
def aK (a0 : Array UInt64) (k : Nat) : Array UInt64 := (kRC.toList.take k).foldl kRound a0

theorem aK_succ (a0 : Array UInt64) (k : Nat) (hk : k < 24) :
    aK a0 (k + 1) = kRound (aK a0 k) (kRC.toList.getD k 0) := by
  unfold aK
  have hl : kRC.toList.length = 24 := rfl
  rw [List.take_succ, List.foldl_append, List.getElem?_eq_getElem (by omega)]
  simp [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (show k < kRC.toList.length by omega)]

theorem aK_24 (a0 : Array UInt64) : aK a0 24 = kRC.foldl kRound a0 := by
  unfold aK
  rw [← Array.foldl_toList]
  rfl

theorem rc_eq (k : Nat) (hk : k < 24) : (kRC.toList.getD k 0).toNat = RCs.getD k 0 := by
  revert k; decide

theorem start_end (k : Nat) (hk : k < 23) : roundEnd k = roundStart (k + 1) := by
  revert k; decide

theorem rotK_lt (k : Nat) : rotK k < 64 := by unfold rotK; split <;> omega

def lanesOf (a : Array UInt64) : Nat → Nat := fun s => (a[s]!).toNat

/-- After k + 1 rounds. -/
theorem rounds_upto (a0 : Array UInt64) (E : Env3) (hE : HCode E rawJds) (rds : Nat) (buf : List Nat)
    (st : List Nat) (mem : Nat → Nat) (hs : StOK (ρA (lanesOf a0)) st mem (inState 0)) :
    ∀ k, k < 24 → ∃ st' mem', StOK (ρA (lanesOf (aK a0 (k + 1)))) st' mem'
        ⟨stateK atomF 0 (rotK (k + 1)) (ordOut k) ++ lowStack, memRaw⟩ ∧
      Run E ⟨roundStart 0, st, mem, rds⟩ buf ⟨roundEnd k, st', mem', rds⟩ buf := by
  intro k
  induction k with
  | zero =>
    intro _
    obtain ⟨st1, mem1, h1, r1⟩ := roundOK_run 0 (roundOK_all 0 (by decide)) _ E hE st mem rds buf hs
    have h2 := state_trans a0 (kRC.toList.getD 0 0) (rotK 1) (rotK_lt 1) (ordOut 0) (by decide) st1 mem1
      (by rw [rc_eq 0 (by decide)]; exact h1)
    refine ⟨st1, mem1, ?_, r1⟩
    rw [aK_succ a0 0 (by decide)]
    exact h2
  | succ k ih =>
    intro hk
    obtain ⟨st1, mem1, h1, r1⟩ := ih (by omega)
    have hin : StOK (ρA (lanesOf (aK a0 (k + 1)))) st1 mem1 (inState (k + 1)) := by
      have e : ordOut k = ordIn := by unfold ordOut; rw [if_neg (by omega)]
      rw [e] at h1; exact h1
    obtain ⟨st2, mem2, h2, r2⟩ := roundOK_run (k + 1) (roundOK_all (k + 1) hk) _ E hE st1 mem1 rds buf hin
    have h3 := state_trans (aK a0 (k + 1)) (kRC.toList.getD (k + 1) 0) (rotK (k + 1 + 1)) (rotK_lt _) (ordOut (k + 1))
      (by unfold ordOut ordIn; split <;> decide) st2 mem2 (by rw [rc_eq (k + 1) hk]; exact h2)
    refine ⟨st2, mem2, ?_, run_trans r1 ?_⟩
    · rw [aK_succ a0 (k + 1) hk]; exact h3
    · rw [start_end k (by omega)]
      exact r2

theorem rounds_run (a0 : Array UInt64) (E : Env3) (hE : HCode E rawJds) (rds : Nat) (buf : List Nat)
    (st : List Nat) (mem : Nat → Nat) (hs : StOK (ρA (lanesOf a0)) st mem (inState 0)) :
    ∃ st' mem', StOK (ρA (lanesOf (kRC.foldl kRound a0))) st' mem'
        ⟨stateK atomF 0 (rotK 24) [0, 4, 1, 2, 3, 5, 6] ++ lowStack, memRaw⟩ ∧
      Run E ⟨1000, st, mem, rds⟩ buf ⟨12370, st', mem', rds⟩ buf := by
  have := rounds_upto a0 E hE rds buf st mem hs 23 (by decide)
  rw [aK_24] at this
  exact this

end MLDSA.KS.Helper.V
