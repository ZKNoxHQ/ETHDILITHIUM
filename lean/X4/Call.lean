/- SPDX-License-Identifier: MIT
   The four-way helper as seen by a caller. `X4Perm E h`: the call of E to h on four woven states
   answers the four permuted states and their rate lanes. It follows from the bytes installed at h
   (`x4Perm_osaka`, `x4Perm_bogota`), with the frames of L12g (`RunsC`, `KFrame`, `RetAns`): valid jump
   destinations are those of the EVM, computed from the bytes. -/
import X4.HelperImg
import L12g.Sub

set_option autoImplicit false

namespace X4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q
open L12g (KFrame RunsC RetAns)

/-- Runtime of the helper for Osaka: test/f1600x4.hex. -/
def codeOsaka : List UInt8 := imgOsaka.map UInt8.ofNat

/-- Runtime of the helper for EIP-8024: test/f1600x4_8024.hex. -/
def codeBogota : List UInt8 := imgBogota.map UInt8.ofNat

/-- **The four-way helper at address h**, for the calls of E. -/
def X4Perm (E : Env3) (h : Nat) : Prop :=
  ∀ S : Nat → Nat → Nat, (∀ k i, k < 4 → S k i < 2 ^ 64) →
    E.toEnv.call h (x4In S) = some (x4Ans fun k => keccakF (S k))

theorem bytesAcc_lt (n : Nat) : ∀ (N : Nat) (acc : List Nat), (∀ v ∈ acc, v < 256) → ∀ v ∈ bytesAcc n N acc, v < 256 := by
  induction n with
  | zero => intro _ acc h; exact h
  | succ n ih =>
    intro N acc h
    refine ih _ _ (fun v hv => ?_)
    rcases List.mem_cons.mp hv with rfl | hv
    · exact Nat.mod_lt _ (by decide)
    · exact h v hv

theorem codeAt_of_runs (G : Env3) (L : List Nat) (hL : ∀ v ∈ L, v < 256) (H : RunsC G (L.map UInt8.ofNat)) :
    CodeAt G.toEnv.code 0 L := by
  intro i hi
  rw [Nat.zero_add, H.code i, List.getD_eq_getElem?_getD, List.getElem?_map, List.getD_eq_getElem?_getD,
    List.getElem?_eq_getElem hi, Option.map_some, Option.getD_some, Option.getD_some, UInt8.toNat_ofNat']
  exact Nat.mod_eq_of_lt (hL _ (List.getElem_mem _))

theorem cd_of_frame (G : Env3) (I : List Nat) (hI : ∀ v ∈ I, v < 256) (K : KFrame G I) (x : Nat) :
    (G.toEnv.cd x).toNat = I.getD x 0 := by
  rw [K.cd]; unfold cdOfL
  rw [UInt8.toNat_ofNat', List.getD_eq_getElem?_getD]
  cases h : I[x]? with
  | none => rfl
  | some v => exact Nat.mod_eq_of_lt (hI v (List.mem_of_getElem? h))

theorem imgOsaka_lt : ∀ v ∈ imgOsaka, v < 256 := bytesAcc_lt _ _ _ (fun _ h => by cases h)
theorem imgBogota_lt : ∀ v ∈ imgBogota, v < 256 := bytesAcc_lt _ _ _ (fun _ h => by cases h)

/-- The bytes up to pc 800, on the list. -/
def walkL : Nat → List Nat → Nat → Nat → Bool
  | 0, _, _, _ => false
  | f + 1, L, pc, t => if pc = t then true else if t < pc then false else
      walkL f (L.drop (MLDSA.KS.Deploy.opLen (L.headD 0))) (pc + MLDSA.KS.Deploy.opLen (L.headD 0)) t

theorem walkL_eq (code : Nat → Nat) (f : Nat) : ∀ (L : List Nat) (pc t : Nat), (∀ i, code (pc + i) = L.getD i 0) →
    MLDSA.KS.Deploy.walk code f pc t = walkL f L pc t := by
  induction f with
  | zero => intros; rfl
  | succ f ih =>
    intro L pc t h
    have h0 : code pc = L.headD 0 := by
      have := h 0; rw [Nat.add_zero] at this; rw [this]; cases L <;> rfl
    unfold MLDSA.KS.Deploy.walk walkL
    rw [h0, ih (L.drop (MLDSA.KS.Deploy.opLen (L.headD 0))) _ t (fun i => by
      rw [Nat.add_assoc, h, List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_drop])]

theorem jdOsaka : walkL 800 imgOsaka 0 799 = true ∧ imgOsaka.getD 799 0 = 0x5b := by decide +kernel

/-- **The helper from its bytes (Osaka).** -/
theorem runs_osaka (G : Env3) (S : Nat → Nat → Nat) (H : RunsC G codeOsaka) (K : KFrame G (x4In S))
    (hS : ∀ k i, k < 4 → S k i < 2 ^ 64) (rds : Nat) (buf : List Nat) :
    RunEnd G ⟨0, [], fun _ => 0, rds⟩ buf (.ret (x4Ans fun k => keccakF (S k))) := by
  have hc := codeAt_of_runs G _ imgOsaka_lt H
  have hall : ∀ i, G.toEnv.code (0 + i) = imgOsaka.getD i 0 := by
    intro i
    by_cases hi : i < imgOsaka.length
    · exact hc i hi
    · rw [Nat.zero_add, H.code i, List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD,
        List.getElem?_eq_none (by simp [codeOsaka]; omega), List.getElem?_eq_none (by omega)]; rfl
  have hj : G.toEnv.jd (6 + 793) = true := by
    apply H.jd
    unfold MLDSA.KS.Deploy.isJD
    rw [walkL_eq _ _ _ _ _ hall, jdOsaka.1, ← Nat.zero_add (6 + 793), hall, jdOsaka.2]; rfl
  rw [← imgOsaka_eq] at hc
  have hk := kernL0_run G 6 (by decide) (codeAt_append _ _ _ _ (codeAt_append _ 0 _ _ hc).2).1 hj
  have hl : (kernL0 6).length = 2449 := by decide +kernel
  exact helper_run G (kernL0 6) (by rw [hl]; exact hk) hc S hS
    (fun x _ => cd_of_frame G _ (encW_lt _ _) K x) rds buf

/-- **The helper from its bytes (EIP-8024).** -/
theorem runs_bogota (G : Env3) (S : Nat → Nat → Nat) (H : RunsC G codeBogota) (K : KFrame G (x4In S))
    (hS : ∀ k i, k < 4 → S k i < 2 ^ 64) (rds : Nat) (buf : List Nat) :
    RunEnd G ⟨0, [], fun _ => 0, rds⟩ buf (.ret (x4Ans fun k => keccakF (S k))) := by
  have hc := codeAt_of_runs G _ imgBogota_lt H
  rw [← imgBogota_eq] at hc
  have hk := kernR0_run G 6 (codeAt_append _ _ _ _ (codeAt_append _ 0 _ _ hc).2).1
  rw [← kernR0_len] at hk
  exact helper_run G kernR0 hk hc S hS (fun x _ => cd_of_frame G _ (encW_lt _ _) K x) rds buf

/-- Every call of E to h below 2^32 bytes runs the code hc on its input, and a RETURN is the answer. -/
structure Runs4 (E : Env3) (h : Nat) (hc : List UInt8) : Prop where
  run : ∀ I : List Nat, I.length < 2^32 → ∃ G : Env3, RunsC G hc ∧ KFrame G I ∧ RetAns E h I G

theorem x4Perm_osaka (E : Env3) (h : Nat) (H : Runs4 E h codeOsaka) : X4Perm E h := by
  intro S hS
  obtain ⟨G, RC, K, R⟩ := H.run (x4In S) (by unfold x4In; rw [encW_length]; decide)
  obtain ⟨m, bb, hr⟩ := runs_osaka G S RC K hS 0 [] 0
  exact R _ m bb hr

theorem x4Perm_bogota (E : Env3) (h : Nat) (H : Runs4 E h codeBogota) : X4Perm E h := by
  intro S hS
  obtain ⟨G, RC, K, R⟩ := H.run (x4In S) (by unfold x4In; rw [encW_length]; decide)
  obtain ⟨m, bb, hr⟩ := runs_bogota G S RC K hS 0 [] 0
  exact R _ m bb hr

end X4
