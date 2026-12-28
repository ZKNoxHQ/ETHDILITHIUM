/- SPDX-License-Identifier: MIT
   L16b: straight-line code with EIP-8024 moves as a program of operations on numbered values.

   `symRun` runs a list of `DOp` (MLDSA/KS/Deep/Eip8024.lean) on a stack of symbolic operands: a
   PUSH gives a literal, DUP/SWAP/DUPN/SWAPN/EXCHANGE move operands, and an operation gives a new
   value numbered in order, recorded in a trace of primitive operations `PI`. `symRun_sound`: the
   code runs in the straight-line model (`runP`) as the trace evaluates (`evalL`).

   The reference programs of sring/gen.py are lists of `AIns` (its abstract instructions:
   `imm`, `bin`, `phaseu`, `smul`, `rotbin`, `pmul`, `mload`, `mstore`, `accum`); `lowerA` writes
   each as the operations that sring/gen.py `run` computes, in the order of the code:
   phaseu(op, a, b) = LOU & ((HI & op(a, b)) * q), smul(x, c) = mulmod(c, x, NP), ... -/
import MLDSA.KS.Deep.Abs
set_option autoImplicit false

namespace L16b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm3 MLDSA.KS.Deep

/-- An operand: the value numbered i, or a literal. -/
inductive Arg where
  | v (i : Nat)
  | k (c : Nat)
deriving DecidableEq, Repr

/-- A primitive operation. `bin o a b`: the binary opcode o with a on top of the stack (SUB: a - b,
    SHL/SHR: shift by a). `mm a b n`: MULMOD. `ld a`: MLOAD. `st a x`: MSTORE of x at a. -/
inductive PI where
  | bin (o : Nat) (a b : Arg)
  | mm (a b n : Arg)
  | ld (a : Arg)
  | st (a x : Arg)
deriving DecidableEq, Repr

def q : Nat := 8380417

/-- The abstract instructions of sring/gen.py. The residents HI, LOU, NP are the values 0, 1, 2.
    `imm o x c`: o(c, x) (the constant on top); `bin o a b`: o(a, b); `accum acc x`: acc | x;
    `smul x c`: mulmod(c, x, NP); `phaseu o a b`: LOU & ((HI & o(a, b)) * q);
    `rotbin o a b c`: mulmod(c, o(a, b), NP); `pmul o a b c`: mulmod(c, phaseu(o, a, b), NP). -/
inductive AIns where
  | mload (addr : Nat)
  | mstore (x addr : Nat)
  | imm (o x : Nat) (c : Arg)
  | bin (o a : Nat) (b : Arg)
  | accum (acc x : Nat)
  | smul (x : Nat) (c : Arg)
  | phaseu (o a b : Nat)
  | rotbin (o a b : Nat) (c : Arg)
  | pmul (o a b : Nat) (c : Arg)
deriving DecidableEq, Repr

/-- The operations of an abstract instruction whose first new value is numbered n. -/
def lowerA (n : Nat) : AIns → List PI
  | .mload addr => [.ld (.k addr)]
  | .mstore x addr => [.st (.k addr) (.v x)]
  | .imm o x c => [.bin o c (.v x)]
  | .bin o a b => [.bin o (.v a) b]
  | .accum acc x => [.bin 0x17 (.v acc) (.v x)]
  | .smul x c => [.mm c (.v x) (.v 2)]
  | .phaseu o a b => [.bin o (.v a) (.v b), .bin 0x16 (.v 0) (.v n), .bin 2 (.k q) (.v (n + 1)),
      .bin 0x16 (.v 1) (.v (n + 2))]
  | .rotbin o a b c => [.bin o (.v a) (.v b), .mm c (.v n) (.v 2)]
  | .pmul o a b c => [.bin o (.v a) (.v b), .bin 0x16 (.v 0) (.v n), .bin 2 (.k q) (.v (n + 1)),
      .bin 0x16 (.v 1) (.v (n + 2)), .mm c (.v (n + 3)) (.v 2)]

/-- The number of values an operation makes. -/
def defs : PI → Nat
  | .st _ _ => 0
  | _ => 1

def defsL : List PI → Nat
  | [] => 0
  | p :: l => defs p + defsL l

def lowerAll : Nat → List AIns → List PI
  | _, [] => []
  | n, a :: r => lowerA n a ++ lowerAll (n + defsL (lowerA n a)) r

/-! Semantics. -/

def binop (o a b : Nat) : Nat :=
  if o = 0x01 then wadd a b else if o = 0x02 then wmul a b else if o = 0x03 then wsub a b
  else if o = 0x06 then wmod a b else if o = 0x16 then wand a b else if o = 0x17 then wor a b
  else if o = 0x18 then wxor a b else if o = 0x1b then wshl a b else if o = 0x1c then wshr a b else 0

def aval (ρ : Nat → Nat) : Arg → Nat
  | .v i => ρ i
  | .k c => c

def upd (ρ : Nat → Nat) (n x : Nat) : Nat → Nat := fun i => if i = n then x else ρ i

/-- Values, memory, the number of the next value. -/
structure CS where
  ρ : Nat → Nat
  mem : Nat → Nat
  n : Nat

def evalPI (c : CS) : PI → CS
  | .bin o a b => ⟨upd c.ρ c.n (binop o (aval c.ρ a) (aval c.ρ b)), c.mem, c.n + 1⟩
  | .mm a b m => ⟨upd c.ρ c.n (wmulmod (aval c.ρ a) (aval c.ρ b) (aval c.ρ m)), c.mem, c.n + 1⟩
  | .ld a => ⟨upd c.ρ c.n (wordAt c.mem (aval c.ρ a)), c.mem, c.n + 1⟩
  | .st a x => ⟨c.ρ, mstore c.mem (aval c.ρ a) (aval c.ρ x), c.n⟩

def evalL (c : CS) (l : List PI) : CS := l.foldl evalPI c

theorem evalL_append (c : CS) (a b : List PI) : evalL c (a ++ b) = evalL (evalL c a) b := List.foldl_append

theorem evalL_n (c : CS) (l : List PI) : (evalL c l).n = c.n + defsL l := by
  induction l generalizing c with
  | nil => simp [evalL, defsL]
  | cons p l ih =>
    show (evalL (evalPI c p) l).n = _
    rw [ih]
    cases p <;> simp [evalPI, defsL, defs] <;> omega

/-! Symbolic run. -/

/-- Symbolic stack (top first), number of the next value, trace (last operation first). -/
structure SS where
  st : List Arg
  n : Nat
  tr : List PI
deriving DecidableEq

def binOfOp : Op → Option Nat
  | .add => some 0x01 | .mul => some 0x02 | .sub => some 0x03 | .mod => some 0x06
  | .and => some 0x16 | .or => some 0x17 | .xor => some 0x18 | .shl => some 0x1b | .shr => some 0x1c
  | _ => none

def swapG (l : List Arg) (i j : Nat) : List Arg := (l.set i (l.getD j (.k 0))).set j (l.getD i (.k 0))

def sop (s : SS) : Op → Option SS
  | .push _ c => some ⟨.k c :: s.st, s.n, s.tr⟩
  | .dup k =>
    if 1 ≤ k ∧ k ≤ 16 then
      match s.st[k-1]? with
      | some a => some ⟨a :: s.st, s.n, s.tr⟩
      | none => none
    else none
  | .swap k =>
    if 1 ≤ k ∧ k ≤ 16 then
      match s.st, s.st[k]? with
      | a :: rest, some b => some ⟨b :: rest.set (k-1) a, s.n, s.tr⟩
      | _, _ => none
    else none
  | .pop =>
    match s.st with
    | _ :: r => some ⟨r, s.n, s.tr⟩
    | [] => none
  | .mulmod =>
    match s.st with
    | a :: b :: m :: r => some ⟨.v s.n :: r, s.n + 1, .mm a b m :: s.tr⟩
    | _ => none
  | .mload =>
    match s.st with
    | a :: r => some ⟨.v s.n :: r, s.n + 1, .ld a :: s.tr⟩
    | _ => none
  | .mstore =>
    match s.st with
    | a :: x :: r => some ⟨r, s.n, .st a x :: s.tr⟩
    | _ => none
  | o =>
    match binOfOp o, s.st with
    | some b, x :: y :: r => some ⟨.v s.n :: r, s.n + 1, .bin b x y :: s.tr⟩
    | _, _ => none

def sstep (s : SS) : DOp → Option SS
  | .op o => sop s o
  | .dupn x =>
    if singleOK x then
      match s.st[decodeSingle x - 1]? with
      | some a => some ⟨a :: s.st, s.n, s.tr⟩
      | none => none
    else none
  | .swapn x =>
    if singleOK x ∧ decodeSingle x < s.st.length then some ⟨swapG s.st 0 (decodeSingle x), s.n, s.tr⟩ else none
  | .exch x =>
    if pairOK x ∧ (decodePair x).1 < s.st.length ∧ (decodePair x).2 < s.st.length then
      some ⟨swapG s.st (decodePair x).1 (decodePair x).2, s.n, s.tr⟩
    else none

def symRun : SS → List DOp → Option SS
  | s, [] => some s
  | s, d :: P =>
    match sstep s d with
    | some s' => symRun s' P
    | none => none

/-! Soundness. -/

def argLt (n : Nat) : Arg → Prop
  | .v i => i < n
  | .k _ => True

def WF (s : SS) : Prop := ∀ a ∈ s.st, argLt s.n a

theorem aval_upd (ρ : Nat → Nat) (n x : Nat) (a : Arg) (h : argLt n a) : aval (upd ρ n x) a = aval ρ a := by
  cases a with
  | v i => simp only [aval, upd]; rw [if_neg (by simp [argLt] at h; omega)]
  | k c => rfl

theorem map_upd (ρ : Nat → Nat) (n x : Nat) (l : List Arg) (h : ∀ a ∈ l, argLt n a) :
    l.map (aval (upd ρ n x)) = l.map (aval ρ) := by
  apply List.map_congr_left
  intro a ha
  exact aval_upd ρ n x a (h a ha)

theorem argLt_mono {n m : Nat} (h : n ≤ m) (a : Arg) (ha : argLt n a) : argLt m a := by
  cases a with
  | v i => simp [argLt] at ha ⊢; omega
  | k c => trivial

theorem getElem?_map' {α β : Type} (f : α → β) (l : List α) (i : Nat) : (l.map f)[i]? = (l[i]?).map f := by
  simp

theorem swapG_map (ρ : Nat → Nat) (l : List Arg) (i j : Nat) (hi : i < l.length) (hj : j < l.length) :
    (swapG l i j).map (aval ρ) = swapAt (l.map (aval ρ)) i j := by
  unfold swapG swapAt
  rw [List.map_set, List.map_set]
  congr 1
  · congr 1
    rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, getElem?_map', List.getElem?_eq_getElem hj]
    rfl
  · rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, getElem?_map', List.getElem?_eq_getElem hi]
    rfl

theorem mem_swapG (l : List Arg) (i j : Nat) (a : Arg) (h : a ∈ swapG l i j) (hi : i < l.length) (hj : j < l.length) :
    a ∈ l := by
  unfold swapG at h
  rcases List.mem_or_eq_of_mem_set h with h1 | h1
  · rcases List.mem_or_eq_of_mem_set h1 with h2 | h2
    · exact h2
    · subst h2; rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hj]; exact List.getElem_mem hj
  · subst h1; rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hi]; exact List.getElem_mem hi

theorem step_bin (cd : Nat → UInt8) (o : Op) (b : Nat) (hb : binOfOp o = some b) (x y : Nat) (r : List Nat)
    (mem : Nat → Nat) : stepP cd (.running ⟨x :: y :: r, mem⟩) (.op o) = .running ⟨binop b x y :: r, mem⟩ := by
  cases o <;> simp [binOfOp] at hb <;> subst hb <;> rfl

theorem wf_new (n : Nat) (tr : List PI) (r : List Arg) (pre : List Arg) (tr' : List PI)
    (hwf : WF ⟨pre ++ r, n, tr⟩) : WF ⟨.v n :: r, n + 1, tr'⟩ := by
  intro x hx
  simp only [List.mem_cons] at hx
  rcases hx with rfl | hx
  · show n < n + 1; omega
  · exact argLt_mono (Nat.le_succ _) x (hwf x (List.mem_append_right _ hx))

theorem ev1 (c : CS) (p : PI) : evalL c [p] = evalPI c p := rfl

/-- One step: the new operations of the trace evaluate to the concrete step. -/
theorem sstep_sound (cd : Nat → UInt8) (s s' : SS) (d : DOp) (h : sstep s d = some s') (hwf : WF s)
    (c : CS) (hn : c.n = s.n) :
    WF s' ∧ ∃ new : List PI, s'.tr = new.reverse ++ s.tr ∧ (evalL c new).n = s'.n ∧
      stepP cd (.running ⟨s.st.map (aval c.ρ), c.mem⟩) d =
        .running ⟨s'.st.map (aval (evalL c new).ρ), (evalL c new).mem⟩ := by
  obtain ⟨st, n, tr⟩ := s
  simp only at hn hwf ⊢
  subst hn
  cases d with
  | op o =>
    cases o with
    | push w v =>
      simp only [sstep, sop] at h; cases h
      refine ⟨?_, [], rfl, rfl, rfl⟩
      intro a ha; simp at ha; rcases ha with rfl | ha; trivial; exact hwf a ha
    | dup k =>
      simp only [sstep, sop] at h
      by_cases hk : 1 ≤ k ∧ k ≤ 16
      · rw [if_pos hk] at h
        cases hv : st[k-1]? with
        | none => rw [hv] at h; cases h
        | some a =>
          rw [hv] at h; cases h
          refine ⟨?_, [], rfl, rfl, ?_⟩
          · intro b hb; simp at hb; rcases hb with rfl | hb
            · exact hwf _ (List.mem_of_getElem? hv)
            · exact hwf b hb
          · simp only [stepP, step, evalL, List.foldl_nil]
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
            refine ⟨?_, [], rfl, rfl, ?_⟩
            · intro x hx
              simp only [List.mem_cons] at hx
              rcases hx with rfl | hx
              · exact hwf _ (List.mem_of_getElem? hb)
              · rcases List.mem_or_eq_of_mem_set hx with h1 | h1
                · exact hwf x (List.mem_cons_of_mem _ h1)
                · subst h1; exact hwf _ List.mem_cons_self
            · simp only [stepP, step, evalL, List.foldl_nil]
              rw [if_pos hk]
              simp only [List.map_cons]
              rw [← List.map_cons, getElem?_map', hb]
              simp [List.map_set]
      · rw [if_neg hk] at h; cases h
    | pop =>
      rcases st with _ | ⟨a, r⟩ <;> simp only [sstep, sop] at h <;> cases h
      exact ⟨fun x hx => hwf x (List.mem_cons_of_mem _ hx), [], rfl, rfl, rfl⟩
    | mulmod =>
      rcases st with _ | ⟨a, _ | ⟨b, _ | ⟨m, r⟩⟩⟩ <;> simp only [sstep, sop] at h <;> cases h
      refine ⟨wf_new c.n tr r [a, b, m] _ hwf, [.mm a b m], rfl, rfl, ?_⟩
      have hr : ∀ x ∈ r, argLt c.n x := fun x hx => hwf x (by simp [hx])
      simp only [stepP, step, ev1, evalPI, List.map_cons, map_upd _ _ _ r hr]
      simp [aval, upd]
    | mload =>
      rcases st with _ | ⟨a, r⟩ <;> simp only [sstep, sop] at h <;> cases h
      refine ⟨wf_new c.n tr r [a] _ hwf, [.ld a], rfl, rfl, ?_⟩
      have hr : ∀ x ∈ r, argLt c.n x := fun x hx => hwf x (by simp [hx])
      simp only [stepP, step, ev1, evalPI, List.map_cons, map_upd _ _ _ r hr]
      simp [aval, upd]
    | mstore =>
      rcases st with _ | ⟨a, _ | ⟨x, r⟩⟩ <;> simp only [sstep, sop] at h <;> cases h
      exact ⟨fun y hy => hwf y (by simp [hy]), [.st a x], rfl, rfl, rfl⟩
    | ret => simp [sstep, sop, binOfOp] at h
    | other b => simp [sstep, sop, binOfOp] at h
    | cdl => simp [sstep, sop, binOfOp] at h
    | _ =>
      rcases st with _ | ⟨x, _ | ⟨y, r⟩⟩ <;> simp only [sstep, sop, binOfOp] at h <;> cases h
      all_goals
        refine ⟨wf_new c.n tr r [x, y] _ hwf, [.bin _ x y], rfl, rfl, ?_⟩
        have hr : ∀ z ∈ r, argLt c.n z := fun z hz => hwf z (by simp [hz])
        rw [List.map_cons, List.map_cons, step_bin cd _ _ rfl]
        simp only [ev1, evalPI, List.map_cons, map_upd _ _ _ r hr]
        simp [aval, upd]
  | dupn x =>
    simp only [sstep] at h
    by_cases hok : singleOK x
    · rw [if_pos hok] at h
      cases hv : st[decodeSingle x - 1]? with
      | none => rw [hv] at h; cases h
      | some a =>
        rw [hv] at h; cases h
        refine ⟨?_, [], rfl, rfl, ?_⟩
        · intro b hb; simp at hb; rcases hb with rfl | hb
          · exact hwf _ (List.mem_of_getElem? hv)
          · exact hwf b hb
        · simp only [stepP, evalL, List.foldl_nil]
          rw [if_pos hok, getElem?_map', hv]; rfl
    · rw [if_neg hok] at h; cases h
  | swapn x =>
    simp only [sstep] at h
    by_cases hok : singleOK x ∧ decodeSingle x < st.length
    · rw [if_pos hok] at h
      cases h
      refine ⟨fun a ha => hwf a (mem_swapG _ _ _ a ha (Nat.lt_of_le_of_lt (Nat.zero_le _) hok.2) hok.2), [], rfl, rfl, ?_⟩
      simp only [stepP, evalL, List.foldl_nil]
      rw [if_pos hok.1, getElem?_map', List.getElem?_eq_getElem hok.2]
      simp only [Option.map_some]
      rw [swapG_map _ _ _ _ (Nat.lt_of_le_of_lt (Nat.zero_le _) hok.2) hok.2]
    · rw [if_neg hok] at h; cases h
  | exch x =>
    simp only [sstep] at h
    by_cases hok : pairOK x ∧ (decodePair x).1 < st.length ∧ (decodePair x).2 < st.length
    · rw [if_pos hok] at h
      cases h
      refine ⟨fun a ha => hwf a (mem_swapG _ _ _ a ha hok.2.1 hok.2.2), [], rfl, rfl, ?_⟩
      simp only [stepP, evalL, List.foldl_nil]
      rw [if_pos hok.1, getElem?_map', getElem?_map', List.getElem?_eq_getElem hok.2.1,
        List.getElem?_eq_getElem hok.2.2]
      simp only [Option.map_some]
      rw [swapG_map _ _ _ _ hok.2.1 hok.2.2]
    · rw [if_neg hok] at h; cases h

theorem symRun_sound (cd : Nat → UInt8) (P : List DOp) :
    ∀ (s s' : SS), symRun s P = some s' → WF s → ∀ (c : CS), c.n = s.n →
      ∃ new : List PI, s'.tr = new.reverse ++ s.tr ∧ (evalL c new).n = s'.n ∧
        runP cd P (.running ⟨s.st.map (aval c.ρ), c.mem⟩) =
          .running ⟨s'.st.map (aval (evalL c new).ρ), (evalL c new).mem⟩ := by
  induction P with
  | nil =>
    intro s s' h _ c _
    simp only [symRun] at h; cases h
    exact ⟨[], rfl, by simp [evalL]; assumption, rfl⟩
  | cons d P ih =>
    intro s s' h hwf c hn
    simp only [symRun] at h
    split at h
    · rename_i s1 h1
      obtain ⟨hwf1, new1, htr1, hn1, hs1⟩ := sstep_sound cd s s1 d h1 hwf c hn
      obtain ⟨new2, htr2, hn2, hs2⟩ := ih s1 s' h hwf1 (evalL c new1) hn1
      refine ⟨new1 ++ new2, ?_, ?_, ?_⟩
      · rw [htr2, htr1, List.reverse_append, List.append_assoc]
      · rw [evalL_append]; exact hn2
      · show runP cd P (stepP cd (.running _) d) = _
        rw [hs1, hs2, evalL_append]
    · cases h

/-- The decidable form of `WF`. -/
def argLtB (n : Nat) : Arg → Bool
  | .v i => decide (i < n)
  | .k _ => true

theorem wf_of (s : SS) (h : s.st.all (argLtB s.n) = true) : WF s := by
  intro a ha
  have := List.all_eq_true.mp h a ha
  cases a with
  | v i => simpa [argLtB, argLt] using this
  | k c => trivial

/-- A checked program: from the symbolic stack `ins` (values numbered below n0), the code `P` leaves the
    symbolic stack `outs` and its trace is the lowering of `ref`. -/
def Checked (P : List DOp) (ins : List Arg) (n0 : Nat) (ref : List AIns) (outs : List Arg) (n1 : Nat) : Prop :=
  ins.all (argLtB n0) = true ∧ symRun ⟨ins, n0, []⟩ P = some ⟨outs, n1, (lowerAll n0 ref).reverse⟩

theorem checked_run (cd : Nat → UInt8) (P : List DOp) (ins : List Arg) (n0 : Nat) (ref : List AIns)
    (outs : List Arg) (n1 : Nat) (h : Checked P ins n0 ref outs n1) (ρ mem : Nat → Nat) (R : List Nat) :
    runP cd P (.running ⟨ins.map (aval ρ) ++ R, mem⟩) =
      .running ⟨outs.map (aval (evalL ⟨ρ, mem, n0⟩ (lowerAll n0 ref)).ρ) ++ R,
        (evalL ⟨ρ, mem, n0⟩ (lowerAll n0 ref)).mem⟩ := by
  obtain ⟨new, htr, _, hr⟩ := symRun_sound cd P ⟨ins, n0, []⟩ _ h.2 (wf_of _ h.1) ⟨ρ, mem, n0⟩ rfl
  have e : new = lowerAll n0 ref := by
    simp only [List.append_nil] at htr
    have := congrArg List.reverse htr
    simpa using this.symm
  subst e
  exact runP_frame cd P _ R mem _ hr

end L16b
