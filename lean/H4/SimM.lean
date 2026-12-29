/- SPDX-License-Identifier: MIT
   One side of the comparison: the moves of a frame whose stack is a list of slots.

   A slot is a variable (`v n`, a value that both sides know under the same number) or a constant
   (`c k`). Instructions that only move the stack are carried out; a pure instruction is reported with
   its arguments; every other instruction is reported as an effect. -/
import H4.SimE
set_option autoImplicit false

namespace MLDSA.KS.H4.Sim
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

inductive Sl where
  | v (n : Nat)
  | c (k : Nat)
deriving DecidableEq, Repr

def Sl.val (ρ : Nat → Nat) : Sl → Nat
  | .v n => ρ n
  | .c k => k

def Sl.eq : Sl → Sl → Bool
  | .v n, .v m => Nat.beq n m
  | .c n, .c m => Nat.beq n m
  | _, _ => false

theorem Sl.eq_sound {a b : Sl} (h : Sl.eq a b = true) : a = b := by
  cases a <;> cases b <;> simp only [Sl.eq] at h
  · rw [Nat.eq_of_beq_eq_true h]
  · cases h
  · cases h
  · rw [Nat.eq_of_beq_eq_true h]

def slsEq : List Sl → List Sl → Bool
  | [], [] => true
  | a :: l, b :: m => Sl.eq a b && slsEq l m
  | _, _ => false

theorem slsEq_sound : ∀ {l m : List Sl}, slsEq l m = true → l = m
  | [], [], _ => rfl
  | a :: l, b :: m, h => by
    simp only [slsEq, Bool.and_eq_true] at h
    rw [Sl.eq_sound h.1, slsEq_sound h.2]
  | [], _ :: _, h => by cases h
  | _ :: _, [], h => by cases h

/-- `k l`, with the list and its slots evaluated. -/
def fS {β : Type} : List Sl → (List Sl → β) → β
  | [], k => k []
  | .v n :: l, k => fS l fun l => k (.v n :: l)
  | .c n :: l, k => fS l fun l => k (.c n :: l)

theorem fS_eq {β : Type} (l : List Sl) : ∀ k : List Sl → β, fS l k = k l := by
  induction l with
  | nil => intro k; rfl
  | cons a l ih => intro k; cases a <;> simp only [fS, ih]

/-- A code: the number of its bytes, the parts of it that are used, the valid destinations (all of them
    when `any`). `im`: the PUSH32 whose operand is written at deployment, with the number of the value;
    the variables below `nf` are these values. -/
structure Img where
  N : Nat
  n : Nat
  win : List (Nat × Nat)
  J : List Nat
  any : Bool
  im : List (Nat × Nat) := []
  nf : Nat := 0

def imF : List (Nat × Nat) → Nat → Option Nat
  | [], _ => none
  | e :: l, p => bif Nat.beq e.1 p then some e.2 else imF l p

theorem imF_sound : ∀ {l : List (Nat × Nat)} {p i : Nat}, imF l p = some i → (p, i) ∈ l
  | [], _, _, h => by cases h
  | e :: l, p, i, h => by
    unfold imF at h
    cases he : Nat.beq e.1 p with
    | true =>
      rw [he, Bool.cond_true] at h
      cases h
      rw [← Nat.eq_of_beq_eq_true he]
      exact List.mem_cons_self ..
    | false =>
      rw [he, Bool.cond_false] at h
      exact List.mem_cons_of_mem _ (imF_sound h)

def Img.has (I : Img) (a b : Nat) : Bool := I.win.any fun w => Nat.ble w.1 a && Nat.ble b w.2

def Img.jd (I : Img) (d : Nat) : Bool := I.any || I.J.any (Nat.beq d)

/-- The frame runs the used parts of the code, with the values F written at deployment. -/
structure Img.Ok (I : Img) (F : Nat → Nat) (E : Env3) : Prop where
  code : ∀ p, I.has p (p + 1) = true → E.toEnv.code p = natCode I.N I.n p
  jd : ∀ d, I.jd d = true → E.toEnv.jd d = true
  imm : ∀ e ∈ I.im, E.toEnv.code e.1 = 0x7f ∧ wordN 32 E.toEnv.code (e.1 + 1) = F e.2

theorem Img.has_mono (I : Img) (a b a' b' : Nat) (h : I.has a b = true) (h1 : a ≤ a') (h2 : b' ≤ b) :
    I.has a' b' = true := by
  simp only [Img.has, List.any_eq_true, Bool.and_eq_true, Nat.ble_eq] at h ⊢
  obtain ⟨w, hw, l, r⟩ := h
  exact ⟨w, hw, by omega, by omega⟩

/-- Class of an opcode: 0 to 3 a pure instruction with that many arguments, 8 PUSH, 9 DUP, 10 SWAP, 11 POP,
    12 JUMPDEST, 13 JUMP, 14 EIP-8024, 15 anything else. -/
def kinds : Nat := 0xfffffffffffffffffffffffeeeffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffaaaaaaaaaaaaaaaa9999999999999999888888888888888888888888888888888fffc0fffdf1ff1bffffffffffffffff1f0ffffff010fff0fffffffffffffffffff222122212f222ffffff3ff2f2222f

def kind (o : Nat) : Nat := kinds / 16 ^ o % 16

theorem kind_pure : ((List.range 256).all fun o => !Nat.blt (kind o) 4 || decide ((o, kind o) ∈ pures)) = true := by
  decide +kernel

theorem kind_move : ((List.range 256).all fun o =>
    (!Nat.beq (kind o) 8 || (Nat.ble 0x5f o && Nat.ble o 0x7f)) &&
    (!Nat.beq (kind o) 9 || (Nat.ble 0x80 o && Nat.ble o 0x8f)) &&
    (!Nat.beq (kind o) 10 || (Nat.ble 0x90 o && Nat.ble o 0x9f)) &&
    (!Nat.beq (kind o) 11 || Nat.beq o 0x50) && (!Nat.beq (kind o) 12 || Nat.beq o 0x5b) &&
    (!Nat.beq (kind o) 13 || Nat.beq o 0x56) &&
    (!Nat.beq (kind o) 14 || (Nat.beq o 0xe6 || Nat.beq o 0xe7 || Nat.beq o 0xe8))) = true := by
  decide +kernel

theorem natCode_lt (N n p : Nat) : natCode N n p < 256 := Nat.mod_lt _ (by decide)

/-- What a side does next. -/
inductive Mv where
  | go (pc : Nat) (st : List Sl)
  | pu (o : Nat) (a : List Sl) (st : List Sl)
  | ef (o : Nat)
  | no

def sOK (x : Nat) : Bool := Nat.ble x 90 || (Nat.ble 128 x && Nat.blt x 256)
def pOK (x : Nat) : Bool := Nat.ble x 81 || (Nat.ble 128 x && Nat.blt x 256)

/-- The two slots exchanged. -/
def swS (st : List Sl) (i j : Nat) : Option (List Sl) :=
  match st[i]?, st[j]? with
  | some a, some b => some ((st.set i b).set j a)
  | _, _ => none

def mv1 (I : Img) (pc : Nat) (st : List Sl) : Mv :=
  match imF I.im pc with
  | some i => bif Nat.blt i I.nf then fN (pc + 33) fun pc => .go pc (.v i :: st) else .no
  | none =>
  fN (natCode I.N I.n pc) fun o => fN (kind o) fun k =>
  bif Nat.beq k 8 then
    fN (o - 0x5f) fun w =>
    bif I.has pc (pc + 1 + w) && Nat.blt (pc + w) I.n then
      fN (I.N / 256 ^ (I.n - 1 - pc - w) % 256 ^ w) fun x => fN (pc + 1 + w) fun pc => .go pc (.c x :: st)
    else .no
  else bif I.has pc (pc + 1) then
    bif Nat.beq k 9 then
      match st[o - 0x80]? with
      | some a => fN (pc + 1) fun pc => .go pc (a :: st)
      | none => .no
    else bif Nat.beq k 10 then
      match st with
      | a :: st => match st[o - 0x90]? with
        | some b => fS (b :: st.set (o - 0x90) a) fun st => fN (pc + 1) fun pc => .go pc st
        | none => .no
      | [] => .no
    else bif Nat.blt k 4 then
      match k, st with
      | 0, st => .pu o [] st
      | 1, a :: st => .pu o [a] st
      | 2, a :: b :: st => .pu o [a, b] st
      | 3, a :: b :: c :: st => .pu o [a, b, c] st
      | _, _ => .no
    else bif Nat.beq k 11 then
      match st with
      | _ :: st => fN (pc + 1) fun pc => .go pc st
      | [] => .no
    else bif Nat.beq k 12 then fN (pc + 1) fun pc => .go pc st
    else bif Nat.beq k 13 then
      match st with
      | .c d :: st => bif I.jd d then .go d st else .no
      | _ => .no
    else bif Nat.beq k 14 then
      bif !I.has pc (pc + 2) then .no else
      fN (natCode I.N I.n (pc + 1)) fun x =>
      bif Nat.beq o 0xe6 then
        bif sOK x && Nat.blt 0 (decodeSingle x) then
          match st[decodeSingle x - 1]? with
          | some a => fN (pc + 2) fun pc => .go pc (a :: st)
          | none => .no
        else .no
      else bif Nat.beq o 0xe7 then
        bif sOK x then
          match swS st 0 (decodeSingle x) with
          | some st => fS st fun st => fN (pc + 2) fun pc => .go pc st
          | none => .no
        else .no
      else bif pOK x then
        match swS st (decodePair x).1 (decodePair x).2 with
        | some st => fS st fun st => fN (pc + 2) fun pc => .go pc st
        | none => .no
      else .no
    else bif Nat.beq o 0x57 then
      match st with
      | .c d :: .c k :: st =>
        bif Nat.beq k 0 then fN (pc + 1) fun pc => .go pc st else bif I.jd d then .go d st else .no
      | _ => .ef o
    else .ef o
  else .no

theorem wordN_nat (N n : Nat) (code : Nat → Nat) (w : Nat) : ∀ p, p + w ≤ n →
    (∀ i, i < w → code (p + i) = natCode N n (p + i)) → wordN w code p = N / 256 ^ (n - p - w) % 256 ^ w := by
  induction w with
  | zero => intro p _ _; simp [wordN, Nat.mod_one]
  | succ w ih =>
    intro p hp h
    rw [wordN_add w 1 code p, ih p (by omega) (fun i hi => h i (by omega))]
    have e : wordN 1 code (p + w) = N / 256 ^ (n - 1 - (p + w)) % 256 := by
      have := h w (by omega)
      show 0 * 256 + code (p + w + 0) = _
      rw [Nat.zero_mul, Nat.zero_add, Nat.add_zero, this]; rfl
    rw [e, show n - p - w = (n - p - (w + 1)) + 1 by omega, show n - 1 - (p + w) = n - p - (w + 1) by omega,
      Nat.pow_succ 256 (n - p - (w + 1)), ← Nat.div_div_eq_div_mul]
    generalize N / 256 ^ (n - p - (w + 1)) = X
    rw [Nat.pow_one, Nat.pow_succ, Nat.mul_comm (256 ^ w) 256, Nat.mod_mul]
    omega

abbrev vals (ρ : Nat → Nat) (l : List Sl) : List Nat := l.map (Sl.val ρ)

theorem vals_get {ρ : Nat → Nat} {st : List Sl} {i : Nat} {a : Sl} (h : st[i]? = some a) (T : List Nat) :
    (vals ρ st ++ T)[i]? = some (a.val ρ) := by
  obtain ⟨hi, e⟩ := List.getElem?_eq_some_iff.mp h
  rw [List.getElem?_append_left (by simpa using hi), List.getElem?_map, h]
  rfl

theorem vals_set (ρ : Nat → Nat) (st : List Sl) (i : Nat) (hi : i < st.length) (a : Sl) (T : List Nat) :
    (vals ρ st ++ T).set i (a.val ρ) = vals ρ (st.set i a) ++ T := by
  rw [List.set_append_left _ _ (by simpa using hi)]; simp only [vals, List.map_set]

theorem swS_sound {ρ : Nat → Nat} {st st' : List Sl} {i j : Nat} (h : swS st i j = some st') (T : List Nat) :
    swapAt (vals ρ st ++ T) i j = vals ρ st' ++ T ∧ i < st.length ∧ j < st.length := by
  unfold swS at h
  split at h
  · rename_i a b ha hb
    cases h
    have hi := (List.getElem?_eq_some_iff.mp ha).1
    have hj := (List.getElem?_eq_some_iff.mp hb).1
    refine ⟨?_, hi, hj⟩
    unfold swapAt
    rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, vals_get ha, vals_get hb]
    show ((vals ρ st ++ T).set i (b.val ρ)).set j (a.val ρ) = _
    rw [vals_set ρ st i hi, vals_set ρ (st.set i b) j (by simpa using hj)]
  · cases h

theorem sOK_iff {x : Nat} (h : sOK x = true) : singleOK x := by
  simp only [sOK, Bool.or_eq_true, Bool.and_eq_true, Nat.ble_eq, Nat.blt_eq] at h
  exact h

theorem pOK_iff {x : Nat} (h : pOK x = true) : pairOK x := by
  simp only [pOK, Bool.or_eq_true, Bool.and_eq_true, Nat.ble_eq, Nat.blt_eq] at h
  exact h

theorem mv1_sound (I : Img) (F : Nat → Nat) (E : Env3) (hI : I.Ok F E) (pc : Nat) (st : List Sl) (ρ : Nat → Nat)
    (hF : ∀ i, i < I.nf → ρ i = F i) (T : List Nat)
    (mem : Nat → Nat) (rds g : Nat) (buf : List Nat) :
    match mv1 I pc st with
    | .go p s => ∃ g', step4 E ((.run ⟨pc, vals ρ st ++ T, mem, rds⟩, g), buf) =
        ((.run ⟨p, vals ρ s ++ T, mem, rds⟩, g'), buf)
    | .pu o a s => E.toEnv.code pc = o ∧ (o, a.length) ∈ pures ∧ st = a ++ s
    | .ef o => E.toEnv.code pc = o
    | .no => True := by
  unfold mv1
  simp only [fN_eq, fS_eq]
  cases hm : imF I.im pc with
  | some i =>
    dsimp only
    by_cases hi : Nat.blt i I.nf = true
    · rw [hi, Bool.cond_true]
      obtain ⟨c1, c2⟩ := hI.imm _ (imF_sound hm)
      obtain ⟨g', e⟩ := step_push E pc 0x7f 32 c1 (by omega) (by omega) (vals ρ st ++ T) mem rds g buf
      refine ⟨g', e.trans ?_⟩
      rw [c2, ← hF i (Nat.blt_eq.mp hi)]
      rfl
    · rw [Bool.not_eq_true _ |>.mp hi]; trivial
  | none =>
  dsimp only
  generalize ho : natCode I.N I.n pc = o
  have olt : o < 256 := by rw [← ho]; exact natCode_lt _ _ _
  have km := List.all_eq_true.mp kind_move o (List.mem_range.mpr olt)
  have kp := List.all_eq_true.mp kind_pure o (List.mem_range.mpr olt)
  generalize kind o = k at km kp
  simp only [Bool.and_eq_true, Bool.or_eq_true, Bool.not_eq_true', Nat.ble_eq] at km kp
  obtain ⟨⟨⟨⟨⟨⟨k8, k9⟩, k10⟩, k11⟩, k12⟩, k13⟩, k14⟩ := km
  by_cases h8 : Nat.beq k 8 = true
  · rw [h8, Bool.cond_true]
    obtain ⟨o1, o2⟩ := k8.resolve_left (by rw [h8]; decide)
    by_cases hw : (I.has pc (pc + 1 + (o - 0x5f)) && Nat.blt (pc + (o - 0x5f)) I.n) = true
    · rw [hw, Bool.cond_true]
      simp only [Bool.and_eq_true, Nat.blt_eq] at hw
      have hc := hI.code pc (I.has_mono _ _ _ _ hw.1 (Nat.le_refl _) (by omega))
      obtain ⟨g', e⟩ := step_push E pc o (o - 0x5f) (hc.trans ho) (by omega) (by omega) (vals ρ st ++ T) mem rds g buf
      refine ⟨g', ?_⟩
      rw [e, wordN_nat I.N I.n _ _ (pc + 1) (by omega) (fun i hi => hI.code _
        (I.has_mono _ _ _ _ hw.1 (by omega) (by omega))), show I.n - (pc + 1) - (o - 0x5f) = I.n - 1 - pc - (o - 0x5f) by omega]
      rfl
    · rw [Bool.not_eq_true _ |>.mp hw]; trivial
  rw [Bool.not_eq_true _ |>.mp h8, Bool.cond_false]
  by_cases hh : I.has pc (pc + 1) = true
  rotate_left
  · rw [Bool.not_eq_true _ |>.mp hh]; trivial
  rw [hh, Bool.cond_true]
  have hc : E.toEnv.code pc = o := (hI.code pc (I.has_mono _ _ _ _ hh (Nat.le_refl _) (by omega))).trans ho
  by_cases h9 : Nat.beq k 9 = true
  · rw [h9, Bool.cond_true]
    obtain ⟨o1, o2⟩ := k9.resolve_left (by rw [h9]; decide)
    cases hg : st[o - 0x80]? with
    | none => trivial
    | some a => exact step_dup E pc (o - 0x80) (by omega) (by omega) _ _ (vals_get hg T) mem rds g buf
  rw [Bool.not_eq_true _ |>.mp h9, Bool.cond_false]
  by_cases h10 : Nat.beq k 10 = true
  · rw [h10, Bool.cond_true]
    obtain ⟨o1, o2⟩ := k10.resolve_left (by rw [h10]; decide)
    cases st with
    | nil => trivial
    | cons a st =>
      cases hg : st[o - 0x90]? with
      | none => dsimp only; rw [hg]; trivial
      | some b =>
        dsimp only
        rw [hg]
        obtain ⟨g', e⟩ := step_swap E pc (o - 0x90) (by omega) (by omega) (a.val ρ) (vals ρ st ++ T) _ (vals_get hg T)
          mem rds g buf
        rw [vals_set ρ st _ (List.getElem?_eq_some_iff.mp hg).1] at e
        exact ⟨g', e⟩
  rw [Bool.not_eq_true _ |>.mp h10, Bool.cond_false]
  by_cases h4 : Nat.blt k 4 = true
  · rw [h4, Bool.cond_true]
    have hp := of_decide_eq_true (kp.resolve_left (by rw [h4]; decide))
    have k4 : k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 := by have := Nat.blt_eq.mp h4; omega
    clear kp k8 k9 k10 k11 k12 k13 k14 h8 h9 h10 h4
    rcases k4 with rfl | rfl | rfl | rfl
    · exact ⟨hc, hp, rfl⟩
    · match st with
      | [] => trivial
      | a :: st => exact ⟨hc, hp, rfl⟩
    · match st with
      | [] | [_] => trivial
      | a :: b :: st => exact ⟨hc, hp, rfl⟩
    · match st with
      | [] | [_] | [_, _] => trivial
      | a :: b :: c :: st => exact ⟨hc, hp, rfl⟩
  rw [Bool.not_eq_true _ |>.mp h4, Bool.cond_false]
  by_cases h11 : Nat.beq k 11 = true
  · rw [h11, Bool.cond_true]
    have := Nat.eq_of_beq_eq_true (k11.resolve_left (by rw [h11]; decide))
    subst this
    cases st with
    | nil => trivial
    | cons a st => exact step_pop E pc hc _ _ mem rds g buf
  rw [Bool.not_eq_true _ |>.mp h11, Bool.cond_false]
  by_cases h12 : Nat.beq k 12 = true
  · rw [h12, Bool.cond_true]
    have := Nat.eq_of_beq_eq_true (k12.resolve_left (by rw [h12]; decide))
    subst this
    exact step_jd E pc hc _ mem rds g buf
  rw [Bool.not_eq_true _ |>.mp h12, Bool.cond_false]
  by_cases h13 : Nat.beq k 13 = true
  · rw [h13, Bool.cond_true]
    have := Nat.eq_of_beq_eq_true (k13.resolve_left (by rw [h13]; decide))
    subst this
    match st with
    | [] | .v _ :: _ => trivial
    | .c d :: st' =>
      dsimp only
      by_cases hd : I.jd d = true
      · rw [hd, Bool.cond_true]
        exact step_jump E pc hc d (hI.jd d hd) _ mem rds g buf
      · rw [Bool.not_eq_true _ |>.mp hd]; trivial
  rw [Bool.not_eq_true _ |>.mp h13, Bool.cond_false]
  by_cases h14 : Nat.beq k 14 = true
  rotate_left
  · rw [Bool.not_eq_true _ |>.mp h14, Bool.cond_false]
    by_cases h57 : Nat.beq o 0x57 = true
    · rw [h57, Bool.cond_true]
      have := Nat.eq_of_beq_eq_true h57
      subst this
      match st with
      | [] | [.v _] | [.c _] | .v _ :: _ :: _ | .c _ :: .v _ :: _ => exact hc
      | .c d :: .c k :: st' =>
        dsimp only
        by_cases hk : Nat.beq k 0 = true
        · rw [hk, Bool.cond_true]
          have := Nat.eq_of_beq_eq_true hk
          subst this
          obtain ⟨g', e⟩ := step_jumpi0 E pc hc d (vals ρ st' ++ T) mem rds g buf
          exact ⟨g', e⟩
        · rw [Bool.not_eq_true _ |>.mp hk, Bool.cond_false]
          by_cases hd : I.jd d = true
          · rw [hd, Bool.cond_true]
            obtain ⟨g', e⟩ := step_jumpi E pc hc d k (hI.jd d hd) (vals ρ st' ++ T) mem rds g buf
            rw [if_neg (fun h => hk (by rw [h]; rfl))] at e
            exact ⟨g', e⟩
          · rw [Bool.not_eq_true _ |>.mp hd]; trivial
    · rw [Bool.not_eq_true _ |>.mp h57, Bool.cond_false]; exact hc
  rw [h14, Bool.cond_true]
  have o14 := k14.resolve_left (by rw [h14]; decide)
  by_cases h2 : I.has pc (pc + 2) = true
  rotate_left
  · rw [Bool.not_eq_true _ |>.mp h2]; trivial
  rw [h2, Bool.not_true, Bool.cond_false]
  have hx := hI.code (pc + 1) (I.has_mono _ _ _ _ h2 (by omega) (by omega))
  generalize natCode I.N I.n (pc + 1) = x at hx
  by_cases e6 : Nat.beq o 0xe6 = true
  · rw [e6, Bool.cond_true]
    have := Nat.eq_of_beq_eq_true e6
    subst this
    by_cases hs : (sOK x && Nat.blt 0 (decodeSingle x)) = true
    · rw [hs, Bool.cond_true]
      simp only [Bool.and_eq_true, Nat.blt_eq] at hs
      cases hg : st[decodeSingle x - 1]? with
      | none => trivial
      | some a => exact step_dupn E pc x hc hx (sOK_iff hs.1) _ _ (vals_get hg T) hs.2 mem rds g buf
    · rw [Bool.not_eq_true _ |>.mp hs]; trivial
  rw [Bool.not_eq_true _ |>.mp e6, Bool.cond_false]
  by_cases e7 : Nat.beq o 0xe7 = true
  · rw [e7, Bool.cond_true]
    have := Nat.eq_of_beq_eq_true e7
    subst this
    by_cases hs : sOK x = true
    · rw [hs, Bool.cond_true]
      cases hg : swS st 0 (decodeSingle x) with
      | none => trivial
      | some st' =>
        obtain ⟨e, -, l⟩ := swS_sound (ρ := ρ) hg T
        show ∃ g', _ = ((Res.run ⟨pc + 2, vals ρ st' ++ T, mem, rds⟩, g'), buf)
        rw [← e]
        exact step_swapn E pc x hc hx (sOK_iff hs) _ (by simp; omega) mem rds g buf
    · rw [Bool.not_eq_true _ |>.mp hs]; trivial
  rw [Bool.not_eq_true _ |>.mp e7, Bool.cond_false]
  have := Nat.eq_of_beq_eq_true ((o14.resolve_left (by simp [e6, e7])))
  subst this
  by_cases hs : pOK x = true
  · rw [hs, Bool.cond_true]
    cases hg : swS st (decodePair x).1 (decodePair x).2 with
    | none => trivial
    | some st' =>
      obtain ⟨e, -, l⟩ := swS_sound (ρ := ρ) hg T
      show ∃ g', _ = ((Res.run ⟨pc + 2, vals ρ st' ++ T, mem, rds⟩, g'), buf)
      rw [← e]
      exact step_exch E pc x hc hx (pOK_iff hs) _ (by simp; omega) mem rds g buf
  · rw [Bool.not_eq_true _ |>.mp hs]; trivial

end MLDSA.KS.H4.Sim
