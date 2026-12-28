/- SPDX-License-Identifier: MIT
   A model of a creation frame, for the constructor of DFQ65X2.

   The frame runs init code: the bytes of the creation transaction (code, then the ABI-encoded
   constructor arguments). Besides the instructions of the runtime models (Evm2/Evm3) it has CODESIZE,
   CODECOPY, KECCAK256, EXTCODEHASH and CREATE. The world outside the frame is abstract:
   * `Ctx.codehash` is EXTCODEHASH of the accounts that exist before the frame,
   * `Ctx.kec` is KECCAK256 (any function: no theorem below depends on its values),
   * `Ctx.create v I` answers a CREATE with value v and init code I: `some (a, c)` when an account at
     address a with code c is created, `none` when the creation fails (0 is pushed). `CreateOK` (below)
     ties it to the model: the code of the new account is what the init code I returns when it runs in
     this model.
   The accounts created by the frame are listed in the state (`made`); EXTCODEHASH of such an account
   is the KECCAK256 of its code.

   The step function is generic in the representation of memory (`MemI`): the model of the frame is the
   instance `FI` (memory as a byte function, every access allowed). The instance with a binary trie
   (`Sim.lean`) is the one that the kernel evaluates; it refuses some accesses, so that its runs can be
   transferred to `FI` (`Sim.sim_run`).
   Not modeled: gas, the memory size (MSIZE is not used), the stack limit, return data, logs, storage,
   balances (the value of CREATE is passed to the oracle). -/
import MLDSA.KS.Evm3

set_option linter.deprecated false

namespace MLDSA.KS.Deploy
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

/-! Jump destinations. -/

/-- Length of the instruction whose opcode is o. -/
def opLen (o : Nat) : Nat := if 0x60 ≤ o ∧ o ≤ 0x7f then o - 0x5f + 1 else 1

/-- Walking the instructions of `code` from pc, with fuel f, reaches t (t is an instruction start). -/
def walk (code : Nat → Nat) : Nat → Nat → Nat → Bool
  | 0, _, _ => false
  | f + 1, pc, t => if pc = t then true else if t < pc then false else walk code f (pc + opLen (code pc)) t

/-- A valid jump destination: an instruction start (from 0) that holds JUMPDEST. Bytes past the end of
    the code read as 0, so no valid destination lies there. -/
def isJD (code : Nat → Nat) (d : Nat) : Bool := walk code (d + 1) 0 d && code d == 0x5b

/-! The machine. -/

/-- A representation of memory, with the accesses that it allows. `env` allows the instructions that
    read the world (ADDRESS, CALLVALUE, CODESIZE, EXTCODEHASH, KECCAK256, CREATE) and the ends of the
    frame (STOP, RETURN, REVERT). `jd` decides jump destinations from the code. -/
structure MemI (M : Type) where
  rd : M → Nat → Nat → List Nat
  wr : M → Nat → List Nat → M
  okR : Nat → Nat → Bool
  okW : Nat → Nat → Bool
  okC : Nat → Nat → Bool
  env : Bool
  jd : (Nat → Nat) → Nat → Bool

/-- The frame: its code (with the arguments; 0 past the end), CODESIZE, ADDRESS, CALLVALUE and the world. -/
structure Ctx where
  code : Nat → Nat
  size : Nat
  self : Nat
  value : Nat
  codehash : Nat → Nat
  kec : List Nat → Nat
  create : Nat → List Nat → Option (Nat × List Nat)

structure St (M : Type) where
  pc : Nat
  stack : List Nat
  mem : M
  made : List (Nat × List Nat)

inductive Res (M : Type) where
  | run (s : St M)
  | ret (out : List Nat) (made : List (Nat × List Nat))
  | rev (out : List Nat)
  | fail

/-- The 32 bytes of a word, big-endian. -/
def be32 (v : Nat) : List Nat := (List.range 32).map fun i => v / 256 ^ (31 - i) % 256

/-- A big-endian number. -/
def ofBE (l : List Nat) : Nat := l.foldl (fun acc b => acc * 256 + b) 0

/-- n bytes of code from off. -/
def codeBytes (code : Nat → Nat) (off n : Nat) : List Nat := (List.range n).map fun i => code (off + i)

/-- EXTCODEHASH: an account made by the frame has the hash of its code. -/
def hashOf (C : Ctx) (made : List (Nat × List Nat)) (a : Nat) : Nat :=
  match made.find? (fun p => p.1 == a) with
  | some p => C.kec p.2
  | none => C.codehash a

/-- The binary instructions (top of the stack first). -/
def isBin (o : Nat) : Bool :=
  o == 0x01 || o == 0x02 || o == 0x03 || o == 0x04 || o == 0x10 || o == 0x11 || o == 0x12 || o == 0x14 ||
  o == 0x16 || o == 0x17 || o == 0x18 || o == 0x1b || o == 0x1c

def binop (o a b : Nat) : Nat :=
  if o = 0x01 then wadd a b else if o = 0x02 then wmul a b else if o = 0x03 then wsub a b
  else if o = 0x04 then (if b = 0 then 0 else a / b) else if o = 0x10 then (if a < b then 1 else 0)
  else if o = 0x11 then (if b < a then 1 else 0) else if o = 0x12 then wslt a b
  else if o = 0x14 then (if a = b then 1 else 0) else if o = 0x16 then wand a b else if o = 0x17 then wor a b
  else if o = 0x18 then wxor a b else if o = 0x1b then wshl a b else wshr a b

/-- ISZERO and NOT. -/
def isUn (o : Nat) : Bool := o == 0x15 || o == 0x19

def unop (o a : Nat) : Nat := if o = 0x15 then (if a = 0 then 1 else 0) else 2 ^ 256 - 1 - a

/-- SWAP(n+1): exchange the top with the element n+1 below it. -/
def swapOp {α : Type} (n : Nat) : List α → Option (List α)
  | a :: rest => (rest[n]?).map (fun b => b :: rest.set n a)
  | [] => none

theorem swapOp_map {α β : Type} (f : α → β) (n : Nat) (st : List α) :
    swapOp n (st.map f) = (swapOp n st).map (List.map f) := by
  cases st with
  | nil => rfl
  | cons a rest =>
    simp only [swapOp, List.map_cons, List.getElem?_map, Option.map_map]
    cases rest[n]? <;> simp [List.map_set]

/-- The instructions that only change the stack: DUP, SWAP, POP, JUMPDEST and the arithmetic. -/
def stackOp (o : Nat) (st : List Nat) : Option (List Nat) :=
  if 0x80 ≤ o ∧ o ≤ 0x8f then
    match st[o - 0x80]? with
    | some v => some (v :: st)
    | none => none
  else if 0x90 ≤ o ∧ o ≤ 0x9f then
    swapOp (o - 0x90) st
  else if o = 0x50 then
    match st with
    | _ :: t => some t
    | [] => none
  else if o = 0x5b then some st
  else if isUn o then
    match st with
    | a :: t => some (unop o a :: t)
    | [] => none
  else if isBin o then
    match st with
    | a :: b :: t => some (binop o a b :: t)
    | _ => none
  else none

/-- The instructions that touch memory, jump or read the world. -/
def ctl {M : Type} (I : MemI M) (C : Ctx) (s : St M) (o : Nat) : Res M :=
  match o, s.stack with
  | 0x51, a :: t => if I.okR a 32 then .run ⟨s.pc + 1, ofBE (I.rd s.mem a 32) :: t, s.mem, s.made⟩ else .fail
  | 0x52, a :: v :: t => if I.okW a 32 then .run ⟨s.pc + 1, t, I.wr s.mem a (be32 v), s.made⟩ else .fail
  | 0x5e, d :: a :: n :: t =>
    if I.okR a n && I.okW d n then .run ⟨s.pc + 1, t, I.wr s.mem d (I.rd s.mem a n), s.made⟩ else .fail
  | 0x39, d :: a :: n :: t =>
    if I.okC a n && I.okW d n then .run ⟨s.pc + 1, t, I.wr s.mem d (codeBytes C.code a n), s.made⟩ else .fail
  | 0x56, d :: t => if I.jd C.code d then .run ⟨d, t, s.mem, s.made⟩ else .fail
  | 0x57, d :: c :: t =>
    if c = 0 then .run ⟨s.pc + 1, t, s.mem, s.made⟩
    else if I.jd C.code d then .run ⟨d, t, s.mem, s.made⟩ else .fail
  | 0x30, t => if I.env then .run ⟨s.pc + 1, C.self :: t, s.mem, s.made⟩ else .fail
  | 0x34, t => if I.env then .run ⟨s.pc + 1, C.value :: t, s.mem, s.made⟩ else .fail
  | 0x38, t => if I.env then .run ⟨s.pc + 1, C.size :: t, s.mem, s.made⟩ else .fail
  | 0x3f, a :: t => if I.env then .run ⟨s.pc + 1, hashOf C s.made (a % 2 ^ 160) :: t, s.mem, s.made⟩ else .fail
  | 0x20, a :: n :: t => if I.env then .run ⟨s.pc + 1, C.kec (I.rd s.mem a n) :: t, s.mem, s.made⟩ else .fail
  | 0xf0, v :: a :: n :: t =>
    if I.env then
      match C.create v (I.rd s.mem a n) with
      | some (x, c) => .run ⟨s.pc + 1, x :: t, s.mem, (x, c) :: s.made⟩
      | none => .run ⟨s.pc + 1, 0 :: t, s.mem, s.made⟩
    else .fail
  | 0x00, _ => if I.env then .ret [] s.made else .fail
  | 0xf3, a :: n :: _ => if I.env then .ret (I.rd s.mem a n) s.made else .fail
  | 0xfd, a :: n :: _ => if I.env then .rev (I.rd s.mem a n) else .fail
  | _, _ => .fail

/-- The instruction of opcode o at s.pc, whose byte the step has fetched. -/
def gbody {M : Type} (I : MemI M) (C : Ctx) (s : St M) (o : Nat) : Res M :=
  if 0x5f ≤ o ∧ o ≤ 0x7f then
    if I.okC (s.pc + 1) (o - 0x5f) then
      .run ⟨s.pc + 1 + (o - 0x5f), wordN (o - 0x5f) C.code (s.pc + 1) :: s.stack, s.mem, s.made⟩
    else .fail
  else match stackOp o s.stack with
    | some st => .run ⟨s.pc + 1, st, s.mem, s.made⟩
    | none => ctl I C s o

/-- One instruction. -/
def gstep {M : Type} (I : MemI M) (C : Ctx) : Res M → Res M
  | .run s => if I.okC s.pc 1 then gbody I C s (C.code s.pc) else .fail
  | r => r

def grun {M : Type} (I : MemI M) (C : Ctx) : Nat → Res M → Res M
  | 0, r => r
  | n + 1, r => grun I C n (gstep I C r)

/-- The model of the frame: memory is a byte function, every access is allowed. -/
def FI : MemI (Nat → Nat) where
  rd := readMem
  wr := writeMem
  okR := fun _ _ => true
  okW := fun _ _ => true
  okC := fun _ _ => true
  env := true
  jd := isJD

/-- The run of a frame from its start (pc 0, empty stack, zero memory, nothing created). -/
def start : Res (Nat → Nat) := .run ⟨0, [], fun _ => 0, []⟩

/-- A frame ends with RETURN (or STOP): its output and the accounts that it created. -/
def Returns (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) : Prop := ∃ n, grun FI C n start = .ret out made

/-- The code of a frame that runs the bytes I. -/
def codeOf (I : List Nat) : Nat → Nat := fun p => I.getD p 0

/-- keccak256 of the empty string: EXTCODEHASH of an account without code that exists. -/
def emptyHash : Nat := 0xc5d2460186f7233c927e7db2dcc703c0e500b653ca82273b7bfad8045d85a470

/-- The creations of the world are those of the model: the new address is not zero, fits in 160 bits and
    had no code (EXTCODEHASH 0 or the hash of the empty string); the code of the new account is the output
    of its init code, run in a frame whose code is the init code. -/
def CreateOK (C : Ctx) : Prop :=
  ∀ v I a c, C.create v I = some (a, c) → 0 < a ∧ a < 2 ^ 160 ∧ (C.codehash a = 0 ∨ C.codehash a = emptyHash) ∧
    ∃ C' : Ctx, C'.code = codeOf I ∧ C'.size = I.length ∧ ∃ made', Returns C' c made'

/-! Runs. -/

theorem grun_add {M : Type} (I : MemI M) (C : Ctx) (a b : Nat) (r : Res M) :
    grun I C (a + b) r = grun I C b (grun I C a r) := by
  induction a generalizing r with
  | zero => simp [grun]
  | succ a ih => rw [Nat.add_right_comm, grun, grun, ih]

theorem grun_succ {M : Type} (I : MemI M) (C : Ctx) (n : Nat) (r : Res M) :
    grun I C (n + 1) r = grun I C n (gstep I C r) := rfl

def Halted {M : Type} : Res M → Prop
  | .run _ => False
  | _ => True

theorem grun_halted {M : Type} (I : MemI M) (C : Ctx) (n : Nat) (r : Res M) (h : Halted r) : grun I C n r = r := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [grun]
    cases r with
    | run s => exact absurd h id
    | _ => exact ih

/-- Reaching a state. -/
def Reach {M : Type} (I : MemI M) (C : Ctx) (r r' : Res M) : Prop := ∃ n, grun I C n r = r'

theorem reach_refl {M : Type} (I : MemI M) (C : Ctx) (r : Res M) : Reach I C r r := ⟨0, rfl⟩

theorem reach_trans {M : Type} {I : MemI M} {C : Ctx} {a b c : Res M} (h1 : Reach I C a b) (h2 : Reach I C b c) :
    Reach I C a c := by
  obtain ⟨n, hn⟩ := h1
  obtain ⟨m, hm⟩ := h2
  exact ⟨n + m, by rw [grun_add, hn, hm]⟩

theorem reach_step {M : Type} {I : MemI M} {C : Ctx} {a b : Res M} (h : gstep I C a = b) : Reach I C a b :=
  ⟨1, h⟩

/-- Two halted states reached from the same state are equal. -/
theorem reach_halted_unique {M : Type} {I : MemI M} {C : Ctx} {a b c : Res M} (h1 : Reach I C a b) (h2 : Reach I C a c)
    (hb : Halted b) (hc : Halted c) : b = c := by
  obtain ⟨n, hn⟩ := h1
  obtain ⟨m, hm⟩ := h2
  rcases Nat.le_total n m with h | h
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le h
    rw [grun_add, hn, grun_halted I C k b hb] at hm
    exact hm
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le h
    rw [grun_add, hm, grun_halted I C k c hc] at hn
    exact hn.symm

end MLDSA.KS.Deploy
