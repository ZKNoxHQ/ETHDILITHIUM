/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/H48.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the inlined helper on 48 bytes (L2c's `Helper/T/H48.lean`): SHORT48 builds the lanes of the padded block
   and the column parities of theta, and jumps into round 0 at pc 2205. -/
import L16i.HK.Check48
import L16i.HK.Round0W
import L16i.HK.ShortChecks0
import L16i.HK.Perm
import MLDSA.KS.Helper.T.H48

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

theorem σ48_ok (I : List Nat) (hI : ∀ v ∈ I, v < 256) (hn : I.length = 48) :
    ∀ α p, σ48 α = some p →
      ρA (extL (a0Of (xorBlock (fun _ => 0) (padBlock I))) (gOf OUTPUT (fun _ => 0))) α = (par (ρI I) p.1 ^^ p.2) := by
  intro α p h
  have hS0 : ∀ i, xorBlock (fun _ => 0) (padBlock I) i < 2 ^ 64 :=
    xorBlock_lt _ (fun _ => by decide) _ (fun x => getD_byte _ (padBlock_lt I hI) x)
  unfold σ48 at h
  split at h
  · next hα =>
    have h2 := σF_ok I hI (by omega) α p (by rw [hn]; exact h)
    rw [← h2.2]
    unfold ρA
    rw [extL_lo _ _ _ (by omega)]
    exact congrArg (fun v => Nat.testBit v (α % 64)) (lanes_a0 _ (fun i _ => hS0 i) _ (by omega))
  · split at h
    · next h1 h2 =>
      cases h
      simp only [par_zero, Bool.false_xor]
      unfold ρA
      rw [extL_hi _ _ _ (by omega)]
      unfold gOf
      rw [if_pos (by omega), wordAt_zero]
      simp
    · split at h
      · next h1 h2 h3 =>
        cases h
        simp only [par_zero, Bool.false_xor]
        unfold ρA
        rw [extL_hi _ _ _ (by omega)]
        unfold gOf
        rw [if_neg (by omega)]
      · cases h

/-- **The helper on 48 bytes.** -/
theorem helper_48 (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256) (hn : I.length = 48)
    (hcd : E.toEnv.cd = cdOfL (wordBytes markG ++ I)) (hsz : E.cdsize = I.length + 32)
    (x y : Nat) (hx : x < 2 ^ 256) (hy : y < 2 ^ 256) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨1135, [x, y], fun _ => 0, rds⟩ buf (.ret (shakeK I)) := by
  have hchk := check48_ok
  unfold check48 at hchk
  split at hchk
  · next pc s hr =>
    simp only [Bool.and_eq_true, beq_iff_eq] at hchk
    obtain ⟨hpc, h0⟩ := hchk
    subst hpc
    have hC := cdCtxG_ok I hI (by omega) E hcd hsz
    rw [hn] at hC
    obtain ⟨st1, mem1, h1, r1⟩ := pRunS_ok (ρI I) E (cdCtxG 48) sJds hE hC leg48 1135 2205 ⟨botW, memZ⟩ s [x, y]
      (fun _ => 0) rds buf ⟨botW_ok _ x y hx hy, memZ_ok _⟩ hr
    let S0 := xorBlock (fun _ => 0) (padBlock I)
    let G := gOf OUTPUT (fun _ => 0)
    have h2 := revalSt_ok (ρI I) (ρA (extL (a0Of S0) G)) σ48 (σ48_ok I hI hn) st1 mem1 s mid0w h1 h0
    obtain ⟨st2, mem2, h3, r2⟩ := stepCheck_ok _ E C0 rawJds (hcodeRaw E hE) (C0_ok _ E) _ _ _ _ _ _ round0_restW
      st1 mem1 rds buf h2
    obtain ⟨st3, mem3, h4, r3⟩ := rounds_from0 (a0Of S0) G E (hcodeRaw E hE) rds buf st2 mem2 h3
    have h5 := out_run E hE out_ok _ (fun i hi => gOf_label OUTPUT _ _ i hi) st3 mem3 rds buf h4
    have e : squeeze (extL (kRC.foldl kRound (a0Of S0)) G) 136 = shakeK I := by
      unfold shakeK shakeP
      rw [absorb_lt136 I (by omega)]
      apply squeeze_eq17 _ _ 136 (by decide)
      intro l hl
      rw [extL_lo _ _ _ (by omega)]
      exact lanes_fin S0 l
    rw [← e]
    exact run_end r1 (run_end r2 (run_end r3 h5))
  · cases hchk

end MLDSA.KS.Helper.GS
