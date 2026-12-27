/- SPDX-License-Identifier: MIT
   L17d: the straight-line model `MLDSA.KS.Evm` extended with NOT (0x19).

   KS's straight-line model (`Evm.step`) stops with `failed` on every opcode it does not know, among them NOT
   (decoded as `.other 25`). The closing code of the generic ML-DSA-87 matrix kernel (its inverse part, the KS
   ML-DSA-87 inverse kernel) starts with two NOT, so `exec` of that kernel fails in KS's model. This module adds
   NOT without touching the existing model:

   * `stepN`: `Evm.step` on every instruction but `.other 25`, and NOT (`2^256 − 1 − a`, as `ext` of Evm3) on it;
     `runN`, `execN` as `run`, `exec`.
   * `runN_eq_run`: on a program without `.other 25`, `runN` is `run` (so every KS/L12 run lemma applies).
   * **`execN_reach3`** (soundness of the extension): if `execN` returns o on the code c and the calldata of a
     frame F of the pc-based model Evm3 that runs c, then F's run from its start returns o. This is L15's
     `exec_reach3` for `execN` (the proof is L15's `dec_reach3` plus the NOT case, which Evm3 runs in `ext`). -/
import L15.Sem
set_option autoImplicit false

namespace L17d
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

/-- NOT on a straight-line result. -/
def notR : Result → Result
  | .running ⟨a :: st, mem⟩ => .running ⟨(2^256 - 1 - a) :: st, mem⟩
  | .running ⟨[], _⟩ => .failed
  | r => r

/-- **The straight-line step with NOT**: `Evm.step`, and NOT on `.other 25`. -/
def stepN (cd : Nat → UInt8) (r : Result) (op : Op) : Result :=
  if op = .other 25 then notR r else step cd r op

def runN (cd : Nat → UInt8) (prog : List Op) (r : Result) : Result := prog.foldl (stepN cd) r

/-- Execute deployed code on zero memory and an empty stack (with NOT). -/
def execN (code : List UInt8) (cd : Nat → UInt8) : Result :=
  runN cd (decode code.length code) (.running ⟨[], fun _ => 0⟩)

theorem stepN_of_ne (cd : Nat → UInt8) (r : Result) (op : Op) (h : op ≠ .other 25) : stepN cd r op = step cd r op :=
  if_neg h

theorem runN_append (cd : Nat → UInt8) (a b : List Op) (r : Result) :
    runN cd (a ++ b) r = runN cd b (runN cd a r) := List.foldl_append

theorem runN_cons (cd : Nat → UInt8) (op : Op) (P : List Op) (r : Result) :
    runN cd (op :: P) r = runN cd P (stepN cd r op) := rfl

/-- **Without NOT, `runN` is KS's `run`.** -/
theorem runN_eq_run (cd : Nat → UInt8) : ∀ (P : List Op) (r : Result), (∀ op ∈ P, op ≠ .other 25) →
    runN cd P r = run cd P r
  | [], _, _ => rfl
  | op :: P, r, h => by
    rw [runN_cons, stepN_of_ne cd r op (h op (by simp))]
    exact runN_eq_run cd P _ (fun o ho => h o (by simp [ho]))

/-- The Boolean form of "no NOT". -/
def noNot (P : List Op) : Bool := P.all fun op => op != .other 25

theorem noNot_sound (P : List Op) (h : noNot P = true) : ∀ op ∈ P, op ≠ .other 25 := by
  intro op hop
  have := List.all_eq_true.mp h op hop
  simpa using this

theorem runN_failed (cd : Nat → UInt8) : ∀ prog : List Op, runN cd prog .failed = .failed
  | [] => rfl
  | op :: prog => by
    rw [runN_cons]
    have : stepN cd .failed op = .failed := by
      unfold stepN; split
      · rfl
      · rfl
    rw [this]; exact runN_failed cd prog

theorem runN_returned (cd : Nat → UInt8) (o : List Nat) : ∀ prog : List Op, runN cd prog (.returned o) = .returned o
  | [] => rfl
  | op :: prog => by
    rw [runN_cons]
    have : stepN cd (.returned o) op = .returned o := by
      unfold stepN; split
      · rfl
      · rfl
    rw [this]; exact runN_returned cd o prog

/-! ### Soundness: `execN` inside Evm3 -/

theorem ext_not (E : Env3) (s : St) (m : Nat) :
    ext E s m 0x19 = some (match s.stack with
      | a :: st => (.run ⟨s.pc + 1, (2^256 - 1 - a) :: st, s.mem, s.rds⟩, m)
      | _ => (.fail, m)) := by
  unfold ext
  rw [if_neg (by decide), if_neg (by decide), if_neg (by decide), if_neg (by decide), if_neg (by decide),
    if_neg (by decide), if_pos rfl]
  rcases s with ⟨pc, _ | ⟨a, st⟩, mem, rds⟩ <;> rfl

/-- The decoded program of the code from pc, run by `runN`, is run by Evm3 from pc (L15 `dec_reach3` with NOT). -/
theorem decN_reach3 (F : Env3) (c : List UInt8) (hc : ∀ p, F.toEnv.code p = (c.getD p 0).toNat) :
    ∀ (f pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (o : List Nat),
    runN F.toEnv.cd (decode f (c.drop pc)) (.running ⟨st, mem⟩) = .returned o →
    ∃ m', Reach3 F (.run ⟨pc, st, mem, rds⟩, m) (.ret o, m') := by
  intro f
  induction f with
  | zero =>
    intro pc st mem rds m o h
    simp only [decode, runN, List.foldl_nil] at h
    cases h
  | succ f ih =>
    intro pc st mem rds m o h
    cases hL : c.drop pc with
    | nil => rw [hL] at h; simp only [decode, runN, List.foldl_nil] at h; cases h
    | cons b rest =>
      rw [hL] at h
      have hpc : F.toEnv.code pc = b.toNat := by
        rw [hc, show pc = pc + 0 from rfl, L15.getD_drop_cons c rest b pc hL 0]; rfl
      have hrest := L15.drop_succ_of c rest b pc hL
      simp only [decode] at h
      by_cases hp : 0x5f ≤ b.toNat ∧ b.toNat ≤ 0x7f
      · rw [if_pos hp] at h
        rw [runN_cons, stepN_of_ne _ _ _ (by intro e; cases e)] at h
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
        rw [runN_cons] at h
        by_cases hnot : decodeByte b.toNat = .other 25
        · -- NOT: Evm3 runs it in `ext`
          have hb : b.toNat = 25 := (L15.decodeByte_other _ _ hnot).symm
          rw [hnot] at h
          unfold stepN at h
          rw [if_pos rfl] at h
          rcases st with _ | ⟨a, st'⟩
          · simp only [notR] at h
            rw [runN_failed] at h; cases h
          · simp only [notR] at h
            have e3 : step3 F (.run ⟨pc, a :: st', mem, rds⟩, m) =
                (.run ⟨pc + 1, (2^256 - 1 - a) :: st', mem, rds⟩, m) := by
              unfold step3
              simp only
              rw [hpc, hb, show (25 : Nat) = 0x19 from rfl, ext_not]
            obtain ⟨m', hm'⟩ := ih (pc + 1) _ mem rds m o (by rw [hrest]; exact h)
            exact ⟨m', reach3_trans (reach3_step e3) hm'⟩
        · rw [stepN_of_ne _ _ _ hnot] at h
          cases hs : step F.toEnv.cd (.running ⟨st, mem⟩) (decodeByte b.toNat) with
          | failed =>
            rw [hs, runN_failed] at h
            cases h
          | returned o' =>
            rw [hs, runN_returned] at h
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

/-- **`execN` inside Evm3** (soundness of the NOT extension): if `execN` returns o on the code c and calldata of
    the frame F, which runs c, then the run of F from its start returns o. -/
theorem execN_reach3 (F : Env3) (c : List UInt8) (hc : ∀ p, F.toEnv.code p = (c.getD p 0).toNat) (o : List Nat)
    (h : execN c F.toEnv.cd = .returned o) : ∃ m', Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret o, m') := by
  unfold execN at h
  exact decN_reach3 F c hc c.length 0 [] (fun _ => 0) 0 0 o (by rw [List.drop_zero]; exact h)

/-- `execN` and `exec` agree on code whose decoding has no NOT. -/
theorem execN_eq_exec (code : List UInt8) (cd : Nat → UInt8) (h : noNot (decode code.length code) = true) :
    execN code cd = exec code cd :=
  runN_eq_run cd _ _ (noNot_sound _ h)

end L17d
