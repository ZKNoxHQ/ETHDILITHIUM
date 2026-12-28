/- SPDX-License-Identifier: MIT
   L16f: **the compact key contract of DFS44G3C computes L16a's word-level `slabOut`**, as EVM code (Evm3,
   EIP-8024), for every key: `slabC_exec`. The run follows the 64 jumps of the 32 calls of the subroutine zd
   (`runJ_sound` along the checked paths `clsPath c`); the 33 jump destinations are a hypothesis on the frame
   (`hj`, as L4d's `gjd`), discharged from the bytes in `SlabCJd`. Same conclusion as L16c's `slab_exec`
   (inline form). -/
import L16f.SlabCCheck
import L16c.Slab
set_option autoImplicit false

namespace L16f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deep MLDSA.KS.Inv L16c

def clsStoC (c : Nat) : List (Nat × Ex) :=
  match symRunJ slabCAtoms slabCJD ⟨resSt, []⟩ (clsPath c) with
  | some s => s.sto
  | none => []

theorem clsC_spec (c : Nat) (hc : c < 8) : ∃ s : SS, symRunJ slabCAtoms slabCJD ⟨resSt, []⟩ (clsPath c) = some s ∧
    listEqC s.st resSt = true ∧ stoOK c s.sto = true ∧ clsStoC c = s.sto := by
  have h := clsC_ok c hc
  unfold clsOKC at h
  unfold clsStoC
  cases hs : symRunJ slabCAtoms slabCJD ⟨resSt, []⟩ (clsPath c) with
  | none => rw [hs] at h; cases h
  | some s =>
    rw [hs] at h
    simp only [Bool.and_eq_true] at h
    exact ⟨s, rfl, h.1, h.2, rfl⟩

/-- Memory after class c from M. -/
def stepMC (C : Nat → Nat → Nat → Nat) (cd : Nat → UInt8) (c : Nat) (M : Nat → Nat) : Nat → Nat :=
  mstoreAll M (stoV (envOf C cd M) (clsStoC c))

/-- Memory after the classes 0 .. k - 1. -/
def memAfterC (C : Nat → Nat → Nat → Nat) (cd : Nat → UInt8) (m : Nat → Nat) : Nat → Nat → Nat
  | 0 => m
  | k + 1 => stepMC C cd k (memAfterC C cd m k)

theorem read_clsC (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (c : Nat) (hc : c < 8) (M : Nat → Nat) (a : Nat)
    (ha : a % 32 = 0) :
    wordAt (stepMC C cd c M) a =
      if a < 8192 ∧ a % 2048 / 32 % 8 = c then S16a.slabOut (Ecall cd) C (a / 2048) (a % 2048 / 32)
      else wordAt M a := by
  obtain ⟨s, _, _, hok, hsto⟩ := clsC_spec c hc
  unfold stoOK at hok
  simp only [Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq] at hok
  obtain ⟨h1, h2⟩ := hok
  unfold stepMC
  rw [hsto]
  have hal : ∀ p ∈ stoV (envOf C cd M) s.sto, p.1 % 32 = a % 32 := by
    intro p hp
    unfold stoV at hp
    obtain ⟨q, hq, rfl⟩ := List.mem_map.mp hp
    have := (h1 q (List.mem_reverse.mp hq)).1
    rw [ha]; exact this.1
  rw [read_aligned _ _ a hal]
  split
  · rename_i hcond
    apply lastVal_eq
    · intro p hp hpa
      unfold stoV at hp
      obtain ⟨q, hq, rfl⟩ := List.mem_map.mp hp
      have hq2 := (h1 q (List.mem_reverse.mp hq)).2
      simp only at hpa ⊢
      rw [eqC_sound _ _ _ hq2, slabOutE_eval, hpa]
      exact Nat.mod_eq_of_lt (slabOut_lt _ _ _ _)
    · have hi := h2 (8 * (a / 2048) + a % 2048 / 32 / 8) (List.mem_range.mpr (by omega))
      obtain ⟨q, hq, hqa⟩ := List.any_eq_true.mp hi
      refine ⟨(q.1, q.2.eval (envOf C cd M)), ?_, ?_⟩
      · unfold stoV; exact List.mem_map.mpr ⟨q, List.mem_reverse.mpr hq, rfl⟩
      · simp only [beq_iff_eq] at hqa
        rw [hqa]; unfold addrOf; omega
  · rename_i hcond
    refine lastVal_none _ a ?_ _
    intro p hp hpa
    unfold stoV at hp
    obtain ⟨q, hq, rfl⟩ := List.mem_map.mp hp
    have := (h1 q (List.mem_reverse.mp hq)).1
    simp only at hpa
    exact hcond ⟨by omega, by rw [← hpa]; exact this.2.2⟩

theorem read_afterC (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) (a : Nat) (ha : a % 32 = 0)
    (hlt : a < 8192) : ∀ k, a % 2048 / 32 % 8 < k → k ≤ 8 →
      wordAt (memAfterC C cd m k) a = S16a.slabOut (Ecall cd) C (a / 2048) (a % 2048 / 32) := by
  intro k
  induction k with
  | zero => intro h; omega
  | succ k ih =>
    intro h1 h2
    show wordAt (stepMC C cd k (memAfterC C cd m k)) a = _
    rw [read_clsC cd C k (by omega) _ a ha]
    by_cases hk : a % 2048 / 32 % 8 = k
    · rw [if_pos ⟨hlt, hk⟩]
    · rw [if_neg (fun h => hk h.2)]
      exact ih (by omega) (by omega)

/-! ### On the EVM -/

theorem stoV_nil (V : L16c.Env) : stoV V [] = [] := rfl

/-- Class c, from its first atom with the residents on the stack, to the first atom of class c + 1. -/
theorem reach_cls (E : Env3) (C : Nat → Nat → Nat → Nat) (hC : ∀ n i j, C n i j < 256 ^ 28)
    (hc : CodeAt E.toEnv.code 0 (asmD (slabCProg.map (TI.inst C)))) (hj : ∀ t ∈ slabCJD, E.toEnv.jd t = true)
    (c : Nat) (hcl : c < 8) (M : Nat → Nat) (rds msz : Nat) :
    ∃ msz', Reach3 E (.run ⟨clsPc c, resVals, M, rds⟩, msz)
      (.run ⟨clsPc (c + 1), resVals, stepMC C E.toEnv.cd c M, rds⟩, msz') := by
  obtain ⟨s, hs, hst, _, hsto⟩ := clsC_spec c hcl
  have hl : layJ slabCAtoms slabCJD (clsPc c) (clsPath c) = some (clsPc (c + 1)) := by
    have := layC_ok c hcl
    unfold layOKC at this
    exact beq_iff_eq.mp this
  obtain ⟨m', r⟩ := runJ_sound E slabCAtoms C hC hc slabCJD hj (envOf C E.toEnv.cd M) rfl M (fun _ => rfl)
    (fun _ => rfl) rds (clsPath c) _ _ ⟨resSt, []⟩ s hs hl msz
  rw [stoV_nil, resSt_eval, listEqC_sound _ _ _ hst, resSt_eval] at r
  refine ⟨m', ?_⟩
  unfold stepMC
  rw [hsto]
  exact r

/-- The residents: from pc 0 with an empty stack to class 0. -/
theorem reach_pre (E : Env3) (C : Nat → Nat → Nat → Nat) (hC : ∀ n i j, C n i j < 256 ^ 28)
    (hc : CodeAt E.toEnv.code 0 (asmD (slabCProg.map (TI.inst C)))) (hj : ∀ t ∈ slabCJD, E.toEnv.jd t = true)
    (M : Nat → Nat) (rds msz : Nat) :
    ∃ msz', Reach3 E (.run ⟨0, [], M, rds⟩, msz) (.run ⟨clsPc 0, resVals, M, rds⟩, msz') := by
  have hp := preC_ok
  unfold preOKC at hp
  simp only [Bool.and_eq_true, beq_iff_eq] at hp
  obtain ⟨⟨h1, hl⟩, -⟩ := hp
  cases hs : symRun ⟨[], []⟩ (slabCAtoms.getD 0 []) with
  | none => rw [hs] at h1; cases h1
  | some s =>
    rw [hs] at h1
    simp only [Bool.and_eq_true] at h1
    have hJ : symRunJ slabCAtoms slabCJD ⟨[], []⟩ [.seg 0] = some s := by
      simp only [symRunJ, hs]
    obtain ⟨m', r⟩ := runJ_sound E slabCAtoms C hC hc slabCJD hj (envOf C E.toEnv.cd M) rfl M (fun _ => rfl)
      (fun _ => rfl) rds [.seg 0] _ _ ⟨[], []⟩ s hJ hl msz
    obtain ⟨st, sto⟩ := s
    simp only at h1
    have hsto : sto = [] := List.isEmpty_iff.mp h1.2
    subst hsto
    rw [stoV_nil, listEqC_sound _ _ _ h1.1, resSt_eval] at r
    exact ⟨m', r⟩

theorem one_ret (code : Nat → Nat) (C : Nat → Nat → Nat → Nat) (pc : Nat)
    (h : CodeAt code pc (asmD (([.d (.op .ret)] : List TI).map (TI.inst C)))) : code pc = 0xf3 := by
  have := h 0 (by simp [asmD, encD, enc, TI.inst])
  rw [Nat.add_zero] at this
  rw [this]
  rfl

/-- The end: PUSH2 8192, PUSH0, RETURN. -/
theorem reach_end (E : Env3) (C : Nat → Nat → Nat → Nat)
    (hc : CodeAt E.toEnv.code 0 (asmD (slabCProg.map (TI.inst C)))) (M : Nat → Nat) (rds msz : Nat) :
    ∃ msz', Reach3 E (.run ⟨clsPc 8, resVals, M, rds⟩, msz) (.ret ((List.range 8192).map fun i => M (0 + i)), msz') := by
  have he := endC_ok
  unfold endOKC at he
  simp only [Bool.and_eq_true, beq_iff_eq] at he
  obtain ⟨⟨⟨o1, o2⟩, a1⟩, a2⟩ := he
  have hat := codeAt_atom E.toEnv.code C slabCAtoms 0 hc
  have c1 := hat kEnd
  have c2 := hat kRet
  rw [Nat.zero_add, o1] at c1
  rw [Nat.zero_add, o2] at c2
  split at a1
  · rename_i e1
    split at a2
    · rename_i e2
      rw [e1] at c1
      rw [e2] at c2
      have hr : runP E.toEnv.cd (([.d (.op (.push 2 8192)), .d (.op (.push 0 0))] : List TI).map (TI.inst C))
          (.running ⟨resVals, M⟩) = .running ⟨0 :: 8192 :: resVals, M⟩ := rfl
      obtain ⟨m1, r1⟩ := reach3_segP E _ (by simp [TI.inst]; decide) _ _ _ rds msz _ _ c1 hr
      have hl : (asmD (([.d (.op (.push 2 8192)), .d (.op (.push 0 0))] : List TI).map (TI.inst C))).length = 4 := rfl
      rw [hl] at r1
      exact ⟨_, reach3_trans r1 (reach3_step (st3_return E _ 0 8192 resVals _ rds m1 (one_ret _ C _ c2)))⟩
    · cases a2
  · cases a1

theorem readMem_words (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) (i idx : Nat) (hi : i < 4)
    (hidx : idx < 64) :
    wordAt (fun a => ((List.range 8192).map fun j => memAfterC C cd m 8 (0 + j)).getD a 0) (2048 * i + 32 * idx) =
      S16a.slabOut (Ecall cd) C i idx := by
  have e1 : wordAt (fun a => ((List.range 8192).map fun j => memAfterC C cd m 8 (0 + j)).getD a 0) (2048 * i + 32 * idx) =
      wordAt (memAfterC C cd m 8) (2048 * i + 32 * idx) := by
    rw [wordAt_eq, wordAt_eq]
    apply wordN_congr
    intro k hk
    rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
    simp
  rw [e1, read_afterC cd C m _ (by omega) (by omega) 8 (by omega) (by omega)]
  congr 1
  · omega
  · omega

/-- **The compact key contract as EVM code.** If the code at 0 is the compact template with constants C (each
    below 2^224) and the 33 jump destinations of `slabCJD` are valid in the frame, the execution from pc 0 with an
    empty stack returns 8192 bytes whose word 64 i + idx is `slabOut E C i idx` (E the calldata words). -/
theorem slabC_exec (E : Env3) (C : Nat → Nat → Nat → Nat) (hC : ∀ n i j, C n i j < 256 ^ 28)
    (hc : CodeAt E.toEnv.code 0 (asmD (slabCProg.map (TI.inst C)))) (hj : ∀ t ∈ slabCJD, E.toEnv.jd t = true)
    (mem : Nat → Nat) (rds msz : Nat) :
    ∃ (out : List Nat) (msz' : Nat), Reach3 E (.run ⟨0, [], mem, rds⟩, msz) (.ret out, msz') ∧ out.length = 8192 ∧
      ∀ i idx, i < 4 → idx < 64 →
        wordAt (fun a => out.getD a 0) (2048 * i + 32 * idx) = S16a.slabOut (Ecall E.toEnv.cd) C i idx := by
  have cls := fun c hcl M m => reach_cls E C hC hc hj c hcl M rds m
  obtain ⟨m0, r0⟩ := reach_pre E C hC hc hj mem rds msz
  obtain ⟨m1, r1⟩ := cls 0 (by decide) (memAfterC C E.toEnv.cd mem 0) m0
  obtain ⟨m2, r2⟩ := cls 1 (by decide) (memAfterC C E.toEnv.cd mem 1) m1
  obtain ⟨m3, r3⟩ := cls 2 (by decide) (memAfterC C E.toEnv.cd mem 2) m2
  obtain ⟨m4, r4⟩ := cls 3 (by decide) (memAfterC C E.toEnv.cd mem 3) m3
  obtain ⟨m5, r5⟩ := cls 4 (by decide) (memAfterC C E.toEnv.cd mem 4) m4
  obtain ⟨m6, r6⟩ := cls 5 (by decide) (memAfterC C E.toEnv.cd mem 5) m5
  obtain ⟨m7, r7⟩ := cls 6 (by decide) (memAfterC C E.toEnv.cd mem 6) m6
  obtain ⟨m8, r8⟩ := cls 7 (by decide) (memAfterC C E.toEnv.cd mem 7) m7
  obtain ⟨m9, r9⟩ := reach_end E C hc (memAfterC C E.toEnv.cd mem 8) rds m8
  refine ⟨_, m9, ?_, by simp, fun i idx hi hidx => readMem_words E.toEnv.cd C mem i idx hi hidx⟩
  exact reach3_trans r0 (reach3_trans r1 (reach3_trans r2 (reach3_trans r3 (reach3_trans r4 (reach3_trans r5
    (reach3_trans r6 (reach3_trans r7 (reach3_trans r8 r9))))))))

end L16f
