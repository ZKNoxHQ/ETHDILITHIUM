/- SPDX-License-Identifier: MIT
   L16c: symbolic run of straight-line EIP-8024 code to expression trees.

   A program is a list of template items `TI`: an instruction (`DOp`), or the PUSH28 of the key constant of
   (point n, row i, column j), whose value is a parameter `C n i j`. `symRun` runs a program on a stack of
   expressions `Ex` (leaves: stack inputs, calldata words, initial memory words, key constants, literals) and
   records the stores. `symRun_sound`: for every key C, calldata and memory, the code runs (`runP`) as the
   expressions evaluate. MULMOD is accepted only modulo 2^224 + 1, CALLDATALOAD, MLOAD and MSTORE only at a
   literal address, and MLOAD only of a word that no earlier store of the run touches. -/
import MLDSA.KS.Deep.Abs
import MLDSA.KS.Mem
set_option autoImplicit false

namespace L16c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm3 MLDSA.KS.Deep

/-- 2^224 + 1. -/
def NPv : Nat := 26959946667150639794667015087019630673637144422540572481103610249217

/-- Expressions. `bin o a b`: the binary opcode o with a on top (SUB: a - b, SHL/SHR: shift by a). -/
inductive Ex where
  | inp (i : Nat)
  | cd (a : Nat)
  | ld (a : Nat)
  | key (n i j : Nat)
  | k (c : Nat)
  | bin (o : Nat) (a b : Ex)
  | mm (a b : Ex)
deriving Repr

/-- The values of the leaves. -/
structure Env where
  inp : Nat → Nat
  cdw : Nat → Nat
  mw : Nat → Nat
  C : Nat → Nat → Nat → Nat

def binop (o a b : Nat) : Nat :=
  if o = 0x01 then wadd a b else if o = 0x02 then wmul a b else if o = 0x03 then wsub a b
  else if o = 0x06 then wmod a b else if o = 0x16 then wand a b else if o = 0x17 then wor a b
  else if o = 0x18 then wxor a b else if o = 0x1b then wshl a b else if o = 0x1c then wshr a b else 0

def Ex.eval (V : Env) : Ex → Nat
  | .inp i => V.inp i
  | .cd a => V.cdw a
  | .ld a => V.mw a
  | .key n i j => V.C n i j
  | .k c => c
  | .bin o a b => binop o (a.eval V) (b.eval V)
  | .mm a b => wmulmod (a.eval V) (b.eval V) NPv

/-- Template items. -/
inductive TI where
  | d (x : DOp)
  | key (n i j : Nat)

def TI.inst (C : Nat → Nat → Nat → Nat) : TI → DOp
  | .d x => x
  | .key n i j => .op (.push 28 (C n i j))

/-- Symbolic stack (top first) and stores (last first). -/
structure SS where
  st : List Ex
  sto : List (Nat × Ex)

def binOfOp : Op → Option Nat
  | .add => some 0x01 | .mul => some 0x02 | .sub => some 0x03 | .mod => some 0x06
  | .and => some 0x16 | .or => some 0x17 | .xor => some 0x18 | .shl => some 0x1b | .shr => some 0x1c
  | _ => none

def swapG (l : List Ex) (i j : Nat) : List Ex := (l.set i (l.getD j (.k 0))).set j (l.getD i (.k 0))

/-- No store of the list touches the word at a. -/
def farB (sto : List (Nat × Ex)) (a : Nat) : Bool := sto.all fun p => decide (p.1 + 32 ≤ a ∨ a + 32 ≤ p.1)

def sop (s : SS) : Op → Option SS
  | .push _ c => some ⟨.k c :: s.st, s.sto⟩
  | .dup k =>
    if 1 ≤ k ∧ k ≤ 16 then
      match s.st[k-1]? with
      | some a => some ⟨a :: s.st, s.sto⟩
      | none => none
    else none
  | .swap k =>
    if 1 ≤ k ∧ k ≤ 16 then
      match s.st, s.st[k]? with
      | a :: rest, some b => some ⟨b :: rest.set (k-1) a, s.sto⟩
      | _, _ => none
    else none
  | .pop =>
    match s.st with
    | _ :: r => some ⟨r, s.sto⟩
    | [] => none
  | .mulmod =>
    match s.st with
    | a :: b :: .k m :: r => if m = NPv then some ⟨.mm a b :: r, s.sto⟩ else none
    | _ => none
  | .cdl =>
    match s.st with
    | .k a :: r => some ⟨.cd a :: r, s.sto⟩
    | _ => none
  | .mload =>
    match s.st with
    | .k a :: r => if farB s.sto a then some ⟨.ld a :: r, s.sto⟩ else none
    | _ => none
  | .mstore =>
    match s.st with
    | .k a :: x :: r => some ⟨r, (a, x) :: s.sto⟩
    | _ => none
  | o =>
    match binOfOp o, s.st with
    | some b, x :: y :: r => some ⟨.bin b x y :: r, s.sto⟩
    | _, _ => none

def sstep (s : SS) : TI → Option SS
  | .key n i j => some ⟨.key n i j :: s.st, s.sto⟩
  | .d (.op o) => sop s o
  | .d (.dupn x) =>
    if singleOK x then
      match s.st[decodeSingle x - 1]? with
      | some a => some ⟨a :: s.st, s.sto⟩
      | none => none
    else none
  | .d (.swapn x) =>
    if singleOK x ∧ decodeSingle x < s.st.length then some ⟨swapG s.st 0 (decodeSingle x), s.sto⟩ else none
  | .d (.exch x) =>
    if pairOK x ∧ (decodePair x).1 < s.st.length ∧ (decodePair x).2 < s.st.length then
      some ⟨swapG s.st (decodePair x).1 (decodePair x).2, s.sto⟩
    else none

def symRun : SS → List TI → Option SS
  | s, [] => some s
  | s, d :: P =>
    match sstep s d with
    | some s' => symRun s' P
    | none => none

/-! Soundness. -/

/-- The stores of a symbolic state, evaluated, in the order they are made. -/
def stoV (V : Env) (sto : List (Nat × Ex)) : List (Nat × Nat) := sto.reverse.map fun p => (p.1, p.2.eval V)

/-- The concrete state of a symbolic state from the memory m0. -/
def conc (V : Env) (m0 : Nat → Nat) (s : SS) : Result :=
  .running ⟨s.st.map (Ex.eval V), mstoreAll m0 (stoV V s.sto)⟩

theorem wordAt_mstore_far (m : Nat → Nat) (a V b : Nat) (h : b + 32 ≤ a ∨ a + 32 ≤ b) :
    wordAt (mstore m a V) b = wordAt m b := by
  rw [wordAt_eq, wordAt_eq]
  apply wordN_congr
  intro i hi
  unfold mstore
  rw [if_neg (by omega)]

theorem wordAt_mstoreAll_far (L : List (Nat × Nat)) (b : Nat) (h : ∀ p ∈ L, p.1 + 32 ≤ b ∨ b + 32 ≤ p.1) :
    ∀ m : Nat → Nat, wordAt (mstoreAll m L) b = wordAt m b := by
  induction L with
  | nil => intro m; rfl
  | cons p L ih =>
    intro m
    show wordAt (mstoreAll (mstore m p.1 p.2) L) b = _
    rw [ih (fun r hr => h r (List.mem_cons_of_mem _ hr)), wordAt_mstore_far m p.1 p.2 b (h p List.mem_cons_self).symm]

theorem farB_sound (V : Env) (sto : List (Nat × Ex)) (a : Nat) (h : farB sto a = true) :
    ∀ p ∈ stoV V sto, p.1 + 32 ≤ a ∨ a + 32 ≤ p.1 := by
  intro p hp
  unfold stoV at hp
  rw [List.mem_map] at hp
  obtain ⟨q, hq, rfl⟩ := hp
  have := List.all_eq_true.mp h q (List.mem_reverse.mp hq)
  simpa using this

theorem stoV_cons (V : Env) (a : Nat) (x : Ex) (sto : List (Nat × Ex)) :
    stoV V ((a, x) :: sto) = stoV V sto ++ [(a, x.eval V)] := by
  simp [stoV]

theorem mstoreAll_snoc (m : Nat → Nat) (L : List (Nat × Nat)) (a v : Nat) :
    mstoreAll m (L ++ [(a, v)]) = mstore (mstoreAll m L) a v := by
  unfold mstoreAll; rw [List.foldl_append]; rfl

theorem getElem?_map' {α β : Type} (f : α → β) (l : List α) (i : Nat) : (l.map f)[i]? = (l[i]?).map f := by
  simp

theorem swapG_map (V : Env) (l : List Ex) (i j : Nat) (hi : i < l.length) (hj : j < l.length) :
    (swapG l i j).map (Ex.eval V) = swapAt (l.map (Ex.eval V)) i j := by
  unfold swapG swapAt
  rw [List.map_set, List.map_set]
  congr 1
  · congr 1
    rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, getElem?_map', List.getElem?_eq_getElem hj]
    rfl
  · rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, getElem?_map', List.getElem?_eq_getElem hi]
    rfl

theorem step_bin (cd : Nat → UInt8) (o : Op) (b : Nat) (hb : binOfOp o = some b) (x y : Nat) (r : List Nat)
    (mem : Nat → Nat) : stepP cd (.running ⟨x :: y :: r, mem⟩) (.op o) = .running ⟨binop b x y :: r, mem⟩ := by
  cases o <;> simp [binOfOp] at hb <;> subst hb <;> rfl

/-- One step. -/
theorem sstep_sound (cd : Nat → UInt8) (V : Env) (m0 : Nat → Nat) (hcd : ∀ a, V.cdw a = cdword cd a)
    (hmw : ∀ a, V.mw a = wordAt m0 a) (s s' : SS) (t : TI) (h : sstep s t = some s') :
    stepP cd (conc V m0 s) (t.inst V.C) = conc V m0 s' := by
  obtain ⟨st, sto⟩ := s
  cases t with
  | key n i j => simp only [sstep] at h; cases h; rfl
  | d x =>
  cases x with
  | op o =>
    cases o with
    | push w v => simp only [sstep, sop] at h; cases h; rfl
    | dup k =>
      simp only [sstep, sop] at h
      by_cases hk : 1 ≤ k ∧ k ≤ 16
      · rw [if_pos hk] at h
        cases hv : st[k-1]? with
        | none => rw [hv] at h; cases h
        | some a =>
          rw [hv] at h; cases h
          simp only [conc, TI.inst, stepP, step]
          rw [if_pos hk, getElem?_map', hv]; rfl
      · rw [if_neg hk] at h; cases h
    | swap k =>
      simp only [sstep, sop] at h
      by_cases hk : 1 ≤ k ∧ k ≤ 16
      · rw [if_pos hk] at h
        rcases st with _ | ⟨a, rest⟩
        · cases h
        · cases hb : (a :: rest)[k]? with
          | none => rw [hb] at h; cases h
          | some b =>
            rw [hb] at h; cases h
            simp only [conc, TI.inst, stepP, step]
            rw [if_pos hk]
            simp only [List.map_cons]
            rw [← List.map_cons, getElem?_map', hb]
            simp [List.map_set]
      · rw [if_neg hk] at h; cases h
    | pop =>
      rcases st with _ | ⟨a, r⟩ <;> simp only [sstep, sop] at h <;> cases h
      rfl
    | mulmod =>
      rcases st with _ | ⟨a, _ | ⟨b, _ | ⟨m, r⟩⟩⟩ <;> simp only [sstep, sop] at h <;> try cases h
      cases m <;> simp only at h <;> try cases h
      rename_i c
      by_cases hc : c = NPv
      · rw [if_pos hc] at h; cases h; subst hc
        simp only [conc, TI.inst, stepP, step, List.map_cons, Ex.eval]
      · rw [if_neg hc] at h; cases h
    | cdl =>
      rcases st with _ | ⟨a, r⟩ <;> simp only [sstep, sop] at h <;> try cases h
      cases a <;> simp only at h <;> try cases h
      simp only [conc, TI.inst, stepP, step, List.map_cons, Ex.eval, hcd]
    | mload =>
      rcases st with _ | ⟨a, r⟩ <;> simp only [sstep, sop] at h <;> try cases h
      cases a <;> simp only at h <;> try cases h
      rename_i c
      split at h
      · rename_i hf
        cases h
        simp only [conc, TI.inst, stepP, step, List.map_cons, Ex.eval, hmw]
        rw [wordAt_mstoreAll_far _ c (farB_sound V sto c hf)]
      · cases h
    | mstore =>
      rcases st with _ | ⟨a, _ | ⟨x, r⟩⟩ <;> simp only [sstep, sop] at h <;> try cases h
      cases a <;> simp only at h <;> try cases h
      simp only [conc, TI.inst, stepP, step, List.map_cons, Ex.eval, stoV_cons, mstoreAll_snoc]
    | ret => simp [sstep, sop, binOfOp] at h
    | other b => simp [sstep, sop, binOfOp] at h
    | _ =>
      rcases st with _ | ⟨x, _ | ⟨y, r⟩⟩ <;> simp only [sstep, sop, binOfOp] at h <;> cases h
      all_goals
        simp only [conc, TI.inst, List.map_cons]
        rw [step_bin cd _ _ rfl]
        rfl
  | dupn x =>
    simp only [sstep] at h
    by_cases hok : singleOK x
    · rw [if_pos hok] at h
      cases hv : st[decodeSingle x - 1]? with
      | none => rw [hv] at h; cases h
      | some a =>
        rw [hv] at h; cases h
        simp only [conc, TI.inst, stepP]
        rw [if_pos hok, getElem?_map', hv]; rfl
    · rw [if_neg hok] at h; cases h
  | swapn x =>
    simp only [sstep] at h
    by_cases hok : singleOK x ∧ decodeSingle x < st.length
    · rw [if_pos hok] at h
      cases h
      simp only [conc, TI.inst, stepP]
      rw [if_pos hok.1, getElem?_map', List.getElem?_eq_getElem hok.2]
      simp only [Option.map_some]
      rw [swapG_map _ _ _ _ (Nat.lt_of_le_of_lt (Nat.zero_le _) hok.2) hok.2]
    · rw [if_neg hok] at h; cases h
  | exch x =>
    simp only [sstep] at h
    by_cases hok : pairOK x ∧ (decodePair x).1 < st.length ∧ (decodePair x).2 < st.length
    · rw [if_pos hok] at h
      cases h
      simp only [conc, TI.inst, stepP]
      rw [if_pos hok.1, getElem?_map', getElem?_map', List.getElem?_eq_getElem hok.2.1,
        List.getElem?_eq_getElem hok.2.2]
      simp only [Option.map_some]
      rw [swapG_map _ _ _ _ hok.2.1 hok.2.2]
    · rw [if_neg hok] at h; cases h

theorem symRun_sound (cd : Nat → UInt8) (V : Env) (m0 : Nat → Nat) (hcd : ∀ a, V.cdw a = cdword cd a)
    (hmw : ∀ a, V.mw a = wordAt m0 a) (P : List TI) :
    ∀ (s s' : SS), symRun s P = some s' → runP cd (P.map (TI.inst V.C)) (conc V m0 s) = conc V m0 s' := by
  induction P with
  | nil => intro s s' h; simp only [symRun] at h; cases h; rfl
  | cons t P ih =>
    intro s s' h
    simp only [symRun] at h
    split at h
    · rename_i s1 h1
      show runP cd (P.map (TI.inst V.C)) (stepP cd (conc V m0 s) (t.inst V.C)) = _
      rw [sstep_sound cd V m0 hcd hmw s s1 t h1]
      exact ih s1 s' h
    · cases h

end L16c
