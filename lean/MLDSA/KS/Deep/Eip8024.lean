/- SPDX-License-Identifier: MIT
   EIP-8024 (DUPN, SWAPN, EXCHANGE) in the pc-based model.

   The three instructions are cases of `Evm3.ext` (opcodes 0xe6, 0xe7, 0xe8), following
   ethereum/EIPs EIPS/eip-8024.md at commit ab15ef231550cb202792fa99e16e821ba10fbc7b (status Last
   Call): one immediate byte x = code[pc + 1], `decode_single` and `decode_pair` as in the EIP, the
   immediates 91..127 (DUPN, SWAPN) and 82..127 (EXCHANGE) halt, a stack too short halts, pc + 2
   after the instruction. Every other opcode runs as before (`ext` only gained three cases after
   all the earlier ones; `ext_fail` and `lift3` still hold). Not modelled, as for the other
   instructions: gas and the limit of 1024 stack items.

   This file:
   - the test vectors of the EIP (decoding and execution) as theorems;
   - `st3_dupn`, `st3_swapn`, `st3_exchange`: one step of Evm3;
   - `DOp`, straight-line code with the three instructions, its pure semantics `runP` and
     `segP_run`: a straight-line segment runs in Evm3 as in `runP`. -/
import MLDSA.KS.Evm4

namespace MLDSA.KS.Deep
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

/-! Test vectors of the EIP: assembly and disassembly. -/

theorem eip_decode :
    decodeSingle 0x80 = 17 ∧ decodeSingle 0xdb = 108 ∧ decodePair 0x9d = (2, 3) ∧ decodePair 0x2f = (1, 19) ∧
    decodePair 0x50 = (14, 16) ∧ decodePair 0x51 = (14, 15) ∧ ¬ pairOK 0x52 ∧ ¬ singleOK 0x5b ∧
    ¬ singleOK 0x60 ∧ ¬ singleOK 0x61 ∧ ¬ singleOK 0x5f ∧ singleOK 0x80 ∧ singleOK 0xdb ∧ pairOK 0x9d := by
  decide

/-- `decode_single` covers 17..235 on the accepted immediates. -/
theorem decodeSingle_range : ∀ x, x < 256 → singleOK x → 17 ≤ decodeSingle x ∧ decodeSingle x ≤ 235 := by
  decide +kernel

/-- `decode_pair` gives 1 ≤ n < m ≤ 30 − n on the accepted immediates. -/
theorem decodePair_range : ∀ x, x < 256 → pairOK x →
    1 ≤ (decodePair x).1 ∧ (decodePair x).1 < (decodePair x).2 ∧ (decodePair x).1 + (decodePair x).2 ≤ 30 := by
  decide +kernel

/-! Test vectors of the EIP: execution. The frame runs the code given as bytes from pc 0 on an
    empty stack; a JUMPDEST byte is a valid destination. -/

def envOf (code : List Nat) : Env3 :=
  ⟨⟨fun p => code.getD p 0, fun d => code.getD d 0 == 0x5b, fun _ => 0, 0, fun _ _ => none⟩, 0, 0, 0,
    fun _ => 0, fun _ => 0, fun _ _ => 0⟩

def hexL (s : String) : List Nat :=
  let d (c : Char) : Nat := if c.isDigit then c.toNat - 48 else c.toNat - 87
  let rec go : List Char → List Nat
    | a :: b :: r => (16 * d a + d b) :: go r
    | _ => []
  go s.toList

/-- The stack after n steps, or none when the run failed. -/
def stackAfter (code : String) (n : Nat) : Option (List Nat) :=
  match runN3 (envOf (hexL code)) n (.run ⟨0, [], fun _ => 0, 0⟩, 0) with
  | (.run s, _) => some s.stack
  | _ => none

def failsAt (code : String) (n : Nat) : Bool :=
  match runN3 (envOf (hexL code)) n (.run ⟨0, [], fun _ => 0, 0⟩, 0) with
  | (.fail, _) => true
  | _ => false

set_option maxRecDepth 10000 in
theorem eip_exec :
    stackAfter "60016000808080808080808080808080808080e680" 18 = some (1 :: List.replicate 16 0 ++ [1]) ∧
    stackAfter "600160008080808080808080808080808080806002e780" 19 = some (1 :: List.replicate 16 0 ++ [2]) ∧
    stackAfter "600260008080808080600160008080808080808080e8" 18 =
      some (List.replicate 9 0 ++ [2] ++ List.replicate 6 0 ++ [1]) ∧
    stackAfter "600060016002e88e" 4 = some [2, 0, 1] ∧
    stackAfter "600080808080808080808080808080808080808080808080808080808060016002e88f" 31 =
      some (2 :: List.replicate 28 0 ++ [1]) ∧
    failsAt "e75b" 1 = true ∧
    stackAfter "600456e65b" 3 = some [] ∧
    stackAfter "60008080e88e15" 5 = some [1, 0, 0] ∧
    failsAt "e852" 1 = true ∧
    failsAt "6000808080808080808080808080808080e680" 17 = true := by
  decide +kernel

/-! One step. -/

theorem step3_of_ext (E : Env3) (s : St) (m : Nat) (r : Res × Nat) (h : ext E s m (E.toEnv.code s.pc) = some r) :
    step3 E (.run s, m) = r := by
  show (match ext E s m (E.toEnv.code s.pc) with
    | some r => r
    | none => _) = _
  rw [h]

theorem st3_dupn (E : Env3) (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (h : E.toEnv.code pc = 0xe6) (hok : singleOK (E.toEnv.code (pc + 1)))
    (hn : decodeSingle (E.toEnv.code (pc + 1)) ≤ st.length) :
    step3 E (.run ⟨pc, st, mem, rds⟩, m) =
      (.run ⟨pc + 2, st.getD (decodeSingle (E.toEnv.code (pc + 1)) - 1) 0 :: st, mem, rds⟩, m) := by
  apply step3_of_ext
  show ext E ⟨pc, st, mem, rds⟩ m (E.toEnv.code pc) = _
  rw [h]
  show some (if singleOK (E.toEnv.code (pc + 1)) ∧ decodeSingle (E.toEnv.code (pc + 1)) ≤ st.length then _ else _, m) = _
  rw [if_pos ⟨hok, hn⟩]

theorem st3_swapn (E : Env3) (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (h : E.toEnv.code pc = 0xe7) (hok : singleOK (E.toEnv.code (pc + 1)))
    (hn : decodeSingle (E.toEnv.code (pc + 1)) + 1 ≤ st.length) :
    step3 E (.run ⟨pc, st, mem, rds⟩, m) =
      (.run ⟨pc + 2, swapAt st 0 (decodeSingle (E.toEnv.code (pc + 1))), mem, rds⟩, m) := by
  apply step3_of_ext
  show ext E ⟨pc, st, mem, rds⟩ m (E.toEnv.code pc) = _
  rw [h]
  show some (if singleOK (E.toEnv.code (pc + 1)) ∧ decodeSingle (E.toEnv.code (pc + 1)) + 1 ≤ st.length
    then _ else _, m) = _
  rw [if_pos ⟨hok, hn⟩]

theorem st3_exchange (E : Env3) (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (h : E.toEnv.code pc = 0xe8) (hok : pairOK (E.toEnv.code (pc + 1)))
    (hn : (decodePair (E.toEnv.code (pc + 1))).2 + 1 ≤ st.length) :
    step3 E (.run ⟨pc, st, mem, rds⟩, m) =
      (.run ⟨pc + 2, swapAt st (decodePair (E.toEnv.code (pc + 1))).1 (decodePair (E.toEnv.code (pc + 1))).2,
        mem, rds⟩, m) := by
  apply step3_of_ext
  show ext E ⟨pc, st, mem, rds⟩ m (E.toEnv.code pc) = _
  rw [h]
  show some (if pairOK (E.toEnv.code (pc + 1)) ∧ (decodePair (E.toEnv.code (pc + 1))).2 + 1 ≤ st.length
    then _ else _, m) = _
  rw [if_pos ⟨hok, hn⟩]

/-- The three instructions halt on a forbidden immediate. -/
theorem st3_8024_bad (E : Env3) (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (h : (E.toEnv.code pc = 0xe6 ∨ E.toEnv.code pc = 0xe7) ∧ ¬ singleOK (E.toEnv.code (pc + 1)) ∨
      E.toEnv.code pc = 0xe8 ∧ ¬ pairOK (E.toEnv.code (pc + 1))) :
    (step3 E (.run ⟨pc, st, mem, rds⟩, m)).1 = .fail := by
  rcases h with ⟨h | h, hx⟩ | ⟨h, hx⟩
  · rw [step3_of_ext E ⟨pc, st, mem, rds⟩ m (.fail, m) (by
      show ext E ⟨pc, st, mem, rds⟩ m (E.toEnv.code pc) = _
      rw [h]
      show some (if singleOK (E.toEnv.code (pc + 1)) ∧ _ then _ else _, m) = _
      rw [if_neg (fun hh => hx hh.1)])]
  · rw [step3_of_ext E ⟨pc, st, mem, rds⟩ m (.fail, m) (by
      show ext E ⟨pc, st, mem, rds⟩ m (E.toEnv.code pc) = _
      rw [h]
      show some (if singleOK (E.toEnv.code (pc + 1)) ∧ _ then _ else _, m) = _
      rw [if_neg (fun hh => hx hh.1)])]
  · rw [step3_of_ext E ⟨pc, st, mem, rds⟩ m (.fail, m) (by
      show ext E ⟨pc, st, mem, rds⟩ m (E.toEnv.code pc) = _
      rw [h]
      show some (if pairOK (E.toEnv.code (pc + 1)) ∧ _ then _ else _, m) = _
      rw [if_neg (fun hh => hx hh.1)])]

/-! Straight-line code with the three instructions. The immediate is the byte x of the code. -/

inductive DOp where
  | op (o : Op)
  | dupn (x : Nat)
  | swapn (x : Nat)
  | exch (x : Nat)

def encD : DOp → List Nat
  | .op o => (enc o).map UInt8.toNat
  | .dupn x => [0xe6, x]
  | .swapn x => [0xe7, x]
  | .exch x => [0xe8, x]

def asmD (P : List DOp) : List Nat := P.flatMap encD

/-- One instruction on the straight-line model of `Evm.step`. The stack is read by position, so that
    a run on a stack with an unknown tail computes as long as it stays above the tail. -/
def stepP (cd : Nat → UInt8) : Result → DOp → Result
  | .running s, .op o => step cd (.running s) o
  | .running s, .dupn x =>
    if singleOK x then
      match s.stack[decodeSingle x - 1]? with
      | some v => .running ⟨v :: s.stack, s.mem⟩
      | none => .failed
    else .failed
  | .running s, .swapn x =>
    if singleOK x then
      match s.stack[decodeSingle x]? with
      | some _ => .running ⟨swapAt s.stack 0 (decodeSingle x), s.mem⟩
      | none => .failed
    else .failed
  | .running s, .exch x =>
    if pairOK x then
      match s.stack[(decodePair x).1]?, s.stack[(decodePair x).2]? with
      | some _, some _ => .running ⟨swapAt s.stack (decodePair x).1 (decodePair x).2, s.mem⟩
      | _, _ => .failed
    else .failed
  | r, _ => r

def runP (cd : Nat → UInt8) (P : List DOp) (r : Result) : Result := P.foldl (stepP cd) r

theorem runP_append (cd : Nat → UInt8) (a b : List DOp) (r : Result) :
    runP cd (a ++ b) r = runP cd b (runP cd a r) := List.foldl_append

theorem runP_failed (cd : Nat → UInt8) (P : List DOp) : runP cd P .failed = .failed := by
  induction P with
  | nil => rfl
  | cons _ _ ih => exact ih

theorem runP_returned (cd : Nat → UInt8) (P : List DOp) (o : List Nat) : runP cd P (.returned o) = .returned o := by
  induction P with
  | nil => rfl
  | cons _ _ ih => exact ih

/-- The instructions of `Evm.step` allowed in a segment. -/
def okD : DOp → Bool
  | .op o => Inv.plainB o && evm1B o
  | .dupn x => decide (x < 256)
  | .swapn x => decide (x < 256)
  | .exch x => decide (x < 256)

theorem lt_of_getElem? {α : Type} (l : List α) (i : Nat) (v : α) (h : l[i]? = some v) : i < l.length := by
  rcases Nat.lt_or_ge i l.length with h1 | h1
  · exact h1
  · rw [List.getElem?_eq_none h1] at h; cases h

theorem encD_pos (d : DOp) : 0 < (encD d).length := by
  cases d with
  | op o => simpa [encD] using enc_pos o
  | _ => simp [encD]

theorem segP_step (E : Env3) (d : DOp) (hd : okD d = true) (pc : Nat) (st : List Nat) (mem : Nat → Nat)
    (rds m : Nat) (hc : CodeAt E.toEnv.code pc (encD d)) (s' : State)
    (h : stepP E.toEnv.cd (.running ⟨st, mem⟩) d = .running s') :
    ∃ m', step3 E (.run ⟨pc, st, mem, rds⟩, m) = (.run ⟨pc + (encD d).length, s'.stack, s'.mem, rds⟩, m') := by
  cases d with
  | op o =>
    simp only [okD, Bool.and_eq_true] at hd
    have hp := Inv.plain_of o hd.1
    have hs : step1 E (.running ⟨st, mem⟩, m) o = (.running s', msOp o st m) := by
      have e : step1 E (.running ⟨st, mem⟩, m) o = (step E.toEnv.cd (.running ⟨st, mem⟩) o, msOp o st m) := by
        cases o <;> first | rfl | (simp [evm1B] at hd; done)
      rw [e]; exact congrArg (·, msOp o st m) h
    have hl : (encD (.op o)).length = (enc o).length := by simp [encD]
    rw [hl]
    exact ⟨_, seg3_step E o (Or.inl ⟨hp, hd.2⟩) pc st mem rds m hc s' _ hs⟩
  | dupn x =>
    have h0 : E.toEnv.code pc = 0xe6 := hc 0 (by simp [encD])
    have h1 : E.toEnv.code (pc + 1) = x := hc 1 (by simp [encD])
    simp only [stepP] at h
    split at h
    · rename_i hok
      split at h
      · rename_i v hv
        cases h
        have hl := lt_of_getElem? st _ v hv
        refine ⟨m, ?_⟩
        rw [st3_dupn E pc st mem rds m h0 (by rw [h1]; exact hok) (by rw [h1]; omega), h1,
          List.getD_eq_getElem?_getD, hv]
        rfl
      · cases h
    · cases h
  | swapn x =>
    have h0 : E.toEnv.code pc = 0xe7 := hc 0 (by simp [encD])
    have h1 : E.toEnv.code (pc + 1) = x := hc 1 (by simp [encD])
    simp only [stepP] at h
    split at h
    · rename_i hok
      split at h
      · rename_i v hv
        cases h
        have hl := lt_of_getElem? st _ v hv
        refine ⟨m, ?_⟩
        rw [st3_swapn E pc st mem rds m h0 (by rw [h1]; exact hok) (by rw [h1]; omega), h1]
        rfl
      · cases h
    · cases h
  | exch x =>
    have h0 : E.toEnv.code pc = 0xe8 := hc 0 (by simp [encD])
    have h1 : E.toEnv.code (pc + 1) = x := hc 1 (by simp [encD])
    simp only [stepP] at h
    split at h
    · rename_i hok
      split at h
      · rename_i u v hu hv
        cases h
        have hl := lt_of_getElem? st _ v hv
        refine ⟨m, ?_⟩
        rw [st3_exchange E pc st mem rds m h0 (by rw [h1]; exact hok) (by rw [h1]; omega), h1]
        rfl
      · cases h
    · cases h

/-- A straight-line segment with the three instructions runs in Evm3 as in `runP`, for some memory size. -/
theorem segP_run (E : Env3) (P : List DOp) (hP : P.all okD = true) :
    ∀ (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat),
    CodeAt E.toEnv.code pc (asmD P) →
    runP E.toEnv.cd P (.running ⟨st, mem⟩) = .running ⟨st', mem'⟩ →
    ∃ m', runN3 E P.length (.run ⟨pc, st, mem, rds⟩, m) = (.run ⟨pc + (asmD P).length, st', mem', rds⟩, m') := by
  induction P with
  | nil =>
    intro pc st mem rds m st' mem' _ h
    simp only [runP, List.foldl] at h
    cases h
    exact ⟨m, by simp [runN3, asmD]⟩
  | cons d P ih =>
    intro pc st mem rds m st' mem' hc h
    simp only [List.all_cons, Bool.and_eq_true] at hP
    have e : runP E.toEnv.cd (d :: P) (.running ⟨st, mem⟩) = runP E.toEnv.cd P (stepP E.toEnv.cd (.running ⟨st, mem⟩) d) :=
      rfl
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
      obtain ⟨m2, h2⟩ := ih hP.2 _ s1.stack s1.mem rds m1 st' mem' hc2 h
      refine ⟨m2, ?_⟩
      show runN3 E P.length (step3 E (.run ⟨pc, st, mem, rds⟩, m)) = _
      rw [h1, hasm, List.length_append, ← Nat.add_assoc]
      exact h2

theorem reach3_segP (E : Env3) (P : List DOp) (hP : P.all okD = true) (pc : Nat) (st : List Nat)
    (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat)
    (hc : CodeAt E.toEnv.code pc (asmD P))
    (h : runP E.toEnv.cd P (.running ⟨st, mem⟩) = .running ⟨st', mem'⟩) :
    ∃ m', Reach3 E (.run ⟨pc, st, mem, rds⟩, m) (.run ⟨pc + (asmD P).length, st', mem', rds⟩, m') := by
  obtain ⟨m', h⟩ := segP_run E P hP pc st mem rds m st' mem' hc h
  exact ⟨m', P.length, h⟩

end MLDSA.KS.Deep
