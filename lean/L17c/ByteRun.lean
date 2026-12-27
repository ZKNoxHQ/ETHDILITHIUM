/- SPDX-License-Identifier: MIT
   L17c: the straight-line model of KS (`MLDSA.KS.Evm.step`/`run`/`exec`) extended with BYTE (0x1a).

   KS's `step` fails on every `.other b`, in particular on BYTE, which the phase tail of the generic ML-DSA-44
   matrix kernel uses 32 times. This module adds BYTE without touching the existing model:
   * `byteOf i x`: the EVM BYTE (yellow paper; KS Evm3 `ext` 0x1a): byte i of x counted from the most significant
     one, 0 when i ≥ 32.
   * `stepB`, `runB`, `execB`: `step`, `run`, `exec` with BYTE; on every other instruction `stepB` IS `step`.
   * `runB_eq_run`: on a program without BYTE, `runB = run` (so every KS/L12/L17a straight-line lemma applies).
   * `decB_reach3`, `execB_reach3` (soundness): what `execB` returns on a code is returned by the pc-based model
     Evm3 (whose BYTE is the EIP semantics, `MLDSA.KS.Evm3.ext`) in every frame running that code. This is L15's
     `dec_reach3`/`exec_reach3` with the BYTE case added. -/
import L15.Sem
set_option autoImplicit false

namespace L17c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

/-- EVM BYTE: byte i (0 = most significant) of the word x. -/
def byteOf (i x : Nat) : Nat := if i < 32 then x / 256 ^ (31 - i) % 256 else 0

/-- `step` with BYTE. -/
def stepB (cd : Nat → UInt8) (r : Result) (op : Op) : Result :=
  if op = .other 26 then
    match r with
    | .running ⟨i :: x :: st, m⟩ => .running ⟨byteOf i x :: st, m⟩
    | .running _ => .failed
    | r => r
  else step cd r op

def runB (cd : Nat → UInt8) (prog : List Op) (r : Result) : Result := prog.foldl (stepB cd) r

def execB (code : List UInt8) (cd : Nat → UInt8) : Result :=
  runB cd (decode code.length code) (.running ⟨[], fun _ => 0⟩)

theorem runB_append (cd : Nat → UInt8) (a b : List Op) (r : Result) :
    runB cd (a ++ b) r = runB cd b (runB cd a r) := List.foldl_append

theorem runB_failed (cd : Nat → UInt8) : ∀ prog : List Op, runB cd prog .failed = .failed
  | [] => rfl
  | op :: prog => by
    show runB cd prog (stepB cd .failed op) = .failed
    have : stepB cd .failed op = .failed := by
      unfold stepB; split
      · rfl
      · cases op <;> rfl
    rw [this]; exact runB_failed cd prog

theorem runB_returned (cd : Nat → UInt8) (o : List Nat) : ∀ prog : List Op, runB cd prog (.returned o) = .returned o
  | [] => rfl
  | op :: prog => by
    show runB cd prog (stepB cd (.returned o) op) = .returned o
    have : stepB cd (.returned o) op = .returned o := by
      unfold stepB; split
      · rfl
      · cases op <;> rfl
    rw [this]; exact runB_returned cd o prog

theorem stepB_of_ne (cd : Nat → UInt8) (r : Result) (op : Op) (h : op ≠ .other 26) : stepB cd r op = step cd r op := by
  unfold stepB; rw [if_neg h]

/-- **On a program without BYTE the extended model is KS's.** -/
theorem runB_eq_run (cd : Nat → UInt8) : ∀ (prog : List Op), (∀ op ∈ prog, op ≠ .other 26) →
    ∀ r, runB cd prog r = run cd prog r
  | [], _, _ => rfl
  | op :: prog, h, r => by
    show runB cd prog (stepB cd r op) = run cd prog (step cd r op)
    rw [stepB_of_ne cd r op (h op (by simp))]
    exact runB_eq_run cd prog (fun o ho => h o (by simp [ho])) _

/-- The decoded program of the code from pc, run by `execB`'s model, is run by Evm3 from pc. -/
theorem decB_reach3 (F : Env3) (c : List UInt8) (hc : ∀ p, F.toEnv.code p = (c.getD p 0).toNat) :
    ∀ (f pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (o : List Nat),
    runB F.toEnv.cd (decode f (c.drop pc)) (.running ⟨st, mem⟩) = .returned o →
    ∃ m', Reach3 F (.run ⟨pc, st, mem, rds⟩, m) (.ret o, m') := by
  intro f
  induction f with
  | zero =>
    intro pc st mem rds m o h
    simp only [decode, runB, List.foldl_nil] at h
    cases h
  | succ f ih =>
    intro pc st mem rds m o h
    cases hL : c.drop pc with
    | nil => rw [hL] at h; simp only [decode, runB, List.foldl_nil] at h; cases h
    | cons b rest =>
      rw [hL] at h
      have hpc : F.toEnv.code pc = b.toNat := by
        rw [hc, show pc = pc + 0 from rfl, L15.getD_drop_cons c rest b pc hL 0]; rfl
      have hrest := L15.drop_succ_of c rest b pc hL
      simp only [decode] at h
      by_cases hp : 0x5f ≤ b.toNat ∧ b.toNat ≤ 0x7f
      · -- a PUSH: as in L15.dec_reach3
        rw [if_pos hp] at h
        simp only [runB, List.foldl_cons] at h
        rw [stepB_of_ne _ _ _ (by intro e; cases e)] at h
        simp only [step] at h
        have hn : b.toNat ∉ L15.extOps := by
          simp only [L15.extOps, List.mem_cons, List.not_mem_nil, or_false]; omega
        generalize hw : b.toNat - 0x5f = w at h
        have hword : wordN w F.toEnv.code (pc + 1) =
            big (rest.take w ++ List.replicate (w - (rest.take w).length) 0) := by
          have hl : (rest.take w ++ List.replicate (w - (rest.take w).length) 0).length = w := by
            simp only [List.length_append, List.length_take, List.length_replicate]; omega
          have key := wordN_code F.toEnv.code (rest.take w ++ List.replicate (w - (rest.take w).length) 0) (pc + 1)
            (by
              intro i hi
              rw [hl] at hi
              rw [hc, Nat.add_assoc, L15.getD_drop_cons c rest b pc hL (1 + i), Nat.add_comm 1 i, List.getD_cons_succ]
              have hL2 : (rest.take w ++ List.replicate (w - (rest.take w).length) 0).getD i 0 = rest.getD i 0 := by
                by_cases hir : i < rest.length
                · rw [List.getD_eq_getElem?_getD, List.getElem?_append_left (by rw [List.length_take]; omega),
                    List.getElem?_take, if_pos hi, ← List.getD_eq_getElem?_getD]
                · have h1 : rest.getD i 0 = 0 := by
                    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by omega)]; rfl
                  rw [h1, List.getD_eq_getElem?_getD, List.getElem?_append_right (by rw [List.length_take]; omega),
                    List.getElem?_replicate]
                  split <;> rfl
              rw [hL2])
          rw [hl] at key
          exact key
        have e3 : step3 F (.run ⟨pc, st, mem, rds⟩, m) =
            (.run ⟨pc + 1 + w, big (rest.take w ++ List.replicate (w - (rest.take w).length) 0) :: st, mem, rds⟩,
              msizeAfter (F.toEnv.code pc) st m) := by
          unfold step3
          simp only
          rw [L15.ext_none F _ m _ (by rw [hpc]; exact hn)]
          simp only [step2]
          rw [hpc, if_pos hp, hw, hword]
        have hdrop : c.drop (pc + 1 + w) = rest.drop w := by rw [← List.drop_drop, hrest]
        obtain ⟨m', hm'⟩ := ih (pc + 1 + w) _ mem rds (msizeAfter (F.toEnv.code pc) st m) o (by rw [hdrop]; exact h)
        exact ⟨m', reach3_trans (reach3_step e3) hm'⟩
      · rw [if_neg hp] at h
        simp only [runB, List.foldl_cons] at h
        by_cases hB : decodeByte b.toNat = .other 26
        · -- BYTE
          have hb26 : b.toNat = 26 := (L15.decodeByte_other _ _ hB).symm
          rw [hB] at h
          rcases st with _ | ⟨i, _ | ⟨x, st'⟩⟩
          · rw [show stepB F.toEnv.cd (.running ⟨[], mem⟩) (.other 26) = .failed from rfl,
              show List.foldl (stepB F.toEnv.cd) Result.failed (decode f rest) = Result.failed from
              runB_failed _ _] at h
            cases h
          · rw [show stepB F.toEnv.cd (.running ⟨[i], mem⟩) (.other 26) = .failed from rfl,
              show List.foldl (stepB F.toEnv.cd) Result.failed (decode f rest) = Result.failed from
              runB_failed _ _] at h
            cases h
          · rw [show stepB F.toEnv.cd (.running ⟨i :: x :: st', mem⟩) (.other 26) =
              .running ⟨byteOf i x :: st', mem⟩ from rfl] at h
            have e3 : step3 F (.run ⟨pc, i :: x :: st', mem, rds⟩, m) =
                (.run ⟨pc + 1, byteOf i x :: st', mem, rds⟩, m) := by
              unfold step3
              simp only
              rw [hpc, hb26]
              rfl
            obtain ⟨m', hm'⟩ := ih (pc + 1) (byteOf i x :: st') mem rds m o (by rw [hrest]; exact h)
            exact ⟨m', reach3_trans (reach3_step e3) hm'⟩
        · rw [stepB_of_ne _ _ _ hB] at h
          cases hs : step F.toEnv.cd (.running ⟨st, mem⟩) (decodeByte b.toNat) with
          | failed =>
            rw [hs, show List.foldl (stepB F.toEnv.cd) Result.failed (decode f rest) = Result.failed from
              runB_failed _ _] at h
            cases h
          | returned o' =>
            rw [hs, show List.foldl (stepB F.toEnv.cd) (Result.returned o') (decode f rest) = Result.returned o' from
              runB_returned _ _ _] at h
            cases h
            obtain ⟨hop, a, n, rest', rfl, rfl⟩ := L15.step_returned _ _ _ _ _ hs
            have hn : b.toNat ∉ L15.extOps := fun hm => by
              have := L15.extOps_other _ hm
              rw [hop] at this
              cases this
            refine ⟨msizeAfter (F.toEnv.code pc) (a :: n :: rest') m, reach3_step ?_⟩
            unfold step3
            simp only
            rw [L15.ext_none F _ m _ (by rw [hpc]; exact hn)]
            simp only [step2]
            rw [hpc, if_neg hp, hop]
          | running s' =>
            rw [hs] at h
            obtain ⟨hr, ho⟩ := L15.step_running _ _ _ _ _ hs
            have hn : b.toNat ∉ L15.extOps := fun hm => by
              have := L15.extOps_other _ hm
              exact ho _ this
            have e3 : step3 F (.run ⟨pc, st, mem, rds⟩, m) =
                (.run ⟨pc + 1, s'.stack, s'.mem, rds⟩, msizeAfter (F.toEnv.code pc) st m) := by
              unfold step3
              simp only
              rw [L15.ext_none F _ m _ (by rw [hpc]; exact hn)]
              simp only [step2]
              rw [hpc, if_neg hp]
              split
              · rename_i b' hb'; exact absurd hb' (ho b')
              · rename_i hb'; exact absurd hb' hr
              · rw [hs]
            obtain ⟨m', hm'⟩ := ih (pc + 1) s'.stack s'.mem rds (msizeAfter (F.toEnv.code pc) st m) o
              (by rw [hrest]; exact h)
            exact ⟨m', reach3_trans (reach3_step e3) hm'⟩

/-- **`execB` inside Evm3** (soundness of the BYTE extension): if `execB` returns o on the code c and the
    calldata of the frame F, which runs c, then the run of F from its start returns o. -/
theorem execB_reach3 (F : Env3) (c : List UInt8) (hc : ∀ p, F.toEnv.code p = (c.getD p 0).toNat) (o : List Nat)
    (h : execB c F.toEnv.cd = .returned o) : ∃ m', Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret o, m') := by
  unfold execB at h
  exact decB_reach3 F c hc c.length 0 [] (fun _ => 0) 0 0 o (by rw [List.drop_zero]; exact h)

/-- `exec` returning o implies `execB` returning o (the extension only adds behaviours where `exec` fails). -/
theorem runB_of_run (cd : Nat → UInt8) : ∀ (prog : List Op) (r : Result) (o : List Nat),
    run cd prog r = .returned o → runB cd prog r = .returned o
  | [], _, _, h => h
  | op :: prog, r, o, h => by
    show runB cd prog (stepB cd r op) = .returned o
    change run cd prog (step cd r op) = .returned o at h
    by_cases hop : op = .other 26
    · subst hop
      have hs : ∀ r', step cd r' (.other 26) = (match r' with | .running _ => .failed | r'' => r'') := by
        intro r'; rcases r' with ⟨⟨st, m⟩⟩ | _ | _ <;> rfl
      rw [hs] at h
      rcases r with ⟨⟨st, m⟩⟩ | o' | _
      · simp only at h; rw [L15.run_failed'] at h; cases h
      · simp only at h; rw [run_returned] at h
        show runB cd prog (stepB cd (.returned o') (.other 26)) = .returned o
        unfold stepB; rw [if_pos rfl]; simp only; rw [runB_returned]; exact h
      · simp only at h; rw [L15.run_failed'] at h; cases h
    · rw [stepB_of_ne cd r op hop]
      exact runB_of_run cd prog _ o h

end L17c
