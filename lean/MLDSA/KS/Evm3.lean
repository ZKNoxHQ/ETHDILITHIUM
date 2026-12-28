/- SPDX-License-Identifier: MIT
   The pc-based model with the size of memory, for the entry of the forward
   kernel: MSIZE, CALLDATASIZE, ADDRESS, EQ, LT, GT, NOT, BYTE, DIV and
   CALLDATACOPY on top of Evm2.

   A state is a state of Evm2 and the memory size in bytes. `step3` runs
   the new instructions and otherwise `step2`, with the memory size updated
   by the instructions that touch memory. `lift3`: a run of Evm2 that does
   not fail is a run of this model, so the proofs made in Evm2 carry over.
   `seg3_run`: a straight-line segment with MSIZE and CALLDATASIZE runs as
   `run1`, the straight-line model with the memory size.

   The calldata is `E.toEnv.cd`; the statements that read past its end
   assume that it is zero from `E.cdsize` on. -/
import MLDSA.KS.Q.GlueBase

namespace MLDSA.KS.Evm3
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Q

/-- A call frame: the environment of Evm2, the calldata size and the executing address. -/
structure Env3 where
  toEnv : Env
  cdsize : Nat
  self : Nat
  /-- CALLVALUE. -/
  callvalue : Nat := 0
  /-- SLOAD of the executing account. -/
  sload : Nat → Nat := fun _ => 0
  /-- EXTCODEHASH of an address. -/
  codehash : Nat → Nat := fun _ => 0
  /-- The code bytes of an address, for EXTCODECOPY. -/
  extcode : Nat → Nat → Nat := fun _ _ => 0

/-- A word as a signed number. -/
def sint (x : Nat) : Int := if x < 2^255 then (x : Int) else (x : Int) - 2^256

/-- SLT. -/
def wslt (a b : Nat) : Nat := if sint a < sint b then 1 else 0

def ceil32 (n : Nat) : Nat := (n + 31) / 32 * 32

/-- Memory size after an access to n bytes at a. -/
def grow (m a n : Nat) : Nat := if n = 0 then m else max m (ceil32 (a + n))

/-- Memory size after the instruction of opcode o of Evm2. -/
def msizeAfter (o : Nat) (stack : List Nat) (m : Nat) : Nat :=
  if o = 0x51 ∨ o = 0x52 then
    match stack with
    | a :: _ => grow m a 32
    | _ => m
  else if o = 0x5e then
    match stack with
    | d :: s :: n :: _ => grow (grow m d n) s n
    | _ => m
  else if o = 0xfa then
    match stack with
    | _ :: _ :: ao :: an :: ro :: rn :: _ => grow (grow m ao an) ro rn
    | _ => m
  else if o = 0xf3 ∨ o = 0xfd then
    match stack with
    | a :: n :: _ => grow m a n
    | _ => m
  else m

/-! EIP-8024 (DUPN 0xe6, SWAPN 0xe7, EXCHANGE 0xe8), as specified in ethereum/EIPs, EIPS/eip-8024.md
    at commit ab15ef231550cb202792fa99e16e821ba10fbc7b (status Last Call). Each instruction has a
    one-byte immediate x = code[pc + 1] and advances pc by 2. Stack positions are counted from the top,
    0 being the top. -/

/-- `decode_single` of EIP-8024: n with 17 ≤ n ≤ 235. -/
def decodeSingle (x : Nat) : Nat := (x + 145) % 256

/-- `decode_pair` of EIP-8024: (n, m) with 1 ≤ n ≤ 14 and n < m ≤ 30 − n. -/
def decodePair (x : Nat) : Nat × Nat :=
  if (x ^^^ 143) / 16 < (x ^^^ 143) % 16 then ((x ^^^ 143) / 16 + 1, (x ^^^ 143) % 16 + 1)
  else ((x ^^^ 143) % 16 + 1, 29 - (x ^^^ 143) / 16)

/-- The immediates that DUPN and SWAPN accept (step 3: 90 < x < 128 halts). -/
def singleOK (x : Nat) : Prop := x ≤ 90 ∨ (128 ≤ x ∧ x < 256)

/-- The immediates that EXCHANGE accepts (step 3: 81 < x < 128 halts). -/
def pairOK (x : Nat) : Prop := x ≤ 81 ∨ (128 ≤ x ∧ x < 256)

instance (x : Nat) : Decidable (singleOK x) := by unfold singleOK; infer_instance
instance (x : Nat) : Decidable (pairOK x) := by unfold pairOK; infer_instance

/-- The stack with its items at positions i and j exchanged. -/
def swapAt (st : List Nat) (i j : Nat) : List Nat := (st.set i (st.getD j 0)).set j (st.getD i 0)

/-- The instructions that Evm2 does not have. -/
def ext (E : Env3) (s : St) (m : Nat) (o : Nat) : Option (Res × Nat) :=
  if o = 0x59 then some (.run ⟨s.pc + 1, m :: s.stack, s.mem, s.rds⟩, m)
  else if o = 0x36 then some (.run ⟨s.pc + 1, E.cdsize :: s.stack, s.mem, s.rds⟩, m)
  else if o = 0x30 then some (.run ⟨s.pc + 1, E.self :: s.stack, s.mem, s.rds⟩, m)
  else if o = 0x14 then
    match s.stack with
    | a :: b :: st => some (.run ⟨s.pc + 1, (if a = b then 1 else 0) :: st, s.mem, s.rds⟩, m)
    | _ => some (.fail, m)
  else if o = 0x10 then
    match s.stack with
    | a :: b :: st => some (.run ⟨s.pc + 1, (if a < b then 1 else 0) :: st, s.mem, s.rds⟩, m)
    | _ => some (.fail, m)
  else if o = 0x11 then
    match s.stack with
    | a :: b :: st => some (.run ⟨s.pc + 1, (if b < a then 1 else 0) :: st, s.mem, s.rds⟩, m)
    | _ => some (.fail, m)
  else if o = 0x19 then
    match s.stack with
    | a :: st => some (.run ⟨s.pc + 1, (2^256 - 1 - a) :: st, s.mem, s.rds⟩, m)
    | _ => some (.fail, m)
  else if o = 0x1a then
    match s.stack with
    | i :: x :: st => some (.run ⟨s.pc + 1, (if i < 32 then x / 256 ^ (31 - i) % 256 else 0) :: st, s.mem, s.rds⟩, m)
    | _ => some (.fail, m)
  else if o = 0x04 then
    match s.stack with
    | a :: b :: st => some (.run ⟨s.pc + 1, (if b = 0 then 0 else a / b) :: st, s.mem, s.rds⟩, m)
    | _ => some (.fail, m)
  else if o = 0x37 then
    match s.stack with
    | d :: off :: n :: st =>
      some (.run ⟨s.pc + 1, st, writeMem s.mem d ((List.range n).map fun i => (E.toEnv.cd (off + i)).toNat), s.rds⟩,
        grow m d n)
    | _ => some (.fail, m)
  else if o = 0x34 then some (.run ⟨s.pc + 1, E.callvalue :: s.stack, s.mem, s.rds⟩, m)
  else if o = 0x12 then
    match s.stack with
    | a :: b :: st => some (.run ⟨s.pc + 1, wslt a b :: st, s.mem, s.rds⟩, m)
    | _ => some (.fail, m)
  else if o = 0x3f then
    match s.stack with
    | a :: st => some (.run ⟨s.pc + 1, E.codehash a :: st, s.mem, s.rds⟩, m)
    | _ => some (.fail, m)
  else if o = 0x54 then
    match s.stack with
    | k :: st => some (.run ⟨s.pc + 1, E.sload k :: st, s.mem, s.rds⟩, m)
    | _ => some (.fail, m)
  else if o = 0x3c then
    match s.stack with
    | a :: d :: off :: n :: st =>
      some (.run ⟨s.pc + 1, st, writeMem s.mem d ((List.range n).map fun i => E.extcode a (off + i)), s.rds⟩,
        grow m d n)
    | _ => some (.fail, m)
  else if o = 0xe6 then
    some (if singleOK (E.toEnv.code (s.pc + 1)) ∧ decodeSingle (E.toEnv.code (s.pc + 1)) ≤ s.stack.length then
        .run ⟨s.pc + 2, s.stack.getD (decodeSingle (E.toEnv.code (s.pc + 1)) - 1) 0 :: s.stack, s.mem, s.rds⟩
      else .fail, m)
  else if o = 0xe7 then
    some (if singleOK (E.toEnv.code (s.pc + 1)) ∧ decodeSingle (E.toEnv.code (s.pc + 1)) + 1 ≤ s.stack.length then
        .run ⟨s.pc + 2, swapAt s.stack 0 (decodeSingle (E.toEnv.code (s.pc + 1))), s.mem, s.rds⟩
      else .fail, m)
  else if o = 0xe8 then
    some (if pairOK (E.toEnv.code (s.pc + 1)) ∧ (decodePair (E.toEnv.code (s.pc + 1))).2 + 1 ≤ s.stack.length then
        .run ⟨s.pc + 2, swapAt s.stack (decodePair (E.toEnv.code (s.pc + 1))).1
          (decodePair (E.toEnv.code (s.pc + 1))).2, s.mem, s.rds⟩
      else .fail, m)
  else none

def step3 (E : Env3) : Res × Nat → Res × Nat
  | (.run s, m) =>
    match ext E s m (E.toEnv.code s.pc) with
    | some r => r
    | none => (step2 E.toEnv (.run s), msizeAfter (E.toEnv.code s.pc) s.stack m)
  | r => r

def runN3 (E : Env3) : Nat → Res × Nat → Res × Nat
  | 0, r => r
  | n + 1, r => runN3 E n (step3 E r)

theorem runN3_add (E : Env3) (a b : Nat) (r : Res × Nat) : runN3 E (a + b) r = runN3 E b (runN3 E a r) := by
  induction a generalizing r with
  | zero => simp [runN3]
  | succ a ih => rw [Nat.add_right_comm, runN3, runN3, ih]

def Reach3 (E : Env3) (r r' : Res × Nat) : Prop := ∃ n, runN3 E n r = r'

theorem reach3_refl (E : Env3) (r : Res × Nat) : Reach3 E r r := ⟨0, rfl⟩

theorem reach3_trans {E : Env3} {r1 r2 r3 : Res × Nat} (h1 : Reach3 E r1 r2) (h2 : Reach3 E r2 r3) :
    Reach3 E r1 r3 := by
  obtain ⟨a, ha⟩ := h1; obtain ⟨b, hb⟩ := h2
  exact ⟨a + b, by rw [runN3_add, ha, hb]⟩

theorem reach3_step {E : Env3} {r r' : Res × Nat} (h : step3 E r = r') : Reach3 E r r' := ⟨1, h⟩

/-! Evm2 inside this model. -/

/-- An instruction of `ext` fails in Evm2. -/
theorem ext_fail (E : Env3) (s : St) (m : Nat) (r : Res × Nat) (h : ext E s m (E.toEnv.code s.pc) = some r) :
    step2 E.toEnv (.run s) = .fail := by
  have key (o : Nat) (ho : E.toEnv.code s.pc = o) (h1 : ¬(0x5f ≤ o ∧ o ≤ 0x7f)) (h2 : decodeByte o = .other o)
      (h3 : ctl E.toEnv s o = .fail) : step2 E.toEnv (.run s) = .fail := by
    simp only [step2, ho]
    rw [if_neg h1, h2]
    exact h3
  generalize ho : E.toEnv.code s.pc = o at h
  unfold ext at h
  by_cases h0 : o = 0x59
  · subst h0; exact key _ ho (by decide) rfl rfl
  by_cases h1 : o = 0x36
  · subst h1; exact key _ ho (by decide) rfl rfl
  by_cases h2 : o = 0x30
  · subst h2; exact key _ ho (by decide) rfl rfl
  by_cases h3 : o = 0x14
  · subst h3; exact key _ ho (by decide) rfl rfl
  by_cases h4 : o = 0x10
  · subst h4; exact key _ ho (by decide) rfl rfl
  by_cases h5 : o = 0x11
  · subst h5; exact key _ ho (by decide) rfl rfl
  by_cases h6 : o = 0x19
  · subst h6; exact key _ ho (by decide) rfl rfl
  by_cases h7 : o = 0x1a
  · subst h7; exact key _ ho (by decide) rfl rfl
  by_cases h8 : o = 0x04
  · subst h8; exact key _ ho (by decide) rfl rfl
  by_cases h9 : o = 0x37
  · subst h9; exact key _ ho (by decide) rfl rfl
  by_cases h10 : o = 0x34
  · subst h10; exact key _ ho (by decide) rfl rfl
  by_cases h11 : o = 0x12
  · subst h11; exact key _ ho (by decide) rfl rfl
  by_cases h12 : o = 0x3f
  · subst h12; exact key _ ho (by decide) rfl rfl
  by_cases h13 : o = 0x54
  · subst h13; exact key _ ho (by decide) rfl rfl
  by_cases h14 : o = 0x3c
  · subst h14; exact key _ ho (by decide) rfl rfl
  by_cases h15 : o = 0xe6
  · subst h15; exact key _ ho (by decide) rfl rfl
  by_cases h16 : o = 0xe7
  · subst h16; exact key _ ho (by decide) rfl rfl
  by_cases h17 : o = 0xe8
  · subst h17; exact key _ ho (by decide) rfl rfl
  rw [if_neg h0, if_neg h1, if_neg h2, if_neg h3, if_neg h4, if_neg h5, if_neg h6, if_neg h7, if_neg h8,
    if_neg h9, if_neg h10, if_neg h11, if_neg h12, if_neg h13, if_neg h14, if_neg h15, if_neg h16, if_neg h17] at h
  cases h

theorem runN_fail (E : Env) (n : Nat) : runN E n .fail = .fail := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

theorem runN3_ret (E : Env3) (n : Nat) (o : List Nat) (m : Nat) : runN3 E n (.ret o, m) = (.ret o, m) := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

theorem runN3_rev (E : Env3) (n : Nat) (o : List Nat) (m : Nat) : runN3 E n (.rev o, m) = (.rev o, m) := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

/-- A run of Evm2 that does not fail is a run of this model, for some final memory size. -/
theorem lift3 (E : Env3) : ∀ (n : Nat) (s : St) (m : Nat) (r : Res), runN E.toEnv n (.run s) = r → r ≠ .fail →
    ∃ m', runN3 E n (.run s, m) = (r, m') := by
  intro n
  induction n with
  | zero => intro s m r h _; exact ⟨m, by rw [← h]; rfl⟩
  | succ n ih =>
    intro s m r h hr
    have e2 : runN E.toEnv (n + 1) (.run s) = runN E.toEnv n (step2 E.toEnv (.run s)) := rfl
    rw [e2] at h
    cases hx : ext E s m (E.toEnv.code s.pc) with
    | some x =>
      rw [ext_fail E s m x hx, runN_fail] at h
      exact absurd h.symm hr
    | none =>
      have e3 : runN3 E (n + 1) (.run s, m) =
          runN3 E n (step2 E.toEnv (.run s), msizeAfter (E.toEnv.code s.pc) s.stack m) := by
        show runN3 E n (step3 E (.run s, m)) = _
        simp only [step3, hx]
      rw [e3]
      cases hs : step2 E.toEnv (.run s) with
      | run s1 => rw [hs] at h; exact ih s1 _ r h hr
      | ret o => rw [hs, runN_ret] at h; exact ⟨_, by rw [← h, runN3_ret]⟩
      | rev o => rw [hs, runN_rev] at h; exact ⟨_, by rw [← h, runN3_rev]⟩
      | fail => rw [hs, runN_fail] at h; exact absurd h.symm hr

theorem reach3_of_reach (E : Env3) (s : St) (m : Nat) (r : Res) (h : Reach E.toEnv (.run s) r) (hr : r ≠ .fail) :
    ∃ m', Reach3 E (.run s, m) (r, m') := by
  obtain ⟨n, hn⟩ := h
  obtain ⟨m', hm⟩ := lift3 E n s m r hn hr
  exact ⟨m', n, hm⟩

/-! Straight-line segments with MSIZE and CALLDATASIZE. -/

/-- Memory size after an instruction of the straight-line subset. -/
def msOp (op : Op) (stack : List Nat) (m : Nat) : Nat :=
  match op, stack with
  | .mload, a :: _ => grow m a 32
  | .mstore, a :: _ => grow m a 32
  | _, _ => m

/-- The instructions of a segment that `Evm.step` does not have, by opcode: MSIZE, CALLDATASIZE,
    ADDRESS, EQ, LT, GT, NOT, BYTE, DIV, CALLDATACOPY, MCOPY, ISZERO, GAS, CALLVALUE, SLT, EXTCODEHASH,
    SLOAD and EXTCODECOPY. -/
def ext1 (E : Env3) (b : Nat) (s : State) (m : Nat) : Option (State × Nat) :=
  if b = 0x59 then some (⟨m :: s.stack, s.mem⟩, m)
  else if b = 0x36 then some (⟨E.cdsize :: s.stack, s.mem⟩, m)
  else if b = 0x30 then some (⟨E.self :: s.stack, s.mem⟩, m)
  else if b = 0x14 then
    match s.stack with
    | a :: c :: st => some (⟨(if a = c then 1 else 0) :: st, s.mem⟩, m)
    | _ => none
  else if b = 0x10 then
    match s.stack with
    | a :: c :: st => some (⟨(if a < c then 1 else 0) :: st, s.mem⟩, m)
    | _ => none
  else if b = 0x11 then
    match s.stack with
    | a :: c :: st => some (⟨(if c < a then 1 else 0) :: st, s.mem⟩, m)
    | _ => none
  else if b = 0x19 then
    match s.stack with
    | a :: st => some (⟨(2^256 - 1 - a) :: st, s.mem⟩, m)
    | _ => none
  else if b = 0x1a then
    match s.stack with
    | i :: x :: st => some (⟨(if i < 32 then x / 256 ^ (31 - i) % 256 else 0) :: st, s.mem⟩, m)
    | _ => none
  else if b = 0x04 then
    match s.stack with
    | a :: c :: st => some (⟨(if c = 0 then 0 else a / c) :: st, s.mem⟩, m)
    | _ => none
  else if b = 0x37 then
    match s.stack with
    | d :: off :: n :: st =>
      some (⟨st, writeMem s.mem d ((List.range n).map fun i => (E.toEnv.cd (off + i)).toNat)⟩, grow m d n)
    | _ => none
  else if b = 0x5e then
    match s.stack with
    | d :: src :: n :: st => some (⟨st, writeMem s.mem d (readMem s.mem src n)⟩, grow (grow m d n) src n)
    | _ => none
  else if b = 0x15 then
    match s.stack with
    | a :: st => some (⟨(if a = 0 then 1 else 0) :: st, s.mem⟩, m)
    | _ => none
  else if b = 0x5a then some (⟨E.toEnv.gas :: s.stack, s.mem⟩, m)
  else if b = 0x34 then some (⟨E.callvalue :: s.stack, s.mem⟩, m)
  else if b = 0x12 then
    match s.stack with
    | a :: c :: st => some (⟨wslt a c :: st, s.mem⟩, m)
    | _ => none
  else if b = 0x3f then
    match s.stack with
    | a :: st => some (⟨E.codehash a :: st, s.mem⟩, m)
    | _ => none
  else if b = 0x54 then
    match s.stack with
    | k :: st => some (⟨E.sload k :: st, s.mem⟩, m)
    | _ => none
  else if b = 0x3c then
    match s.stack with
    | a :: d :: off :: n :: st =>
      some (⟨st, writeMem s.mem d ((List.range n).map fun i => E.extcode a (off + i))⟩, grow m d n)
    | _ => none
  else none

/-- One instruction of a segment: `.other b` is the instruction of opcode b of `ext1`. -/
def step1 (E : Env3) (r : Result × Nat) (op : Op) : Result × Nat :=
  match r with
  | (.running s, m) =>
    match op with
    | .other b =>
      match ext1 E b s m with
      | some (s', m') => (.running s', m')
      | none => (.failed, m)
    | .ret => (.failed, m)
    | op => (step E.toEnv.cd (.running s) op, msOp op s.stack m)
  | r => r

def run1 (E : Env3) (P : List Op) (r : Result × Nat) : Result × Nat := P.foldl (step1 E) r

theorem run1_append (E : Env3) (a b : List Op) (r : Result × Nat) :
    run1 E (a ++ b) r = run1 E b (run1 E a r) := List.foldl_append

theorem run1_failed (E : Env3) (P : List Op) (m : Nat) : (run1 E P (.failed, m)).1 = .failed := by
  induction P with
  | nil => rfl
  | cons op P ih => exact ih

theorem run1_returned (E : Env3) (P : List Op) (o : List Nat) (m : Nat) :
    (run1 E P (.returned o, m)).1 = .returned o := by
  induction P with
  | nil => rfl
  | cons op P ih => exact ih

/-- Instructions allowed in a segment. -/
def Plain3 (op : Op) : Prop := (Plain op ∧ evm1B op = true) ∨ ∃ b, op = .other b ∧ b < 256

theorem msize_evm1 (op : Op) (hp : Plain op) (hb : evm1B op = true) (o : Nat)
    (ho : ((enc op).map UInt8.toNat).getD 0 0 = o) (stack : List Nat) (m : Nat) :
    msizeAfter o stack m = msOp op stack m := by
  cases op
  case push w v =>
    obtain ⟨hw, _⟩ := hp
    simp only [enc, List.map_cons, List.getD_cons_zero, u8] at ho
    rw [Nat.mod_eq_of_lt (by omega)] at ho
    unfold msizeAfter msOp
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  case dup k =>
    obtain ⟨h1, h2⟩ := hp
    simp only [enc, List.map_cons, List.getD_cons_zero, u8] at ho
    rw [Nat.mod_eq_of_lt (by omega)] at ho
    unfold msizeAfter msOp
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  case swap k =>
    obtain ⟨h1, h2⟩ := hp
    simp only [enc, List.map_cons, List.getD_cons_zero, u8] at ho
    rw [Nat.mod_eq_of_lt (by omega)] at ho
    unfold msizeAfter msOp
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  case ret => simp [evm1B] at hb
  case other b => simp [evm1B] at hb
  case mload =>
    subst ho
    cases stack <;> rfl
  case mstore =>
    subst ho
    cases stack <;> rfl
  all_goals
    subst ho
    rfl

theorem ext_evm1 (E : Env3) (op : Op) (hp : Plain op) (hb : evm1B op = true) (s : St) (m : Nat)
    (ho : E.toEnv.code s.pc = ((enc op).map UInt8.toNat).getD 0 0) :
    ext E s m (E.toEnv.code s.pc) = none := by
  rw [ho]
  cases op
  case push w v =>
    obtain ⟨hw, _⟩ := hp
    simp only [enc, List.map_cons, List.getD_cons_zero, u8]
    rw [Nat.mod_eq_of_lt (by omega)]
    unfold ext
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
      if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
      if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
      if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  case dup k =>
    obtain ⟨h1, h2⟩ := hp
    simp only [enc, List.map_cons, List.getD_cons_zero, u8]
    rw [Nat.mod_eq_of_lt (by omega)]
    unfold ext
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
      if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
      if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
      if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  case swap k =>
    obtain ⟨h1, h2⟩ := hp
    simp only [enc, List.map_cons, List.getD_cons_zero, u8]
    rw [Nat.mod_eq_of_lt (by omega)]
    unfold ext
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
      if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
      if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
      if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  case ret => simp [evm1B] at hb
  case other b => simp [evm1B] at hb
  all_goals rfl

theorem codeAt_head (code : Nat → Nat) (pc : Nat) (bs : List Nat) (h : CodeAt code pc bs) (hl : 0 < bs.length) :
    code pc = bs.getD 0 0 := by
  have := h 0 hl
  rwa [Nat.add_zero] at this

theorem enc_pos (op : Op) : 0 < ((enc op).map UInt8.toNat).length := by
  cases op <;> simp [enc]

/-- An instruction of `ext1` in the pc-based model. -/
theorem ext1_step3 (E : Env3) (b pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (s' : State) (m' : Nat)
    (hc : E.toEnv.code pc = b) (h : ext1 E b ⟨st, mem⟩ m = some (s', m')) :
    step3 E (.run ⟨pc, st, mem, rds⟩, m) = (.run ⟨pc + 1, s'.stack, s'.mem, rds⟩, m') := by
  unfold ext1 at h
  by_cases h0 : b = 0x59
  · subst h0; rw [if_pos rfl] at h; cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h0] at h
  by_cases h1 : b = 0x36
  · subst h1; rw [if_pos rfl] at h; cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h1] at h
  by_cases h2 : b = 0x30
  · subst h2; rw [if_pos rfl] at h; cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h2] at h
  by_cases h3 : b = 0x14
  · subst h3; rw [if_pos rfl] at h
    match st, h with
    | a :: c :: st, h => cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h3] at h
  by_cases h4 : b = 0x10
  · subst h4; rw [if_pos rfl] at h
    match st, h with
    | a :: c :: st, h => cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h4] at h
  by_cases h5 : b = 0x11
  · subst h5; rw [if_pos rfl] at h
    match st, h with
    | a :: c :: st, h => cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h5] at h
  by_cases h6 : b = 0x19
  · subst h6; rw [if_pos rfl] at h
    match st, h with
    | a :: st, h => cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h6] at h
  by_cases h7 : b = 0x1a
  · subst h7; rw [if_pos rfl] at h
    match st, h with
    | i :: x :: st, h => cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h7] at h
  by_cases h8 : b = 0x04
  · subst h8; rw [if_pos rfl] at h
    match st, h with
    | a :: c :: st, h => cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h8] at h
  by_cases h9 : b = 0x37
  · subst h9; rw [if_pos rfl] at h
    match st, h with
    | d :: off :: n :: st, h => cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h9] at h
  by_cases h10 : b = 0x5e
  · subst h10; rw [if_pos rfl] at h
    match st, h with
    | d :: src :: n :: st, h =>
      cases h
      simp only [step3, ext, hc]
      rw [st_mcopy E.toEnv pc d src n st mem rds hc]
      rfl
  rw [if_neg h10] at h
  by_cases h11 : b = 0x15
  · subst h11; rw [if_pos rfl] at h
    match st, h with
    | a :: st, h =>
      cases h
      simp only [step3, ext, hc]
      rw [st_iszero E.toEnv pc a st mem rds hc]
      rfl
  rw [if_neg h11] at h
  by_cases h12 : b = 0x5a
  · subst h12; rw [if_pos rfl] at h
    cases h
    simp only [step3, ext, hc]
    rw [st_gas E.toEnv pc st mem rds hc]
    rfl
  rw [if_neg h12] at h
  by_cases h13 : b = 0x34
  · subst h13; rw [if_pos rfl] at h; cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h13] at h
  by_cases h14 : b = 0x12
  · subst h14; rw [if_pos rfl] at h
    match st, h with
    | a :: c :: st, h => cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h14] at h
  by_cases h15 : b = 0x3f
  · subst h15; rw [if_pos rfl] at h
    match st, h with
    | a :: st, h => cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h15] at h
  by_cases h16 : b = 0x54
  · subst h16; rw [if_pos rfl] at h
    match st, h with
    | k :: st, h => cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h16] at h
  by_cases h17 : b = 0x3c
  · subst h17; rw [if_pos rfl] at h
    match st, h with
    | a :: d :: off :: n :: st, h => cases h; simp only [step3, ext, hc]; rfl
  rw [if_neg h17] at h
  cases h

theorem seg3_step (E : Env3) (op : Op) (hp : Plain3 op) (pc : Nat) (st : List Nat) (mem : Nat → Nat)
    (rds m : Nat) (hc : CodeAt E.toEnv.code pc ((enc op).map UInt8.toNat)) (s' : State) (m' : Nat)
    (h : step1 E (.running ⟨st, mem⟩, m) op = (.running s', m')) :
    step3 E (.run ⟨pc, st, mem, rds⟩, m) = (.run ⟨pc + (enc op).length, s'.stack, s'.mem, rds⟩, m') := by
  have h0 := codeAt_head _ _ _ hc (enc_pos op)
  rcases hp with ⟨hp, hb⟩ | ⟨b, rfl, hb⟩
  · have hx := ext_evm1 E op hp hb ⟨pc, st, mem, rds⟩ m h0
    have hs1 : step1 E (.running ⟨st, mem⟩, m) op = (step E.toEnv.cd (.running ⟨st, mem⟩) op, msOp op st m) := by
      cases op <;> first | rfl | (simp [evm1B] at hb; done)
    rw [hs1] at h
    have ha : step E.toEnv.cd (.running ⟨st, mem⟩) op = .running s' := congrArg Prod.fst h
    have hb' : msOp op st m = m' := congrArg Prod.snd h
    simp only [step3, hx]
    rw [seg_step E.toEnv op hp hb pc st mem rds hc s' ha, msize_evm1 op hp hb _ h0.symm st m, hb']
  · simp only [enc, List.map_cons, List.map_nil, List.getD_cons_zero, u8] at h0
    rw [Nat.mod_eq_of_lt hb] at h0
    have e : step1 E (.running ⟨st, mem⟩, m) (.other b) =
        (match ext1 E b ⟨st, mem⟩ m with
          | some (s', m') => (.running s', m')
          | none => (.failed, m)) := rfl
    rw [e] at h
    cases hx : ext1 E b ⟨st, mem⟩ m with
    | none => rw [hx] at h; cases h
    | some r =>
      rw [hx] at h
      obtain ⟨s1, m1⟩ := r
      simp only [] at h
      cases h
      exact ext1_step3 E b pc st mem rds m s' m' h0 hx

theorem seg3_run (E : Env3) (P : List Op) (hP : ∀ op ∈ P, Plain3 op) :
    ∀ (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat) (m' : Nat),
    CodeAt E.toEnv.code pc ((assemble P).map UInt8.toNat) →
    run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m') →
    runN3 E P.length (.run ⟨pc, st, mem, rds⟩, m) = (.run ⟨pc + (assemble P).length, st', mem', rds⟩, m') := by
  induction P with
  | nil =>
    intro pc st mem rds m st' mem' m' _ h
    simp only [run1, List.foldl] at h
    cases h
    simp [runN3, assemble]
  | cons op P ih =>
    intro pc st mem rds m st' mem' m' hc h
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
        show runN3 E (P.length) (step3 E (.run ⟨pc, st, mem, rds⟩, m)) = _
        rw [h1, hasm, List.length_append, ← Nat.add_assoc]
        exact ih hP' _ _ _ _ _ _ _ _ hc2 h

def otherB : Op → Bool
  | .other b => decide (b < 256)
  | _ => false

def seg3OK (P : List Op) : Bool := P.all fun op => (Inv.plainB op && evm1B op) || otherB op

theorem seg3OK_sound (P : List Op) (h : seg3OK P = true) : ∀ op ∈ P, Plain3 op := by
  intro op ho
  have := List.all_eq_true.mp h op ho
  simp only [Bool.or_eq_true, Bool.and_eq_true] at this
  rcases this with ⟨h1, h2⟩ | h1
  · exact Or.inl ⟨Inv.plain_of op h1, h2⟩
  · cases op <;> first | (simp [otherB] at h1; done) | skip
    rename_i b
    exact Or.inr ⟨b, rfl, by simpa [otherB] using h1⟩

theorem reach3_seg (E : Env3) (P : List Op) (hP : ∀ op ∈ P, Plain3 op) (pc : Nat) (st : List Nat)
    (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat) (m' : Nat)
    (hc : CodeAt E.toEnv.code pc ((assemble P).map UInt8.toNat))
    (h : run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')) :
    Reach3 E (.run ⟨pc, st, mem, rds⟩, m) (.run ⟨pc + (assemble P).length, st', mem', rds⟩, m') :=
  ⟨P.length, seg3_run E P hP pc st mem rds m st' mem' m' hc h⟩

/-! MSIZE resolved statically. When every MSTORE of a segment follows the PUSH or the MSIZE that
    gives its offset, the memory size at each MSIZE is known from the instructions alone. `resolve`
    replaces each MSIZE by the PUSH of its value; the segment then runs as in `Evm.run`. -/

def resolve : List Op → Option Nat → Nat → Option (List Op × Nat)
  | [], _, m => some ([], m)
  | op :: P, top, m =>
    match op with
    | .push w v => (resolve P (some v) m).map fun r => (.push w v :: r.1, r.2)
    | .other b => if b = 0x59 then (resolve P (some m) m).map fun r => (.push 32 m :: r.1, r.2) else none
    | .mstore =>
      match top with
      | some a => (resolve P none (grow m a 32)).map fun r => (.mstore :: r.1, r.2)
      | none => none
    | .mload => none
    | .ret => none
    | op => (resolve P none m).map fun r => (op :: r.1, r.2)

theorem run_failed (cd : Nat → UInt8) (P : List Op) : run cd P .failed = .failed := by
  induction P with
  | nil => rfl
  | cons _ _ ih => exact ih

theorem resolve_run (E : Env3) : ∀ (P : List Op) (top : Option Nat) (m : Nat) (P' : List Op) (m' : Nat)
    (s s' : State), resolve P top m = some (P', m') → (∀ a, top = some a → ∃ st, s.stack = a :: st) →
    run E.toEnv.cd P' (.running s) = .running s' → run1 E P (.running s, m) = (.running s', m') := by
  intro P
  induction P with
  | nil =>
    intro top m P' m' s s' h _ hr
    simp only [resolve, Option.some.injEq, Prod.mk.injEq] at h
    obtain ⟨rfl, rfl⟩ := h
    simp only [run, List.foldl] at hr
    cases hr
    rfl
  | cons op P ih =>
    intro top m P' m' s s' h htop hr
    -- a step of the plain model that keeps the memory size
    have plain (hm : msOp op s.stack m = m) (hs1 : step1 E (.running s, m) op = (step E.toEnv.cd (.running s) op, msOp op s.stack m))
        (hres : resolve (op :: P) top m = (resolve P none m).map fun r => (op :: r.1, r.2)) :
        run1 E (op :: P) (.running s, m) = (.running s', m') := by
      rw [hres] at h
      cases hq : resolve P none m with
      | none => rw [hq] at h; cases h
      | some r =>
        rw [hq] at h
        simp only [Option.map_some, Option.some.injEq, Prod.mk.injEq] at h
        obtain ⟨rfl, rfl⟩ := h
        have e : run E.toEnv.cd (op :: r.1) (.running s) = run E.toEnv.cd r.1 (step E.toEnv.cd (.running s) op) := rfl
        rw [e] at hr
        cases hst : step E.toEnv.cd (.running s) op with
        | failed => rw [hst, run_failed] at hr; cases hr
        | returned o => rw [hst, run_returned] at hr; cases hr
        | running s1 =>
          rw [hst] at hr
          show run1 E P (step1 E (.running s, m) op) = _
          rw [hs1, hst, hm]
          exact ih none m r.1 r.2 s1 s' (by rw [hq]) (fun a ha => by cases ha) hr
    cases op
    case push w v =>
      have hres : resolve (.push w v :: P) top m = (resolve P (some v) m).map fun r => (.push w v :: r.1, r.2) := rfl
      rw [hres] at h
      cases hq : resolve P (some v) m with
      | none => rw [hq] at h; cases h
      | some r =>
        rw [hq] at h
        simp only [Option.map_some, Option.some.injEq, Prod.mk.injEq] at h
        obtain ⟨rfl, rfl⟩ := h
        exact ih (some v) m r.1 r.2 ⟨v :: s.stack, s.mem⟩ s' (by rw [hq])
          (fun a ha => by cases ha; exact ⟨s.stack, rfl⟩) hr
    case other b =>
      have hres : resolve (.other b :: P) top m =
          if b = 0x59 then (resolve P (some m) m).map fun r => (.push 32 m :: r.1, r.2) else none := rfl
      rw [hres] at h
      by_cases hb : b = 0x59
      · subst hb
        rw [if_pos rfl] at h
        cases hq : resolve P (some m) m with
        | none => rw [hq] at h; cases h
        | some r =>
          rw [hq] at h
          simp only [Option.map_some, Option.some.injEq, Prod.mk.injEq] at h
          obtain ⟨rfl, rfl⟩ := h
          exact ih (some m) m r.1 r.2 ⟨m :: s.stack, s.mem⟩ s' (by rw [hq])
            (fun a ha => by cases ha; exact ⟨s.stack, rfl⟩) hr
      · rw [if_neg hb] at h; cases h
    case mstore =>
      cases top with
      | none => cases h
      | some a =>
        obtain ⟨st, hst⟩ := htop a rfl
        have hres : resolve (.mstore :: P) (some a) m = (resolve P none (grow m a 32)).map fun r => (.mstore :: r.1, r.2) := rfl
        rw [hres] at h
        cases hq : resolve P none (grow m a 32) with
        | none => rw [hq] at h; cases h
        | some r =>
          rw [hq] at h
          simp only [Option.map_some, Option.some.injEq, Prod.mk.injEq] at h
          obtain ⟨rfl, rfl⟩ := h
          have e : run E.toEnv.cd (.mstore :: r.1) (.running s) = run E.toEnv.cd r.1 (step E.toEnv.cd (.running s) .mstore) := rfl
          rw [e] at hr
          cases hs1 : step E.toEnv.cd (.running s) .mstore with
          | failed => rw [hs1, run_failed] at hr; cases hr
          | returned o => rw [hs1, run_returned] at hr; cases hr
          | running s1 =>
            rw [hs1] at hr
            show run1 E P (step1 E (.running s, m) .mstore) = _
            have e1 : step1 E (.running s, m) .mstore = (step E.toEnv.cd (.running s) .mstore, msOp .mstore s.stack m) := rfl
            rw [e1, hs1, hst]
            exact ih none (grow m a 32) r.1 r.2 s1 s' (by rw [hq]) (fun a ha => by cases ha) hr
    case mload => cases h
    case ret => cases h
    all_goals exact plain rfl rfl rfl

theorem run1_resolved (E : Env3) (P P' : List Op) (m m' : Nat) (s s' : State)
    (h : resolve P none m = some (P', m')) (hr : run E.toEnv.cd P' (.running s) = .running s') :
    run1 E P (.running s, m) = (.running s', m') :=
  resolve_run E P none m P' m' s s' h (fun a ha => by cases ha) hr

/-! Single instructions. -/

theorem st3_jumpdest (E : Env3) (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (h : E.toEnv.code pc = 0x5b) :
    step3 E (.run ⟨pc, st, mem, rds⟩, m) = (.run ⟨pc + 1, st, mem, rds⟩, m) := by
  simp only [step3, ext, h]
  rw [st_jumpdest E.toEnv pc st mem rds h]
  rfl

theorem st3_jumpi_no (E : Env3) (pc d : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (h : E.toEnv.code pc = 0x57) :
    step3 E (.run ⟨pc, d :: 0 :: st, mem, rds⟩, m) = (.run ⟨pc + 1, st, mem, rds⟩, m) := by
  simp only [step3, ext, h]
  rw [st_jumpi_no E.toEnv pc d st mem rds h]
  rfl

theorem st3_jumpi_yes (E : Env3) (pc d c : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (h : E.toEnv.code pc = 0x57) (hc : c ≠ 0) (hd : E.toEnv.jd d = true) :
    step3 E (.run ⟨pc, d :: c :: st, mem, rds⟩, m) = (.run ⟨d, st, mem, rds⟩, m) := by
  simp only [step3, ext, h]
  rw [st_jumpi_yes E.toEnv pc d c st mem rds h hc hd]
  rfl

theorem st3_jump (E : Env3) (pc d : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (h : E.toEnv.code pc = 0x56) (hd : E.toEnv.jd d = true) :
    step3 E (.run ⟨pc, d :: st, mem, rds⟩, m) = (.run ⟨d, st, mem, rds⟩, m) := by
  simp only [step3, ext, h]
  rw [st_jump E.toEnv pc d st mem rds h hd]
  rfl

theorem st3_return (E : Env3) (pc a n : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (h : E.toEnv.code pc = 0xf3) :
    step3 E (.run ⟨pc, a :: n :: st, mem, rds⟩, m) = (.ret (readMem mem a n), grow m a n) := by
  simp only [step3, ext, h]
  rw [st_return E.toEnv pc a n st mem rds h]
  rfl

end MLDSA.KS.Evm3
