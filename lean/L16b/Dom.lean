/- SPDX-License-Identifier: MIT
   L16b: words of packed slots, for the arithmetic of the response decoder.

   A slot (p, F, a, neg) stands for the number a + f F (neg = false) or a - f F (neg = true) at
   bit p of a word, f F being an 18-bit field. A list of slots with increasing positions whose
   values fit below the next position (`validS`) stands for the word `pkVal`. `testBit_pk`: a bit of
   the word is a bit of the slot below it. The operations of the decoder on such words:
   `addC` (ADD of a constant), `subC` (a constant minus the word), `andM` (AND with a mask that
   keeps or clears every slot), and `GrdRep`: the guard bit p + 18 of the OR of the two words of a
   range check is set exactly when the field is out of range. -/
import MLDSA.KS.Bits
import MLDSA.KS.Dec.Route
set_option autoImplicit false

namespace L16b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Dec

structure Slot where
  p : Nat
  F : Nat
  a : Nat
  neg : Bool
deriving DecidableEq, Repr

def sval (f : Nat → Nat) (s : Slot) : Nat := if s.neg then s.a - f s.F else s.a + f s.F

/-- The largest value of a slot when its field is below 2^18. -/
def shi (s : Slot) : Nat := if s.neg then s.a else s.a + (2^18 - 1)

def pkVal (f : Nat → Nat) : List Slot → Nat
  | [] => 0
  | s :: r => sval f s * 2^s.p + pkVal f r

def headP : List Slot → Nat
  | [] => 256
  | s :: _ => s.p

def slotOK (s : Slot) (top : Nat) : Bool :=
  decide (s.p < top) && decide (shi s < 2^(top - s.p)) && (!s.neg || decide (2^18 - 1 ≤ s.a))

def validS : List Slot → Bool
  | [] => true
  | s :: r => slotOK s (headP r) && validS r

/-- Fields below 2^18. -/
def FB (f : Nat → Nat) : Prop := ∀ F, f F < 2^18

theorem sval_le (f : Nat → Nat) (hf : FB f) (s : Slot) : sval f s ≤ shi s := by
  have := hf s.F
  unfold sval shi
  cases s.neg <;> simp <;> omega

theorem slotOK_iff (s : Slot) (top : Nat) :
    slotOK s top = true ↔ s.p < top ∧ shi s < 2^(top - s.p) ∧ (s.neg = true → 2^18 - 1 ≤ s.a) := by
  unfold slotOK
  cases s.neg <;> simp [and_assoc]

theorem validS_cons (s : Slot) (r : List Slot) :
    validS (s :: r) = true ↔ slotOK s (headP r) = true ∧ validS r = true := by
  simp [validS]

theorem headP_le (l : List Slot) (h : validS l = true) : headP l ≤ 256 := by
  induction l with
  | nil => simp [headP]
  | cons s r ih =>
    rw [validS_cons, slotOK_iff] at h
    have := ih h.2
    simp only [headP]; omega

theorem sorted_le (l : List Slot) (h : validS l = true) : ∀ s ∈ l, headP l ≤ s.p := by
  induction l with
  | nil => simp
  | cons s r ih =>
    intro s' hs'
    rw [validS_cons, slotOK_iff] at h
    simp only [List.mem_cons] at hs'
    rcases hs' with rfl | hs'
    · simp [headP]
    · have := ih h.2 s' hs'
      simp only [headP]; omega

theorem sval_lt (f : Nat → Nat) (hf : FB f) (s : Slot) (top : Nat) (h : slotOK s top = true) :
    sval f s < 2^(top - s.p) := by
  rw [slotOK_iff] at h
  exact Nat.lt_of_le_of_lt (sval_le f hf s) h.2.1

theorem pk_shape (f : Nat → Nat) (hf : FB f) (l : List Slot) (h : validS l = true) :
    ∃ Y, pkVal f l = 2^(headP l) * Y ∧ Y < 2^(256 - headP l) := by
  induction l with
  | nil => exact ⟨0, by simp [pkVal], by simp [headP]⟩
  | cons s r ih =>
    rw [validS_cons] at h
    obtain ⟨Y, hY, hYl⟩ := ih h.2
    have hs := sval_lt f hf s _ h.1
    have hp := (slotOK_iff s _).mp h.1
    have h256 := headP_le r h.2
    obtain ⟨d, hd⟩ : ∃ d, headP r = s.p + d := ⟨headP r - s.p, by omega⟩
    have e1 : 2^(headP r) = 2^s.p * 2^d := by rw [hd, Nat.pow_add]
    have e2 : 2^(256 - s.p) = 2^d * 2^(256 - headP r) := by rw [← Nat.pow_add]; congr 1; omega
    rw [hd, Nat.add_sub_cancel_left] at hs
    refine ⟨sval f s + 2^d * Y, ?_, ?_⟩
    · simp only [pkVal, headP]
      rw [hY, e1, Nat.mul_add, Nat.mul_comm (sval f s), Nat.mul_assoc]
    · simp only [headP]
      rw [e2]
      have : 2^d * Y + 2^d ≤ 2^d * 2^(256 - headP r) := by
        rw [← Nat.mul_succ]; exact Nat.mul_le_mul_left _ hYl
      omega

theorem pk_lt (f : Nat → Nat) (hf : FB f) (l : List Slot) (h : validS l = true) : pkVal f l < 2^256 := by
  obtain ⟨Y, hY, hYl⟩ := pk_shape f hf l h
  have hl := headP_le l h
  have e : 2^256 = 2^(headP l) * 2^(256 - headP l) := by rw [← Nat.pow_add]; congr 1; omega
  rw [hY, e]
  exact Nat.mul_lt_mul_of_pos_left hYl (Nat.two_pow_pos _)

theorem testBit_of_lt (n i : Nat) (h : n < 2^i) : n.testBit i = false := Nat.testBit_lt_two_pow h

theorem testBit_pk (f : Nat → Nat) (hf : FB f) (l : List Slot) (h : validS l = true) (i : Nat) :
    (pkVal f l).testBit i = true ↔ ∃ s ∈ l, s.p ≤ i ∧ (sval f s).testBit (i - s.p) = true := by
  induction l with
  | nil => simp [pkVal]
  | cons s r ih =>
    rw [validS_cons] at h
    obtain ⟨Y, hY, _⟩ := pk_shape f hf r h.2
    have hs := sval_lt f hf s _ h.1
    have hp := (slotOK_iff s _).mp h.1
    have hb : sval f s * 2^s.p < 2^(headP r) := by
      have e : 2^(headP r) = 2^(headP r - s.p) * 2^s.p := by rw [← Nat.pow_add]; congr 1; omega
      rw [e]; exact Nat.mul_lt_mul_of_pos_right hs (Nat.two_pow_pos _)
    have hsorted := sorted_le r h.2
    simp only [pkVal]
    rw [hY, Nat.add_comm, Nat.testBit_two_pow_mul_add _ hb]
    by_cases hi : i < headP r
    · rw [if_pos hi, Nat.testBit_mul_two_pow]
      constructor
      · intro hh
        simp only [Bool.and_eq_true, decide_eq_true_eq] at hh
        exact ⟨s, List.mem_cons_self, hh.1, hh.2⟩
      · rintro ⟨s', hs', h1, h2⟩
        simp only [List.mem_cons] at hs'
        rcases hs' with rfl | hs'
        · simp [h1, h2]
        · have := hsorted s' hs'; omega
    · rw [if_neg hi]
      have e : (pkVal f r).testBit i = Y.testBit (i - headP r) := by
        rw [hY, Nat.testBit_two_pow_mul]; simp; omega
      rw [← e, ih h.2]
      constructor
      · rintro ⟨s', hs', h1, h2⟩; exact ⟨s', List.mem_cons_of_mem _ hs', h1, h2⟩
      · rintro ⟨s', hs', h1, h2⟩
        simp only [List.mem_cons] at hs'
        rcases hs' with rfl | hs'
        · exfalso
          have : (sval f s').testBit (i - s'.p) = false :=
            testBit_of_lt _ _ (Nat.lt_of_lt_of_le hs (Nat.pow_le_pow_right (by decide) (by omega)))
          rw [this] at h2; cases h2
        · exact ⟨s', hs', h1, h2⟩

/-! ADD of a constant, a constant minus the word. -/

/-- The part of c in the region of each slot. -/
def cpart (c : Nat) : List Slot → Nat
  | [] => 0
  | s :: r => c / 2^s.p % 2^(headP r - s.p) * 2^s.p + cpart c r

def addC (c : Nat) : List Slot → List Slot
  | [] => []
  | s :: r => ⟨s.p, s.F, s.a + c / 2^s.p % 2^(headP r - s.p), s.neg⟩ :: addC c r

def subC (c : Nat) : List Slot → List Slot
  | [] => []
  | s :: r => ⟨s.p, s.F, c / 2^s.p % 2^(headP r - s.p) - s.a, true⟩ :: subC c r

theorem headP_addC (c : Nat) (l : List Slot) : headP (addC c l) = headP l := by
  cases l <;> rfl

theorem headP_subC (c : Nat) (l : List Slot) : headP (subC c l) = headP l := by
  cases l <;> rfl

theorem pkVal_addC (f : Nat → Nat) (hf : FB f) (c : Nat) (l : List Slot) (h : validS l = true) :
    pkVal f (addC c l) = pkVal f l + cpart c l := by
  induction l with
  | nil => rfl
  | cons s r ih =>
    rw [validS_cons] at h
    have hp := (slotOK_iff s _).mp h.1
    have hF := hf s.F
    simp only [addC, pkVal, cpart, ih h.2, sval]
    generalize c / 2 ^ s.p % 2 ^ (headP r - s.p) = ci
    generalize 2 ^ s.p = P
    cases hn : s.neg
    · simp only [Bool.false_eq_true, if_false]
      rw [Nat.add_mul, Nat.add_mul, Nat.add_mul]; omega
    · simp only [if_true]
      have := hp.2.2 hn
      rw [show s.a + ci - f s.F = (s.a - f s.F) + ci by omega, Nat.add_mul]; omega

/-- The slots of a constant minus a word of positive slots: c_i - a - f = (c_i - a) - f. -/
theorem pkVal_subC (f : Nat → Nat) (hf : FB f) (c : Nat) (l : List Slot) (hpos : l.all (fun s => !s.neg) = true)
    (h' : validS (subC c l) = true) :
    pkVal f (subC c l) + pkVal f l = cpart c l := by
  induction l with
  | nil => rfl
  | cons s r ih =>
    simp only [List.all_cons, Bool.and_eq_true] at hpos
    rw [subC, validS_cons, headP_subC] at h'
    have hp := (slotOK_iff _ _).mp h'.1
    have hF := hf s.F
    have hneg : s.neg = false := by simpa using hpos.1
    have e := ih hpos.2 h'.2
    have h1 := hp.2.2 rfl
    simp only [subC, pkVal, cpart, sval, hneg, Bool.false_eq_true, if_false, if_true] at h1 ⊢
    generalize c / 2 ^ s.p % 2 ^ (headP r - s.p) = ci at h1 ⊢
    generalize 2 ^ s.p = P
    have : (ci - s.a - f s.F) * P + (s.a + f s.F) * P = ci * P := by
      rw [← Nat.add_mul]; congr 1; omega
    omega

/-! AND with a mask. -/

/-- Bit length, with fuel. -/
def blen : Nat → Nat → Nat
  | 0, _ => 0
  | k + 1, n => if n = 0 then 0 else blen k (n / 2) + 1

/-- Keep a slot whose mask region covers the bits of its value, drop a slot whose region is
    cleared; fail otherwise. -/
def andM (m : Nat) : List Slot → Option (List Slot)
  | [] => some []
  | s :: r =>
    if m / 2^s.p % 2^(headP r - s.p) = 0 then andM m r
    else if shi s < 2^(blen 64 (shi s)) ∧ blen 64 (shi s) ≤ headP r - s.p ∧
        m / 2^s.p % 2^(blen 64 (shi s)) = 2^(blen 64 (shi s)) - 1 then
      (andM m r).map (s :: ·)
    else none

/-- The word as the OR of its slots. -/
def pkOr (f : Nat → Nat) : List Slot → Nat
  | [] => 0
  | s :: r => sval f s * 2^s.p ||| pkOr f r

theorem pkVal_or (f : Nat → Nat) (hf : FB f) (l : List Slot) (h : validS l = true) : pkVal f l = pkOr f l := by
  induction l with
  | nil => rfl
  | cons s r ih =>
    rw [validS_cons] at h
    obtain ⟨Y, hY, _⟩ := pk_shape f hf r h.2
    have hs := sval_lt f hf s _ h.1
    have hp := (slotOK_iff s _).mp h.1
    have hb : sval f s * 2^s.p < 2^(headP r) := by
      have e : 2^(headP r) = 2^(headP r - s.p) * 2^s.p := by rw [← Nat.pow_add]; congr 1; omega
      rw [e]; exact Nat.mul_lt_mul_of_pos_right hs (Nat.two_pow_pos _)
    simp only [pkVal, pkOr]
    rw [← ih h.2, hY, Nat.add_comm, Nat.two_pow_add_eq_or_of_lt hb, Nat.or_comm]

theorem and_kept (v p L m : Nat) (hv : v < 2^L) (hm : m / 2^p % 2^L = 2^L - 1) : (v * 2^p) &&& m = v * 2^p := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_and, Nat.testBit_mul_two_pow]
  by_cases hi : p ≤ i
  · simp only [hi, decide_true, Bool.true_and]
    by_cases ht : i - p < L
    · have : m.testBit i = true := by
        have e := congrArg (fun x => Nat.testBit x (i - p)) hm
        simp only [Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow, Nat.testBit_two_pow_sub_one, ht,
          decide_true, Bool.true_and] at e
        rw [show i - p + p = i by omega] at e
        exact e
      rw [this, Bool.and_true]
    · rw [testBit_of_lt v (i - p) (Nat.lt_of_lt_of_le hv (Nat.pow_le_pow_right (by decide) (by omega)))]
      simp
  · simp [hi]

theorem and_dropped (v p G m : Nat) (hv : v < 2^G) (hm : m / 2^p % 2^G = 0) : (v * 2^p) &&& m = 0 := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_and, Nat.testBit_mul_two_pow, Nat.zero_testBit]
  by_cases hi : p ≤ i
  · simp only [hi, decide_true, Bool.true_and]
    by_cases ht : i - p < G
    · have : m.testBit i = false := by
        have e := congrArg (fun x => Nat.testBit x (i - p)) hm
        simp only [Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow, ht, decide_true, Bool.true_and,
          Nat.zero_testBit] at e
        rw [show i - p + p = i by omega] at e
        exact e
      rw [this, Bool.and_false]
    · rw [testBit_of_lt v (i - p) (Nat.lt_of_lt_of_le hv (Nat.pow_le_pow_right (by decide) (by omega)))]
      simp
  · simp [hi]

theorem andM_or (f : Nat → Nat) (hf : FB f) (m : Nat) (l : List Slot) (h : validS l = true) (l' : List Slot)
    (ha : andM m l = some l') : pkOr f l &&& m = pkOr f l' := by
  induction l generalizing l' with
  | nil => simp [andM] at ha; subst ha; simp [pkOr]
  | cons s r ih =>
    rw [validS_cons] at h
    have hs := sval_lt f hf s _ h.1
    simp only [andM] at ha
    simp only [pkOr]
    rw [Nat.and_or_distrib_right]
    by_cases h0 : m / 2^s.p % 2^(headP r - s.p) = 0
    · rw [if_pos h0] at ha
      rw [and_dropped _ _ _ _ hs h0, Nat.zero_or]
      exact ih h.2 l' ha
    · rw [if_neg h0] at ha
      split at ha
      · rename_i hk
        cases hr : andM m r with
        | none => rw [hr] at ha; cases ha
        | some r' =>
          rw [hr] at ha; cases ha
          rw [and_kept _ _ _ _ (Nat.lt_of_le_of_lt (sval_le f hf s) hk.1) hk.2.2, ih h.2 r' hr]
          rfl
      · cases ha

/-! Guard words. -/

def beta : Nat := 78

/-- A field out of the range [β + 1, 2^18 - β - 1] of a response of ML-DSA-44. -/
def oor (x : Nat) : Prop := x ≤ beta ∨ 2^18 - beta ≤ x

instance (x : Nat) : Decidable (oor x) := by unfold oor; infer_instance

/-- Positions of a list of guard entries (p, F) that are equal or at least 19 apart. -/
def Sep (s : List (Nat × Nat)) : Prop := ∀ e ∈ s, ∀ e' ∈ s, e.1 = e'.1 ∨ e.1 + 19 ≤ e'.1 ∨ e'.1 + 19 ≤ e.1

/-- A guard word: its bits lie in the windows [p, p + 19) and bit p + 18 is set exactly when a field
    at p is out of range. -/
def GrdRep (f : Nat → Nat) (w : Nat) (s : List (Nat × Nat)) : Prop :=
  Sep s ∧ (∀ i, w.testBit i = true → ∃ e ∈ s, e.1 ≤ i ∧ i < e.1 + 19) ∧
    (∀ e ∈ s, (w.testBit (e.1 + 18) = true ↔ ∃ e' ∈ s, e'.1 = e.1 ∧ oor (f e'.2)))

def compat (s t : List (Nat × Nat)) : Bool :=
  s.all fun e => t.all fun e' => decide (e.1 = e'.1 ∨ e.1 + 19 ≤ e'.1 ∨ e'.1 + 19 ≤ e.1)

theorem compat_iff (s t : List (Nat × Nat)) :
    compat s t = true ↔ ∀ e ∈ s, ∀ e' ∈ t, e.1 = e'.1 ∨ e.1 + 19 ≤ e'.1 ∨ e'.1 + 19 ≤ e.1 := by
  simp [compat]

theorem grd_union (f : Nat → Nat) (w1 w2 : Nat) (s1 s2 : List (Nat × Nat)) (h1 : GrdRep f w1 s1)
    (h2 : GrdRep f w2 s2) (hc : compat s1 s2 = true) : GrdRep f (w1 ||| w2) (s1 ++ s2) := by
  rw [compat_iff] at hc
  obtain ⟨sep1, out1, g1⟩ := h1
  obtain ⟨sep2, out2, g2⟩ := h2
  have sep : Sep (s1 ++ s2) := by
    intro e he e' he'
    simp only [List.mem_append] at he he'
    rcases he with he | he <;> rcases he' with he' | he'
    · exact sep1 e he e' he'
    · exact hc e he e' he'
    · rcases hc e' he' e he with h | h | h
      · exact Or.inl h.symm
      · exact Or.inr (Or.inr h)
      · exact Or.inr (Or.inl h)
    · exact sep2 e he e' he'
  refine ⟨sep, ?_, ?_⟩
  · intro i hi
    rw [Nat.testBit_or, Bool.or_eq_true] at hi
    rcases hi with hi | hi
    · obtain ⟨e, he, h⟩ := out1 i hi; exact ⟨e, List.mem_append_left _ he, h⟩
    · obtain ⟨e, he, h⟩ := out2 i hi; exact ⟨e, List.mem_append_right _ he, h⟩
  · -- the bit p + 18 of one word, when no entry of that word sits at p, is clear
    have clear : ∀ (w : Nat) (s : List (Nat × Nat)),
        (∀ i, w.testBit i = true → ∃ e ∈ s, e.1 ≤ i ∧ i < e.1 + 19) → ∀ e ∈ s1 ++ s2,
        (∀ e' ∈ s, e'.1 ≠ e.1) → (∀ e' ∈ s, e' ∈ s1 ++ s2) → w.testBit (e.1 + 18) = false := by
      intro w s out e he hne hsub
      cases hb : w.testBit (e.1 + 18) with
      | false => rfl
      | true =>
        exfalso
        obtain ⟨e', he', hl, hr⟩ := out _ hb
        rcases sep e he e' (hsub e' he') with h | h | h
        · exact hne e' he' h.symm
        · omega
        · omega
    intro e he
    rw [Nat.testBit_or, Bool.or_eq_true]
    by_cases hx1 : ∃ e' ∈ s1, e'.1 = e.1
    · obtain ⟨e1, he1, hp1⟩ := hx1
      have k1 := g1 e1 he1
      rw [hp1] at k1
      by_cases hx2 : ∃ e' ∈ s2, e'.1 = e.1
      · obtain ⟨e2, he2, hp2⟩ := hx2
        have k2 := g2 e2 he2
        rw [hp2] at k2
        rw [k1, k2]
        constructor
        · rintro (⟨e', h', h1, h2⟩ | ⟨e', h', h1, h2⟩)
          · exact ⟨e', List.mem_append_left _ h', h1, h2⟩
          · exact ⟨e', List.mem_append_right _ h', h1, h2⟩
        · rintro ⟨e', h', h1, h2⟩
          rcases List.mem_append.mp h' with h' | h'
          · exact Or.inl ⟨e', h', h1, h2⟩
          · exact Or.inr ⟨e', h', h1, h2⟩
      · have hn2 : ∀ e' ∈ s2, e'.1 ≠ e.1 := fun e' h' hh => hx2 ⟨e', h', hh⟩
        rw [clear w2 s2 out2 e he hn2 (fun e' h' => List.mem_append_right _ h'), k1]
        constructor
        · rintro (⟨e', h', h1, h2⟩ | h)
          · exact ⟨e', List.mem_append_left _ h', h1, h2⟩
          · cases h
        · rintro ⟨e', h', h1, h2⟩
          rcases List.mem_append.mp h' with h' | h'
          · exact Or.inl ⟨e', h', h1, h2⟩
          · exact absurd h1 (hn2 e' h')
    · have hn1 : ∀ e' ∈ s1, e'.1 ≠ e.1 := fun e' h' hh => hx1 ⟨e', h', hh⟩
      rw [clear w1 s1 out1 e he hn1 (fun e' h' => List.mem_append_left _ h')]
      by_cases hx2 : ∃ e' ∈ s2, e'.1 = e.1
      · obtain ⟨e2, he2, hp2⟩ := hx2
        have k2 := g2 e2 he2
        rw [hp2] at k2
        rw [k2]
        constructor
        · rintro (h | ⟨e', h', h1, h2⟩)
          · cases h
          · exact ⟨e', List.mem_append_right _ h', h1, h2⟩
        · rintro ⟨e', h', h1, h2⟩
          rcases List.mem_append.mp h' with h' | h'
          · exact absurd h1 (hn1 e' h')
          · exact Or.inr ⟨e', h', h1, h2⟩
      · exfalso
        rcases List.mem_append.mp he with h' | h'
        · exact hn1 e h' rfl
        · exact hx2 ⟨e, h', rfl⟩

theorem bit18 (n : Nat) (h : n < 2^19) : n.testBit 18 = decide (2^18 ≤ n) := by
  rw [Nat.testBit_eq_decide_div_mod_eq]
  have : n / 2^18 % 2 = 1 ↔ 2^18 ≤ n := by
    simp only [Nat.reducePow] at h ⊢; omega
  exact decide_eq_decide.mpr this

/-- The entries of a range check: the slots of t = y + β and of C2 - t = 2^18 + β - y. -/
def grdOK (l1 l2 : List Slot) : Bool :=
  decide (l1.map (fun s => (s.p, s.F)) = l2.map (fun s => (s.p, s.F))) &&
    l1.all (fun s => !s.neg && decide (s.a = beta)) && l2.all (fun s => s.neg && decide (s.a = 2^18 + beta))

/-- Strictly increasing positions at least 19 apart. -/
def sep19 : List (Nat × Nat) → Bool
  | [] => true
  | [_] => true
  | e :: e' :: r => decide (e.1 + 19 ≤ e'.1) && sep19 (e' :: r)

theorem sep19_sound (s : List (Nat × Nat)) (h : sep19 s = true) : Sep s := by
  have key : ∀ (s : List (Nat × Nat)), sep19 s = true → ∀ e ∈ s, ∀ e' ∈ s, e.1 = e'.1 ∨ e.1 + 19 ≤ e'.1 ∨
      e'.1 + 19 ≤ e.1 := by
    intro s
    induction s with
    | nil => simp
    | cons x r ih =>
      intro h
      have lower : ∀ e' ∈ r, x.1 + 19 ≤ e'.1 := by
        clear ih
        induction r generalizing x with
        | nil => simp
        | cons y r' ih2 =>
          simp only [sep19, Bool.and_eq_true, decide_eq_true_eq] at h
          intro e' he'
          simp only [List.mem_cons] at he'
          rcases he' with rfl | he'
          · exact h.1
          · have := ih2 y h.2 e' he'; omega
      have hr : sep19 r = true := by
        cases r with
        | nil => rfl
        | cons y r' => simp only [sep19, Bool.and_eq_true] at h; exact h.2
      intro e he e' he'
      simp only [List.mem_cons] at he he'
      rcases he with rfl | he <;> rcases he' with rfl | he'
      · exact Or.inl rfl
      · exact Or.inr (Or.inl (lower e' he'))
      · exact Or.inr (Or.inr (lower e he))
      · exact ih hr e he e' he'
  exact key s h

theorem grd_of (f : Nat → Nat) (hf : FB f) (l1 l2 : List Slot) (h1 : validS l1 = true) (h2 : validS l2 = true)
    (hg : grdOK l1 l2 = true) (hs : sep19 (l1.map fun s => (s.p, s.F)) = true) :
    GrdRep f (pkVal f l1 ||| pkVal f l2) (l1.map fun s => (s.p, s.F)) := by
  simp only [grdOK, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at hg
  obtain ⟨⟨hmap, hp1⟩, hp2⟩ := hg
  have sep := sep19_sound _ hs
  -- each slot value is below 2^19
  have lt1 : ∀ s ∈ l1, sval f s < 2^19 := by
    intro s hs1
    have := hp1 s hs1
    simp only [Bool.not_eq_true'] at this
    have hF := hf s.F
    unfold sval; rw [this.1, this.2]; simp [beta]; omega
  have lt2 : ∀ s ∈ l2, sval f s < 2^19 := by
    intro s hs2
    have := hp2 s hs2
    unfold sval; rw [this.1, this.2]; simp [beta]; omega
  have mem2 : ∀ s ∈ l2, (s.p, s.F) ∈ l1.map (fun s => (s.p, s.F)) := by
    intro s hs2; rw [hmap]; exact List.mem_map_of_mem hs2
  have mem2' : ∀ e ∈ l1.map (fun s => (s.p, s.F)), ∃ s ∈ l2, (s.p, s.F) = e := by
    intro e he; rw [hmap] at he; simpa using he
  refine ⟨sep, ?_, ?_⟩
  · intro i hi
    rw [Nat.testBit_or, Bool.or_eq_true] at hi
    rcases hi with hi | hi
    · obtain ⟨s, hs1, hl, hb⟩ := (testBit_pk f hf l1 h1 i).mp hi
      refine ⟨(s.p, s.F), List.mem_map_of_mem hs1, hl, ?_⟩
      show i < s.p + 19
      rcases Nat.lt_or_ge i (s.p + 19) with hc | hc
      · exact hc
      · rw [testBit_of_lt _ _ (Nat.lt_of_lt_of_le (lt1 s hs1) (Nat.pow_le_pow_right (by decide) (by omega)))] at hb
        cases hb
    · obtain ⟨s, hs2, hl, hb⟩ := (testBit_pk f hf l2 h2 i).mp hi
      refine ⟨(s.p, s.F), mem2 s hs2, hl, ?_⟩
      show i < s.p + 19
      rcases Nat.lt_or_ge i (s.p + 19) with hc | hc
      · exact hc
      · rw [testBit_of_lt _ _ (Nat.lt_of_lt_of_le (lt2 s hs2) (Nat.pow_le_pow_right (by decide) (by omega)))] at hb
        cases hb
  · intro e he
    -- a slot whose bit e.1 + 18 is set sits at e.1
    have at1 : ∀ s ∈ l1, s.p ≤ e.1 + 18 → (sval f s).testBit (e.1 + 18 - s.p) = true → s.p = e.1 := by
      intro s hs1 hl hb
      rcases sep e he (s.p, s.F) (List.mem_map_of_mem hs1) with h | h | h
      · exact h.symm
      · simp at h; omega
      · simp at h
        rw [testBit_of_lt _ _ (Nat.lt_of_lt_of_le (lt1 s hs1) (Nat.pow_le_pow_right (by decide) (by omega)))] at hb
        cases hb
    have at2 : ∀ s ∈ l2, s.p ≤ e.1 + 18 → (sval f s).testBit (e.1 + 18 - s.p) = true → s.p = e.1 := by
      intro s hs2 hl hb
      rcases sep e he (s.p, s.F) (mem2 s hs2) with h | h | h
      · exact h.symm
      · simp at h; omega
      · simp at h
        rw [testBit_of_lt _ _ (Nat.lt_of_lt_of_le (lt2 s hs2) (Nat.pow_le_pow_right (by decide) (by omega)))] at hb
        cases hb
    rw [Nat.testBit_or, Bool.or_eq_true, testBit_pk f hf l1 h1, testBit_pk f hf l2 h2]
    constructor
    · rintro (⟨s, hs1, hl, hb⟩ | ⟨s, hs2, hl, hb⟩)
      · have hp := at1 s hs1 hl hb
        refine ⟨(s.p, s.F), List.mem_map_of_mem hs1, hp, ?_⟩
        have := hp1 s hs1
        simp only [Bool.not_eq_true'] at this
        rw [hp, Nat.add_sub_cancel_left, bit18 _ (lt1 s hs1)] at hb
        unfold sval at hb; rw [this.1, this.2] at hb
        simp [beta] at hb
        right; unfold beta; simp; omega
      · have hp := at2 s hs2 hl hb
        refine ⟨(s.p, s.F), mem2 s hs2, hp, ?_⟩
        have := hp2 s hs2
        rw [hp, Nat.add_sub_cancel_left, bit18 _ (lt2 s hs2)] at hb
        unfold sval at hb; rw [this.1, this.2] at hb
        simp [beta] at hb
        left; unfold beta; simp; omega
    · rintro ⟨e', he', hp, ho⟩
      obtain ⟨s, hs2, rfl⟩ := mem2' e' he'
      have hs1 : ∃ s1 ∈ l1, (s1.p, s1.F) = (s.p, s.F) := by simpa using he'
      obtain ⟨s1, hs1, hq⟩ := hs1
      simp only [Prod.mk.injEq] at hq hp
      unfold oor at ho
      rcases ho with ho | ho
      · right
        refine ⟨s, hs2, by omega, ?_⟩
        have := hp2 s hs2
        rw [show e.1 + 18 - s.p = 18 by omega, bit18 _ (lt2 s hs2)]
        unfold sval; rw [this.1, this.2]; simp [beta] at ho ⊢; omega
      · left
        refine ⟨s1, hs1, by omega, ?_⟩
        have := hp1 s1 hs1
        simp only [Bool.not_eq_true'] at this
        rw [show e.1 + 18 - s1.p = 18 by omega, bit18 _ (lt1 s1 hs1)]
        unfold sval; rw [this.1, this.2, hq.2]; simp [beta] at ho ⊢; omega

/-- The guard mask of an accumulator: its bits are exactly the guard bits p + 18 of the entries. -/
def gmaskOK (G : Nat) (s : List (Nat × Nat)) : Bool :=
  decide (G < 2^256) && s.all (fun e => decide (e.1 + 18 < 256)) &&
    (List.range 256).all fun i => G.testBit i == s.any fun e => e.1 + 18 == i

theorem grd_mask (f : Nat → Nat) (w G : Nat) (s : List (Nat × Nat)) (hw : GrdRep f w s) (hG : gmaskOK G s = true) :
    w &&& G = 0 ↔ ∀ e ∈ s, ¬ oor (f e.2) := by
  simp only [gmaskOK, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range, beq_iff_eq] at hG
  obtain ⟨⟨hGlt, hs256⟩, hGb⟩ := hG
  obtain ⟨_, _, g⟩ := hw
  have Gbit : ∀ i, G.testBit i = true ↔ ∃ e ∈ s, e.1 + 18 = i := by
    intro i
    by_cases hi : i < 256
    · rw [hGb i hi]; simp
    · rw [testBit_of_lt _ _ (Nat.lt_of_lt_of_le hGlt (Nat.pow_le_pow_right (by decide) (by omega)))]
      simp only [Bool.false_eq_true, false_iff, not_exists, not_and]
      intro e he h
      have := hs256 e he
      omega
  constructor
  · intro h0 e he ho
    have hb : (w &&& G).testBit (e.1 + 18) = true := by
      rw [Nat.testBit_and, (g e he).mpr ⟨e, he, rfl, ho⟩, (Gbit _).mpr ⟨e, he, rfl⟩]; rfl
    rw [h0, Nat.zero_testBit] at hb; cases hb
  · intro hall
    apply Nat.eq_of_testBit_eq
    intro i
    rw [Nat.testBit_and, Nat.zero_testBit]
    cases hG' : G.testBit i with
    | false => simp
    | true =>
      obtain ⟨e, he, rfl⟩ := (Gbit i).mp hG'
      cases hw' : w.testBit (e.1 + 18) with
      | false => rfl
      | true =>
        obtain ⟨e', he', _, ho⟩ := (g e he).mp hw'
        exact absurd ho (hall e' he')

end L16b
