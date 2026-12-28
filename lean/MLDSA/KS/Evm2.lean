/- SPDX-License-Identifier: MIT
   A pc-based EVM model for the tail of the slab verifiers (DFQ65X2,
   DFQ65G2): jumps, STATICCALL of other contracts through an oracle,
   RETURNDATASIZE, GAS, ISZERO, MCOPY, RETURN and REVERT. Every instruction
   of the straight-line subset of Evm (Evm.step) executes as there, so the
   straight-line bytecode proofs carry over unchanged (seg_run).

   Not modeled: gas (GAS pushes a fixed value, calls never run out),
   memory expansion cost, the 1024-word stack limit, the return data of a
   failed call (its size reads as 0). -/
import MLDSA.KS.Evm
import MLDSA.KS.Mem

namespace MLDSA.KS.Evm2
open MLDSA.KS MLDSA.KS.Evm

structure St where
  pc : Nat
  stack : List Nat
  mem : Nat → Nat
  rds : Nat

inductive Res where
  | run (s : St)
  | ret (out : List Nat)
  | rev (out : List Nat)
  | fail

/-- Code, valid jump destinations, calldata, the value pushed by GAS and
    the other contracts: address and input bytes to output bytes, none on
    failure. -/
structure Env where
  code : Nat → Nat
  jd : Nat → Bool
  cd : Nat → UInt8
  gas : Nat
  call : Nat → List Nat → Option (List Nat)

def readMem (mem : Nat → Nat) (a n : Nat) : List Nat := (List.range n).map fun i => mem (a + i)

def writeMem (mem : Nat → Nat) (a : Nat) (o : List Nat) : Nat → Nat :=
  fun x => if a ≤ x ∧ x < a + o.length then o.getD (x - a) 0 else mem x

/-- Instructions outside the straight-line subset. -/
def ctl (E : Env) (s : St) (b : Nat) : Res :=
  if b = 0x5b then .run ⟨s.pc + 1, s.stack, s.mem, s.rds⟩
  else if b = 0x56 then
    match s.stack with
    | d :: st => if E.jd d then .run ⟨d, st, s.mem, s.rds⟩ else .fail
    | _ => .fail
  else if b = 0x57 then
    match s.stack with
    | d :: c :: st => if c = 0 then .run ⟨s.pc + 1, st, s.mem, s.rds⟩
                      else if E.jd d then .run ⟨d, st, s.mem, s.rds⟩ else .fail
    | _ => .fail
  else if b = 0x5a then .run ⟨s.pc + 1, E.gas :: s.stack, s.mem, s.rds⟩
  else if b = 0x15 then
    match s.stack with
    | a :: st => .run ⟨s.pc + 1, (if a = 0 then 1 else 0) :: st, s.mem, s.rds⟩
    | _ => .fail
  else if b = 0x3d then .run ⟨s.pc + 1, s.rds :: s.stack, s.mem, s.rds⟩
  else if b = 0x5e then
    match s.stack with
    | d :: src :: n :: st => .run ⟨s.pc + 1, st, writeMem s.mem d (readMem s.mem src n), s.rds⟩
    | _ => .fail
  else if b = 0xfa then
    match s.stack with
    | _ :: a :: ao :: an :: ro :: rn :: st =>
      match E.call a (readMem s.mem ao an) with
      | some out => .run ⟨s.pc + 1, 1 :: st, writeMem s.mem ro (out.take rn), out.length⟩
      | none => .run ⟨s.pc + 1, 0 :: st, s.mem, 0⟩
    | _ => .fail
  else if b = 0xfd then
    match s.stack with
    | a :: n :: _ => .rev (readMem s.mem a n)
    | _ => .fail
  else .fail

def step2 (E : Env) : Res → Res
  | .run s =>
    let o := E.code s.pc
    if 0x5f ≤ o ∧ o ≤ 0x7f then
      .run ⟨s.pc + 1 + (o - 0x5f), wordN (o - 0x5f) E.code (s.pc + 1) :: s.stack, s.mem, s.rds⟩
    else match decodeByte o with
      | .other b => ctl E s b
      | .ret => match s.stack with
        | a :: n :: _ => .ret (readMem s.mem a n)
        | _ => .fail
      | op => match step E.cd (.running ⟨s.stack, s.mem⟩) op with
        | .running s' => .run ⟨s.pc + 1, s'.stack, s'.mem, s.rds⟩
        | _ => .fail
  | r => r

def runN (E : Env) : Nat → Res → Res
  | 0, r => r
  | n + 1, r => runN E n (step2 E r)

theorem runN_add (E : Env) (a b : Nat) (r : Res) : runN E (a + b) r = runN E b (runN E a r) := by
  induction a generalizing r with
  | zero => simp [runN]
  | succ a ih => rw [Nat.add_right_comm, runN, runN, ih]

theorem runN_one (E : Env) (r : Res) : runN E 1 r = step2 E r := rfl

/-- Bytes of the code from pc on. -/
def CodeAt (code : Nat → Nat) (pc : Nat) (bs : List Nat) : Prop := ∀ i, i < bs.length → code (pc + i) = bs.getD i 0

theorem codeAt_slice (code : Nat → Nat) (a : Nat) (L : List Nat) (h : CodeAt code a L) (off : Nat) (M : List Nat)
    (hM : off + M.length ≤ L.length) (he : ∀ i, i < M.length → L.getD (off + i) 0 = M.getD i 0) :
    CodeAt code (a + off) M := by
  intro i hi
  rw [Nat.add_assoc, h _ (by omega), he i hi]

def sliceOK (L : List Nat) (off : Nat) (M : List Nat) : Bool :=
  decide (off + M.length ≤ L.length) && (List.range M.length).all fun i => L.getD (off + i) 0 == M.getD i 0

theorem codeAt_of_slice (code : Nat → Nat) (a : Nat) (L : List Nat) (h : CodeAt code a L) (off : Nat) (M : List Nat)
    (hs : sliceOK L off M = true) : CodeAt code (a + off) M := by
  unfold sliceOK at hs
  simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range, beq_iff_eq] at hs
  exact codeAt_slice code a L h off M hs.1 hs.2

/-! Straight-line segments. -/

def evm1B : Op → Bool
  | .ret => false
  | .other _ => false
  | _ => true

theorem big_foldl (init : Nat) (l : List UInt8) :
    l.foldl (fun acc b => acc * 256 + b.toNat) init = init * 256 ^ l.length + big l := by
  induction l generalizing init with
  | nil => simp [big]
  | cons b l ih =>
    simp only [List.foldl_cons, big] at ih ⊢
    rw [ih, ih (0 * 256 + b.toNat), List.length_cons, Nat.pow_succ]
    simp only [Nat.zero_mul, Nat.zero_add, Nat.add_mul]
    rw [Nat.mul_assoc init 256, Nat.mul_comm 256 (256 ^ l.length)]
    omega

theorem wordN_code (code : Nat → Nat) (l : List UInt8) : ∀ (a : Nat),
    (∀ i, i < l.length → code (a + i) = (l.getD i 0).toNat) → wordN l.length code a = big l := by
  induction l with
  | nil => intro a _; rfl
  | cons b l ih =>
    intro a h
    rw [List.length_cons, Nat.add_comm, wordN_add, ih (a + 1) (fun i hi => by
      rw [Nat.add_assoc, Nat.add_comm 1 i, h (i + 1) (by simp; omega)]; rfl)]
    have h0 := h 0 (by simp)
    simp only [Nat.add_zero, List.getD_cons_zero] at h0
    have w1 : wordN 1 code a = b.toNat := by
      simp only [wordN, show List.range 1 = [0] from rfl, List.foldl, Nat.zero_mul, Nat.zero_add,
        Nat.add_zero, h0]
    have e : big (b :: l) = b.toNat * 256 ^ l.length + big l := by
      show List.foldl _ (0 * 256 + b.toNat) l = _
      rw [big_foldl]
      simp
    rw [w1, e]

theorem step2_evm1 (E : Env) (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (op : Op) (o : Nat)
    (hcode : E.code pc = o) (hnp : ¬(0x5f ≤ o ∧ o ≤ 0x7f)) (hd : decodeByte o = op) (hb : evm1B op = true)
    (s' : State) (h : step E.cd (.running ⟨st, mem⟩) op = .running s') :
    step2 E (.run ⟨pc, st, mem, rds⟩) = .run ⟨pc + 1, s'.stack, s'.mem, rds⟩ := by
  simp only [step2, hcode]
  rw [if_neg hnp, hd]
  cases op <;> first | (simp [evm1B] at hb; done) | simp only [h]

theorem seg_step (E : Env) (op : Op) (hp : Plain op) (hb : evm1B op = true) (pc : Nat) (st : List Nat)
    (mem : Nat → Nat) (rds : Nat) (hc : CodeAt E.code pc ((enc op).map UInt8.toNat)) (s' : State)
    (h : step E.cd (.running ⟨st, mem⟩) op = .running s') :
    step2 E (.run ⟨pc, st, mem, rds⟩) = .run ⟨pc + (enc op).length, s'.stack, s'.mem, rds⟩ := by
  cases op
  case push w v =>
    obtain ⟨hw, hv⟩ := hp
    have h0 := hc 0 (by simp [enc])
    simp only [enc, List.map_cons, List.getD_cons_zero, Nat.add_zero, u8] at h0
    rw [Nat.mod_eq_of_lt (by omega)] at h0
    have hd : wordN w E.code (pc + 1) = v := by
      have e := wordN_code E.code (be w v) (pc + 1) (fun i hi => by
        have := hc (i + 1) (by simp [enc, be_length] at hi ⊢; omega)
        rw [show pc + (i + 1) = pc + 1 + i by omega] at this
        rw [this]
        simp only [enc, List.map_cons, List.getD_cons_succ]
        rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getD_eq_getElem?_getD]
        cases (be w v)[i]? <;> rfl)
      rw [be_length, big_be, Nat.mod_eq_of_lt hv] at e
      exact e
    simp only [step] at h
    cases h
    simp only [step2, h0]
    rw [if_pos (by omega), show 0x5f + w - 0x5f = w by omega, hd]
    simp [enc, be_length, Nat.add_assoc, Nat.add_comm 1 w]
  case ret => simp [evm1B] at hb
  case other b => simp [evm1B] at hb
  case dup k =>
    obtain ⟨h1, h2⟩ := hp
    have h0 := hc 0 (by simp [enc])
    simp only [enc, List.map_cons, List.map_nil, List.getD_cons_zero, Nat.add_zero, u8] at h0
    rw [Nat.mod_eq_of_lt (by omega)] at h0
    have hd : decodeByte (0x7f + k) = .dup k := by
      rw [decodeByte, if_pos (show 0x80 ≤ 0x7f + k ∧ 0x7f + k ≤ 0x8f by omega), show 0x7f + k - 0x7f = k by omega]
      all_goals omega
    rw [step2_evm1 E pc st mem rds _ _ h0 (by omega) hd rfl s' h]
    rfl
  case swap k =>
    obtain ⟨h1, h2⟩ := hp
    have h0 := hc 0 (by simp [enc])
    simp only [enc, List.map_cons, List.map_nil, List.getD_cons_zero, Nat.add_zero, u8] at h0
    rw [Nat.mod_eq_of_lt (by omega)] at h0
    have hd : decodeByte (0x8f + k) = .swap k := by
      rw [decodeByte, if_neg (show ¬(0x80 ≤ 0x8f + k ∧ 0x8f + k ≤ 0x8f) by omega),
        if_pos (show 0x90 ≤ 0x8f + k ∧ 0x8f + k ≤ 0x9f by omega), show 0x8f + k - 0x8f = k by omega]
      all_goals omega
    rw [step2_evm1 E pc st mem rds _ _ h0 (by omega) hd rfl s' h]
    rfl
  all_goals
    have h0 := hc 0 (by simp [enc])
    simp only [enc, List.map_cons, List.map_nil, List.getD_cons_zero, Nat.add_zero] at h0
    rw [step2_evm1 E pc st mem rds _ _ h0 (by decide) rfl hb s' h]
    rfl

theorem seg_run (E : Env) (P : List Op) (hP : ∀ op ∈ P, Plain op ∧ evm1B op = true) :
    ∀ (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (st' : List Nat) (mem' : Nat → Nat),
    CodeAt E.code pc ((assemble P).map UInt8.toNat) →
    run E.cd P (.running ⟨st, mem⟩) = .running ⟨st', mem'⟩ →
    runN E P.length (.run ⟨pc, st, mem, rds⟩) = .run ⟨pc + (assemble P).length, st', mem', rds⟩ := by
  induction P with
  | nil =>
    intro pc st mem rds st' mem' _ h
    simp only [run, List.foldl] at h
    cases h
    simp [runN, assemble]
  | cons op P ih =>
    intro pc st mem rds st' mem' hc h
    have hop := hP op (by simp)
    have hP' : ∀ o ∈ P, Plain o ∧ evm1B o = true := fun o ho => hP o (by simp [ho])
    have e : run E.cd (op :: P) (.running ⟨st, mem⟩) = run E.cd P (step E.cd (.running ⟨st, mem⟩) op) := rfl
    rw [e] at h
    cases hs : step E.cd (.running ⟨st, mem⟩) op with
    | failed =>
      rw [hs] at h
      have : run E.cd P .failed = .failed := by
        clear h hs e ih hc hP' hP hop; induction P with
        | nil => rfl
        | cons _ _ ih => exact ih
      rw [this] at h; cases h
    | returned o => rw [hs, run_returned] at h; cases h
    | running s1 =>
      rw [hs] at h
      have hasm : assemble (op :: P) = enc op ++ assemble P := rfl
      rw [hasm] at hc
      have hc1 : CodeAt E.code pc ((enc op).map UInt8.toNat) := by
        intro i hi
        rw [hc i (by simp at hi ⊢; omega)]
        simp only [List.map_append]
        rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left hi]
      have hc2 : CodeAt E.code (pc + (enc op).length) ((assemble P).map UInt8.toNat) := by
        intro i hi
        rw [Nat.add_assoc, hc _ (by simp at hi ⊢; omega)]
        simp only [List.map_append]
        rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp),
          List.length_map, Nat.add_sub_cancel_left]
      have h1 := seg_step E op hop.1 hop.2 pc st mem rds hc1 s1 hs
      show runN E (P.length) (step2 E (.run ⟨pc, st, mem, rds⟩)) = _
      rw [h1, hasm, List.length_append, ← Nat.add_assoc]
      exact ih hP' _ _ _ _ _ _ hc2 h

/-! Instructions outside the subset. -/

theorem st_jumpdest (E : Env) (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (h : E.code pc = 0x5b) :
    step2 E (.run ⟨pc, st, mem, rds⟩) = .run ⟨pc + 1, st, mem, rds⟩ := by
  simp only [step2, h]; rfl

theorem st_gas (E : Env) (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (h : E.code pc = 0x5a) :
    step2 E (.run ⟨pc, st, mem, rds⟩) = .run ⟨pc + 1, E.gas :: st, mem, rds⟩ := by
  simp only [step2, h]; rfl

theorem st_rdsize (E : Env) (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (h : E.code pc = 0x3d) :
    step2 E (.run ⟨pc, st, mem, rds⟩) = .run ⟨pc + 1, rds :: st, mem, rds⟩ := by
  simp only [step2, h]; rfl

theorem st_iszero (E : Env) (pc a : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (h : E.code pc = 0x15) :
    step2 E (.run ⟨pc, a :: st, mem, rds⟩) = .run ⟨pc + 1, (if a = 0 then 1 else 0) :: st, mem, rds⟩ := by
  simp only [step2, h]; rfl

theorem st_mcopy (E : Env) (pc d src n : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (h : E.code pc = 0x5e) :
    step2 E (.run ⟨pc, d :: src :: n :: st, mem, rds⟩) =
      .run ⟨pc + 1, st, writeMem mem d (readMem mem src n), rds⟩ := by
  simp only [step2, h]; rfl

theorem st_call (E : Env) (pc g a ao an ro rn : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat)
    (h : E.code pc = 0xfa) (out : List Nat) (hc : E.call a (readMem mem ao an) = some out) :
    step2 E (.run ⟨pc, g :: a :: ao :: an :: ro :: rn :: st, mem, rds⟩) =
      .run ⟨pc + 1, 1 :: st, writeMem mem ro (out.take rn), out.length⟩ := by
  simp only [step2, h]
  rw [if_neg (by decide)]
  show ctl E _ 0xfa = _
  unfold ctl
  simp only [show (0xfa : Nat) ≠ 0x5b by decide, show (0xfa : Nat) ≠ 0x56 by decide, show (0xfa : Nat) ≠ 0x57 by decide,
    show (0xfa : Nat) ≠ 0x5a by decide, show (0xfa : Nat) ≠ 0x15 by decide, show (0xfa : Nat) ≠ 0x3d by decide,
    show (0xfa : Nat) ≠ 0x5e by decide, if_false, if_true, hc]

theorem st_jump (E : Env) (pc d : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (h : E.code pc = 0x56)
    (hd : E.jd d = true) : step2 E (.run ⟨pc, d :: st, mem, rds⟩) = .run ⟨d, st, mem, rds⟩ := by
  simp only [step2, h]
  rw [if_neg (by decide)]
  show ctl E _ 0x56 = _
  unfold ctl
  simp only [show (0x56 : Nat) ≠ 0x5b by decide, if_false, if_true, hd]

theorem st_jumpi_no (E : Env) (pc d : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (h : E.code pc = 0x57) :
    step2 E (.run ⟨pc, d :: 0 :: st, mem, rds⟩) = .run ⟨pc + 1, st, mem, rds⟩ := by
  simp only [step2, h]; rfl

theorem st_jumpi_yes (E : Env) (pc d c : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (h : E.code pc = 0x57)
    (hc : c ≠ 0) (hd : E.jd d = true) : step2 E (.run ⟨pc, d :: c :: st, mem, rds⟩) = .run ⟨d, st, mem, rds⟩ := by
  simp only [step2, h]
  rw [if_neg (by decide)]
  show ctl E _ 0x57 = _
  unfold ctl
  simp only [show (0x57 : Nat) ≠ 0x5b by decide, show (0x57 : Nat) ≠ 0x56 by decide, if_false, if_true, hc, hd]

theorem st_return (E : Env) (pc a n : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (h : E.code pc = 0xf3) :
    step2 E (.run ⟨pc, a :: n :: st, mem, rds⟩) = .ret (readMem mem a n) := by
  simp only [step2, h]; rfl

theorem st_revert (E : Env) (pc a n : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (h : E.code pc = 0xfd) :
    step2 E (.run ⟨pc, a :: n :: st, mem, rds⟩) = .rev (readMem mem a n) := by
  simp only [step2, h]; rfl

theorem runN_ret (E : Env) (n : Nat) (o : List Nat) : runN E n (.ret o) = .ret o := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

theorem runN_rev (E : Env) (n : Nat) (o : List Nat) : runN E n (.rev o) = .rev o := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

/-! Memory. -/

theorem readMem_write_same (mem : Nat → Nat) (a : Nat) (o : List Nat) :
    readMem (writeMem mem a o) a o.length = o := by
  apply List.ext_getElem
  · simp [readMem]
  · intro i h1 h2
    simp only [readMem, List.getElem_map, List.getElem_range, writeMem]
    rw [if_pos (by simp [readMem] at h1; omega), Nat.add_sub_cancel_left, List.getD_eq_getElem?_getD,
      List.getElem?_eq_getElem h2]
    rfl

theorem writeMem_out (mem : Nat → Nat) (a : Nat) (o : List Nat) (x : Nat) (h : x < a ∨ a + o.length ≤ x) :
    writeMem mem a o x = mem x := by
  unfold writeMem; rw [if_neg (by omega)]

theorem writeMem_in (mem : Nat → Nat) (a : Nat) (o : List Nat) (i : Nat) (h : i < o.length) :
    writeMem mem a o (a + i) = o.getD i 0 := by
  unfold writeMem; rw [if_pos (by omega), Nat.add_sub_cancel_left]

end MLDSA.KS.Evm2
