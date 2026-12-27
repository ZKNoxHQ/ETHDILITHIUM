/- SPDX-License-Identifier: MIT
   L16b: straight-line EIP-8024 segments in the frame model with return data (Evm4): the return data is
   unchanged (`segP4_run`, `run_segD`). -/
import MLDSA.KS.Deep.Eip8024
import MLDSA.KS.Evm4
set_option autoImplicit false

namespace L16b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Deep

theorem headD_not_call (E : Env3) (d : DOp) (hd : okD d = true) (st : List Nat) (mem : Nat → Nat) (m : Nat)
    (s' : State) (h : stepP E.toEnv.cd (.running ⟨st, mem⟩) d = .running s') : (encD d).getD 0 0 ≠ 0xfa := by
  cases d with
  | op o =>
    simp only [okD, Bool.and_eq_true] at hd
    have hp := Inv.plain_of o hd.1
    have hs : step1 E (.running ⟨st, mem⟩, m) o = (.running s', msOp o st m) := by
      have e : step1 E (.running ⟨st, mem⟩, m) o = (step E.toEnv.cd (.running ⟨st, mem⟩) o, msOp o st m) := by
        cases o <;> first | rfl | (simp [evm1B] at hd; done)
      rw [e]; exact congrArg (·, msOp o st m) h
    exact plain3_head E o (Or.inl ⟨hp, hd.2⟩) st mem m s' _ hs
  | dupn x => simp [encD]
  | swapn x => simp [encD]
  | exch x => simp [encD]

theorem segP4_run (E : Env3) (P : List DOp) (hP : P.all okD = true) :
    ∀ (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat)
      (buf : List Nat),
    CodeAt E.toEnv.code pc (asmD P) →
    runP E.toEnv.cd P (.running ⟨st, mem⟩) = .running ⟨st', mem'⟩ →
    ∃ m', runN4 E P.length ((.run ⟨pc, st, mem, rds⟩, m), buf) =
      ((.run ⟨pc + (asmD P).length, st', mem', rds⟩, m'), buf) := by
  induction P with
  | nil =>
    intro pc st mem rds m st' mem' buf _ h
    simp only [runP, List.foldl] at h
    cases h
    exact ⟨m, by simp [runN4, asmD]⟩
  | cons d P ih =>
    intro pc st mem rds m st' mem' buf hc h
    simp only [List.all_cons, Bool.and_eq_true] at hP
    have e : runP E.toEnv.cd (d :: P) (.running ⟨st, mem⟩) =
        runP E.toEnv.cd P (stepP E.toEnv.cd (.running ⟨st, mem⟩) d) := rfl
    rw [e] at h
    have hasm : asmD (d :: P) = encD d ++ asmD P := rfl
    rw [hasm] at hc
    have hc1 : CodeAt E.toEnv.code pc (encD d) := by
      intro i hi
      rw [hc i (by simp at hi ⊢; omega)]
      rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left hi]
    have hc2 : CodeAt E.toEnv.code (pc + (encD d).length) (asmD P) := by
      intro i hi
      rw [Nat.add_assoc, hc _ (by simp at hi ⊢; omega)]
      rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega),
        Nat.add_sub_cancel_left]
    cases hs : stepP E.toEnv.cd (.running ⟨st, mem⟩) d with
    | failed => rw [hs, runP_failed] at h; cases h
    | returned o => rw [hs, runP_returned] at h; cases h
    | running s1 =>
      rw [hs] at h
      obtain ⟨m1, h1⟩ := segP_step E d hP.1 pc st mem rds m hc1 s1 hs
      have hhead := codeAt_head _ _ _ hc1 (encD_pos d)
      have n1 : E.toEnv.code pc ≠ 0x3e := by
        intro hx
        have := step3_rdcopy E ⟨pc, st, mem, rds⟩ m hx
        rw [h1] at this
        cases this
      have n2 : E.toEnv.code pc ≠ 0xfa := by
        rw [hhead]; exact headD_not_call E d hP.1 st mem m s1 hs
      have n3 : E.toEnv.code pc ≠ 0x53 := by
        intro hx
        have := step3_mstore8 E ⟨pc, st, mem, rds⟩ m hx
        rw [h1] at this
        cases this
      obtain ⟨m2, h2⟩ := ih hP.2 _ s1.stack s1.mem rds m1 st' mem' buf hc2 h
      refine ⟨m2, ?_⟩
      show runN4 E P.length (step4 E ((.run ⟨pc, st, mem, rds⟩, m), buf)) = _
      rw [step4_plain E ⟨pc, st, mem, rds⟩ m buf n1 n2 n3, h1, hasm, List.length_append, ← Nat.add_assoc]
      exact h2

/-- A straight-line EIP-8024 segment as a `Run`. -/
theorem run_segD (E : Env3) (P : List DOp) (hP : P.all okD = true) (pc pc' : Nat) (hpc : pc + (asmD P).length = pc')
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (st' : List Nat) (mem' : Nat → Nat)
    (hc : CodeAt E.toEnv.code pc (asmD P))
    (h : runP E.toEnv.cd P (.running ⟨st, mem⟩) = .running ⟨st', mem'⟩) :
    Run E ⟨pc, st, mem, rds⟩ buf ⟨pc', st', mem', rds⟩ buf := by
  intro m
  subst hpc
  obtain ⟨m', hr⟩ := segP4_run E P hP pc st mem rds m st' mem' buf hc h
  exact ⟨m', P.length, hr⟩

end L16b
