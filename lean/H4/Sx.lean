/- SPDX-License-Identifier: MIT
   Symbolic execution of straight-line code and constant jumps on the words of Lin.lean.

   A value is a constant, a linear form, an OR of linear forms (the word that the helpers compare with
   zero), or a test of the calldata size. The abstract memory is a list of words, newest first, over an
   unknown memory. `sstep_sound`: one abstract instruction is one instruction of the model. The
   executor is a function on numbers and lists: each run of a helper is one evaluation in the kernel. -/
import H4.Lin
import MLDSA.KS.Rec.Stage
import MLDSA.KS.Evm4
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q

/-! Values. -/

/-- A test of the calldata size against a constant. -/
inductive Tst where
  | gt (n : Nat)      -- n > size
  | lt (n : Nat)      -- n < size
  | eq (n : Nat)      -- n = size
  | not (t : Tst)
deriving Repr

def Tst.holds (z : Nat) : Tst → Bool
  | .gt n => decide (z < n)
  | .lt n => decide (n < z)
  | .eq n => decide (n = z)
  | .not t => !(t.holds z)

inductive V where
  | c (n : Nat)
  | l (L : Lin)
  | o (Ls : List Lin)
  | z
  | t (b : Tst)
deriving Repr

def orAll (σ : Nat → Nat) : List Lin → Nat
  | [] => 0
  | L :: Ls => ev σ L ||| orAll σ Ls

def V.val (σ : Nat → Nat) (z : Nat) : V → Nat
  | .c n => n
  | .l L => ev σ L
  | .o Ls => orAll σ Ls
  | .z => z
  | .t b => if b.holds z then 1 else 0

/-- Atom 0 is the word of 256 ones, so a constant is a form. -/
def toL : V → Option Lin
  | .c n => match Nat.blt n (2^256) with
    | true => some [⟨0, 256, n⟩]
    | false => none
  | .l L => some L
  | _ => none

theorem toL_ev (σ : Nat → Nat) (h0 : σ 0 = 2^256 - 1) (z : Nat) (v : V) (L : Lin) (h : toL v = some L) :
    ev σ L = v.val σ z := by
  cases v with
  | c n =>
    simp only [toL] at h
    split at h
    · rename_i hn
      cases h
      have hn := Nat.blt_eq.mp hn
      simp only [ev, T.ev, h0, V.val, Nat.xor_zero, Nat.shiftLeft_shiftRight]
      rw [Nat.and_comm, Nat.and_two_pow_sub_one_eq_mod, Nat.mod_eq_of_lt hn]
    · cases h
  | l M => cases h; rfl
  | o Ls => cases h
  | z => cases h
  | t b => cases h

def allLt : List Lin → Bool
  | [] => true
  | L :: Ls => Nat.blt (supp L) (2^256) && allLt Ls

/-- The value is a word. -/
def V.ok : V → Bool
  | .c n => Nat.blt n (2^256)
  | .l L => Nat.blt (supp L) (2^256)
  | .o Ls => allLt Ls
  | .z => false
  | .t _ => true

theorem orAll_lt (σ : Nat → Nat) (Ls : List Lin) (h : allLt Ls = true) : orAll σ Ls < 2^256 := by
  induction Ls with
  | nil => exact Nat.two_pow_pos _
  | cons L Ls ih =>
    simp only [allLt, Bool.and_eq_true] at h
    exact Nat.or_lt_two_pow (ev_lt σ L (Nat.blt_eq.mp h.1)) (ih h.2)

theorem V.ok_lt (σ : Nat → Nat) (z : Nat) (v : V) (h : v.ok = true) : v.val σ z < 2^256 := by
  cases v with
  | c n => exact Nat.blt_eq.mp h
  | l L => exact ev_lt σ L (Nat.blt_eq.mp h)
  | o Ls => exact orAll_lt σ Ls h
  | z => cases h
  | t b =>
    show (if _ then 1 else 0) < _
    split <;> decide

/-! Operations. -/

def andAll (c : Nat) : List Lin → List Lin
  | [] => []
  | L :: Ls => andL c L :: andAll c Ls

theorem andAll_ev (σ : Nat → Nat) (c : Nat) (Ls : List Lin) : orAll σ (andAll c Ls) = orAll σ Ls &&& c := by
  induction Ls with
  | nil => simp [andAll, orAll]
  | cons L Ls ih => simp only [andAll, orAll, andL_ev, ih, Nat.and_or_distrib_right]

def vand : V → V → Option V
  | .c a, .c b => some (.c (Nat.land a b))
  | .c a, .l L => some (.l (andL a L))
  | .l L, .c a => some (.l (andL a L))
  | .c a, .o Ls => some (.o (andAll a Ls))
  | .o Ls, .c a => some (.o (andAll a Ls))
  | _, _ => none

theorem vand_ev (σ : Nat → Nat) (z : Nat) (a b r : V) (h : vand a b = some r) :
    r.val σ z = wand (a.val σ z) (b.val σ z) := by
  unfold wand
  cases a <;> cases b <;> simp only [vand, Option.some.injEq, reduceCtorEq] at h <;> subst h <;>
    simp only [V.val, andL_ev, andAll_ev] <;> first | rfl | exact Nat.and_comm _ _

def vor (a b : V) : Option V :=
  match a, b with
  | .c 0, b => some b
  | .o Ls, .l L => some (.o (L :: Ls))
  | .l L, .o Ls => some (.o (L :: Ls))
  | .c a, .c b => some (.c (Nat.lor a b))
  | a, b =>
    match toL a, toL b with
    | some L, some M =>
      match Nat.land (supp L) (supp M) with
      | 0 => some (.l (xorL L M))
      | _ => some (.o [L, M])
    | _, _ => none

theorem vor_ev (σ : Nat → Nat) (h0 : σ 0 = 2^256 - 1) (z : Nat) (a b r : V) (h : vor a b = some r) :
    r.val σ z = wor (a.val σ z) (b.val σ z) := by
  unfold wor
  have gen : ∀ a b : V, (match toL a, toL b with
    | some L, some M =>
      match Nat.land (supp L) (supp M) with
      | 0 => some (V.l (xorL L M))
      | _ => some (.o [L, M])
    | _, _ => none) = some r → r.val σ z = a.val σ z ||| b.val σ z := by
    intro a b h
    cases ha : toL a with
    | none => rw [ha] at h; cases h
    | some L =>
      cases hb : toL b with
      | none => rw [ha, hb] at h; cases h
      | some M =>
        rw [ha, hb] at h
        simp only at h
        rw [← toL_ev σ h0 z a L ha, ← toL_ev σ h0 z b M hb]
        split at h
        · rename_i hd
          cases h
          rw [or_ev σ L M hd]
          exact xorL_ev σ L M
        · cases h
          simp only [V.val, orAll, Nat.or_zero]
  unfold vor at h
  split at h
  · cases h; simp [V.val]
  · cases h; simp only [V.val, orAll]; exact Nat.or_comm _ _
  · cases h; simp only [V.val, orAll]
  · cases h; rfl
  · exact gen _ _ h

def vxor (a b : V) : Option V :=
  match a, b with
  | .c a, .c b => some (.c (Nat.xor a b))
  | a, b =>
    match toL a, toL b with
    | some L, some M => some (.l (xorL L M))
    | _, _ => none

theorem vxor_ev (σ : Nat → Nat) (h0 : σ 0 = 2^256 - 1) (z : Nat) (a b r : V) (h : vxor a b = some r) :
    r.val σ z = wxor (a.val σ z) (b.val σ z) := by
  unfold wxor
  unfold vxor at h
  split at h
  · cases h; rfl
  · cases ha : toL a with
    | none => rw [ha] at h; cases h
    | some L =>
      cases hb : toL b with
      | none => rw [ha, hb] at h; cases h
      | some M =>
        rw [ha, hb] at h
        cases h
        rw [← toL_ev σ h0 z a L ha, ← toL_ev σ h0 z b M hb]
        exact xorL_ev σ L M

def vshl : V → V → Option V
  | .c s, .c v => match Nat.blt s 256 with
    | true => some (.c (Nat.mod (Nat.shiftLeft v s) (2^256)))
    | false => none
  | .c s, .l L => match Nat.blt s 256 with
    | true => some (.l (shlL s L))
    | false => none
  | _, _ => none

theorem vshl_ev (σ : Nat → Nat) (z : Nat) (a b r : V) (h : vshl a b = some r) :
    r.val σ z = wshl (a.val σ z) (b.val σ z) := by
  unfold vshl at h
  split at h
  · split at h
    · rename_i s v _ hs
      cases h
      show Nat.mod (Nat.shiftLeft v s) _ = wshl s v
      rw [wshl, if_pos (Nat.blt_eq.mp hs)]
      show (v <<< s) % 2^256 = _
      rw [Nat.shiftLeft_eq]; rfl
    · cases h
  · split at h
    · rename_i s v _ hs
      cases h
      show ev σ (shlL s v) = wshl s (ev σ v)
      rw [wshl, if_pos (Nat.blt_eq.mp hs), shlL_ev]; rfl
    · cases h
  · cases h

def vshr : V → V → Option V
  | .c s, .c v => match Nat.blt s 256 with
    | true => some (.c (Nat.shiftRight v s))
    | false => none
  | .c s, .l L => match Nat.blt s 256 with
    | true => match shrL s L with
      | some R => some (.l R)
      | none => none
    | false => none
  | _, _ => none

theorem vshr_ev (σ : Nat → Nat) (z : Nat) (a b r : V) (h : vshr a b = some r) :
    r.val σ z = wshr (a.val σ z) (b.val σ z) := by
  unfold vshr at h
  split at h
  · split at h
    · rename_i s v _ hs
      cases h
      show Nat.shiftRight v s = wshr s v
      rw [wshr, if_pos (Nat.blt_eq.mp hs)]
      exact Nat.shiftRight_eq_div_pow v s
    · cases h
  · split at h
    · rename_i s v _ hs
      split at h
      · rename_i R hR
        cases h
        show ev σ R = wshr s (ev σ v)
        rw [wshr, if_pos (Nat.blt_eq.mp hs)]
        exact shrL_ev σ s v R hR
      · cases h
    · cases h
  · cases h

/-- Multiplication: of constants, or of a form by 2^b + 1 without carry. -/
def vmul : V → V → Option V
  | .c a, .c b => some (.c (Nat.mod (Nat.mul a b) (2^256)))
  | .c k, .l L =>
    let b := Nat.log2 (Nat.sub k 1)
    match Nat.beq k (Nat.add (Nat.pow 2 b) 1) && Nat.beq (Nat.land (supp (shlL b L)) (supp L)) 0 &&
        Nat.blt (supp L) (2^256) && Nat.blt (supp (shlL b L)) (2^256) with
    | true => some (.l (xorL (shlL b L) L))
    | false => none
  | _, _ => none

theorem add_disj (x y : Nat) (h : x &&& y = 0) : x + y = x ||| y := by
  have hx : x < 2^(x + y + 1) := Nat.lt_of_lt_of_le Nat.lt_two_pow_self (Nat.pow_le_pow_right (by decide) (by omega))
  have hy : y < 2^(x + y + 1) := Nat.lt_of_lt_of_le Nat.lt_two_pow_self (Nat.pow_le_pow_right (by decide) (by omega))
  have hs : x + y < 2^(x + y + 1) :=
    Nat.lt_of_lt_of_le Nat.lt_two_pow_self (Nat.pow_le_pow_right (by decide) (by omega))
  have e := BitVec.add_eq_or_of_and_eq_zero (BitVec.ofNat (x + y + 1) x) (BitVec.ofNat (x + y + 1) y) (by
    apply BitVec.eq_of_toNat_eq
    simp only [BitVec.toNat_and, BitVec.toNat_ofNat, Nat.mod_eq_of_lt hx, Nat.mod_eq_of_lt hy, h]
    simp)
  have := congrArg BitVec.toNat e
  simpa only [BitVec.toNat_add, BitVec.toNat_or, BitVec.toNat_ofNat, Nat.mod_eq_of_lt hx, Nat.mod_eq_of_lt hy,
    Nat.mod_eq_of_lt hs] using this

theorem vmul_ev (σ : Nat → Nat) (z : Nat) (a b r : V) (h : vmul a b = some r) :
    r.val σ z = wmul (a.val σ z) (b.val σ z) := by
  unfold vmul at h
  split at h
  · cases h; rfl
  · rename_i k L
    simp only at h
    split at h
    · rename_i hc
      cases h
      simp only [Bool.and_eq_true] at hc
      obtain ⟨⟨⟨h1, h2⟩, h3⟩, h4⟩ := hc
      have h1 := Nat.eq_of_beq_eq_true h1
      have h2 := Nat.eq_of_beq_eq_true h2
      have l1 := ev_lt σ L (Nat.blt_eq.mp h3)
      have l2 := ev_lt σ _ (Nat.blt_eq.mp h4)
      generalize Nat.log2 (Nat.sub k 1) = b at *
      show ev σ (xorL (shlL b L) L) = wmul k (ev σ L)
      rw [xorL_ev, ← or_ev σ _ _ h2]
      have hd : ev σ (shlL b L) &&& ev σ L = 0 := by
        apply Nat.eq_of_testBit_eq
        intro p
        rw [Nat.testBit_and, Nat.zero_testBit]
        have := congrArg (fun x => x.testBit p) h2
        change (supp (shlL b L) &&& supp L).testBit p = _ at this
        rw [Nat.testBit_and, Nat.zero_testBit, Bool.and_eq_false_iff] at this
        rcases this with hp | hp
        · rw [ev_supp σ _ p hp]; rfl
        · rw [ev_supp σ _ p hp]; simp
      have lo := Nat.or_lt_two_pow l2 l1
      rw [← add_disj _ _ hd] at lo ⊢
      have h1 : k = 2^b + 1 := h1
      rw [wmul, h1, Nat.add_mul, Nat.one_mul, Nat.mul_comm (2^b)]
      show _ = (ev σ L * 2^b + ev σ L) % 2^256
      rw [Nat.add_mod, ← shlL_ev, Nat.mod_eq_of_lt l1, Nat.mod_eq_of_lt lo]
    · cases h
  · cases h

def vadd : V → V → Option V
  | .c a, .c b => some (.c (Nat.mod (Nat.add a b) (2^256)))
  | _, _ => none

theorem vadd_ev (σ : Nat → Nat) (z : Nat) (a b r : V) (h : vadd a b = some r) :
    r.val σ z = wadd (a.val σ z) (b.val σ z) := by
  unfold vadd at h
  split at h
  · cases h; rfl
  · cases h

/-- NOT, ISZERO, EQ, LT, GT, by opcode. -/
def vnot : V → Option V
  | .c a => match Nat.blt a (2^256) with
    | true => some (.c (Nat.sub (2^256 - 1) a))
    | false => none
  | _ => none

def viszero : V → Option V
  | .c a => some (.c (match Nat.beq a 0 with | true => 1 | false => 0))
  | .t b => some (.t (.not b))
  | _ => none

theorem viszero_ev (σ : Nat → Nat) (z : Nat) (a r : V) (h : viszero a = some r) :
    r.val σ z = if a.val σ z = 0 then 1 else 0 := by
  unfold viszero at h
  split at h
  · rename_i n
    cases h
    show (match Nat.beq n 0 with | true => 1 | false => 0) = if n = 0 then 1 else 0
    cases hb : Nat.beq n 0 with
    | true => rw [if_pos (Nat.eq_of_beq_eq_true hb)]
    | false => rw [if_neg (Nat.ne_of_beq_eq_false hb)]
  · rename_i b
    cases h
    show (if (Tst.not b).holds z then 1 else 0) = if (if b.holds z then 1 else 0) = 0 then 1 else 0
    have : (Tst.not b).holds z = !(b.holds z) := rfl
    rw [this]
    by_cases hb : b.holds z = true
    · simp [hb]
    · simp [hb]
  · cases h

def vtst (o : Nat) : V → V → Option V
  | .c a, .c b =>
    match Nat.beq o 0x14 with
    | true => some (.c (match Nat.beq a b with | true => 1 | false => 0))
    | false => match Nat.beq o 0x10 with
      | true => some (.c (match Nat.blt a b with | true => 1 | false => 0))
      | false => some (.c (match Nat.blt b a with | true => 1 | false => 0))
  | .c a, .z =>
    match Nat.beq o 0x14 with
    | true => some (.t (.eq a))
    | false => match Nat.beq o 0x10 with
      | true => some (.t (.lt a))
      | false => some (.t (.gt a))
  | .z, .c a =>
    match Nat.beq o 0x14 with
    | true => some (.t (.eq a))
    | false => match Nat.beq o 0x10 with
      | true => some (.t (.gt a))
      | false => some (.t (.lt a))
  | _, _ => none

/-- What the model pushes for EQ, LT and GT. -/
def tstN (o a b : Nat) : Nat :=
  if o = 0x14 then (if a = b then 1 else 0) else if o = 0x10 then (if a < b then 1 else 0) else (if b < a then 1 else 0)

theorem ite_dec (p : Prop) [Decidable p] : (if decide p = true then (1 : Nat) else 0) = if p then 1 else 0 := by
  by_cases h : p <;> simp [h]

theorem vtst_ev (σ : Nat → Nat) (z o : Nat) (a b r : V) (h : vtst o a b = some r) :
    r.val σ z = tstN o (a.val σ z) (b.val σ z) := by
  have bq : ∀ a b : Nat, (match Nat.beq a b with | true => 1 | false => 0) = if a = b then 1 else 0 := by
    intro a b
    cases hb : Nat.beq a b with
    | true => rw [if_pos (Nat.eq_of_beq_eq_true hb)]
    | false => rw [if_neg (Nat.ne_of_beq_eq_false hb)]
  have bl : ∀ a b : Nat, (match Nat.blt a b with | true => 1 | false => 0) = if a < b then 1 else 0 := by
    intro a b
    cases hb : Nat.blt a b with
    | true => rw [if_pos (Nat.blt_eq.mp hb)]
    | false => rw [if_neg (fun h => by rw [Nat.blt_eq.mpr h] at hb; cases hb)]
  unfold tstN
  unfold vtst at h
  split at h
  · split at h
    · rename_i ho
      cases h; rw [if_pos (Nat.eq_of_beq_eq_true ho)]; exact bq _ _
    · rename_i ho
      rw [if_neg (Nat.ne_of_beq_eq_false ho)]
      split at h
      · rename_i ho; cases h; rw [if_pos (Nat.eq_of_beq_eq_true ho)]; exact bl _ _
      · rename_i ho; cases h; rw [if_neg (Nat.ne_of_beq_eq_false ho)]; exact bl _ _
  · split at h
    · rename_i ho
      cases h; rw [if_pos (Nat.eq_of_beq_eq_true ho)]; exact ite_dec _
    · rename_i ho
      rw [if_neg (Nat.ne_of_beq_eq_false ho)]
      split at h
      · rename_i ho; cases h; rw [if_pos (Nat.eq_of_beq_eq_true ho)]; exact ite_dec _
      · rename_i ho; cases h; rw [if_neg (Nat.ne_of_beq_eq_false ho)]; exact ite_dec _
  · split at h
    · rename_i ho
      cases h; rw [if_pos (Nat.eq_of_beq_eq_true ho)]
      rename_i a _
      show (if decide (a = z) = true then 1 else 0) = if z = a then 1 else 0
      rw [ite_dec]
      by_cases e : a = z
      · rw [if_pos e, if_pos e.symm]
      · rw [if_neg e, if_neg (fun h => e h.symm)]
    · rename_i ho
      rw [if_neg (Nat.ne_of_beq_eq_false ho)]
      split at h
      · rename_i ho; cases h; rw [if_pos (Nat.eq_of_beq_eq_true ho)]; exact ite_dec _
      · rename_i ho; cases h; rw [if_neg (Nat.ne_of_beq_eq_false ho)]; exact ite_dec _
  · cases h

/-! Memory: words written, newest first. -/

abbrev Mem := List (Nat × V)

def cdA (a : Nat) : Lin := [⟨Nat.add (Nat.mul 2 a) 1, 256, 2^256 - 1⟩]
def memA (a : Nat) : Lin := [⟨Nat.add (Nat.mul 2 a) 2, 256, 2^256 - 1⟩]

/-- The words `a .. a + 31` and `b .. b + 31` are disjoint. -/
def dis (a b : Nat) : Bool := Nat.ble (Nat.add a 32) b || Nat.ble (Nat.add b 32) a

def load (a : Nat) : Mem → Option V
  | [] => some (.l (memA a))
  | p :: M => match Nat.beq a p.1 with
    | true => some p.2
    | false => match dis a p.1 with
      | true => load a M
      | false => none

/-- The memory without the word at `a`; `none` if another word overlaps it. -/
def drop (a : Nat) : Mem → Option Mem
  | [] => some []
  | p :: M => match Nat.beq a p.1 with
    | true => drop a M
    | false => match dis a p.1 with
      | true => match drop a M with
        | some R => some (p :: R)
        | none => none
      | false => none

/-- The atoms: ones, calldata words, words of the memory at the start. -/
def sig (cd : Nat → UInt8) (m0 : Nat → Nat) (n : Nat) : Nat :=
  if n = 0 then 2^256 - 1 else if n % 2 = 1 then cdword cd (n / 2) else wordAt m0 (n / 2 - 1)

theorem ev_atom (σ : Nat → Nat) (n : Nat) (h : σ n < 2^256) : ev σ [⟨n, 256, 2^256 - 1⟩] = σ n := by
  simp only [ev, T.ev, Nat.xor_zero, Nat.shiftLeft_shiftRight]
  rw [Nat.and_two_pow_sub_one_eq_mod, Nat.mod_eq_of_lt h]

theorem ev_cd (cd : Nat → UInt8) (m0 : Nat → Nat) (a : Nat) : ev (sig cd m0) (cdA a) = cdword cd a := by
  have e : sig cd m0 (2 * a + 1) = cdword cd a := by
    unfold sig; rw [if_neg (by omega), if_pos (by omega), show (2 * a + 1) / 2 = a by omega]
  rw [← e]
  refine ev_atom _ (2 * a + 1) ?_
  rw [e]
  exact Rec.wordAt_lt _ a (fun x => UInt8.toNat_lt _)

theorem ev_mem (cd : Nat → UInt8) (m0 : Nat → Nat) (hm : ∀ x, m0 x < 256) (a : Nat) :
    ev (sig cd m0) (memA a) = wordAt m0 a := by
  have e : sig cd m0 (2 * a + 2) = wordAt m0 a := by
    unfold sig; rw [if_neg (by omega), if_neg (by omega), show (2 * a + 2) / 2 - 1 = a by omega]
  rw [← e]
  refine ev_atom _ (2 * a + 2) ?_
  rw [e]
  exact Rec.wordAt_lt _ a hm

/-- The abstract memory over `m0` describes `m`. -/
structure MR (σ : Nat → Nat) (z : Nat) (m0 : Nat → Nat) (M : Mem) (m : Nat → Nat) : Prop where
  lt : ∀ x, m x < 256
  word : ∀ p ∈ M, wordAt m p.1 = p.2.val σ z
  out : ∀ x, (∀ p ∈ M, x < p.1 ∨ p.1 + 32 ≤ x) → m x = m0 x

theorem dis_or {a b : Nat} (h : dis a b = true) : a + 32 ≤ b ∨ b + 32 ≤ a := by
  unfold dis at h
  rw [Bool.or_eq_true] at h
  exact h.imp Nat.le_of_ble_eq_true Nat.le_of_ble_eq_true

theorem load_or (a : Nat) (M : Mem) (v : V) (h : load a M = some v) :
    (∃ p ∈ M, p.1 = a ∧ p.2 = v) ∨ (v = .l (memA a) ∧ ∀ p ∈ M, a + 32 ≤ p.1 ∨ p.1 + 32 ≤ a) := by
  induction M with
  | nil => cases h; exact Or.inr ⟨rfl, fun p hp => absurd hp (by simp)⟩
  | cons p M ih =>
    unfold load at h
    split at h
    · rename_i he
      cases h
      exact Or.inl ⟨p, by simp, (Nat.eq_of_beq_eq_true he).symm, rfl⟩
    · split at h
      · rename_i hd
        rcases ih h with ⟨q, hq, e⟩ | ⟨e, hq⟩
        · exact Or.inl ⟨q, by simp [hq], e⟩
        · refine Or.inr ⟨e, fun q hq' => ?_⟩
          rcases List.mem_cons.mp hq' with rfl | hq'
          · exact dis_or hd
          · exact hq q hq'
      · cases h

theorem load_ev (cd : Nat → UInt8) (m0 : Nat → Nat) (hm0 : ∀ x, m0 x < 256) (z : Nat) (M : Mem) (m : Nat → Nat)
    (R : MR (sig cd m0) z m0 M m) (a : Nat) (v : V) (h : load a M = some v) :
    v.val (sig cd m0) z = wordAt m a := by
  rcases load_or a M v h with ⟨p, hp, e1, e2⟩ | ⟨e, hd⟩
  · rw [← e2, ← e1]; exact (R.word p hp).symm
  · subst e
    show ev _ (memA a) = _
    rw [ev_mem cd m0 hm0]
    apply Rec.wordAt_congr
    intro j hj
    symm
    apply R.out
    intro p hp
    have := hd p hp
    omega

theorem drop_mem (a : Nat) (M R : Mem) (h : drop a M = some R) :
    (∀ p ∈ R, p ∈ M ∧ (a + 32 ≤ p.1 ∨ p.1 + 32 ≤ a)) ∧ ∀ p ∈ M, p.1 = a ∨ p ∈ R := by
  induction M generalizing R with
  | nil => cases h; simp
  | cons p M ih =>
    unfold drop at h
    split at h
    · rename_i he
      obtain ⟨h1, h2⟩ := ih R h
      refine ⟨fun q hq => ⟨by simp [(h1 q hq).1], (h1 q hq).2⟩, fun q hq => ?_⟩
      rcases List.mem_cons.mp hq with rfl | hq
      · exact Or.inl (Nat.eq_of_beq_eq_true he).symm
      · exact h2 q hq
    · split at h
      · rename_i hd
        cases hr : drop a M with
        | none => rw [hr] at h; cases h
        | some R' =>
          rw [hr] at h
          cases h
          obtain ⟨h1, h2⟩ := ih R' hr
          constructor
          · intro q hq
            rcases List.mem_cons.mp hq with rfl | hq
            · exact ⟨by simp, dis_or hd⟩
            · exact ⟨by simp [(h1 q hq).1], (h1 q hq).2⟩
          · intro q hq
            rcases List.mem_cons.mp hq with rfl | hq
            · exact Or.inr (by simp)
            · exact (h2 q hq).imp id (fun h => by simp [h])
      · cases h

theorem store_mr (σ : Nat → Nat) (z : Nat) (m0 : Nat → Nat) (M R : Mem) (m : Nat → Nat) (H : MR σ z m0 M m) (a : Nat)
    (v : V) (hv : v.val σ z < 2^256) (h : drop a M = some R) : MR σ z m0 ((a, v) :: R) (mstore m a (v.val σ z)) := by
  obtain ⟨h1, h2⟩ := drop_mem a M R h
  refine ⟨Rec.mstore_lt _ _ _ H.lt, ?_, ?_⟩
  · intro p hp
    rcases List.mem_cons.mp hp with rfl | hp
    · exact Rec.wordAt_mstore m _ _ hv
    · obtain ⟨hm, hd⟩ := h1 p hp
      rw [← H.word p hm]
      apply Rec.wordAt_congr
      intro j hj
      exact Rec.mstore_out m _ _ _ (by omega)
  · intro x hx
    have ha := hx (a, v) (by simp)
    simp only at ha
    rw [Rec.mstore_out m _ _ _ ha]
    apply H.out
    intro p hp
    rcases h2 p hp with e | hr
    · rw [e]; exact ha
    · exact hx p (by simp [hr])

/-! One instruction. -/

def setAt : Nat → V → List V → List V
  | _, _, [] => []
  | 0, v, _ :: st => v :: st
  | n + 1, v, w :: st => w :: setAt n v st

def nth : Nat → List V → Option V
  | _, [] => none
  | 0, v :: _ => some v
  | n + 1, _ :: st => nth n st

/-- `k v`, with the new part of v evaluated. -/
def fV {β : Type} (v : V) (k : V → β) : β := match v with
  | .c n => fN n fun n => k (.c n)
  | .l L => fL L fun L => k (.l L)
  | .o (L :: Ls) => fL L fun L => k (.o (L :: Ls))
  | v => k v

theorem fV_eq {β : Type} (v : V) (k : V → β) : fV v k = k v := by
  unfold fV; split <;> simp only [fN_eq, fL_eq]

/-- A result in place of the operands. -/
def ret1 (r : Option V) (st : List V) (M : Mem) : Option (List V × Mem) :=
  match r with
  | some v => fV v fun v => some (v :: st, M)
  | none => none

def sother (b : Nat) (st : List V) (M : Mem) : Option (List V × Mem) :=
  match Nat.beq b 0x19 with
  | true => match st with
    | a :: st => ret1 (vnot a) st M
    | _ => none
  | false => match Nat.beq b 0x36 with
    | true => some (.z :: st, M)
    | false => match Nat.beq b 0x15 with
      | true => match st with
        | a :: st => ret1 (viszero a) st M
        | _ => none
      | false => match Nat.beq b 0x14 || Nat.beq b 0x10 || Nat.beq b 0x11 with
        | true => match st with
          | a :: c :: st => ret1 (vtst b a c) st M
          | _ => none
        | false => none

def sstep (op : Op) (st : List V) (M : Mem) : Option (List V × Mem) :=
  match op with
  | .push _ v => some (.c v :: st, M)
  | .dup k => match k with
    | 0 => none
    | k + 1 => match Nat.blt k 16 with
      | true => ret1 (nth k st) st M
      | false => none
  | .swap k => match k with
    | 0 => none
    | k + 1 => match Nat.blt k 16, st with
      | true, a :: st => match nth k st with
        | some b => some (b :: setAt k a st, M)
        | none => none
      | _, _ => none
  | .pop => match st with
    | _ :: st => some (st, M)
    | _ => none
  | .and => match st with
    | a :: b :: st => ret1 (vand a b) st M
    | _ => none
  | .or => match st with
    | a :: b :: st => ret1 (vor a b) st M
    | _ => none
  | .xor => match st with
    | a :: b :: st => ret1 (vxor a b) st M
    | _ => none
  | .shl => match st with
    | a :: b :: st => ret1 (vshl a b) st M
    | _ => none
  | .shr => match st with
    | a :: b :: st => ret1 (vshr a b) st M
    | _ => none
  | .mul => match st with
    | a :: b :: st => ret1 (vmul a b) st M
    | _ => none
  | .add => match st with
    | a :: b :: st => ret1 (vadd a b) st M
    | _ => none
  | .cdl => match st with
    | .c a :: st => some (.l (cdA a) :: st, M)
    | _ => none
  | .mload => match st with
    | .c a :: st => ret1 (load a M) st M
    | _ => none
  | .mstore => match st with
    | .c a :: v :: st => match v.ok with
      | true => match drop a M with
        | some R => some (st, (a, v) :: R)
        | none => none
      | false => none
    | _ => none
  | .other b => sother b st M
  | _ => none

theorem nth_map (f : V → Nat) (S : List Nat) : ∀ (k : Nat) (st : List V) (v : V), nth k st = some v →
    (st.map f ++ S)[k]? = some (f v) := by
  intro k
  induction k with
  | zero =>
    intro st v h
    cases st with
    | nil => cases h
    | cons w st => cases h; rfl
  | succ k ih =>
    intro st v h
    cases st with
    | nil => cases h
    | cons w st => exact ih st v h

theorem setAt_map (f : V → Nat) (S : List Nat) (a : V) : ∀ (k : Nat) (st : List V) (v : V), nth k st = some v →
    (setAt k a st).map f ++ S = (st.map f ++ S).set k (f a) := by
  intro k
  induction k with
  | zero =>
    intro st v h
    cases st with
    | nil => cases h
    | cons w st => rfl
  | succ k ih =>
    intro st v h
    cases st with
    | nil => cases h
    | cons w st =>
      show f w :: ((setAt k a st).map f ++ S) = f w :: _
      rw [ih st v h]
      rfl

/-- The abstract state describes a stack and a memory. -/
structure SR (E : Env3) (m0 : Nat → Nat) (S : List Nat) (a : List V × Mem) (st : List Nat) (m : Nat → Nat) : Prop where
  stk : st = a.1.map (V.val (sig E.toEnv.cd m0) E.cdsize) ++ S
  mem : MR (sig E.toEnv.cd m0) E.cdsize m0 a.2 m

theorem ret1_inv {r : Option V} {st : List V} {M : Mem} {a' : List V × Mem} (h : ret1 r st M = some a') :
    ∃ v, r = some v ∧ a' = (v :: st, M) := by
  cases r with
  | none => cases h
  | some v => simp only [ret1, fV_eq] at h; cases h; exact ⟨v, rfl, rfl⟩

theorem sstep_sound (E : Env3) (m0 : Nat → Nat) (hm0 : ∀ x, m0 x < 256) (S : List Nat) (op : Op) (a a' : List V × Mem)
    (h : sstep op a.1 a.2 = some a') (st : List Nat) (m : Nat → Nat) (H : SR E m0 S a st m) :
    ∃ st' m', (∀ ms, ∃ ms', step1 E (.running ⟨st, m⟩, ms) op = (.running ⟨st', m'⟩, ms')) ∧ SR E m0 S a' st' m' := by
  obtain ⟨as, M⟩ := a
  obtain ⟨hst, hM⟩ := H
  simp only at hst hM h
  subst hst
  have h0 : sig E.toEnv.cd m0 0 = 2^256 - 1 := rfl
  cases op with
  | push w v => cases h; exact ⟨_, _, fun _ => ⟨_, rfl⟩, rfl, hM⟩
  | dup k =>
    cases k with
    | zero => cases h
    | succ k =>
      simp only [sstep] at h
      split at h
      · rename_i hk
        have hk := Nat.blt_eq.mp hk
        obtain ⟨v, hv, rfl⟩ := ret1_inv h
        refine ⟨_, m, fun ms => ⟨ms, ?_⟩, rfl, hM⟩
        show (step E.toEnv.cd _ (.dup (k+1)), _) = _
        have := nth_map (V.val (sig E.toEnv.cd m0) E.cdsize) S k as v hv
        simp only [step, Nat.add_sub_cancel, this]
        rw [if_pos (by omega)]
        rfl
      · cases h
  | swap k =>
    cases k with
    | zero => cases h
    | succ k =>
      simp only [sstep] at h
      split at h
      · rename_i x as' hk
        have hk := Nat.blt_eq.mp hk
        split at h
        · rename_i b hb
          cases h
          refine ⟨_, m, fun ms => ⟨ms, ?_⟩, rfl, hM⟩
          show (step E.toEnv.cd _ (.swap (k+1)), _) = _
          have e1 := nth_map (V.val (sig E.toEnv.cd m0) E.cdsize) S k as' b hb
          have e2 := setAt_map (V.val (sig E.toEnv.cd m0) E.cdsize) S x k as' b hb
          simp only [step, List.map_cons, List.cons_append, List.getElem?_cons_succ, e1, Nat.add_sub_cancel, e2]
          rw [if_pos (by omega)]
          rfl
        · cases h
      · cases h
  | pop =>
    simp only [sstep] at h
    split at h
    · cases h; exact ⟨_, _, fun _ => ⟨_, rfl⟩, rfl, hM⟩
    · cases h
  | and =>
    simp only [sstep] at h
    split at h
    · obtain ⟨v, hv, rfl⟩ := ret1_inv h
      refine ⟨_, _, fun _ => ⟨_, rfl⟩, ?_, hM⟩
      show wand _ _ :: _ = _ :: _
      rw [← vand_ev _ _ _ _ _ hv]
    · cases h
  | or =>
    simp only [sstep] at h
    split at h
    · obtain ⟨v, hv, rfl⟩ := ret1_inv h
      refine ⟨_, _, fun _ => ⟨_, rfl⟩, ?_, hM⟩
      show wor _ _ :: _ = _ :: _
      rw [← vor_ev _ h0 _ _ _ _ hv]
    · cases h
  | xor =>
    simp only [sstep] at h
    split at h
    · obtain ⟨v, hv, rfl⟩ := ret1_inv h
      refine ⟨_, _, fun _ => ⟨_, rfl⟩, ?_, hM⟩
      show wxor _ _ :: _ = _ :: _
      rw [← vxor_ev _ h0 _ _ _ _ hv]
    · cases h
  | shl =>
    simp only [sstep] at h
    split at h
    · obtain ⟨v, hv, rfl⟩ := ret1_inv h
      refine ⟨_, _, fun _ => ⟨_, rfl⟩, ?_, hM⟩
      show wshl _ _ :: _ = _ :: _
      rw [← vshl_ev _ _ _ _ _ hv]
    · cases h
  | shr =>
    simp only [sstep] at h
    split at h
    · obtain ⟨v, hv, rfl⟩ := ret1_inv h
      refine ⟨_, _, fun _ => ⟨_, rfl⟩, ?_, hM⟩
      show wshr _ _ :: _ = _ :: _
      rw [← vshr_ev _ _ _ _ _ hv]
    · cases h
  | mul =>
    simp only [sstep] at h
    split at h
    · obtain ⟨v, hv, rfl⟩ := ret1_inv h
      refine ⟨_, _, fun _ => ⟨_, rfl⟩, ?_, hM⟩
      show wmul _ _ :: _ = _ :: _
      rw [← vmul_ev _ _ _ _ _ hv]
    · cases h
  | add =>
    simp only [sstep] at h
    split at h
    · obtain ⟨v, hv, rfl⟩ := ret1_inv h
      refine ⟨_, _, fun _ => ⟨_, rfl⟩, ?_, hM⟩
      show wadd _ _ :: _ = _ :: _
      rw [← vadd_ev _ _ _ _ _ hv]
    · cases h
  | cdl =>
    simp only [sstep] at h
    split at h
    · cases h
      refine ⟨_, _, fun _ => ⟨_, rfl⟩, ?_, hM⟩
      show cdword _ _ :: _ = ev _ (cdA _) :: _
      rw [ev_cd]; rfl
    · cases h
  | mload =>
    simp only [sstep] at h
    split at h
    · obtain ⟨v, hv, rfl⟩ := ret1_inv h
      refine ⟨_, _, fun _ => ⟨_, rfl⟩, ?_, hM⟩
      show wordAt _ _ :: _ = _ :: _
      exact congrArg (· :: _) (load_ev E.toEnv.cd m0 hm0 E.cdsize M m hM _ v hv).symm
    · cases h
  | mstore =>
    simp only [sstep] at h
    split at h
    · split at h
      · rename_i hv
        split at h
        · rename_i R hR
          cases h
          exact ⟨_, _, fun _ => ⟨_, rfl⟩, rfl, store_mr _ _ m0 M R m hM _ _ (V.ok_lt _ _ _ hv) hR⟩
        · cases h
      · cases h
    · cases h
  | other b =>
    simp only [sstep, sother] at h
    split at h
    · rename_i hb
      have hb := Nat.eq_of_beq_eq_true hb
      subst hb
      split at h
      · rename_i x as'
        obtain ⟨v, hv, rfl⟩ := ret1_inv h
        refine ⟨_, _, fun _ => ⟨_, rfl⟩, ?_, hM⟩
        cases x with
        | c n =>
          simp only [vnot] at hv
          split at hv
          · cases hv; rfl
          · cases hv
        | _ => cases hv
      · cases h
    · split at h
      · rename_i hb
        have hb := Nat.eq_of_beq_eq_true hb
        subst hb
        cases h
        exact ⟨_, _, fun _ => ⟨_, rfl⟩, rfl, hM⟩
      · split at h
        · rename_i hb
          have hb := Nat.eq_of_beq_eq_true hb
          subst hb
          split at h
          · obtain ⟨v, hv, rfl⟩ := ret1_inv h
            refine ⟨_, _, fun _ => ⟨_, rfl⟩, ?_, hM⟩
            show (if _ = 0 then 1 else 0) :: _ = _ :: _
            rw [← viszero_ev _ _ _ _ hv]
          · cases h
        · split at h
          · rename_i hb
            split at h
            · obtain ⟨v, hv, rfl⟩ := ret1_inv h
              have e := vtst_ev (sig E.toEnv.cd m0) E.cdsize _ _ _ _ hv
              simp only [Bool.or_eq_true] at hb
              rcases hb with (hb | hb) | hb <;> have hb := Nat.eq_of_beq_eq_true hb <;> subst hb
              · refine ⟨_, _, fun _ => ⟨_, rfl⟩, ?_, hM⟩
                exact congrArg (· :: _) e.symm
              · refine ⟨_, _, fun _ => ⟨_, rfl⟩, ?_, hM⟩
                exact congrArg (· :: _) e.symm
              · refine ⟨_, _, fun _ => ⟨_, rfl⟩, ?_, hM⟩
                exact congrArg (· :: _) e.symm
            · cases h
          · cases h
  | _ => cases h

def srun : List Op → List V × Mem → Option (List V × Mem)
  | [], a => some a
  | op :: P, a => match sstep op a.1 a.2 with
    | some a' => srun P a'
    | none => none

theorem srun_all (E : Env3) (m0 : Nat → Nat) (hm0 : ∀ x, m0 x < 256) (S : List Nat) (P : List Op)
    (a a' : List V × Mem) (h : srun P a = some a') (st : List Nat) (m : Nat → Nat) (H : SR E m0 S a st m) :
    ∃ st' m', (∀ ms, ∃ ms', run1 E P (.running ⟨st, m⟩, ms) = (.running ⟨st', m'⟩, ms')) ∧ SR E m0 S a' st' m' := by
  induction P generalizing a st m with
  | nil => cases h; exact ⟨st, m, fun ms => ⟨ms, rfl⟩, H⟩
  | cons op P ih =>
    unfold srun at h
    split at h
    · rename_i a1 h1
      obtain ⟨s1, m1, r1, H1⟩ := sstep_sound E m0 hm0 S op a a1 h1 st m H
      obtain ⟨s2, m2, r2, H2⟩ := ih a1 h s1 m1 H1
      refine ⟨s2, m2, fun ms => ?_, H2⟩
      obtain ⟨w, hw⟩ := r1 ms
      obtain ⟨w2, hw2⟩ := r2 w
      refine ⟨w2, ?_⟩
      show run1 E P (step1 E _ op) = _
      rw [hw, hw2]
    · cases h

end MLDSA.KS.H4
