/- SPDX-License-Identifier: MIT
   Words as XORs of shifted and masked atoms.

   The helpers of the hinted verifiers move bits between bytes and the bit-interleaved states of the
   four-way Keccak-f. Every word that they compute on the way is an XOR of terms: an atom (a word of the
   calldata, of the memory, a constant), shifted, under a mask. `Lin` is that normal form, on numbers
   that the kernel multiplies and masks at once, and each operation below is proved against the word
   operation of the model. -/
import MLDSA.KS.Evm
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA.KS MLDSA.KS.Evm

/-- Atom `a` shifted left by `o - 256` (right by `256 - o`), under the mask `m`. -/
structure T where
  a : Nat
  o : Nat
  m : Nat
deriving Repr

abbrev Lin := List T

def T.ev (σ : Nat → Nat) (t : T) : Nat := ((σ t.a <<< t.o) >>> 256) &&& t.m

def ev (σ : Nat → Nat) : Lin → Nat
  | [] => 0
  | t :: L => t.ev σ ^^^ ev σ L

theorem T.ev_testBit (σ : Nat → Nat) (t : T) (p : Nat) :
    (t.ev σ).testBit p = (decide (t.o ≤ p + 256) && (σ t.a).testBit (p + 256 - t.o) && t.m.testBit p) := by
  simp only [T.ev, Nat.testBit_and, Nat.testBit_shiftRight, Nat.testBit_shiftLeft]
  rw [Nat.add_comm 256 p]

/-! Masks. -/

def supp : Lin → Nat
  | [] => 0
  | t :: L => t.m ||| supp L

theorem ev_supp (σ : Nat → Nat) (L : Lin) (p : Nat) (h : (supp L).testBit p = false) : (ev σ L).testBit p = false := by
  induction L with
  | nil => simp [ev]
  | cons t L ih =>
    simp only [supp, Nat.testBit_or, Bool.or_eq_false_iff] at h
    simp only [ev, Nat.testBit_xor, T.ev_testBit, h.1, ih h.2, Bool.and_false, Bool.xor_false]

/-- Masks below 2^256. -/
def wf (L : Lin) : Bool := Nat.blt (supp L) (2^256)

theorem ev_lt (σ : Nat → Nat) (L : Lin) (h : supp L < 2^256) : ev σ L < 2^256 := by
  apply Nat.lt_pow_two_of_testBit
  intro i hi
  apply ev_supp
  exact Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le h (Nat.pow_le_pow_right (by decide) hi))

/-! AND with a constant. -/

def andL (c : Nat) : Lin → Lin
  | [] => []
  | t :: L => match Nat.land t.m c with
    | 0 => andL c L
    | m => ⟨t.a, t.o, m⟩ :: andL c L

theorem andL_ev (σ : Nat → Nat) (c : Nat) (L : Lin) : ev σ (andL c L) = ev σ L &&& c := by
  induction L with
  | nil => simp [andL, ev]
  | cons t L ih =>
    have e : t.ev σ &&& c = ((σ t.a <<< t.o) >>> 256) &&& (Nat.land t.m c) := by
      show _ = _ &&& (t.m &&& c)
      rw [T.ev, Nat.and_assoc]
    unfold andL
    rw [ev, Nat.and_xor_distrib_right, ← ih, e]
    split
    · rename_i h; rw [h, Nat.and_zero, Nat.zero_xor]
    · rfl

/-! XOR. -/

/-- One term XORed into a form: terms with the same atom and shift merge. -/
def insL (t : T) : Lin → Lin
  | [] => [t]
  | u :: L => match Nat.beq t.a u.a && Nat.beq t.o u.o with
    | true => match Nat.xor t.m u.m with
      | 0 => L
      | m => ⟨t.a, t.o, m⟩ :: L
    | false => u :: insL t L

theorem insL_ev (σ : Nat → Nat) (t : T) (L : Lin) : ev σ (insL t L) = t.ev σ ^^^ ev σ L := by
  induction L with
  | nil => rfl
  | cons u L ih =>
    unfold insL
    cases h : Nat.beq t.a u.a && Nat.beq t.o u.o with
    | false => simp only [ev, ih]; rw [← Nat.xor_assoc, ← Nat.xor_assoc, Nat.xor_comm (u.ev σ)]
    | true =>
      simp only [Bool.and_eq_true] at h
      have h1 := Nat.eq_of_beq_eq_true h.1
      have h2 := Nat.eq_of_beq_eq_true h.2
      have e : t.ev σ ^^^ u.ev σ = ((σ t.a <<< t.o) >>> 256) &&& (Nat.xor t.m u.m) := by
        show _ = _ &&& (t.m ^^^ u.m)
        rw [T.ev, T.ev, ← h1, ← h2, Nat.and_xor_distrib_left]
      simp only [ev]
      rw [← Nat.xor_assoc, e]
      split
      · rename_i h; rw [h, Nat.and_zero, Nat.zero_xor]
      · rfl

def mrg : Nat → Lin → Lin → Lin
  | 0, L, M => L ++ M
  | _ + 1, [], M => M
  | _ + 1, t :: L, [] => t :: L
  | n + 1, t :: L, u :: M => match Nat.beq t.a u.a with
    | true => match Nat.beq t.o u.o with
      | true => match Nat.xor t.m u.m with
        | 0 => mrg n L M
        | m => ⟨t.a, t.o, m⟩ :: mrg n L M
      | false => match Nat.blt t.o u.o with
        | true => t :: mrg n L (u :: M)
        | false => u :: mrg n (t :: L) M
    | false => match Nat.blt t.a u.a with
      | true => t :: mrg n L (u :: M)
      | false => u :: mrg n (t :: L) M

theorem ev_append (σ : Nat → Nat) (L M : Lin) : ev σ (L ++ M) = ev σ L ^^^ ev σ M := by
  induction L with
  | nil => simp [ev]
  | cons t L ih => rw [List.cons_append, ev, ih, ev, Nat.xor_assoc]

theorem mrg_ev (σ : Nat → Nat) : ∀ (n : Nat) (L M : Lin), ev σ (mrg n L M) = ev σ L ^^^ ev σ M := by
  intro n
  induction n with
  | zero => exact ev_append σ
  | succ n ih =>
    intro L M
    cases L with
    | nil => simp [mrg, ev]
    | cons t L =>
      cases M with
      | nil => simp [mrg, ev]
      | cons u M =>
        have c1 : t.ev σ ^^^ (ev σ L ^^^ (u.ev σ ^^^ ev σ M)) = (t.ev σ ^^^ ev σ L) ^^^ (u.ev σ ^^^ ev σ M) := by
          rw [Nat.xor_assoc]
        have c2 : u.ev σ ^^^ ((t.ev σ ^^^ ev σ L) ^^^ ev σ M) = (t.ev σ ^^^ ev σ L) ^^^ (u.ev σ ^^^ ev σ M) := by
          rw [← Nat.xor_assoc, Nat.xor_comm (u.ev σ), Nat.xor_assoc]
        have c3 : (t.ev σ ^^^ u.ev σ) ^^^ (ev σ L ^^^ ev σ M) = (t.ev σ ^^^ ev σ L) ^^^ (u.ev σ ^^^ ev σ M) := by
          rw [Nat.xor_assoc, Nat.xor_assoc]; congr 1
          rw [← Nat.xor_assoc, ← Nat.xor_assoc, Nat.xor_comm (u.ev σ)]
        unfold mrg
        split
        · rename_i ha
          have ha := Nat.eq_of_beq_eq_true ha
          split
          · rename_i ho
            have ho := Nat.eq_of_beq_eq_true ho
            have hx : t.ev σ ^^^ u.ev σ = ((σ t.a <<< t.o) >>> 256) &&& (Nat.xor t.m u.m) := by
              unfold T.ev; rw [← ha, ← ho]
              exact (Nat.and_xor_distrib_left ..).symm
            rw [ev, ev, ← c3, hx]
            split
            · rename_i h0; rw [h0, Nat.and_zero, Nat.zero_xor, ih]
            · rw [ev, ih]; rfl
          · split
            · rw [ev, ih, ev, ev, c1]
            · rw [ev, ih, ev, ev, c2]
        · split
          · rw [ev, ih, ev, ev, c1]
          · rw [ev, ih, ev, ev, c2]

/-- The XOR of two forms, merged by atom and shift. -/
def xorL (L M : Lin) : Lin := mrg 4096 L M

theorem xorL_ev (σ : Nat → Nat) (L M : Lin) : ev σ (xorL L M) = ev σ L ^^^ ev σ M := mrg_ev σ _ L M

/-! The kernel evaluates by need: a form that is read many times has to be a value first. -/

/-- `k x`, with x evaluated once. -/
def fN {β : Type} (x : Nat) (k : Nat → β) : β := match x with
  | 0 => k 0
  | n + 1 => k (Nat.succ n)

theorem fN_eq {β : Type} (x : Nat) (k : Nat → β) : fN x k = k x := by cases x <;> rfl

/-- `k L`, with L evaluated. -/
def fL {β : Type} : Lin → (Lin → β) → β
  | [], k => k []
  | t :: L, k => fN t.a fun a => fN t.o fun o => fN t.m fun m => fL L fun M => k (⟨a, o, m⟩ :: M)

theorem fL_eq {β : Type} (L : Lin) : ∀ k : Lin → β, fL L k = k L := by
  induction L with
  | nil => intro k; rfl
  | cons t L ih => intro k; simp only [fL, fN_eq, ih]

/-- The same for a list of forms. -/
def fLs {β : Type} : List Lin → (List Lin → β) → β
  | [], k => k []
  | L :: Ls, k => fL L fun L => fLs Ls fun Ms => k (L :: Ms)

theorem fLs_eq {β : Type} (Ls : List Lin) : ∀ k : List Lin → β, fLs Ls k = k Ls := by
  induction Ls with
  | nil => intro k; rfl
  | cons L Ls ih => intro k; simp only [fLs, fL_eq, ih]

/-- An OR of forms with disjoint masks is their XOR. -/
theorem or_ev (σ : Nat → Nat) (L M : Lin) (h : supp L &&& supp M = 0) : ev σ L ||| ev σ M = ev σ L ^^^ ev σ M := by
  apply Nat.eq_of_testBit_eq
  intro p
  rw [Nat.testBit_or, Nat.testBit_xor]
  have hp : (supp L).testBit p = false ∨ (supp M).testBit p = false := by
    have := congrArg (fun x => x.testBit p) h
    simp only [Nat.testBit_and, Nat.zero_testBit, Bool.and_eq_false_iff] at this
    exact this
  rcases hp with hp | hp
  · rw [ev_supp σ L p hp]; simp
  · rw [ev_supp σ M p hp]; simp

/-! Shifts. -/

def shlL (s : Nat) : Lin → Lin
  | [] => []
  | t :: L => match Nat.land (Nat.shiftLeft t.m s) (2^256 - 1) with
    | 0 => shlL s L
    | m => ⟨t.a, Nat.add t.o s, m⟩ :: shlL s L

theorem mod_and (x : Nat) : x % 2^256 = x &&& (2^256 - 1) := (Nat.and_two_pow_sub_one_eq_mod x 256).symm

theorem T.shl_ev (σ : Nat → Nat) (t : T) (s : Nat) :
    (t.ev σ * 2^s) % 2^256 = ((σ t.a <<< (t.o + s)) >>> 256) &&& ((t.m <<< s) &&& (2^256 - 1)) := by
  rw [mod_and, ← Nat.shiftLeft_eq]
  apply Nat.eq_of_testBit_eq
  intro p
  simp only [Nat.testBit_and, Nat.testBit_shiftRight, Nat.testBit_shiftLeft, T.ev_testBit, Nat.testBit_two_pow_sub_one]
  by_cases h : s ≤ p
  · simp only [ge_iff_le, h, decide_true, Bool.true_and]
    rw [show decide (t.o + s ≤ 256 + p) = decide (t.o ≤ p - s + 256) from decide_eq_decide.mpr (by omega),
      show 256 + p - (t.o + s) = p - s + 256 - t.o by omega]
    ac_rfl
  · simp [h]

theorem mul_mod_xor (x y s : Nat) : ((x ^^^ y) * 2^s) % 2^256 = (x * 2^s) % 2^256 ^^^ (y * 2^s) % 2^256 := by
  simp only [mod_and, ← Nat.shiftLeft_eq, Nat.shiftLeft_xor_distrib, Nat.and_xor_distrib_right]

theorem shlL_ev (σ : Nat → Nat) (s : Nat) (L : Lin) : ev σ (shlL s L) = (ev σ L * 2^s) % 2^256 := by
  induction L with
  | nil => simp [shlL, ev]
  | cons t L ih =>
    unfold shlL
    rw [ev, mul_mod_xor, T.shl_ev, ← ih]
    show _ = _ &&& (Nat.land (Nat.shiftLeft t.m s) (2^256 - 1)) ^^^ _
    split
    · rename_i h; rw [h, Nat.and_zero, Nat.zero_xor]
    · rfl

/-- `none` when a shift would leave the range of `o`. -/
def shrL (s : Nat) : Lin → Option Lin
  | [] => some []
  | t :: L => match shrL s L with
    | none => none
    | some R => match Nat.shiftRight t.m s with
      | 0 => some R
      | m => match Nat.ble s t.o with
        | true => some (⟨t.a, Nat.sub t.o s, m⟩ :: R)
        | false => none

theorem shr_xor (x y s : Nat) : (x ^^^ y) / 2^s = x / 2^s ^^^ y / 2^s := by
  simp only [← Nat.shiftRight_eq_div_pow, Nat.shiftRight_xor_distrib]

theorem shrL_ev (σ : Nat → Nat) (s : Nat) (L R : Lin) (h : shrL s L = some R) : ev σ R = ev σ L / 2^s := by
  induction L generalizing R with
  | nil => cases h; simp [ev]
  | cons t L ih =>
    unfold shrL at h
    cases hr : shrL s L with
    | none => rw [hr] at h; cases h
    | some R' =>
      rw [hr] at h
      simp only at h
      rw [ev, shr_xor, ← ih R' hr]
      have e : t.ev σ / 2^s = ((σ t.a <<< t.o) >>> 256 >>> s) &&& (Nat.shiftRight t.m s) := by
        rw [← Nat.shiftRight_eq_div_pow, T.ev, Nat.shiftRight_and_distrib]; rfl
      rw [e]
      split at h
      · rename_i h0; cases h; rw [h0, Nat.and_zero, Nat.zero_xor]
      · split at h
        · rename_i hs
          cases h
          have hs := Nat.le_of_ble_eq_true hs
          rw [ev]
          congr 1
          show ((σ t.a <<< (t.o - s)) >>> 256) &&& _ = _
          congr 1
          apply Nat.eq_of_testBit_eq
          intro p
          simp only [Nat.testBit_shiftRight, Nat.testBit_shiftLeft]
          rw [show decide (256 + p ≥ t.o - s) = decide (256 + (s + p) ≥ t.o) from decide_eq_decide.mpr (by omega),
            show 256 + p - (t.o - s) = 256 + (s + p) - t.o by omega]
        · cases h

end MLDSA.KS.H4
