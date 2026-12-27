/- SPDX-License-Identifier: MIT
   The frame model with the return data of the last call. A state of Evm3 is paired with the bytes
   returned by the last STATICCALL of the frame, and RETURNDATACOPY reads them. Every other
   instruction runs as in Evm3 (`lift4`), so the statements of Evm3 carry over.

   `Run` and `RunEnd` are runs between two machine states for any memory size, the form in which
   the paths of the Solidity host are composed (Host/Paths.lean). -/
import MLDSA.KS.Evm3

namespace MLDSA.KS.Evm4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

/-- The return data after one instruction of Evm3: a STATICCALL replaces it by the output of the
    call, empty when the call fails. -/
def rdNext (E : Env) (s : St) (buf : List Nat) : List Nat :=
  if E.code s.pc = 0xfa then
    match s.stack with
    | _ :: a :: ao :: an :: _ :: _ :: _ => (E.call a (readMem s.mem ao an)).getD []
    | _ => buf
  else buf

/-- One instruction. RETURNDATACOPY fails when it reads past the end of the return data. MSTORE8
    writes the low byte of a word. -/
def step4 (E : Env3) : (Res × Nat) × List Nat → (Res × Nat) × List Nat
  | ((.run s, m), buf) =>
    if E.toEnv.code s.pc = 0x3e then
      match s.stack with
      | d :: off :: n :: st =>
        if off + n ≤ buf.length then
          ((.run ⟨s.pc + 1, st, writeMem s.mem d ((buf.drop off).take n), s.rds⟩, grow m d n), buf)
        else ((.fail, m), buf)
      | _ => ((.fail, m), buf)
    else if E.toEnv.code s.pc = 0x53 then
      match s.stack with
      | a :: v :: st => ((.run ⟨s.pc + 1, st, writeMem s.mem a [v % 256], s.rds⟩, grow m a 1), buf)
      | _ => ((.fail, m), buf)
    else (step3 E (.run s, m), rdNext E.toEnv s buf)
  | x => x

def runN4 (E : Env3) : Nat → (Res × Nat) × List Nat → (Res × Nat) × List Nat
  | 0, r => r
  | n + 1, r => runN4 E n (step4 E r)

theorem runN4_add (E : Env3) (a b : Nat) (r : (Res × Nat) × List Nat) :
    runN4 E (a + b) r = runN4 E b (runN4 E a r) := by
  induction a generalizing r with
  | zero => simp [runN4]
  | succ a ih => rw [Nat.add_right_comm, runN4, runN4, ih]

def Reach4 (E : Env3) (r r' : (Res × Nat) × List Nat) : Prop := ∃ n, runN4 E n r = r'

theorem reach4_refl (E : Env3) (r : (Res × Nat) × List Nat) : Reach4 E r r := ⟨0, rfl⟩

theorem reach4_trans {E : Env3} {r1 r2 r3 : (Res × Nat) × List Nat} (h1 : Reach4 E r1 r2) (h2 : Reach4 E r2 r3) :
    Reach4 E r1 r3 := by
  obtain ⟨a, ha⟩ := h1; obtain ⟨b, hb⟩ := h2
  exact ⟨a + b, by rw [runN4_add, ha, hb]⟩

theorem reach4_step {E : Env3} {r r' : (Res × Nat) × List Nat} (h : step4 E r = r') : Reach4 E r r' := ⟨1, h⟩

/-! Evm3 inside this model. -/

theorem runN3_fail (E : Env3) (n : Nat) (m : Nat) : runN3 E n (.fail, m) = (.fail, m) := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

/-- RETURNDATACOPY is not an instruction of Evm3. -/
theorem step3_rdcopy (E : Env3) (s : St) (m : Nat) (h : E.toEnv.code s.pc = 0x3e) :
    (step3 E (.run s, m)).1 = .fail := by
  have e : ext E s m (E.toEnv.code s.pc) = none := by rw [h]; rfl
  have f : step2 E.toEnv (.run s) = .fail := by
    simp only [step2, h]
    rw [if_neg (by decide)]
    rfl
  simp only [step3, e, f]

/-- MSTORE8 is not an instruction of Evm3. -/
theorem step3_mstore8 (E : Env3) (s : St) (m : Nat) (h : E.toEnv.code s.pc = 0x53) :
    (step3 E (.run s, m)).1 = .fail := by
  have e : ext E s m (E.toEnv.code s.pc) = none := by rw [h]; rfl
  have f : step2 E.toEnv (.run s) = .fail := by
    simp only [step2, h]
    rw [if_neg (by decide)]
    rfl
  simp only [step3, e, f]

theorem step4_plain (E : Env3) (s : St) (m : Nat) (buf : List Nat) (h1 : E.toEnv.code s.pc ≠ 0x3e)
    (h2 : E.toEnv.code s.pc ≠ 0xfa) (h3 : E.toEnv.code s.pc ≠ 0x53) :
    step4 E ((.run s, m), buf) = (step3 E (.run s, m), buf) := by
  simp only [step4, if_neg h1, if_neg h3, rdNext, if_neg h2]

/-- A run of Evm3 that does not fail is a run of this model, for some final return data. -/
theorem lift4 (E : Env3) : ∀ (n : Nat) (a b : Res × Nat) (buf : List Nat), runN3 E n a = b → b.1 ≠ .fail →
    ∃ buf', runN4 E n (a, buf) = (b, buf') := by
  intro n
  induction n with
  | zero => intro a b buf h _; exact ⟨buf, by rw [← h]; rfl⟩
  | succ n ih =>
    intro a b buf h hb
    obtain ⟨r, m⟩ := a
    have e3 : runN3 E (n + 1) (r, m) = runN3 E n (step3 E (r, m)) := rfl
    have e4 : runN4 E (n + 1) ((r, m), buf) = runN4 E n (step4 E ((r, m), buf)) := rfl
    rw [e3] at h
    cases r with
    | run s =>
      by_cases hc : E.toEnv.code s.pc = 0x3e
      · exfalso
        have hf := step3_rdcopy E s m hc
        generalize step3 E (.run s, m) = x at h hf
        obtain ⟨x1, x2⟩ := x
        simp only [] at hf
        subst hf
        rw [runN3_fail] at h
        rw [← h] at hb
        exact hb rfl
      · by_cases hc8 : E.toEnv.code s.pc = 0x53
        · exfalso
          have hf := step3_mstore8 E s m hc8
          generalize step3 E (.run s, m) = x at h hf
          obtain ⟨x1, x2⟩ := x
          simp only [] at hf
          subst hf
          rw [runN3_fail] at h
          rw [← h] at hb
          exact hb rfl
        · have e : step4 E ((.run s, m), buf) = (step3 E (.run s, m), rdNext E.toEnv s buf) := by
            simp only [step4, if_neg hc, if_neg hc8]
          obtain ⟨buf', hb'⟩ := ih (step3 E (.run s, m)) b (rdNext E.toEnv s buf) h hb
          exact ⟨buf', by rw [e4, e]; exact hb'⟩
    | ret o => exact ih (.ret o, m) b buf h hb
    | rev o => exact ih (.rev o, m) b buf h hb
    | fail => exact ih (.fail, m) b buf h hb

theorem reach4_of_reach3 (E : Env3) (a b : Res × Nat) (buf : List Nat) (h : Reach3 E a b) (hb : b.1 ≠ .fail) :
    ∃ buf', Reach4 E (a, buf) (b, buf') := by
  obtain ⟨n, hn⟩ := h
  obtain ⟨buf', h'⟩ := lift4 E n a b buf hn hb
  exact ⟨buf', n, h'⟩

/-! Straight-line segments. -/

/-- The first byte of an instruction of a segment that runs is not STATICCALL. -/
theorem plain3_head (E : Env3) (op : Op) (hop : Plain3 op) (st : List Nat) (mem : Nat → Nat) (m : Nat)
    (s1 : State) (m1 : Nat) (hs : step1 E (.running ⟨st, mem⟩, m) op = (.running s1, m1)) :
    ((enc op).map UInt8.toNat).getD 0 0 ≠ 0xfa := by
  rcases hop with ⟨hp, hb⟩ | ⟨b, rfl, hb⟩
  · cases op
    case push w v =>
      obtain ⟨hw, _⟩ := hp
      simp only [enc, List.map_cons, List.getD_cons_zero, u8]
      rw [Nat.mod_eq_of_lt (by omega)]
      omega
    case dup k =>
      obtain ⟨h1, h2⟩ := hp
      simp only [enc, List.map_cons, List.getD_cons_zero, u8]
      rw [Nat.mod_eq_of_lt (by omega)]
      omega
    case swap k =>
      obtain ⟨h1, h2⟩ := hp
      simp only [enc, List.map_cons, List.getD_cons_zero, u8]
      rw [Nat.mod_eq_of_lt (by omega)]
      omega
    case ret => simp [evm1B] at hb
    case other b => simp [evm1B] at hb
    all_goals decide
  · intro h
    simp only [enc, List.map_cons, List.getD_cons_zero, u8] at h
    rw [Nat.mod_eq_of_lt hb] at h
    subst h
    have e : step1 E (.running ⟨st, mem⟩, m) (.other 0xfa) = (.failed, m) := rfl
    rw [e] at hs
    cases hs

theorem seg4_run (E : Env3) (P : List Op) (hP : ∀ op ∈ P, Plain3 op) :
    ∀ (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat) (m' : Nat)
      (buf : List Nat),
    CodeAt E.toEnv.code pc ((assemble P).map UInt8.toNat) →
    run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m') →
    runN4 E P.length ((.run ⟨pc, st, mem, rds⟩, m), buf) =
      ((.run ⟨pc + (assemble P).length, st', mem', rds⟩, m'), buf) := by
  induction P with
  | nil =>
    intro pc st mem rds m st' mem' m' buf _ h
    simp only [run1, List.foldl] at h
    cases h
    simp [runN4, assemble]
  | cons op P ih =>
    intro pc st mem rds m st' mem' m' buf hc h
    have hop := hP op (by simp)
    have hP' : ∀ o ∈ P, Plain3 o := fun o ho => hP o (by simp [ho])
    have e : run1 E (op :: P) (.running ⟨st, mem⟩, m) = run1 E P (step1 E (.running ⟨st, mem⟩, m) op) := rfl
    rw [e] at h
    cases hs : step1 E (.running ⟨st, mem⟩, m) op with
    | mk r1 m1 =>
      rw [hs] at h
      cases r1 with
      | failed =>
        have := run1_failed E P m1
        rw [h] at this; cases this
      | returned o =>
        have := run1_returned E P o m1
        rw [h] at this; cases this
      | running s1 =>
        have hasm : assemble (op :: P) = enc op ++ assemble P := rfl
        rw [hasm] at hc
        have hc1 : CodeAt E.toEnv.code pc ((enc op).map UInt8.toNat) := by
          intro i hi
          rw [hc i (by simp at hi ⊢; omega)]
          simp only [List.map_append]
          rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left hi]
        have hc2 : CodeAt E.toEnv.code (pc + (enc op).length) ((assemble P).map UInt8.toNat) := by
          intro i hi
          rw [Nat.add_assoc, hc _ (by simp at hi ⊢; omega)]
          simp only [List.map_append]
          rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp),
            List.length_map, Nat.add_sub_cancel_left]
        have h1 := seg3_step E op hop pc st mem rds m hc1 s1 m1 hs
        have hhead := codeAt_head _ _ _ hc1 (enc_pos op)
        have n1 : E.toEnv.code pc ≠ 0x3e := by
          intro hx
          have := step3_rdcopy E ⟨pc, st, mem, rds⟩ m hx
          rw [h1] at this
          cases this
        have n2 : E.toEnv.code pc ≠ 0xfa := by
          rw [hhead]
          exact plain3_head E op hop st mem m s1 m1 hs
        have n3 : E.toEnv.code pc ≠ 0x53 := by
          intro hx
          have := step3_mstore8 E ⟨pc, st, mem, rds⟩ m hx
          rw [h1] at this
          cases this
        show runN4 E (P.length) (step4 E ((.run ⟨pc, st, mem, rds⟩, m), buf)) = _
        rw [step4_plain E ⟨pc, st, mem, rds⟩ m buf n1 n2 n3, h1, hasm, List.length_append, ← Nat.add_assoc]
        exact ih hP' _ _ _ _ _ _ _ _ _ hc2 h

/-! Runs for any memory size. -/

/-- A run between two machine states, with the return data before and after. -/
def Run (E : Env3) (a : St) (ba : List Nat) (b : St) (bb : List Nat) : Prop :=
  ∀ m, ∃ m', Reach4 E ((.run a, m), ba) ((.run b, m'), bb)

/-- A run to the end of the frame. -/
def RunEnd (E : Env3) (a : St) (ba : List Nat) (r : Res) : Prop :=
  ∀ m, ∃ m' bb, Reach4 E ((.run a, m), ba) ((r, m'), bb)

theorem run_trans {E : Env3} {a b c : St} {ba bb bc : List Nat} (h1 : Run E a ba b bb) (h2 : Run E b bb c bc) :
    Run E a ba c bc := by
  intro m
  obtain ⟨m1, r1⟩ := h1 m
  obtain ⟨m2, r2⟩ := h2 m1
  exact ⟨m2, reach4_trans r1 r2⟩

theorem run_end {E : Env3} {a b : St} {ba bb : List Nat} {r : Res} (h1 : Run E a ba b bb) (h2 : RunEnd E b bb r) :
    RunEnd E a ba r := by
  intro m
  obtain ⟨m1, r1⟩ := h1 m
  obtain ⟨m2, bc, r2⟩ := h2 m1
  exact ⟨m2, bc, reach4_trans r1 r2⟩

/-- A run of Evm3 to the end of the frame. -/
theorem end_of_reach3 (E : Env3) (a : St) (buf : List Nat) (r : Res) (hr : r ≠ .fail)
    (h : ∀ m, ∃ m', Reach3 E (.run a, m) (r, m')) : RunEnd E a buf r := by
  intro m
  obtain ⟨m', h3⟩ := h m
  obtain ⟨buf', h4⟩ := reach4_of_reach3 E _ _ buf h3 hr
  exact ⟨m', buf', h4⟩

/-- A step of Evm3 that is neither a call nor a copy of the return data. -/
theorem run_step3 (E : Env3) (a b : St) (buf : List Nat) (h3 : E.toEnv.code a.pc ≠ 0x53)
    (h1 : E.toEnv.code a.pc ≠ 0x3e)
    (h2 : E.toEnv.code a.pc ≠ 0xfa) (h : ∀ m, step3 E (.run a, m) = (.run b, m)) : Run E a buf b buf := by
  intro m
  exact ⟨m, reach4_step (by rw [step4_plain E a m buf h1 h2 h3, h m])⟩

/-- A segment of a region of the code. -/
theorem run_seg (E : Env3) (base : Nat) (L : List Nat) (hL : CodeAt E.toEnv.code base L) (off : Nat) (P : List Op)
    (n : Nat) (hk : sliceOK L off ((assemble P).map UInt8.toNat) = true ∧ seg3OK P = true ∧ (assemble P).length = n)
    (pc pc' : Nat) (hpc : base + off = pc) (hpc' : pc + n = pc')
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (st' : List Nat) (mem' : Nat → Nat)
    (h : ∀ m, ∃ m', run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')) :
    Run E ⟨pc, st, mem, rds⟩ buf ⟨pc', st', mem', rds⟩ buf := by
  intro m
  obtain ⟨m', hr⟩ := h m
  subst hpc hpc'
  have := seg4_run E P (seg3OK_sound _ hk.2.1) (base + off) st mem rds m st' mem' m' buf
    (codeAt_of_slice _ base L hL off _ hk.1) hr
  rw [hk.2.2] at this
  exact ⟨m', P.length, this⟩

/-- One byte of a region of the code. -/
theorem byteAt (E : Env3) (base : Nat) (L : List Nat) (hL : CodeAt E.toEnv.code base L) (off b pc : Nat)
    (h : L.getD off 0 = b ∧ off < L.length) (hpc : base + off = pc) : E.toEnv.code pc = b := by
  subst hpc
  rw [hL off h.2, h.1]

theorem run_jumpdest (E : Env3) (pc pc' : Nat) (hpc : pc + 1 = pc') (st : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (h : E.toEnv.code pc = 0x5b) : Run E ⟨pc, st, mem, rds⟩ buf ⟨pc', st, mem, rds⟩ buf := by
  subst hpc
  exact run_step3 E _ _ buf (by show E.toEnv.code pc ≠ _; rw [h]; decide) (by show E.toEnv.code pc ≠ _; rw [h]; decide) (by show E.toEnv.code pc ≠ _; rw [h]; decide)
    (fun m => st3_jumpdest E pc st mem rds m h)

theorem run_jump (E : Env3) (pc d : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : E.toEnv.code pc = 0x56) (hd : E.toEnv.jd d = true) :
    Run E ⟨pc, d :: st, mem, rds⟩ buf ⟨d, st, mem, rds⟩ buf :=
  run_step3 E _ _ buf (by show E.toEnv.code pc ≠ _; rw [h]; decide) (by show E.toEnv.code pc ≠ _; rw [h]; decide) (by show E.toEnv.code pc ≠ _; rw [h]; decide)
    (fun m => st3_jump E pc d st mem rds m h hd)

theorem run_jumpi_no (E : Env3) (pc pc' : Nat) (hpc : pc + 1 = pc') (d c : Nat) (st : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : E.toEnv.code pc = 0x57) (hc : c = 0) :
    Run E ⟨pc, d :: c :: st, mem, rds⟩ buf ⟨pc', st, mem, rds⟩ buf := by
  subst hpc hc
  exact run_step3 E _ _ buf (by show E.toEnv.code pc ≠ _; rw [h]; decide) (by show E.toEnv.code pc ≠ _; rw [h]; decide) (by show E.toEnv.code pc ≠ _; rw [h]; decide)
    (fun m => st3_jumpi_no E pc d st mem rds m h)

theorem run_jumpi_yes (E : Env3) (pc d c : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : E.toEnv.code pc = 0x57) (hc : c ≠ 0) (hd : E.toEnv.jd d = true) :
    Run E ⟨pc, d :: c :: st, mem, rds⟩ buf ⟨d, st, mem, rds⟩ buf :=
  run_step3 E _ _ buf (by show E.toEnv.code pc ≠ _; rw [h]; decide) (by show E.toEnv.code pc ≠ _; rw [h]; decide) (by show E.toEnv.code pc ≠ _; rw [h]; decide)
    (fun m => st3_jumpi_yes E pc d c st mem rds m h hc hd)

theorem run_rdsize (E : Env3) (pc pc' : Nat) (hpc : pc + 1 = pc') (st : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (h : E.toEnv.code pc = 0x3d) : Run E ⟨pc, st, mem, rds⟩ buf ⟨pc', rds :: st, mem, rds⟩ buf := by
  subst hpc
  refine run_step3 E _ _ buf (by show E.toEnv.code pc ≠ _; rw [h]; decide) (by show E.toEnv.code pc ≠ _; rw [h]; decide)
    (by show E.toEnv.code pc ≠ _; rw [h]; decide) (fun m => ?_)
  simp only [step3, ext, h]
  rw [st_rdsize E.toEnv pc st mem rds h]
  rfl

/-- A STATICCALL that succeeds: its output becomes the return data. -/
theorem run_call (E : Env3) (pc pc' : Nat) (hpc : pc + 1 = pc') (g a ao an ro rn : Nat) (st : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (h : E.toEnv.code pc = 0xfa) (out : List Nat)
    (hc : E.toEnv.call a (readMem mem ao an) = some out) :
    Run E ⟨pc, g :: a :: ao :: an :: ro :: rn :: st, mem, rds⟩ buf
      ⟨pc', 1 :: st, writeMem mem ro (out.take rn), out.length⟩ out := by
  subst hpc
  intro m
  refine ⟨grow (grow m ao an) ro rn, reach4_step ?_⟩
  have e3 : step3 E (.run ⟨pc, g :: a :: ao :: an :: ro :: rn :: st, mem, rds⟩, m) =
      (.run ⟨pc + 1, 1 :: st, writeMem mem ro (out.take rn), out.length⟩, grow (grow m ao an) ro rn) := by
    simp only [step3, ext, h]
    rw [st_call E.toEnv pc g a ao an ro rn st mem rds h out hc]
    rfl
  have e : step4 E ((.run ⟨pc, g :: a :: ao :: an :: ro :: rn :: st, mem, rds⟩, m), buf) =
      (step3 E (.run ⟨pc, g :: a :: ao :: an :: ro :: rn :: st, mem, rds⟩, m),
        rdNext E.toEnv ⟨pc, g :: a :: ao :: an :: ro :: rn :: st, mem, rds⟩ buf) := by
    simp only [step4]
    rw [if_neg (by rw [h]; decide), if_neg (by rw [h]; decide)]
  rw [e, e3]
  simp only [rdNext, h, if_true, hc, Option.getD_some]

/-- RETURNDATACOPY inside the return data. -/
theorem run_rdcopy (E : Env3) (pc pc' : Nat) (hpc : pc + 1 = pc') (d off n : Nat) (st : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (h : E.toEnv.code pc = 0x3e) (hn : off + n ≤ buf.length) :
    Run E ⟨pc, d :: off :: n :: st, mem, rds⟩ buf ⟨pc', st, writeMem mem d ((buf.drop off).take n), rds⟩ buf := by
  subst hpc
  intro m
  refine ⟨grow m d n, reach4_step ?_⟩
  simp only [step4, h, if_true, if_pos hn]

/-- MSTORE8: the low byte of the word, at one address. -/
theorem run_mstore8 (E : Env3) (pc pc' : Nat) (hpc : pc + 1 = pc') (a v : Nat) (st : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : E.toEnv.code pc = 0x53) :
    Run E ⟨pc, a :: v :: st, mem, rds⟩ buf ⟨pc', st, writeMem mem a [v % 256], rds⟩ buf := by
  subst hpc
  intro m
  refine ⟨grow m a 1, reach4_step ?_⟩
  simp only [step4]
  rw [if_neg (by rw [h]; decide), if_pos h]

/-- A PUSH32 whose operand is written at deployment. -/
theorem run_imm (E : Env3) (pc pc' : Nat) (hpc : pc + 33 = pc') (X : Nat) (hX : X < 2^256) (st : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hc : CodeAt E.toEnv.code pc ((assemble [Op.push 32 X]).map UInt8.toNat)) :
    Run E ⟨pc, st, mem, rds⟩ buf ⟨pc', X :: st, mem, rds⟩ buf := by
  subst hpc
  intro m
  have hP : ∀ op ∈ [Op.push 32 X], Plain3 op := by
    intro op ho
    simp only [List.mem_singleton] at ho
    subst ho
    exact Or.inl ⟨⟨Nat.le_refl _, hX⟩, rfl⟩
  have hr : run1 E [Op.push 32 X] (.running ⟨st, mem⟩, m) = (.running ⟨X :: st, mem⟩, m) := rfl
  have := seg4_run E [Op.push 32 X] hP pc st mem rds m (X :: st) mem m buf hc hr
  have hl : (assemble [Op.push 32 X]).length = 33 := by simp [assemble, enc, be_length]
  rw [hl] at this
  exact ⟨m, _, this⟩

theorem end_return (E : Env3) (pc a n : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : E.toEnv.code pc = 0xf3) : RunEnd E ⟨pc, a :: n :: st, mem, rds⟩ buf (.ret (readMem mem a n)) := by
  intro m
  refine ⟨grow m a n, buf, reach4_step ?_⟩
  rw [step4_plain E _ m buf (by show E.toEnv.code pc ≠ _; rw [h]; decide) (by show E.toEnv.code pc ≠ _; rw [h]; decide)
    (by show E.toEnv.code pc ≠ _; rw [h]; decide)]
  rw [st3_return E pc a n st mem rds m h]

theorem st3_revert (E : Env3) (pc a n : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (h : E.toEnv.code pc = 0xfd) :
    step3 E (.run ⟨pc, a :: n :: st, mem, rds⟩, m) = (.rev (readMem mem a n), grow m a n) := by
  simp only [step3, ext, h]
  rw [st_revert E.toEnv pc a n st mem rds h]
  rfl

theorem end_revert (E : Env3) (pc a n : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : E.toEnv.code pc = 0xfd) : RunEnd E ⟨pc, a :: n :: st, mem, rds⟩ buf (.rev (readMem mem a n)) := by
  intro m
  refine ⟨grow m a n, buf, reach4_step ?_⟩
  rw [step4_plain E _ m buf (by show E.toEnv.code pc ≠ _; rw [h]; decide) (by show E.toEnv.code pc ≠ _; rw [h]; decide)
    (by show E.toEnv.code pc ≠ _; rw [h]; decide)]
  rw [st3_revert E pc a n st mem rds m h]

/-! A run has one end: a state that is not running does not move. -/

/-- The frame has stopped: it returned, reverted or failed. -/
def Halted : Res → Prop
  | .run _ => False
  | _ => True

theorem runN4_halted (E : Env3) (n : Nat) (r : Res) (m : Nat) (buf : List Nat) (h : Halted r) :
    runN4 E n ((r, m), buf) = ((r, m), buf) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [runN4]
    have e : step4 E ((r, m), buf) = ((r, m), buf) := by
      cases r with
      | run s => exact absurd h (by simp [Halted])
      | _ => rfl
    rw [e, ih]

/-- Two ends of the same run are equal. -/
theorem reach4_end_unique (E : Env3) (a : (Res × Nat) × List Nat) (r1 r2 : Res) (m1 m2 : Nat) (b1 b2 : List Nat)
    (h1 : Reach4 E a ((r1, m1), b1)) (h2 : Reach4 E a ((r2, m2), b2)) (e1 : Halted r1) (e2 : Halted r2) :
    r1 = r2 := by
  obtain ⟨n1, f1⟩ := h1
  obtain ⟨n2, f2⟩ := h2
  have g1 : runN4 E (n1 + n2) a = ((r1, m1), b1) := by rw [runN4_add, f1, runN4_halted E n2 r1 m1 b1 e1]
  have g2 : runN4 E (n1 + n2) a = ((r2, m2), b2) := by
    rw [Nat.add_comm, runN4_add, f2, runN4_halted E n1 r2 m2 b2 e2]
  have := g1.symm.trans g2
  exact congrArg (fun x => x.1.1) this

end MLDSA.KS.Evm4
