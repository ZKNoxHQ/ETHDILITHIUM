/- SPDX-License-Identifier: MIT
   Straight-line code of the four-way Keccak kernels: an abstract run that is checked against a list
   of nodes.

   The kernels read and write two areas of 25 words, at A and at B, and use only PUSH, DUP, SWAP, POP,
   AND, OR, XOR, NOT, SHL, SHR, MLOAD, MSTORE and the instructions of EIP-8024. A word of the run is a
   constant or the number of a node. The list of nodes is given beforehand (it is the text of the
   permutation, X4/Round.lean): `astep` checks that every operation of the code is the next node of the
   list. `arun_sound`: if a valuation `val` satisfies the nodes, the code computes these values. -/
import MLDSA.KS.Evm4
import MLDSA.KS.Deep.Eip8024
import MLDSA.KS.Inv.Read
import MLDSA.KS.Inv.Plain
import Lean.Elab.Tactic.Basic

set_option autoImplicit false

/-- Closes `a = b` with `Eq.refl a`, left to the kernel to check (the elaborator does not unfold it first). -/
elab "krfl" : tactic => do
  let g ← Lean.Elab.Tactic.getMainGoal
  g.withContext do
    let t ← Lean.instantiateMVars (← g.getType)
    match t.eq? with
    | some (_, a, _) => g.assign (← Lean.Meta.mkEqRefl a)
    | none => throwError "krfl: not an equation"

namespace X4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Deep

theorem getElem?_app {α : Type} (l R : List α) (i : Nat) (v : α) (h : l[i]? = some v) : (l ++ R)[i]? = some v := by
  have hi : i < l.length := by
    rcases Nat.lt_or_ge i l.length with h1 | h1
    · exact h1
    · rw [List.getElem?_eq_none h1] at h; cases h
  rw [List.getElem?_append_left hi, h]

theorem getD_app (l R : List Nat) (i : Nat) (h : i < l.length) : (l ++ R).getD i 0 = l.getD i 0 := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left h]

theorem set_app {α : Type} (l R : List α) (i : Nat) (v : α) (h : i < l.length) : (l ++ R).set i v = l.set i v ++ R := by
  rw [List.set_append, if_pos h]

theorem swapAt_app (l R : List Nat) (i j : Nat) (hi : i < l.length) (hj : j < l.length) :
    swapAt (l ++ R) i j = swapAt l i j ++ R := by
  unfold swapAt
  rw [getD_app l R j hj, getD_app l R i hi, set_app l R i _ hi, set_app _ R j _ (by rw [List.length_set]; exact hj)]

/-- An instruction of `Deep.DOp`, or NOT. -/
inductive XOp where
  | d (o : DOp)
  | not

def encX : XOp → List Nat
  | .d o => encD o
  | .not => [0x19]

def asmX (P : List XOp) : List Nat := P.flatMap encX

def wnot (a : Nat) : Nat := 2^256 - 1 - a

def stepX (cd : Nat → UInt8) : Result → XOp → Result
  | r, .d o => stepP cd r o
  | .running s, .not => match s.stack with
    | a :: st => .running ⟨wnot a :: st, s.mem⟩
    | [] => .failed
  | r, .not => r

def runX (cd : Nat → UInt8) (P : List XOp) (r : Result) : Result := P.foldl (stepX cd) r

theorem runX_failed (cd : Nat → UInt8) (P : List XOp) : runX cd P .failed = .failed := by
  induction P with
  | nil => rfl
  | cons o P ih => cases o <;> exact ih

theorem runX_returned (cd : Nat → UInt8) (P : List XOp) (o : List Nat) : runX cd P (.returned o) = .returned o := by
  induction P with
  | nil => rfl
  | cons o P ih => cases o <;> exact ih

def okX : XOp → Bool
  | .d o => okD o
  | .not => true

theorem encX_pos (o : XOp) : 0 < (encX o).length := by
  cases o with
  | d o => exact encD_pos o
  | not => decide

theorem segX_step (E : Env3) (d : XOp) (hd : okX d = true) (pc : Nat) (st : List Nat) (mem : Nat → Nat)
    (rds m : Nat) (hc : CodeAt E.toEnv.code pc (encX d)) (s' : State)
    (h : stepX E.toEnv.cd (.running ⟨st, mem⟩) d = .running s') :
    ∃ m', step3 E (.run ⟨pc, st, mem, rds⟩, m) = (.run ⟨pc + (encX d).length, s'.stack, s'.mem, rds⟩, m') := by
  cases d with
  | d o => exact segP_step E o hd pc st mem rds m hc s' h
  | not =>
    have h0 : E.toEnv.code pc = 0x19 := hc 0 (by simp [encX])
    simp only [stepX] at h
    split at h
    · rename_i a st1
      cases h
      refine ⟨m, ?_⟩
      apply step3_of_ext
      show ext E ⟨pc, a :: st1, mem, rds⟩ m (E.toEnv.code pc) = _
      rw [h0]; rfl
    · cases h

/-- A straight-line segment runs in Evm3 as in `runX`. -/
theorem segX_run (E : Env3) (P : List XOp) (hP : P.all okX = true) :
    ∀ (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat),
    CodeAt E.toEnv.code pc (asmX P) →
    runX E.toEnv.cd P (.running ⟨st, mem⟩) = .running ⟨st', mem'⟩ →
    ∃ m', runN3 E P.length (.run ⟨pc, st, mem, rds⟩, m) = (.run ⟨pc + (asmX P).length, st', mem', rds⟩, m') := by
  induction P with
  | nil =>
    intro pc st mem rds m st' mem' _ h
    simp only [runX, List.foldl] at h
    cases h
    exact ⟨m, by simp [runN3, asmX]⟩
  | cons d P ih =>
    intro pc st mem rds m st' mem' hc h
    simp only [List.all_cons, Bool.and_eq_true] at hP
    have e : runX E.toEnv.cd (d :: P) (.running ⟨st, mem⟩) = runX E.toEnv.cd P (stepX E.toEnv.cd (.running ⟨st, mem⟩) d) :=
      rfl
    rw [e] at h
    have hasm : asmX (d :: P) = encX d ++ asmX P := rfl
    rw [hasm] at hc
    have hc1 : CodeAt E.toEnv.code pc (encX d) := by
      intro i hi
      rw [hc i (by simp at hi ⊢; omega)]
      rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left hi]
    have hc2 : CodeAt E.toEnv.code (pc + (encX d).length) (asmX P) := by
      intro i hi
      rw [Nat.add_assoc, hc _ (by simp at hi ⊢; omega)]
      rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega),
        Nat.add_sub_cancel_left]
    cases hs : stepX E.toEnv.cd (.running ⟨st, mem⟩) d with
    | failed => rw [hs, runX_failed] at h; cases h
    | returned o => rw [hs, runX_returned] at h; cases h
    | running s1 =>
      rw [hs] at h
      obtain ⟨m1, h1⟩ := segX_step E d hP.1 pc st mem rds m hc1 s1 hs
      obtain ⟨m2, h2⟩ := ih hP.2 _ s1.stack s1.mem rds m1 st' mem' hc2 h
      refine ⟨m2, ?_⟩
      show runN3 E P.length (step3 E (.run ⟨pc, st, mem, rds⟩, m)) = _
      rw [h1, hasm, List.length_append, ← Nat.add_assoc]
      exact h2

/-- The bytes 0xfa and 0x3e and 0x53 are not in the subset, so the return data does not change. -/
theorem headX (d : XOp) (hd : okX d = true) :
    (encX d).getD 0 0 ≠ 0xfa ∧ (encX d).getD 0 0 ≠ 0x3e ∧ (encX d).getD 0 0 ≠ 0x53 := by
  cases d with
  | not => decide
  | d o =>
    cases o with
    | op o =>
      have hp := Inv.plain_of o (by simp only [okX, okD, Bool.and_eq_true] at hd; exact hd.1)
      have hb : evm1B o = true := by simp only [okX, okD, Bool.and_eq_true] at hd; exact hd.2
      cases o
      case push w v =>
        obtain ⟨hw, _⟩ := hp
        simp only [encX, encD, enc, List.map_cons, List.getD_cons_zero, u8]
        rw [Nat.mod_eq_of_lt (by omega)]; omega
      case dup k =>
        obtain ⟨h1, h2⟩ := hp
        simp only [encX, encD, enc, List.map_cons, List.getD_cons_zero, u8]
        rw [Nat.mod_eq_of_lt (by omega)]; omega
      case swap k =>
        obtain ⟨h1, h2⟩ := hp
        simp only [encX, encD, enc, List.map_cons, List.getD_cons_zero, u8]
        rw [Nat.mod_eq_of_lt (by omega)]; omega
      case ret => simp [evm1B] at hb
      case other b => simp [evm1B] at hb
      all_goals decide
    | dupn x => simp [encX, encD]
    | swapn x => simp [encX, encD]
    | exch x => simp [encX, encD]

/-- A segment in the form of Evm4: any memory size, return data unchanged. -/
theorem run_segX (E : Env3) (P : List XOp) (hP : P.all okX = true) :
    ∀ (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (st' : List Nat) (mem' : Nat → Nat),
    CodeAt E.toEnv.code pc (asmX P) →
    runX E.toEnv.cd P (.running ⟨st, mem⟩) = .running ⟨st', mem'⟩ →
    Run E ⟨pc, st, mem, rds⟩ buf ⟨pc + (asmX P).length, st', mem', rds⟩ buf := by
  induction P with
  | nil =>
    intro pc st mem rds buf st' mem' _ h
    simp only [runX, List.foldl] at h
    cases h
    exact fun m => ⟨m, reach4_refl E _⟩
  | cons d P ih =>
    intro pc st mem rds buf st' mem' hc h
    simp only [List.all_cons, Bool.and_eq_true] at hP
    have e : runX E.toEnv.cd (d :: P) (.running ⟨st, mem⟩) = runX E.toEnv.cd P (stepX E.toEnv.cd (.running ⟨st, mem⟩) d) :=
      rfl
    rw [e] at h
    have hasm : asmX (d :: P) = encX d ++ asmX P := rfl
    rw [hasm] at hc
    have hc1 : CodeAt E.toEnv.code pc (encX d) := by
      intro i hi
      rw [hc i (by simp at hi ⊢; omega)]
      rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left hi]
    have hc2 : CodeAt E.toEnv.code (pc + (encX d).length) (asmX P) := by
      intro i hi
      rw [Nat.add_assoc, hc _ (by simp at hi ⊢; omega)]
      rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega),
        Nat.add_sub_cancel_left]
    cases hs : stepX E.toEnv.cd (.running ⟨st, mem⟩) d with
    | failed => rw [hs, runX_failed] at h; cases h
    | returned o => rw [hs, runX_returned] at h; cases h
    | running s1 =>
      rw [hs] at h
      have hh := headX d hP.1
      rw [← codeAt_head _ _ _ hc1 (encX_pos d)] at hh
      have r1 : Run E ⟨pc, st, mem, rds⟩ buf ⟨pc + (encX d).length, s1.stack, s1.mem, rds⟩ buf := by
        intro m
        obtain ⟨m1, h1⟩ := segX_step E d hP.1 pc st mem rds m hc1 s1 hs
        exact ⟨m1, reach4_step (by rw [step4_plain E ⟨pc, st, mem, rds⟩ m buf hh.2.1 hh.1 hh.2.2, h1])⟩
      have r2 := ih hP.2 _ s1.stack s1.mem rds buf st' mem' hc2 h
      rw [hasm, List.length_append, ← Nat.add_assoc]
      exact run_trans r1 r2

/-! The abstract run. -/

/-- A constant or a node. -/
inductive AV where
  | c (v : Nat)
  | n (i : Nat)
deriving DecidableEq, Repr

inductive Nd where
  | not (a : AV)
  | and (a b : AV)
  | or (a b : AV)
  | xor (a b : AV)
  | shl (a b : AV)
  | shr (a b : AV)
deriving DecidableEq, Repr

def dn (val : Nat → Nat) : AV → Nat
  | .c v => v
  | .n i => val i

def ev (val : Nat → Nat) : Nd → Nat
  | .not a => wnot (dn val a)
  | .and a b => wand (dn val a) (dn val b)
  | .or a b => wor (dn val a) (dn val b)
  | .xor a b => wxor (dn val a) (dn val b)
  | .shl a b => wshl (dn val a) (dn val b)
  | .shr a b => wshr (dn val a) (dn val b)

/-- Stack, the 50 words of A and B, the number of the next node, the nodes to come. -/
structure AS where
  stack : List AV
  mem : List AV
  next : Nat
  todo : List Nd

/-- Address of slot j. -/
def adr (A B j : Nat) : Nat := if j < 25 then A + 32 * j else B + 32 * (j - 25)

def slot (A B a : Nat) : Option Nat :=
  if A ≤ a ∧ a < A + 800 then (if (a - A) % 32 = 0 then some ((a - A) / 32) else none)
  else if B ≤ a ∧ a < B + 800 then (if (a - B) % 32 = 0 then some (25 + (a - B) / 32) else none)
  else none

def swapA (l : List AV) (i j : Nat) : Option (List AV) :=
  match l[i]?, l[j]? with
  | some u, some w => some ((l.set i w).set j u)
  | _, _ => none

/-- An operation: it must be the next node. -/
def node (s : AS) (st : List AV) (nd : Nd) : Option AS :=
  match s.todo with
  | t :: ts => if t = nd then some ⟨.n s.next :: st, s.mem, s.next + 1, ts⟩ else none
  | [] => none

def astep (A B : Nat) (s : AS) : XOp → Option AS
  | .not => match s.stack with
    | a :: st => node s st (.not a)
    | _ => none
  | .d (.dupn x) => if singleOK x then
      match s.stack[decodeSingle x - 1]? with
      | some v => some { s with stack := v :: s.stack }
      | none => none
    else none
  | .d (.swapn x) => if singleOK x then
      match swapA s.stack 0 (decodeSingle x) with
      | some st => some { s with stack := st }
      | none => none
    else none
  | .d (.exch x) => if pairOK x then
      match swapA s.stack (decodePair x).1 (decodePair x).2 with
      | some st => some { s with stack := st }
      | none => none
    else none
  | .d (.op o) => match o, s.stack with
    | .push _ v, st => if v < 2^256 then some { s with stack := .c v :: st } else none
    | .dup k, st => if 1 ≤ k ∧ k ≤ 16 then
        match st[k-1]? with
        | some v => some { s with stack := v :: st }
        | none => none
      else none
    | .swap k, st => if 1 ≤ k ∧ k ≤ 16 then
        match swapA st 0 k with
        | some st' => some { s with stack := st' }
        | none => none
      else none
    | .pop, _ :: st => some { s with stack := st }
    | .and, a :: b :: st => node s st (.and a b)
    | .or, a :: b :: st => node s st (.or a b)
    | .xor, a :: b :: st => node s st (.xor a b)
    | .shl, a :: b :: st => node s st (.shl a b)
    | .shr, a :: b :: st => node s st (.shr a b)
    | .mload, .c a :: st =>
      match slot A B a with
      | some j => match s.mem[j]? with
        | some v => some { s with stack := v :: st }
        | none => none
      | none => none
    | .mstore, .c a :: v :: st =>
      match slot A B a with
      | some j => some { s with stack := st, mem := s.mem.set j v }
      | none => none
    | _, _ => none

def arun (A B : Nat) : List XOp → AS → Option AS
  | [], s => some s
  | o :: P, s => match astep A B s o with
    | some s' => arun A B P s'
    | none => none

/-- The nodes to come hold for `val`. -/
def Sat (val : Nat → Nat) (next : Nat) (todo : List Nd) : Prop :=
  ∀ k nd, todo[k]? = some nd → val (next + k) = ev val nd

/-- Constants are words. -/
def cOK : AV → Prop
  | .c v => v < 2^256
  | .n _ => True

/-- The machine state of an abstract state: `rest` below, memory `M0` outside the two areas. -/
structure Sim (A B : Nat) (val : Nat → Nat) (rest : List Nat) (M0 : Nat → Nat) (s : AS) (st : List Nat)
    (mem : Nat → Nat) : Prop where
  stk : st = s.stack.map (dn val) ++ rest
  len : s.mem.length = 50
  slots : ∀ j, j < 50 → wordAt mem (adr A B j) = dn val (s.mem.getD j (.c 0))
  out : ∀ x, ¬ (A ≤ x ∧ x < A + 800) → ¬ (B ≤ x ∧ x < B + 800) → mem x = M0 x
  bytes : ∀ x, mem x < 256
  sc : ∀ a ∈ s.stack, cOK a
  mc : ∀ a ∈ s.mem, cOK a
  sat : Sat val s.next s.todo

theorem dn_lt (val : Nat → Nat) (hv : ∀ i, val i < 2^256) (a : AV) (h : cOK a) : dn val a < 2^256 := by
  cases a with
  | c v => exact h
  | n i => exact hv i

theorem slot_sound (A B a j : Nat) (h : slot A B a = some j) : j < 50 ∧ adr A B j = a := by
  unfold slot at h
  split at h
  · split at h
    · cases h; unfold adr; constructor
      · omega
      · rw [if_pos (by omega)]; omega
    · cases h
  · split at h
    · split at h
      · cases h; unfold adr; constructor
        · omega
        · rw [if_neg (by omega)]; omega
      · cases h
    · cases h

/-- The two areas are apart. -/
def Apart (A B : Nat) : Prop := A + 800 ≤ B ∨ B + 800 ≤ A

instance (A B : Nat) : Decidable (Apart A B) := by unfold Apart; infer_instance

theorem adr_ne (A B : Nat) (hAB : Apart A B) (i j : Nat) (hi : i < 50) (hj : j < 50) (h : i ≠ j) :
    adr A B i + 32 ≤ adr A B j ∨ adr A B j + 32 ≤ adr A B i := by
  unfold adr Apart at *
  split <;> split <;> omega

theorem node_sound {A B : Nat} {val : Nat → Nat} {rest : List Nat} {M0 : Nat → Nat} {s s' : AS} {st : List Nat}
    {mem : Nat → Nat} (H : Sim A B val rest M0 s st mem) (ast : List AV) (nd : Nd) (hc : ∀ a ∈ ast, cOK a)
    (h : node s ast nd = some s') : Sim A B val rest M0 s' (ev val nd :: (ast.map (dn val) ++ rest)) mem := by
  unfold node at h
  split at h
  · rename_i t ts ht
    split at h
    · rename_i e
      cases h
      subst e
      have h0 : val s.next = ev val t := by
        have := H.sat 0 t (by rw [ht]; rfl)
        rwa [Nat.add_zero] at this
      refine ⟨?_, H.len, H.slots, H.out, H.bytes, ?_, H.mc, ?_⟩
      · simp only [List.map_cons, dn, h0, List.cons_append]
      · intro a ha
        rcases List.mem_cons.mp ha with rfl | ha
        · trivial
        · exact hc a ha
      · intro k nd hk
        have := H.sat (k + 1) nd (by rw [ht]; exact hk)
        rw [show s.next + 1 + k = s.next + (k + 1) by omega]
        exact this
    · cases h
  · cases h

theorem map_getElem? (val : Nat → Nat) (l : List AV) (rest : List Nat) (i : Nat) (v : AV) (h : l[i]? = some v) :
    (l.map (dn val) ++ rest)[i]? = some (dn val v) :=
  getElem?_app _ rest i _ (by rw [List.getElem?_map, h]; rfl)

theorem swapA_sound (val : Nat → Nat) (l l' : List AV) (rest : List Nat) (i j : Nat) (h : swapA l i j = some l') :
    swapAt (l.map (dn val) ++ rest) i j = l'.map (dn val) ++ rest ∧ (∀ a ∈ l', a ∈ l) ∧
    (∃ u, (l.map (dn val) ++ rest)[i]? = some u) ∧ (∃ u, (l.map (dn val) ++ rest)[j]? = some u) := by
  unfold swapA at h
  split at h
  · rename_i u w hu hw
    cases h
    have li := lt_of_getElem? l _ _ hu
    have lj := lt_of_getElem? l _ _ hw
    refine ⟨?_, ?_, ⟨_, map_getElem? val l rest i u hu⟩, ⟨_, map_getElem? val l rest j w hw⟩⟩
    · rw [swapAt_app _ _ _ _ (by simpa using li) (by simpa using lj)]
      unfold swapAt
      rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_map, hu, hw]
      simp [List.map_set]
    · intro a ha
      rcases List.mem_or_eq_of_mem_set ha with ha | rfl
      · rcases List.mem_or_eq_of_mem_set ha with ha | rfl
        · exact ha
        · exact List.mem_of_getElem? hw
      · exact List.mem_of_getElem? hu
  · cases h

theorem mstore_byte (M : Nat → Nat) (hM : ∀ x, M x < 256) (a v x : Nat) : mstore M a v x < 256 := by
  unfold mstore; split
  · exact Nat.mod_lt _ (by decide)
  · exact hM x

theorem wordAt_apart (m : Nat → Nat) (a v b : Nat) (h : a + 32 ≤ b ∨ b + 32 ≤ a) :
    wordAt (mstore m a v) b = wordAt m b := by
  rw [wordAt_eq, wordAt_eq]
  apply wordN_congr
  intro i _
  unfold mstore
  rw [if_neg (by omega)]

theorem astep_sound (cd : Nat → UInt8) (A B : Nat) (hAB : Apart A B) (val : Nat → Nat) (hv : ∀ i, val i < 2^256)
    (rest : List Nat) (M0 : Nat → Nat) (s s' : AS) (o : XOp) (st : List Nat) (mem : Nat → Nat)
    (H : Sim A B val rest M0 s st mem) (h : astep A B s o = some s') :
    ∃ st' mem', stepX cd (.running ⟨st, mem⟩) o = .running ⟨st', mem'⟩ ∧ Sim A B val rest M0 s' st' mem' := by
  have hst := H.stk
  cases o with
  | not =>
    simp only [astep] at h
    split at h
    · rename_i a ast e
      refine ⟨_, mem, ?_, node_sound H ast _ (fun x hx => H.sc x (by rw [e]; simp [hx])) h⟩
      rw [hst, e]; rfl
    · cases h
  | d o =>
    cases o with
    | dupn x =>
      simp only [astep] at h
      split at h
      · rename_i hok
        split at h
        · rename_i v hx
          cases h
          refine ⟨dn val v :: st, mem, ?_, ⟨?_, H.len, H.slots, H.out, H.bytes, ?_, H.mc, H.sat⟩⟩
          · simp only [stepX, stepP, if_pos hok]
            rw [hst, map_getElem? val s.stack rest _ v hx]
          · rw [hst]; rfl
          · intro a ha
            rcases List.mem_cons.mp ha with rfl | ha
            · exact H.sc _ (List.mem_of_getElem? hx)
            · exact H.sc _ ha
        · cases h
      · cases h
    | swapn x =>
      simp only [astep] at h
      split at h
      · rename_i hok
        split at h
        · rename_i l hx
          cases h
          obtain ⟨e1, e2, _, ⟨u, e4⟩⟩ := swapA_sound val s.stack l rest _ _ hx
          refine ⟨l.map (dn val) ++ rest, mem, ?_, ⟨rfl, H.len, H.slots, H.out, H.bytes, ?_, H.mc, H.sat⟩⟩
          · simp only [stepX, stepP, if_pos hok]
            rw [hst, e4, ← e1]
          · exact fun a ha => H.sc a (e2 a ha)
        · cases h
      · cases h
    | exch x =>
      simp only [astep] at h
      split at h
      · rename_i hok
        split at h
        · rename_i l hx
          cases h
          obtain ⟨e1, e2, ⟨u3, e3⟩, ⟨u, e4⟩⟩ := swapA_sound val s.stack l rest _ _ hx
          refine ⟨l.map (dn val) ++ rest, mem, ?_, ⟨rfl, H.len, H.slots, H.out, H.bytes, ?_, H.mc, H.sat⟩⟩
          · simp only [stepX, stepP, if_pos hok]
            rw [hst, e3, e4, ← e1]
          · exact fun a ha => H.sc a (e2 a ha)
        · cases h
      · cases h
    | op o =>
      simp only [astep] at h
      split at h
      · -- push
        rename_i ast w v
        split at h
        · rename_i hlt
          cases h
          refine ⟨v :: st, mem, rfl, ⟨by rw [hst]; rfl, H.len, H.slots, H.out, H.bytes, ?_, H.mc, H.sat⟩⟩
          intro a ha
          rcases List.mem_cons.mp ha with rfl | ha
          · exact hlt
          · exact H.sc _ ha
        · cases h
      · -- dup
        rename_i ast k
        split at h
        · rename_i hk
          split at h
          · rename_i v hx
            cases h
            refine ⟨dn val v :: st, mem, ?_, ⟨?_, H.len, H.slots, H.out, H.bytes, ?_, H.mc, H.sat⟩⟩
            · simp only [stepX, stepP, step, if_pos hk]
              rw [hst, map_getElem? val s.stack rest _ v hx]
            · rw [hst]; rfl
            · intro a ha
              rcases List.mem_cons.mp ha with rfl | ha
              · exact H.sc _ (List.mem_of_getElem? hx)
              · exact H.sc _ ha
          · cases h
        · cases h
      · -- swap
        rename_i ast k
        split at h
        · rename_i hk
          split at h
          · rename_i l hx
            cases h
            obtain ⟨e1, e2, ⟨u3, e3⟩, ⟨u, e4⟩⟩ := swapA_sound val s.stack l rest _ _ hx
            refine ⟨l.map (dn val) ++ rest, mem, ?_, ⟨rfl, H.len, H.slots, H.out, H.bytes, ?_, H.mc, H.sat⟩⟩
            · rw [hst, ← e1]
              generalize s.stack.map (dn val) ++ rest = W at e3 e4
              cases W with
              | nil => simp at e3
              | cons a W =>
                obtain ⟨j, rfl⟩ : ∃ j, k = j + 1 := ⟨k - 1, by omega⟩
                simp only [stepX, stepP, step, if_pos hk, e4]
                simp only [swapAt, List.getD_eq_getElem?_getD, e4, List.set_cons_zero, List.set_cons_succ,
                  List.getElem?_cons_zero, Option.getD_some, Nat.add_sub_cancel]
            · exact fun a ha => H.sc a (e2 a ha)
          · cases h
        · cases h
      · -- pop
        rename_i a ast e
        cases h
        refine ⟨ast.map (dn val) ++ rest, mem, by rw [hst, e]; rfl,
          ⟨rfl, H.len, H.slots, H.out, H.bytes, fun x hx => H.sc x (by rw [e]; simp [hx]), H.mc, H.sat⟩⟩
      · rename_i a b ast e
        exact ⟨_, mem, by rw [hst, e]; rfl, node_sound H ast _ (fun x hx => H.sc x (by rw [e]; simp [hx])) h⟩
      · rename_i a b ast e
        exact ⟨_, mem, by rw [hst, e]; rfl, node_sound H ast _ (fun x hx => H.sc x (by rw [e]; simp [hx])) h⟩
      · rename_i a b ast e
        exact ⟨_, mem, by rw [hst, e]; rfl, node_sound H ast _ (fun x hx => H.sc x (by rw [e]; simp [hx])) h⟩
      · rename_i a b ast e
        exact ⟨_, mem, by rw [hst, e]; rfl, node_sound H ast _ (fun x hx => H.sc x (by rw [e]; simp [hx])) h⟩
      · rename_i a b ast e
        exact ⟨_, mem, by rw [hst, e]; rfl, node_sound H ast _ (fun x hx => H.sc x (by rw [e]; simp [hx])) h⟩
      · -- mload
        rename_i a ast e
        split at h
        · rename_i j hj
          split at h
          · rename_i v hx
            cases h
            obtain ⟨j50, ha⟩ := slot_sound A B a j hj
            have hr := H.slots j j50
            rw [ha, List.getD_eq_getElem?_getD, hx, Option.getD_some] at hr
            refine ⟨dn val v :: (ast.map (dn val) ++ rest), mem, ?_,
              ⟨rfl, H.len, H.slots, H.out, H.bytes, ?_, H.mc, H.sat⟩⟩
            · rw [hst, e, ← hr]; rfl
            · intro x hx'
              rcases List.mem_cons.mp hx' with rfl | hx'
              · exact H.mc _ (List.mem_of_getElem? hx)
              · exact H.sc x (by rw [e]; simp [hx'])
          · cases h
        · cases h
      · -- mstore
        rename_i a v ast e
        split at h
        · rename_i j hj
          cases h
          obtain ⟨j50, ha⟩ := slot_sound A B a j hj
          have hvc : cOK v := H.sc v (by rw [e]; simp)
          refine ⟨ast.map (dn val) ++ rest, mstore mem a (dn val v), by rw [hst, e]; rfl,
            ⟨rfl, by rw [List.length_set]; exact H.len, ?_, ?_, mstore_byte _ H.bytes _ _,
              fun x hx => H.sc x (by rw [e]; simp [hx]), ?_, H.sat⟩⟩
          · intro i hi
            rw [List.getD_eq_getElem?_getD, List.getElem?_set]
            by_cases hij : j = i
            · subst hij
              rw [if_pos rfl, if_pos (by rw [H.len]; exact hi), ha, Inv.wordAt_mstore_same]
              exact Nat.mod_eq_of_lt (dn_lt val hv v hvc)
            · rw [if_neg hij, ← List.getD_eq_getElem?_getD, ← H.slots i hi, ← ha]
              exact wordAt_apart _ _ _ _ (adr_ne A B hAB j i j50 hi hij)
          · intro x h1 h2
            rw [← H.out x h1 h2]
            unfold mstore
            rw [if_neg]
            have : A ≤ a ∧ a + 32 ≤ A + 800 ∨ B ≤ a ∧ a + 32 ≤ B + 800 := by
              rw [← ha]; unfold adr; split <;> omega
            omega
          · intro x hx
            rcases List.mem_or_eq_of_mem_set hx with hx | rfl
            · exact H.mc x hx
            · exact hvc
        · cases h
      · cases h

theorem arun_sound (cd : Nat → UInt8) (A B : Nat) (hAB : Apart A B) (val : Nat → Nat) (hv : ∀ i, val i < 2^256)
    (rest : List Nat) (M0 : Nat → Nat) (P : List XOp) : ∀ (s s' : AS) (st : List Nat) (mem : Nat → Nat),
    Sim A B val rest M0 s st mem → arun A B P s = some s' →
    ∃ st' mem', runX cd P (.running ⟨st, mem⟩) = .running ⟨st', mem'⟩ ∧ Sim A B val rest M0 s' st' mem' := by
  induction P with
  | nil => intro s s' st mem H h; cases h; exact ⟨st, mem, rfl, H⟩
  | cons o P ih =>
    intro s s' st mem H h
    simp only [arun] at h
    split at h
    · rename_i s1 hs
      obtain ⟨st1, mem1, e1, H1⟩ := astep_sound cd A B hAB val hv rest M0 s s1 o st mem H hs
      obtain ⟨st2, mem2, e2, H2⟩ := ih s1 s' st1 mem1 H1 h
      exact ⟨st2, mem2, by show runX cd P (stepX cd _ o) = _; rw [e1]; exact e2, H2⟩
    · cases h

/-- A checked segment runs. -/
theorem arun_run (E : Env3) (A B : Nat) (hAB : Apart A B) (val : Nat → Nat) (hv : ∀ i, val i < 2^256)
    (rest : List Nat) (M0 : Nat → Nat) (P : List XOp) (hP : P.all okX = true) (s s' : AS) (st : List Nat)
    (mem : Nat → Nat) (pc rds : Nat) (buf : List Nat) (H : Sim A B val rest M0 s st mem)
    (h : arun A B P s = some s') (hc : CodeAt E.toEnv.code pc (asmX P)) :
    ∃ st' mem', Run E ⟨pc, st, mem, rds⟩ buf ⟨pc + (asmX P).length, st', mem', rds⟩ buf ∧
      Sim A B val rest M0 s' st' mem' := by
  obtain ⟨st', mem', e, H'⟩ := arun_sound E.toEnv.cd A B hAB val hv rest M0 P s s' st mem H h
  exact ⟨st', mem', run_segX E P hP pc st mem rds buf st' mem' hc e, H'⟩

end X4
