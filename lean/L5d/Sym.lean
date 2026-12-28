/- SPDX-License-Identifier: MIT
   Symbolic execution of straight-line code against a table of nodes.

   A symbolic value is a constant, a calldata word at a constant offset, or
   node i of a fixed table T. Node i applies an arithmetic opcode to symbolic
   values that refer to nodes below i only (tabOk), so every node has a value
   `tv T cd i` for given calldata. `srun` runs code on a symbolic stack and a
   word memory at addresses 24 mod 32; an arithmetic instruction on a
   non-constant operand must be the node that its certificate names, up to
   the order of the operands of a commutative opcode.

   srun_sound: if srun succeeds, Evm.run reaches a state whose stack and
   memory words are the values of the symbolic ones. Two programs run against
   the same table thus compute the same words where their final symbolic
   values are the same (L5d.SymCheck). -/
import MLDSA.KS.Inv.Read
import MLDSA.KS.RowCode

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA MLDSA.KS MLDSA.KS.Evm

inductive SV where
  | c (v : Nat)
  | n (i : Nat)
  | d (a : Nat)
deriving DecidableEq, Repr

structure Nd where
  op : Nat
  a : SV
  b : SV
  c : SV
deriving DecidableEq, Repr

structure SS where
  stk : List SV
  mem : List (Nat × SV)
deriving DecidableEq, Repr

/-- The opcode bytes of the arithmetic instructions; the first operand is the top of the stack. -/
def opF (o x y z : Nat) : Nat :=
  if o = 1 then wadd x y else if o = 2 then wmul x y else if o = 3 then wsub x y
  else if o = 9 then wmulmod x y z else if o = 0x16 then wand x y else if o = 0x17 then wor x y
  else if o = 0x18 then wxor x y else if o = 0x1b then wshl x y else if o = 0x1c then wshr x y else 0

def denL (f : Nat → Nat) (cd : Nat → UInt8) : SV → Nat
  | .c v => v
  | .n j => f j
  | .d a => cdword cd a

/-- Value of node i. -/
def tv (T : List Nd) (cd : Nat → UInt8) (i : Nat) : Nat :=
  match T[i]? with
  | none => 0
  | some nd =>
    opF nd.op (denL (fun j => if j < i then tv T cd j else 0) cd nd.a)
      (denL (fun j => if j < i then tv T cd j else 0) cd nd.b)
      (denL (fun j => if j < i then tv T cd j else 0) cd nd.c)
termination_by i
decreasing_by all_goals assumption

def den (T : List Nd) (cd : Nat → UInt8) : SV → Nat := denL (tv T cd) cd

def svLt : SV → Nat → Bool
  | .n j, i => decide (j < i)
  | _, _ => true

def svOk : SV → Bool
  | .c v => decide (v < 2^256)
  | _ => true

def ndOk (nd : Nd) (i : Nat) : Bool :=
  svLt nd.a i && svLt nd.b i && svLt nd.c i && svOk nd.a && svOk nd.b && svOk nd.c

def tabOkFrom : List Nd → Nat → Bool
  | [], _ => true
  | nd :: T, k => ndOk nd k && tabOkFrom T (k + 1)

def tabOk (T : List Nd) : Bool := tabOkFrom T 0

theorem tabOkFrom_get : ∀ (T : List Nd) (k : Nat), tabOkFrom T k = true → ∀ (i : Nat) (nd : Nd),
    T[i]? = some nd → ndOk nd (i + k) = true
  | [], _, _, i, nd, hi => by simp at hi
  | nd' :: T, k, h, i, nd, hi => by
    simp only [tabOkFrom, Bool.and_eq_true] at h
    cases i with
    | zero => simp only [List.getElem?_cons_zero, Option.some.injEq] at hi; subst hi; simpa using h.1
    | succ i =>
      simp only [List.getElem?_cons_succ] at hi
      have := tabOkFrom_get T (k + 1) h.2 i nd hi
      rwa [show i + (k + 1) = i + 1 + k by omega] at this

theorem tabOk_get (T : List Nd) (h : tabOk T = true) (i : Nat) (nd : Nd) (hi : T[i]? = some nd) : ndOk nd i = true :=
  tabOkFrom_get T 0 h i nd hi

theorem denL_lt (f g : Nat → Nat) (cd : Nat → UInt8) (i : Nat) (x : SV) (hx : svLt x i = true)
    (hfg : ∀ j, j < i → f j = g j) : denL f cd x = denL g cd x := by
  cases x with
  | c v => rfl
  | d a => rfl
  | n j => simp only [svLt, decide_eq_true_eq] at hx; exact hfg j hx

theorem tv_eq (T : List Nd) (cd : Nat → UInt8) (i : Nat) (nd : Nd) (hi : T[i]? = some nd)
    (hok : ndOk nd i = true) :
    tv T cd i = opF nd.op (den T cd nd.a) (den T cd nd.b) (den T cd nd.c) := by
  simp only [ndOk, Bool.and_eq_true] at hok
  obtain ⟨⟨⟨⟨⟨ha, hb⟩, hc⟩, -⟩, -⟩, -⟩ := hok
  rw [tv, hi]
  simp only []
  have e (x : SV) (hx : svLt x i = true) :
      denL (fun j => if j < i then tv T cd j else 0) cd x = den T cd x :=
    denL_lt _ _ cd i x hx (fun j hj => by rw [if_pos hj])
  rw [e _ ha, e _ hb, e _ hc]

theorem W_eq : W = 2^256 := rfl

theorem opF_lt (o x y z : Nat) (hx : x < 2^256) (hy : y < 2^256) (hz : z < 2^256) : opF o x y z < 2^256 := by
  unfold opF
  have hW : (0 : Nat) < W := by decide
  split
  · exact Nat.mod_lt _ hW
  split
  · exact Nat.mod_lt _ hW
  split
  · exact Nat.mod_lt _ hW
  split
  · unfold wmulmod; split
    · decide
    · exact Nat.lt_of_lt_of_le (Nat.mod_lt _ (by omega)) (Nat.le_of_lt hz)
  split
  · exact Nat.lt_of_le_of_lt Nat.and_le_left hx
  split
  · exact Nat.or_lt_two_pow hx hy
  split
  · exact Nat.xor_lt_two_pow hx hy
  split
  · unfold wshl; split
    · exact Nat.mod_lt _ hW
    · decide
  split
  · unfold wshr; split
    · exact Nat.lt_of_le_of_lt (Nat.div_le_self _ _) hy
    · decide
  · decide

theorem tv_lt (T : List Nd) (hT : tabOk T = true) (cd : Nat → UInt8) : ∀ i, tv T cd i < 2^256 := by
  intro i
  induction i using Nat.strongRecOn with
  | ind i ih =>
    cases hi : T[i]? with
    | none => rw [tv, hi]; exact Nat.two_pow_pos 256
    | some nd =>
      have hok := tabOk_get T hT i nd hi
      rw [tv_eq T cd i nd hi hok]
      simp only [ndOk, Bool.and_eq_true] at hok
      obtain ⟨⟨⟨⟨⟨ha, hb⟩, hc⟩, ha'⟩, hb'⟩, hc'⟩ := hok
      have g (x : SV) (h1 : svLt x i = true) (h2 : svOk x = true) : den T cd x < 2^256 := by
        cases x with
        | c v => show v < 2^256; simpa [svOk] using h2
        | d a => exact Row.cdword_lt cd a
        | n j => simp only [svLt, decide_eq_true_eq] at h1; exact ih j h1
      exact opF_lt _ _ _ _ (g _ ha ha') (g _ hb hb') (g _ hc hc')

theorem den_lt (T : List Nd) (hT : tabOk T = true) (cd : Nat → UInt8) (x : SV) (h : svOk x = true) :
    den T cd x < 2^256 := by
  cases x with
  | c v => show v < 2^256; simpa [svOk] using h
  | d a => exact Row.cdword_lt cd a
  | n j => exact tv_lt T hT cd j

/-! The checker. -/

def mlook (m : List (Nat × SV)) (a : Nat) : Option SV := (m.find? (fun e => e.1 == a)).map Prod.snd

def mset (m : List (Nat × SV)) (a : Nat) (v : SV) : List (Nat × SV) := (a, v) :: m.filter (fun e => e.1 != a)

def comm (o : Nat) : Bool := o == 1 || o == 2 || o == 0x16 || o == 0x17 || o == 0x18 || o == 9

def allC : SV → SV → SV → Option (Nat × Nat × Nat)
  | .c a, .c b, .c c => some (a, b, c)
  | _, _, _ => none

def mkNode (T : List Nd) (o : Nat) (x y z : SV) (cs : List Nat) : Option (SV × List Nat) :=
  match allC x y z with
  | some (a, b, c) => some (.c (opF o a b c), cs)
  | none =>
    match cs with
    | i :: cs' =>
      if T[i]? = some ⟨o, x, y, z⟩ ∨ (comm o = true ∧ T[i]? = some ⟨o, y, x, z⟩) then some (.n i, cs') else none
    | [] => none

def bin (T : List Nd) (o : Nat) (s : SS) (cs : List Nat) : Option (SS × List Nat) :=
  match s.stk with
  | x :: y :: st => (mkNode T o x y (.c 0) cs).map fun r => (⟨r.1 :: st, s.mem⟩, r.2)
  | _ => none

def sstep (T : List Nd) (r : SS × List Nat) (op : Op) : Option (SS × List Nat) :=
  let s := r.1
  let cs := r.2
  match op with
  | .push _ v => if v < 2^256 then some (⟨.c v :: s.stk, s.mem⟩, cs) else none
  | .dup k => if 1 ≤ k ∧ k ≤ 16 then (s.stk[k-1]?).map fun v => (⟨v :: s.stk, s.mem⟩, cs) else none
  | .swap k =>
    if 1 ≤ k ∧ k ≤ 16 then
      match s.stk, s.stk[k]? with
      | a :: rest, some b => some (⟨b :: rest.set (k-1) a, s.mem⟩, cs)
      | _, _ => none
    else none
  | .pop => match s.stk with
    | _ :: st => some (⟨st, s.mem⟩, cs)
    | _ => none
  | .cdl => match s.stk with
    | .c a :: st => some (⟨.d a :: st, s.mem⟩, cs)
    | _ => none
  | .mload => match s.stk with
    | .c a :: st => if a % 32 = 24 then (mlook s.mem a).map fun v => (⟨v :: st, s.mem⟩, cs) else none
    | _ => none
  | .mstore => match s.stk with
    | .c a :: v :: st => if a % 32 = 24 then some (⟨st, mset s.mem a v⟩, cs) else none
    | _ => none
  | .mulmod => match s.stk with
    | x :: y :: z :: st => (mkNode T 9 x y z cs).map fun r => (⟨r.1 :: st, s.mem⟩, r.2)
    | _ => none
  | .add => bin T 1 s cs
  | .mul => bin T 2 s cs
  | .sub => bin T 3 s cs
  | .and => bin T 0x16 s cs
  | .or => bin T 0x17 s cs
  | .xor => bin T 0x18 s cs
  | .shl => bin T 0x1b s cs
  | .shr => bin T 0x1c s cs
  | _ => none

def srun (T : List Nd) : List Op → SS × List Nat → Option (SS × List Nat)
  | [], r => some r
  | op :: P, r => match sstep T r op with
    | some r' => srun T P r'
    | none => none

/-! Soundness. -/

def SInv (T : List Nd) (cd : Nat → UInt8) (s : SS) (st : State) : Prop :=
  st.stack = s.stk.map (den T cd) ∧ (∀ v ∈ s.stk, svOk v = true) ∧
    ∀ a v, mlook s.mem a = some v → a % 32 = 24 ∧ svOk v = true ∧ wordAt st.mem a = den T cd v

theorem mlook_mset (m : List (Nat × SV)) (a b : Nat) (v : SV) :
    mlook (mset m a v) b = if a = b then some v else mlook m b := by
  unfold mlook mset
  by_cases h : a = b
  · subst h; simp
  · rw [if_neg h, List.find?_cons_of_neg (by simp [h])]
    congr 1
    induction m with
    | nil => rfl
    | cons e m ih =>
      by_cases he : e.1 = a
      · rw [List.filter_cons_of_neg (by simp [he]), ih, List.find?_cons_of_neg (by simp [he, h])]
      · rw [List.filter_cons_of_pos (by simp [he])]
        by_cases hb : e.1 = b
        · rw [List.find?_cons_of_pos (by simp [hb]), List.find?_cons_of_pos (by simp [hb])]
        · rw [List.find?_cons_of_neg (by simp [hb]), List.find?_cons_of_neg (by simp [hb]), ih]

theorem opF_comm (o x y z : Nat) (h : comm o = true) : opF o y x z = opF o x y z := by
  simp only [comm, Bool.or_eq_true, beq_iff_eq] at h
  rcases h with ((((h | h) | h) | h) | h) | h <;> subst h
  · show wadd y x = wadd x y; unfold wadd; rw [Nat.add_comm]
  · show wmul y x = wmul x y; unfold wmul; rw [Nat.mul_comm]
  · show wand y x = wand x y; exact Nat.and_comm y x
  · show wor y x = wor x y; exact Nat.or_comm y x
  · show wxor y x = wxor x y; exact Nat.xor_comm y x
  · show wmulmod y x z = wmulmod x y z; unfold wmulmod; rw [Nat.mul_comm]

theorem mkNode_sound (T : List Nd) (hT : tabOk T = true) (cd : Nat → UInt8) (o : Nat) (x y z : SV)
    (hx : svOk x = true) (hy : svOk y = true) (hz : svOk z = true) (cs : List Nat) (r : SV × List Nat)
    (h : mkNode T o x y z cs = some r) :
    den T cd r.1 = opF o (den T cd x) (den T cd y) (den T cd z) ∧ svOk r.1 = true := by
  unfold mkNode at h
  cases hc : allC x y z with
  | some abc =>
    rw [hc] at h
    obtain ⟨a, b, c⟩ := abc
    simp only [Option.some.injEq] at h
    subst h
    match x, y, z, hc with
    | .c a', .c b', .c c', hc =>
      simp only [allC, Option.some.injEq, Prod.mk.injEq] at hc
      obtain ⟨rfl, rfl, rfl⟩ := hc
      simp only [svOk, decide_eq_true_eq] at hx hy hz
      refine ⟨rfl, ?_⟩
      simp only [svOk, decide_eq_true_eq]
      exact opF_lt _ _ _ _ hx hy hz
  | none =>
    rw [hc] at h
    match cs, h with
    | i :: cs', h =>
      simp only [] at h
      split at h
      · rename_i hm
        simp only [Option.some.injEq] at h
        subst h
        refine ⟨?_, rfl⟩
        show tv T cd i = _
        rcases hm with hm | ⟨hco, hm⟩
        · rw [tv_eq T cd i _ hm (tabOk_get T hT i _ hm)]
        · rw [tv_eq T cd i _ hm (tabOk_get T hT i _ hm)]
          exact opF_comm o _ _ _ hco
      · cases h

theorem map_set (f : SV → Nat) (l : List SV) (i : Nat) (a : SV) : (l.set i a).map f = (l.map f).set i (f a) :=
  List.map_set

theorem bin_step (cd : Nat → UInt8) (op : Op) (o : Nat) (a b : Nat) (R : List Nat) (mem : Nat → Nat)
    (h : op = .add ∧ o = 1 ∨ op = .mul ∧ o = 2 ∨ op = .sub ∧ o = 3 ∨ op = .and ∧ o = 0x16 ∨ op = .or ∧ o = 0x17 ∨
      op = .xor ∧ o = 0x18 ∨ op = .shl ∧ o = 0x1b ∨ op = .shr ∧ o = 0x1c) :
    step cd (.running ⟨a :: b :: R, mem⟩) op = .running ⟨opF o a b 0 :: R, mem⟩ := by
  rcases h with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ <;> rfl

theorem bin_sound (T : List Nd) (hT : tabOk T = true) (cd : Nat → UInt8) (op : Op) (o : Nat)
    (hop : op = .add ∧ o = 1 ∨ op = .mul ∧ o = 2 ∨ op = .sub ∧ o = 3 ∨ op = .and ∧ o = 0x16 ∨ op = .or ∧ o = 0x17 ∨
      op = .xor ∧ o = 0x18 ∨ op = .shl ∧ o = 0x1b ∨ op = .shr ∧ o = 0x1c)
    (s : SS) (cs : List Nat) (st : State) (hI : SInv T cd s st) (r' : SS × List Nat)
    (h : bin T o s cs = some r') : ∃ st', step cd (.running st) op = .running st' ∧ SInv T cd r'.1 st' := by
  obtain ⟨hs, hok, hm⟩ := hI
  unfold bin at h
  match hst : s.stk, h with
  | x :: y :: rest, h =>
    dsimp only at h
    cases hn : mkNode T o x y (.c 0) cs with
    | none => rw [hn] at h; cases h
    | some r =>
      rw [hn] at h
      simp only [Option.map_some, Option.some.injEq] at h
      subst h
      rw [hst] at hok hs
      have hx := hok x (by simp)
      have hy := hok y (by simp)
      obtain ⟨hv, hrok⟩ := mkNode_sound T hT cd o x y (.c 0) hx hy (by decide) cs r hn
      obtain ⟨stk, mem⟩ := st
      simp only [List.map_cons] at hs
      subst hs
      refine ⟨_, bin_step cd op o _ _ _ mem hop, ?_, ?_, hm⟩
      · simp only [List.map_cons, hv]; rfl
      · intro v hv'
        simp only [List.mem_cons] at hv'
        rcases hv' with rfl | hv'
        · exact hrok
        · exact hok v (by simp [hv'])

theorem sstep_sound (T : List Nd) (hT : tabOk T = true) (cd : Nat → UInt8) (s : SS) (cs : List Nat) (st : State)
    (hI : SInv T cd s st) (op : Op) (r' : SS × List Nat) (h : sstep T (s, cs) op = some r') :
    ∃ st', step cd (.running st) op = .running st' ∧ SInv T cd r'.1 st' := by
  obtain ⟨stk, mem⟩ := st
  have hI' := hI
  obtain ⟨hs, hok, hm⟩ := hI
  simp only [] at hs
  cases op with
  | push w v =>
    simp only [sstep] at h
    split at h
    · rename_i hv
      simp only [Option.some.injEq] at h; subst h
      refine ⟨_, rfl, ?_, ?_, hm⟩
      · simp only [List.map_cons, hs]; rfl
      · intro x hx
        simp only [List.mem_cons] at hx
        rcases hx with rfl | hx
        · simp [svOk, hv]
        · exact hok x hx
    · cases h
  | dup k =>
    simp only [sstep] at h
    split at h
    · rename_i hk
      cases hg : s.stk[k-1]? with
      | none => rw [hg] at h; cases h
      | some v =>
        rw [hg] at h
        simp only [Option.map_some, Option.some.injEq] at h; subst h
        have hg' : stk[k-1]? = some (den T cd v) := by rw [hs, List.getElem?_map, hg]; rfl
        have hv : v ∈ s.stk := List.mem_of_getElem? hg
        refine ⟨⟨den T cd v :: stk, mem⟩, ?_, ?_, ?_, hm⟩
        · show (if 1 ≤ k ∧ k ≤ 16 then match stk[k-1]? with
              | some v => Result.running ⟨v :: stk, mem⟩
              | none => .failed else .failed) = _
          rw [if_pos hk, hg']
        · simp only [List.map_cons, hs]
        · intro x hx
          simp only [List.mem_cons] at hx
          rcases hx with rfl | hx
          · exact hok x hv
          · exact hok x hx
    · cases h
  | swap k =>
    simp only [sstep] at h
    split at h
    · rename_i hk
      match hst : s.stk, hb : s.stk[k]?, h with
      | a :: rest, some b, h =>
        simp only [Option.some.injEq] at h; subst h
        have hb' : stk[k]? = some (den T cd b) := by rw [hs, List.getElem?_map, hb]; rfl
        rw [hst] at hs hok
        have hbm : b ∈ a :: rest := by rw [← hst]; exact List.mem_of_getElem? hb
        refine ⟨⟨den T cd b :: (rest.map (den T cd)).set (k-1) (den T cd a), mem⟩, ?_, ?_, ?_, hm⟩
        · show (if 1 ≤ k ∧ k ≤ 16 then match stk, stk[k]? with
              | a :: rest, some b => Result.running ⟨b :: rest.set (k-1) a, mem⟩
              | _, _ => .failed else .failed) = _
          rw [if_pos hk, hb']
          simp only [hs, List.map_cons]
        · simp only [List.map_cons, map_set]
        · intro x hx
          simp only [List.mem_cons] at hx
          rcases hx with rfl | hx
          · exact hok x hbm
          · rcases List.mem_or_eq_of_mem_set hx with hx | rfl
            · exact hok x (by simp [hx])
            · exact hok x (by simp)
      | [], _, h => cases h
      | _ :: _, none, h => cases h
    · cases h
  | pop =>
    simp only [sstep] at h
    match hst : s.stk, h with
    | x :: rest, h =>
      simp only [hst, Option.some.injEq] at h; subst h
      rw [hst] at hs hok
      refine ⟨⟨rest.map (den T cd), mem⟩, by rw [hs]; rfl, rfl, fun v hv => hok v (by simp [hv]), hm⟩
    | [], h => simp [hst] at h
  | cdl =>
    simp only [sstep] at h
    match hst : s.stk, h with
    | .c a :: rest, h =>
      simp only [hst, Option.some.injEq] at h; subst h
      rw [hst] at hs hok
      refine ⟨⟨cdword cd a :: rest.map (den T cd), mem⟩, by rw [hs]; rfl, rfl, ?_, hm⟩
      intro v hv
      simp only [List.mem_cons] at hv
      rcases hv with rfl | hv
      · rfl
      · exact hok v (by simp [hv])
    | [], h => simp [hst] at h
    | .n _ :: _, h => simp [hst] at h
    | .d _ :: _, h => simp [hst] at h
  | mload =>
    simp only [sstep] at h
    match hst : s.stk, h with
    | .c a :: rest, h =>
      simp only [hst] at h
      split at h
      · cases hl : mlook s.mem a with
        | none => rw [hl] at h; cases h
        | some v =>
          rw [hl] at h
          simp only [Option.map_some, Option.some.injEq] at h; subst h
          rw [hst] at hs hok
          obtain ⟨-, hvok, hw⟩ := hm a v hl
          refine ⟨⟨wordAt mem a :: rest.map (den T cd), mem⟩, by rw [hs]; rfl, ?_, ?_, hm⟩
          · simp only [List.map_cons, hw]
          · intro x hx
            simp only [List.mem_cons] at hx
            rcases hx with rfl | hx
            · exact hvok
            · exact hok x (by simp [hx])
      · cases h
    | [], h => simp [hst] at h
    | .n _ :: _, h => simp [hst] at h
    | .d _ :: _, h => simp [hst] at h
  | mstore =>
    simp only [sstep] at h
    match hst : s.stk, h with
    | .c a :: v :: rest, h =>
      simp only [hst] at h
      split at h
      · rename_i ha
        simp only [Option.some.injEq] at h; subst h
        rw [hst] at hs hok
        have hvok := hok v (by simp)
        refine ⟨⟨rest.map (den T cd), mstore mem a (den T cd v)⟩, by rw [hs]; rfl, rfl,
          fun x hx => hok x (by simp [hx]), ?_⟩
        intro b w hb
        simp only [] at hb ⊢
        rw [mlook_mset] at hb
        by_cases hab : a = b
        · subst hab
          rw [if_pos rfl] at hb
          simp only [Option.some.injEq] at hb; subst hb
          refine ⟨ha, hvok, ?_⟩
          rw [Inv.wordAt_mstore_same, Nat.mod_eq_of_lt (den_lt T hT cd _ hvok)]
        · rw [if_neg hab] at hb
          obtain ⟨hb24, hwok, hw⟩ := hm b w hb
          refine ⟨hb24, hwok, ?_⟩
          rw [Inv.wordAt_mstore_aligned _ _ _ _ (by omega), if_neg hab]
          exact hw
      · cases h
    | [], h => simp [hst] at h
    | [_], h => simp [hst] at h
    | .n _ :: _ :: _, h => simp [hst] at h
    | .d _ :: _ :: _, h => simp [hst] at h
  | mulmod =>
    simp only [sstep] at h
    match hst : s.stk, h with
    | x :: y :: z :: rest, h =>
      simp only [hst] at h
      cases hn : mkNode T 9 x y z cs with
      | none => rw [hn] at h; cases h
      | some r =>
        rw [hn] at h
        simp only [Option.map_some, Option.some.injEq] at h; subst h
        rw [hst] at hs hok
        obtain ⟨hv, hrok⟩ := mkNode_sound T hT cd 9 x y z (hok x (by simp)) (hok y (by simp))
          (hok z (by simp)) cs r hn
        refine ⟨⟨opF 9 (den T cd x) (den T cd y) (den T cd z) :: rest.map (den T cd), mem⟩,
          by rw [hs]; rfl, ?_, ?_, hm⟩
        · simp only [List.map_cons, hv]
        · intro v hv'
          simp only [List.mem_cons] at hv'
          rcases hv' with rfl | hv'
          · exact hrok
          · exact hok v (by simp [hv'])
    | [], h => simp [hst] at h
    | [_], h => simp [hst] at h
    | [_, _], h => simp [hst] at h
  | add => exact bin_sound T hT cd .add 1 (by simp) s cs ⟨stk, mem⟩ hI' r' h
  | mul => exact bin_sound T hT cd .mul 2 (by simp) s cs ⟨stk, mem⟩ hI' r' h
  | sub => exact bin_sound T hT cd .sub 3 (by simp) s cs ⟨stk, mem⟩ hI' r' h
  | and => exact bin_sound T hT cd .and 0x16 (by simp) s cs ⟨stk, mem⟩ hI' r' h
  | or => exact bin_sound T hT cd .or 0x17 (by simp) s cs ⟨stk, mem⟩ hI' r' h
  | xor => exact bin_sound T hT cd .xor 0x18 (by simp) s cs ⟨stk, mem⟩ hI' r' h
  | shl => exact bin_sound T hT cd .shl 0x1b (by simp) s cs ⟨stk, mem⟩ hI' r' h
  | shr => exact bin_sound T hT cd .shr 0x1c (by simp) s cs ⟨stk, mem⟩ hI' r' h
  | mod => simp [sstep] at h
  | ret => simp [sstep] at h
  | other b => simp [sstep] at h

theorem srun_sound (T : List Nd) (hT : tabOk T = true) (cd : Nat → UInt8) :
    ∀ (P : List Op) (s : SS) (cs : List Nat) (st : State) (r' : SS × List Nat),
    SInv T cd s st → srun T P (s, cs) = some r' →
    ∃ st', run cd P (.running st) = .running st' ∧ SInv T cd r'.1 st' := by
  intro P
  induction P with
  | nil =>
    intro s cs st r' hI h
    simp only [srun, Option.some.injEq] at h
    subst h
    exact ⟨st, rfl, hI⟩
  | cons op P ih =>
    intro s cs st r' hI h
    simp only [srun] at h
    cases hs : sstep T (s, cs) op with
    | none => rw [hs] at h; cases h
    | some r1 =>
      rw [hs] at h
      obtain ⟨st1, h1, hI1⟩ := sstep_sound T hT cd s cs st hI op r1 hs
      obtain ⟨st2, h2, hI2⟩ := ih r1.1 r1.2 st1 r' hI1 h
      refine ⟨st2, ?_, hI2⟩
      show run cd P (step cd (.running st) op) = _
      rw [h1]; exact h2

end MLDSA.KS.L5d
