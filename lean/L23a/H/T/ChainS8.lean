/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/T/ChainS8.lean to the helper V20.
   L2c: the 24 rounds against the templates with memory [544, 552) zero (`memS8`, T/RoundS8.lean): as
   `rounds_runS`, and the rounds keep bytes [544, 552) zero. -/
import L23a.H.T.RoundsS8A
import L23a.H.T.RoundsS8B
import L23a.H.T.RoundsS8C
import L23a.H.T.RoundsS8D
import L23a.H.T.Mid

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem roundOKS8_all (k : Nat) (hk : k < 24) : roundOKS8 k = true := by
  match k, hk with
  | 0, _ => exact roundS8_0_ok | 1, _ => exact roundS8_1_ok | 2, _ => exact roundS8_2_ok
  | 3, _ => exact roundS8_3_ok | 4, _ => exact roundS8_4_ok | 5, _ => exact roundS8_5_ok
  | 6, _ => exact roundS8_6_ok | 7, _ => exact roundS8_7_ok | 8, _ => exact roundS8_8_ok
  | 9, _ => exact roundS8_9_ok | 10, _ => exact roundS8_10_ok | 11, _ => exact roundS8_11_ok
  | 12, _ => exact roundS8_12_ok | 13, _ => exact roundS8_13_ok | 14, _ => exact roundS8_14_ok
  | 15, _ => exact roundS8_15_ok | 16, _ => exact roundS8_16_ok | 17, _ => exact roundS8_17_ok
  | 18, _ => exact roundS8_18_ok | 19, _ => exact roundS8_19_ok | 20, _ => exact roundS8_20_ok
  | 21, _ => exact roundS8_21_ok | 22, _ => exact roundS8_22_ok | 23, _ => exact roundS8_23_ok
  | _ + 24, h => exact absurd h (by omega)

/-- Memory bytes [544, 552) zero, as runs. -/
def zero8 : List Seg := [(64, c0)]

theorem wlen_memS : wlen memS = 4352 := by decide

theorem memS8_iff (ρ ρ' : Nat → Bool) (mem : Nat → Nat) :
    MemOK ρ mem memS8 ↔ MemOK ρ mem memS ∧ SegsOK ρ' (bitM mem) 4352 zero8 := by
  unfold MemOK memS8
  rw [segsOK_append]
  rw [wlen_memS, Nat.zero_add]
  constructor
  · rintro ⟨h1, h2, h3⟩
    exact ⟨⟨h1, h2⟩, segs_free _ _ _ _ _ (by decide) h3⟩
  · rintro ⟨⟨h1, h2⟩, h3⟩
    exact ⟨h1, h2, segs_free _ _ _ _ _ (by decide) h3⟩

theorem state_transS8 (a : Array UInt64) (G : Nat → Nat) (c : UInt64) (r : Nat) (hr : r < 64) (ord : List Nat)
    (hord : ∀ t ∈ ord, t < 7) (st : List Nat) (mem : Nat → Nat)
    (h : StOK (ρA (extL a G)) st mem ⟨stateK chiF c.toNat r ord ++ lowStackS, memS8⟩) :
    StOK (ρA (extL (kRound a c) G)) st mem ⟨stateK atomF 0 r ord ++ lowStackS, memS8⟩ := by
  obtain ⟨h1, h2⟩ := h
  obtain ⟨h3, h4⟩ := (memS8_iff _ (ρA (extL (kRound a c) G)) mem).1 h2
  have h5 := state_transS a G c r hr ord hord st mem ⟨h1, h3⟩
  exact ⟨h5.1, (memS8_iff _ _ mem).2 ⟨h5.2, h4⟩⟩

def finStateS8 : SState := ⟨stateK atomF 0 (rotK 24) [0, 4, 1, 2, 3, 5, 6] ++ lowStackS, memS8⟩

theorem rounds_after8 (a0 : Array UInt64) (G : Nat → Nat) (E : Env3) (hE : HCode E rawJds) (rds : Nat)
    (buf : List Nat) : ∀ d j, j + d = 23 → ∀ (st : List Nat) (mem : Nat → Nat),
      StOK (ρA (extL (aK a0 (j + 1)) G)) st mem ⟨stateK atomF 0 (rotK (j + 1)) (ordOut j) ++ lowStackS, memS8⟩ →
      ∃ st' mem', StOK (ρA (extL (kRC.foldl kRound a0) G)) st' mem' finStateS8 ∧
        Run E ⟨roundEnd j, st, mem, rds⟩ buf ⟨12370, st', mem', rds⟩ buf
  | 0, j, hj, st, mem, hs => by
    obtain rfl : j = 23 := by omega
    rw [aK_24] at hs
    exact ⟨st, mem, hs, fun m => ⟨m, reach4_refl _ _⟩⟩
  | d + 1, j, hj, st, mem, hs => by
    have hin : StOK (ρA (extL (aK a0 (j + 1)) G)) st mem (inStateS8 (j + 1)) := by
      have e : ordOut j = ordIn := by unfold ordOut; rw [if_neg (by omega)]
      rw [e] at hs; exact hs
    obtain ⟨st2, mem2, h2, r2⟩ := roundOKS8_run (j + 1) (roundOKS8_all (j + 1) (by omega)) _ E hE st mem rds buf hin
    have h3 := state_transS8 (aK a0 (j + 1)) G (kRC.toList.getD (j + 1) 0) (rotK (j + 1 + 1)) (rotK_lt _)
      (ordOut (j + 1)) (by unfold ordOut ordIn; split <;> decide) st2 mem2 (by rw [rc_eq (j + 1) (by omega)]; exact h2)
    rw [← aK_succ a0 (j + 1) (by omega)] at h3
    obtain ⟨st3, mem3, h4, r3⟩ := rounds_after8 a0 G E hE rds buf d (j + 1) (by omega) st2 mem2 h3
    refine ⟨st3, mem3, h4, run_trans ?_ r3⟩
    rw [start_end j (by omega)]; exact r2

/-- **The 24 rounds, memory [544, 552) zero.** -/
theorem rounds_runS8 (a0 : Array UInt64) (G : Nat → Nat) (E : Env3) (hE : HCode E rawJds) (rds : Nat)
    (buf : List Nat) (st : List Nat) (mem : Nat → Nat) (hs : StOK (ρA (extL a0 G)) st mem (inStateS8 0)) :
    ∃ st' mem', StOK (ρA (extL (kRC.foldl kRound a0) G)) st' mem' finStateS8 ∧
      Run E ⟨1000, st, mem, rds⟩ buf ⟨12370, st', mem', rds⟩ buf := by
  obtain ⟨st1, mem1, h1, r1⟩ := roundOKS8_run 0 (roundOKS8_all 0 (by decide)) _ E hE st mem rds buf hs
  have h2 := state_transS8 a0 G (kRC.toList.getD 0 0) (rotK 1) (rotK_lt 1) (ordOut 0) (by decide) st1 mem1
    (by rw [rc_eq 0 (by decide)]; exact h1)
  have e : aK a0 (0 + 1) = kRound a0 (kRC.toList.getD 0 0) := aK_succ a0 0 (by decide)
  rw [← e] at h2
  obtain ⟨st2, mem2, h3, r2⟩ := rounds_after8 a0 G E hE rds buf 23 0 rfl st1 mem1 h2
  exact ⟨st2, mem2, h3, run_trans r1 r2⟩

end MLDSA.KS.Helper.V
