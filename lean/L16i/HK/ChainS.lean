/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/ChainS.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the 24 rounds of the inlined helper against the templates of the sponge path (L2b's `Helper/S/ChainS.lean`,
   relocated): from pc 2161 to pc 13532 the lanes 0 to 24 of the valuation go from `a0` to `kRC.foldl kRound a0`,
   and the lanes from 25 on (the return label and memory [288, 544)) are unchanged. -/
import L16i.HK.Chain
import L16i.HK.RoundsSA
import L16i.HK.RoundsSB
import L16i.HK.RoundsSC
import L16i.HK.RoundsSD
import MLDSA.KS.Helper.S.ChainS

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem lowStackS_hi : lowStackS.all (fun w => w.all fun s => hiC s.2) = true := by decide +kernel

theorem state_transS (a : Array UInt64) (G : Nat → Nat) (c : UInt64) (r : Nat) (hr : r < 64) (ord : List Nat)
    (hord : ∀ t ∈ ord, t < 7) (st : List Nat) (mem : Nat → Nat)
    (h : StOK (ρA (extL a G)) st mem ⟨stateK chiF c.toNat r ord ++ lowStackS, memS⟩) :
    StOK (ρA (extL (kRound a c) G)) st mem ⟨stateK atomF 0 r ord ++ lowStackS, memS⟩ := by
  have hA : ∀ L, 25 ≤ L → L < 64 → extL a G L = extL (kRound a c) G L := fun L h1 _ => by
    rw [extL_hi _ _ _ h1, extL_hi _ _ _ h1]
  obtain ⟨h1, h2⟩ := h
  refine ⟨?_, h2.1, segs_hi _ _ hA _ memS 0 memS_hi h2.2⟩
  exact words_map _ _ _ _ lowStackS (fun t ht x hx => word_transS a G c r t x hr (List.mem_range.1 ht) hx)
    (fun xs hx => words_hi _ _ hA xs lowStackS lowStackS_hi hx) ord.reverse st
    (fun t ht => hord t (List.mem_reverse.1 ht)) h1

theorem roundOKS_all (k : Nat) (hk : k < 24) : roundOKS k = true := by
  match k, hk with
  | 0, _ => exact roundS0_ok | 1, _ => exact roundS1_ok | 2, _ => exact roundS2_ok | 3, _ => exact roundS3_ok
  | 4, _ => exact roundS4_ok | 5, _ => exact roundS5_ok | 6, _ => exact roundS6_ok | 7, _ => exact roundS7_ok
  | 8, _ => exact roundS8_ok | 9, _ => exact roundS9_ok | 10, _ => exact roundS10_ok | 11, _ => exact roundS11_ok
  | 12, _ => exact roundS12_ok | 13, _ => exact roundS13_ok | 14, _ => exact roundS14_ok | 15, _ => exact roundS15_ok
  | 16, _ => exact roundS16_ok | 17, _ => exact roundS17_ok | 18, _ => exact roundS18_ok | 19, _ => exact roundS19_ok
  | 20, _ => exact roundS20_ok | 21, _ => exact roundS21_ok | 22, _ => exact roundS22_ok | 23, _ => exact roundS23_ok
  | _ + 24, h => exact absurd h (by omega)

/-- The state after the rounds, for the sponge path. -/
def finStateS : SState := ⟨stateK atomF 0 (rotK 24) [0, 4, 1, 2, 3, 5, 6] ++ lowStackS, memS⟩

theorem rounds_uptoS (a0 : Array UInt64) (G : Nat → Nat) (E : Env3) (hE : HCode E rawJds) (rds : Nat)
    (buf : List Nat) (st : List Nat) (mem : Nat → Nat) (hs : StOK (ρA (extL a0 G)) st mem (inStateS 0)) :
    ∀ k, k < 24 → ∃ st' mem', StOK (ρA (extL (aK a0 (k + 1)) G)) st' mem'
        ⟨stateK atomF 0 (rotK (k + 1)) (ordOut k) ++ lowStackS, memS⟩ ∧
      Run E ⟨roundStart 0, st, mem, rds⟩ buf ⟨roundEnd k, st', mem', rds⟩ buf := by
  intro k
  induction k with
  | zero =>
    intro _
    obtain ⟨st1, mem1, h1, r1⟩ := roundOKS_run 0 (roundOKS_all 0 (by decide)) _ E hE st mem rds buf hs
    have h2 := state_transS a0 G (kRC.toList.getD 0 0) (rotK 1) (rotK_lt 1) (ordOut 0) (by decide) st1 mem1
      (by rw [rc_eq 0 (by decide)]; exact h1)
    refine ⟨st1, mem1, ?_, r1⟩
    rw [aK_succ a0 0 (by decide)]
    exact h2
  | succ k ih =>
    intro hk
    obtain ⟨st1, mem1, h1, r1⟩ := ih (by omega)
    have hin : StOK (ρA (extL (aK a0 (k + 1)) G)) st1 mem1 (inStateS (k + 1)) := by
      have e : ordOut k = ordIn := by unfold ordOut; rw [if_neg (by omega)]
      rw [e] at h1; exact h1
    obtain ⟨st2, mem2, h2, r2⟩ := roundOKS_run (k + 1) (roundOKS_all (k + 1) hk) _ E hE st1 mem1 rds buf hin
    have h3 := state_transS (aK a0 (k + 1)) G (kRC.toList.getD (k + 1) 0) (rotK (k + 1 + 1)) (rotK_lt _)
      (ordOut (k + 1)) (by unfold ordOut ordIn; split <;> decide) st2 mem2 (by rw [rc_eq (k + 1) hk]; exact h2)
    refine ⟨st2, mem2, ?_, run_trans r1 ?_⟩
    · rw [aK_succ a0 (k + 1) hk]; exact h3
    · rw [start_end k (by omega)]
      exact r2

/-- **The 24 rounds of the sponge path.** -/
theorem rounds_runS (a0 : Array UInt64) (G : Nat → Nat) (E : Env3) (hE : HCode E rawJds) (rds : Nat)
    (buf : List Nat) (st : List Nat) (mem : Nat → Nat) (hs : StOK (ρA (extL a0 G)) st mem (inStateS 0)) :
    ∃ st' mem', StOK (ρA (extL (kRC.foldl kRound a0) G)) st' mem' finStateS ∧
      Run E ⟨2161, st, mem, rds⟩ buf ⟨13532, st', mem', rds⟩ buf := by
  have := rounds_uptoS a0 G E hE rds buf st mem hs 23 (by decide)
  rw [aK_24] at this
  exact this

end MLDSA.KS.Helper.GS
