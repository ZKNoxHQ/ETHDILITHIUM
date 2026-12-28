/- SPDX-License-Identifier: MIT
   L16c: L16a's word-level functions as expressions, and the comparison of expressions up to the order of
   the operands of ADD, MUL, AND, OR, XOR and MULMOD (`eqC`, sound). `S16a` is L16a/Spec.lean verbatim
   (namespace `L16a` renamed `L16c.S16a`; tools/l16c_gen.py --check compares them). -/
import L16c.SymE
import L16c.S16a
set_option autoImplicit false

namespace L16c
open MLDSA.KS MLDSA.KS.Evm

def commB (o : Nat) : Bool := o == 0x01 || o == 0x02 || o == 0x16 || o == 0x17 || o == 0x18

def eqC : Ex → Ex → Bool
  | .inp a, .inp b => a == b
  | .cd a, .cd b => a == b
  | .ld a, .ld b => a == b
  | .key n i j, .key n' i' j' => n == n' && i == i' && j == j'
  | .k a, .k b => a == b
  | .bin o a b, .bin o' c d => o == o' && ((eqC a c && eqC b d) || (commB o && eqC a d && eqC b c))
  | .mm a b, .mm c d => (eqC a c && eqC b d) || (eqC a d && eqC b c)
  | _, _ => false

theorem binop_1 (a b : Nat) : binop 0x01 a b = wadd a b := rfl
theorem binop_2 (a b : Nat) : binop 0x02 a b = wmul a b := rfl
theorem binop_3 (a b : Nat) : binop 0x03 a b = wsub a b := rfl
theorem binop_16 (a b : Nat) : binop 0x16 a b = wand a b := rfl
theorem binop_17 (a b : Nat) : binop 0x17 a b = wor a b := rfl
theorem binop_18 (a b : Nat) : binop 0x18 a b = wxor a b := rfl
theorem binop_1b (a b : Nat) : binop 0x1b a b = wshl a b := rfl
theorem binop_1c (a b : Nat) : binop 0x1c a b = wshr a b := rfl

theorem binop_comm (o a b : Nat) (h : commB o = true) : binop o a b = binop o b a := by
  simp only [commB, Bool.or_eq_true, beq_iff_eq] at h
  rcases h with (((h | h) | h) | h) | h <;> subst h
  · rw [binop_1, binop_1]; unfold wadd; rw [Nat.add_comm]
  · rw [binop_2, binop_2]; unfold wmul; rw [Nat.mul_comm]
  · rw [binop_16, binop_16]; unfold wand; rw [Nat.and_comm]
  · rw [binop_17, binop_17]; unfold wor; rw [Nat.or_comm]
  · rw [binop_18, binop_18]; unfold wxor; rw [Nat.xor_comm]

theorem eqC_sound (V : Env) : ∀ (a b : Ex), eqC a b = true → a.eval V = b.eval V := by
  intro a
  induction a with
  | inp v => intro b h; cases b <;> simp_all [eqC, Ex.eval]
  | cd v => intro b h; cases b <;> simp_all [eqC, Ex.eval]
  | ld v => intro b h; cases b <;> simp_all [eqC, Ex.eval]
  | key n i j => intro b h; cases b <;> simp_all [eqC, Ex.eval]
  | k c => intro b h; cases b <;> simp_all [eqC, Ex.eval]
  | bin o a1 a2 ih1 ih2 =>
    intro b h; cases b <;> simp only [eqC, Bool.false_eq_true, Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq] at h
    rename_i o' c d
    obtain ⟨ho, h⟩ := h
    subst ho
    rcases h with ⟨h1, h2⟩ | ⟨⟨hc, h1⟩, h2⟩
    · simp only [Ex.eval, ih1 _ h1, ih2 _ h2]
    · simp only [Ex.eval, ih1 _ h1, ih2 _ h2]; exact binop_comm o _ _ hc
  | mm a1 a2 ih1 ih2 =>
    intro b h; cases b <;> simp only [eqC, Bool.false_eq_true, Bool.or_eq_true, Bool.and_eq_true] at h
    rcases h with ⟨h1, h2⟩ | ⟨h1, h2⟩
    · simp only [Ex.eval, ih1 _ h1, ih2 _ h2]
    · simp only [Ex.eval, ih1 _ h1, ih2 _ h2, wmulmod, Nat.mul_comm]

def listEqC : List Ex → List Ex → Bool
  | [], [] => true
  | a :: l, b :: r => eqC a b && listEqC l r
  | _, _ => false

theorem listEqC_sound (V : Env) : ∀ (l r : List Ex), listEqC l r = true → l.map (Ex.eval V) = r.map (Ex.eval V)
  | [], [], _ => rfl
  | a :: l, b :: r, h => by
    simp only [listEqC, Bool.and_eq_true] at h
    simp only [List.map_cons, eqC_sound V a b h.1, listEqC_sound V l r h.2]
  | [], _ :: _, h => by simp [listEqC] at h
  | _ :: _, [], h => by simp [listEqC] at h

/-! L16a's word level as expressions. -/

def addE (a b : Ex) : Ex := .bin 0x01 a b
def subE (a b : Ex) : Ex := .bin 0x03 a b

open S16a in
def phaseE (e : Ex) : Ex := .bin 0x16 (.bin 0x02 (.bin 0x16 e (.k HIGH)) (.k q)) (.k LOU)

open S16a in
def zdft8E (inv : Bool) (x : Nat → Ex) (k : Nat) : Ex :=
  let m0 := subE (x 0) (x 4)
  let p0 := addE (x 0) (x 4)
  let r2 := Ex.mm (addE (x 2) (x 6)) (.k (Zr 2))
  let a2 := addE m0 r2
  let a3 := subE m0 r2
  let p2 := subE (x 2) (x 6)
  let a0 := addE p0 p2
  let a1 := subE p0 p2
  let p1 := subE (x 1) (x 5)
  let m1 := addE (x 1) (x 5)
  let r3 := Ex.mm (addE (x 3) (x 7)) (.k (Zr 2))
  let s2 := Ex.mm (addE m1 r3) (.k (Zr 1))
  let b3 := subE m1 r3
  let s3 := Ex.mm b3 (.k (Zr 3))
  let p3 := subE (x 3) (x 7)
  let b0 := addE p1 p3
  let b1 := subE p1 p3
  let s1 := Ex.mm b1 (.k (Zr 2))
  let k' := if inv then (8 - k) % 8 else k
  match k' with
  | 0 => addE a0 b0
  | 4 => subE a0 b0
  | 1 => addE a2 s2
  | 5 => subE a2 s2
  | 2 => addE a1 s1
  | 6 => subE a1 s1
  | 3 => addE a3 s3
  | _ => subE a3 s3

open S16a in
def liftedE (j K L : Nat) (x : Ex) : Ex :=
  if j = 0 then addE x (.k (K * ONES)) else if j = 1 then addE x (.k L) else x

/-- Calldata word n of column j (the forward output E_(j, n)). -/
def eE (j n : Nat) : Ex := .cd (2048 * j + 32 * n)

open S16a in
def slabInE (n0 i k : Nat) : Ex :=
  let n := n0 + 8 * k
  liftedE k SK (SLIFT * NP) (addE (addE (addE (addE (.mm (eE 0 n) (.key n i 0)) (.mm (eE 1 n) (.key n i 1)))
    (.mm (eE 2 n) (.key n i 2))) (.mm (eE 3 n) (.key n i 3))) (.mm (eE 4 n) (.key n i 4)))

def slabOutE (i idx : Nat) : Ex := phaseE (zdft8E true (slabInE (idx % 8) i) (idx / 8))

/-! Evaluation. -/

theorem W_eq : W = S16a.W256 := by unfold W S16a.W256; rfl
theorem phase_gen (x H Q L : Nat) : wand (wmul (wand x H) Q) L = (x &&& H) * Q % S16a.W256 &&& L := by
  unfold wand wmul; rw [W_eq]

theorem phaseE_eval (V : Env) (e : Ex) : (phaseE e).eval V = S16a.phaseU (e.eval V) := by
  unfold phaseE
  rw [Ex.eval, Ex.eval, Ex.eval, Ex.eval, Ex.eval, Ex.eval, binop_16, binop_2, binop_16]
  unfold S16a.phaseU
  rw [phase_gen]

theorem add256_eq (a b : Nat) : S16a.add256 a b = wadd a b := by unfold S16a.add256 wadd; rw [W_eq]
theorem sub256_eq (a b : Nat) : S16a.sub256 a b = wsub a b := by unfold S16a.sub256 wsub; rw [W_eq]
theorem mulmod_eq (a b : Nat) : S16a.mulmod a b = wmulmod a b NPv := by
  have h : S16a.NP = NPv := by unfold S16a.NP NPv; decide
  unfold S16a.mulmod wmulmod; rw [if_neg (by decide), h]

theorem addE_eval (V : Env) (a b : Ex) : (addE a b).eval V = S16a.add256 (a.eval V) (b.eval V) := by
  rw [add256_eq]; unfold addE; rw [Ex.eval, binop_1]
theorem subE_eval (V : Env) (a b : Ex) : (subE a b).eval V = S16a.sub256 (a.eval V) (b.eval V) := by
  rw [sub256_eq]; unfold subE; rw [Ex.eval, binop_3]
theorem mmE_eval (V : Env) (a b : Ex) : (Ex.mm a b).eval V = S16a.mulmod (a.eval V) (b.eval V) := by
  rw [mulmod_eq, Ex.eval]
theorem kE_eval (V : Env) (c : Nat) : (Ex.k c).eval V = c := rfl

theorem zdft8E_eval (V : Env) (inv : Bool) (x : Nat → Ex) (k : Nat) :
    (zdft8E inv x k).eval V = S16a.zdft8 inv (fun j => (x j).eval V) k := by
  unfold zdft8E S16a.zdft8
  generalize (if inv then (8 - k) % 8 else k) = k'
  rcases k' with _ | _ | _ | _ | _ | _ | _ | k' <;>
    simp only [addE_eval, subE_eval, mmE_eval, kE_eval]

theorem liftedE_eval (V : Env) (j K L : Nat) (e : Ex) :
    (liftedE j K L e).eval V = S16a.lifted j K L (e.eval V) := by
  unfold liftedE S16a.lifted
  split
  · rw [addE_eval, kE_eval]
  · split
    · rw [addE_eval, kE_eval]
    · rfl

/-- The forward outputs read by the key contract: word n of column j at calldata 2048 j + 32 n. -/
def Ecd (V : Env) (j n : Nat) : Nat := V.cdw (2048 * j + 32 * n)

theorem slabInE_eval (V : Env) (n0 i : Nat) : (fun k => (slabInE n0 i k).eval V) = S16a.slabIn (Ecd V) V.C n0 i := by
  funext k
  unfold slabInE S16a.slabIn
  rw [liftedE_eval]
  simp only [addE_eval, mmE_eval]
  rfl

theorem slabOutE_eval (V : Env) (i idx : Nat) : (slabOutE i idx).eval V = S16a.slabOut (Ecd V) V.C i idx := by
  unfold slabOutE S16a.slabOut
  rw [phaseE_eval, zdft8E_eval, slabInE_eval]

end L16c
