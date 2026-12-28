/- SPDX-License-Identifier: MIT
   Integer forms over variables, their intervals and their meaning modulo q.

   A form is a constant and a list of (variable, coefficient) pairs. The
   variables stand for the lanes of words: the 64 inputs of the forward
   kernel, then one variable per phase extraction. A context gives each
   variable an interval and a dense linear form modulo q over the 64 pure
   inputs of the lane. -/
import MLDSA.KS.Inv.Noble0
import MLDSA.KS.Fwd.Pack

namespace MLDSA.KS.Fwd
open MLDSA MLDSA.KS MLDSA.KS.Inv

structure Form where
  c : Int
  t : List (Nat × Int)
deriving DecidableEq, Repr

def evT (ρ : Nat → Int) : List (Nat × Int) → Int
  | [] => 0
  | p :: L => p.2 * ρ p.1 + evT ρ L

def Form.eval (f : Form) (ρ : Nat → Int) : Int := f.c + evT ρ f.t

/-- Add a·x_k to a term list, merging with an existing entry for k. -/
def ins (k : Nat) (a : Int) : List (Nat × Int) → List (Nat × Int)
  | [] => [(k, a)]
  | p :: L => if p.1 = k then (k, p.2 + a) :: L else p :: ins k a L

theorem evT_ins (ρ : Nat → Int) (k : Nat) (a : Int) (L : List (Nat × Int)) :
    evT ρ (ins k a L) = a * ρ k + evT ρ L := by
  induction L with
  | nil => rfl
  | cons p L ih =>
    unfold ins
    split
    · rename_i h
      simp only [evT, h, Int.add_mul]
      omega
    · simp only [evT, ih]
      omega

def addT (L M : List (Nat × Int)) : List (Nat × Int) := M.foldl (fun acc p => ins p.1 p.2 acc) L

theorem evT_addT (ρ : Nat → Int) (L M : List (Nat × Int)) : evT ρ (addT L M) = evT ρ L + evT ρ M := by
  unfold addT
  induction M generalizing L with
  | nil => simp [evT]
  | cons p M ih =>
    rw [List.foldl_cons, ih, evT_ins]
    simp only [evT]
    omega

def scaleT (c : Int) (L : List (Nat × Int)) : List (Nat × Int) := L.map fun p => (p.1, c * p.2)

theorem evT_scaleT (ρ : Nat → Int) (c : Int) (L : List (Nat × Int)) : evT ρ (scaleT c L) = c * evT ρ L := by
  induction L with
  | nil => simp [scaleT, evT]
  | cons p L ih =>
    simp only [scaleT, List.map_cons, evT] at ih ⊢
    rw [ih, Int.mul_add, Int.mul_assoc]

def Form.add (f g : Form) : Form := ⟨f.c + g.c, addT f.t g.t⟩
def Form.scale (c : Int) (f : Form) : Form := ⟨c * f.c, scaleT c f.t⟩
def Form.sub (f g : Form) : Form := f.add (g.scale (-1))
def Form.addc (f : Form) (c : Int) : Form := ⟨f.c + c, f.t⟩

theorem eval_add (f g : Form) (ρ : Nat → Int) : (f.add g).eval ρ = f.eval ρ + g.eval ρ := by
  simp only [Form.add, Form.eval, evT_addT]; omega

theorem eval_scale (c : Int) (f : Form) (ρ : Nat → Int) : (f.scale c).eval ρ = c * f.eval ρ := by
  simp only [Form.scale, Form.eval, evT_scaleT, Int.mul_add]

theorem eval_sub (f g : Form) (ρ : Nat → Int) : (f.sub g).eval ρ = f.eval ρ - g.eval ρ := by
  rw [Form.sub, eval_add, eval_scale]; omega

theorem eval_addc (f : Form) (c : Int) (ρ : Nat → Int) : (f.addc c).eval ρ = f.eval ρ + c := by
  simp only [Form.addc, Form.eval]; omega

/-! Scope: every variable of a term list is below n. -/

def scopedT (n : Nat) (L : List (Nat × Int)) : Bool := L.all fun p => decide (p.1 < n)

theorem evT_ext (ρ ρ' : Nat → Int) (n : Nat) (L : List (Nat × Int)) (hs : scopedT n L = true)
    (h : ∀ k, k < n → ρ' k = ρ k) : evT ρ' L = evT ρ L := by
  induction L with
  | nil => rfl
  | cons p L ih =>
    simp only [scopedT, List.all_cons, Bool.and_eq_true, decide_eq_true_eq] at hs
    simp only [evT]
    rw [h p.1 hs.1, ih (by simpa [scopedT] using hs.2)]

theorem scoped_map (n : Nat) (g : Int → Int) (L : List (Nat × Int)) (hs : scopedT n L = true) :
    scopedT n (L.map fun p => (p.1, g p.2)) = true := by
  induction L with
  | nil => rfl
  | cons p L ih =>
    simp only [scopedT, List.all_cons, Bool.and_eq_true, decide_eq_true_eq, List.map_cons] at hs ⊢
    exact ⟨hs.1, by simpa [scopedT] using ih (by simpa [scopedT] using hs.2)⟩

/-! Contexts. -/

/-- Interval of a variable and its meaning modulo q: the vector packed in m
    (entries at most mb) applied to the inputs, plus mc. -/
structure Var where
  lo : Int
  hi : Int
  m : Nat
  mb : Nat
  mc : Int
deriving DecidableEq, Repr

/-- Interval of a term list. -/
def ivT (Γ : List Var) : List (Nat × Int) → Int × Int
  | [] => (0, 0)
  | p :: L =>
    match Γ[p.1]? with
    | some v => ((ivT Γ L).1 + min (p.2 * v.lo) (p.2 * v.hi), (ivT Γ L).2 + max (p.2 * v.lo) (p.2 * v.hi))
    | none => ivT Γ L

def iv (Γ : List Var) (f : Form) : Int × Int := (f.c + (ivT Γ f.t).1, f.c + (ivT Γ f.t).2)

theorem mul_between (a x lo hi : Int) (h1 : lo ≤ x) (h2 : x ≤ hi) :
    min (a * lo) (a * hi) ≤ a * x ∧ a * x ≤ max (a * lo) (a * hi) := by
  by_cases ha : 0 ≤ a
  · have e1 := Int.mul_le_mul_of_nonneg_left h1 ha
    have e2 := Int.mul_le_mul_of_nonneg_left h2 ha
    omega
  · have ha' : a ≤ 0 := by omega
    have e1 := Int.mul_le_mul_of_nonpos_left ha' h1
    have e2 := Int.mul_le_mul_of_nonpos_left ha' h2
    omega

theorem ivT_sound (Γ : List Var) (ρ : Nat → Int) (L : List (Nat × Int)) (hs : scopedT Γ.length L = true)
    (hv : ∀ k (h : k < Γ.length), Γ[k].lo ≤ ρ k ∧ ρ k ≤ Γ[k].hi) :
    (ivT Γ L).1 ≤ evT ρ L ∧ evT ρ L ≤ (ivT Γ L).2 := by
  induction L with
  | nil => simp [ivT, evT]
  | cons p L ih =>
    simp only [scopedT, List.all_cons, Bool.and_eq_true, decide_eq_true_eq] at hs
    have ih' := ih (by simpa [scopedT] using hs.2)
    simp only [ivT, evT, List.getElem?_eq_getElem hs.1]
    have := mul_between p.2 (ρ p.1) _ _ (hv p.1 hs.1).1 (hv p.1 hs.1).2
    omega

theorem iv_sound (Γ : List Var) (ρ : Nat → Int) (f : Form) (hs : scopedT Γ.length f.t = true)
    (hv : ∀ k (h : k < Γ.length), Γ[k].lo ≤ ρ k ∧ ρ k ≤ Γ[k].hi) :
    (iv Γ f).1 ≤ f.eval ρ ∧ f.eval ρ ≤ (iv Γ f).2 := by
  have := ivT_sound Γ ρ f.t hs hv
  simp only [iv, Form.eval]; omega

/-- Meaning of a term list: packed coefficients, their bound, and constant. -/
def meanP (Γ : List Var) : List (Nat × Int) → Nat × Nat × Int
  | [] => (0, 0, 0)
  | p :: L =>
    match Γ[p.1]? with
    | some v => ((p.2 % 8380417).toNat * v.m + (meanP Γ L).1, (p.2 % 8380417).toNat * v.mb + (meanP Γ L).2.1,
        p.2 * v.mc + (meanP Γ L).2.2)
    | none => meanP Γ L

theorem meanP_sound (Γ : List Var) (ρ y : Nat → Int) (L : List (Nat × Int)) (hs : scopedT Γ.length L = true)
    (hv : ∀ k (h : k < Γ.length), Means Γ[k].m Γ[k].mb y (ρ k - Γ[k].mc)) :
    Means (meanP Γ L).1 (meanP Γ L).2.1 y (evT ρ L - (meanP Γ L).2.2) := by
  induction L with
  | nil => exact Means.zero y
  | cons p L ih =>
    simp only [scopedT, List.all_cons, Bool.and_eq_true, decide_eq_true_eq] at hs
    have ih' := ih (by simpa [scopedT] using hs.2)
    simp only [meanP, evT, List.getElem?_eq_getElem hs.1]
    have h1 := ((hv p.1 hs.1).scale p.2).add ih'
    have e : p.2 * ρ p.1 + evT ρ L - (p.2 * Γ[p.1].mc + (meanP Γ L).2.2) =
        p.2 * (ρ p.1 - Γ[p.1].mc) + (evT ρ L - (meanP Γ L).2.2) := by
      rw [Int.mul_sub]; omega
    rw [e]; exact h1

end MLDSA.KS.Fwd
