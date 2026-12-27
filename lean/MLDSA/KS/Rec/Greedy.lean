/- SPDX-License-Identifier: MIT
   The rejection sampling of SampleInBall as a filter on a stream of
   candidate bytes (`accepted` of Dec/Sample.lean), against the removal of
   one candidate at a time, which is how the host forms the draw record.

   accepted_del: a candidate above the bound of the place where it stands
   in the stream is skipped by the filter, whatever precedes it: the bound
   of a draw grows with its index, and the filter reaches the candidate at
   an index that is at most its place.
   accepted_take: candidates that all pass at their place are the first
   accepted bytes. -/
import MLDSA.KS.Dec.Sample

namespace MLDSA.KS.Rec
open MLDSA MLDSA.KS
open MLDSA.KS.Dec (accepted)

/-- The elements a, ..., a + len - 1 of a stream. -/
def lst (f : Nat → Nat) : Nat → Nat → List Nat
  | _, 0 => []
  | a, len + 1 => f a :: lst f (a + 1) len

theorem lst_length (f : Nat → Nat) : ∀ (len a : Nat), (lst f a len).length = len := by
  intro len
  induction len with
  | zero => intro a; rfl
  | succ len ih => intro a; show (lst f (a + 1) len).length + 1 = len + 1; rw [ih]

theorem lst_congr (f g : Nat → Nat) : ∀ (len a : Nat), (∀ t, a ≤ t → t < a + len → f t = g t) →
    lst f a len = lst g a len := by
  intro len
  induction len with
  | zero => intro a _; rfl
  | succ len ih =>
    intro a h
    show f a :: lst f (a + 1) len = g a :: lst g (a + 1) len
    rw [h a (Nat.le_refl _) (by omega), ih (a + 1) (fun t h1 h2 => h t (by omega) (by omega))]

theorem lst_getD (f : Nat → Nat) : ∀ (len a i : Nat), i < len → (lst f a len).getD i 0 = f (a + i) := by
  intro len
  induction len with
  | zero => intro a i h; omega
  | succ len ih =>
    intro a i h
    cases i with
    | zero => rfl
    | succ i =>
      show (lst f (a + 1) len).getD i 0 = _
      rw [ih (a + 1) i (by omega), show a + 1 + i = a + (i + 1) by omega]

theorem lst_append (f : Nat → Nat) : ∀ (m a len : Nat), lst f a (m + len) = lst f a m ++ lst f (a + m) len := by
  intro m
  induction m with
  | zero => intro a len; rw [Nat.zero_add]; rfl
  | succ m ih =>
    intro a len
    rw [show m + 1 + len = (m + len) + 1 by omega]
    show f a :: lst f (a + 1) (m + len) = f a :: (lst f (a + 1) m ++ lst f (a + (m + 1)) len)
    rw [ih, show a + 1 + m = a + (m + 1) by omega]

/-- A list as a stream. -/
theorem lst_of_list (f : Nat → Nat) : ∀ (l : List Nat) (a : Nat), (∀ t, t < l.length → f (a + t) = l.getD t 0) →
    lst f a l.length = l := by
  intro l
  induction l with
  | nil => intro a _; rfl
  | cons x xs ih =>
    intro a h
    show f a :: lst f (a + 1) xs.length = x :: xs
    have h0 := h 0 (by simp)
    rw [Nat.add_zero] at h0
    rw [h0, ih (a + 1) (fun t ht => by
      have := h (t + 1) (by simp; omega)
      rw [show a + 1 + t = a + (t + 1) by omega, this]; rfl)]
    rfl

/-- The stream without its element p. -/
def dl (p : Nat) (f : Nat → Nat) : Nat → Nat := fun t => if t < p then f t else f (t + 1)

theorem lst_dl (f : Nat → Nat) (p : Nat) : ∀ (len a : Nat), p ≤ a → lst (dl p f) a len = lst f (a + 1) len := by
  intro len
  induction len with
  | zero => intro a _; rfl
  | succ len ih =>
    intro a h
    show dl p f a :: lst (dl p f) (a + 1) len = f (a + 1) :: lst f (a + 1 + 1) len
    rw [ih (a + 1) (by omega)]
    show (if a < p then f a else f (a + 1)) :: _ = _
    rw [if_neg (by omega)]

theorem accepted_zero (i : Nat) (l : List Nat) : accepted 0 i l = [] := by
  cases l <;> rfl

theorem accepted_cons (n i x : Nat) (xs : List Nat) :
    accepted (n + 1) i (x :: xs) = if x ≤ i then x :: accepted n (i + 1) xs else accepted (n + 1) i xs := rfl

theorem accepted_length_le : ∀ (l : List Nat) (n i : Nat), (accepted n i l).length ≤ l.length := by
  intro l
  induction l with
  | nil => intro n i; cases n <;> exact Nat.le_refl _
  | cons x xs ih =>
    intro n i
    cases n with
    | zero => rw [accepted_zero]; exact Nat.zero_le _
    | succ n =>
      rw [accepted_cons]
      split
      · have := ih n (i + 1); simp only [List.length_cons]; omega
      · have := ih (n + 1) i; simp only [List.length_cons]; omega

/-- A candidate above the bound of its place is skipped. -/
theorem accepted_del (f : Nat → Nat) : ∀ (k len n i a : Nat), i + k < f (a + k) → k ≤ len →
    accepted n i (lst (dl (a + k) f) a len) = accepted n i (lst f a (len + 1)) := by
  intro k
  induction k with
  | zero =>
    intro len n i a h _
    simp only [Nat.add_zero] at h ⊢
    rw [lst_dl f a len a (Nat.le_refl _)]
    show _ = accepted n i (f a :: lst f (a + 1) len)
    cases n with
    | zero => rw [accepted_zero, accepted_zero]
    | succ n => rw [accepted_cons, if_neg (by omega)]
  | succ k ih =>
    intro len n i a h hk
    obtain ⟨len', rfl⟩ : ∃ len', len = len' + 1 := ⟨len - 1, by omega⟩
    have e1 : lst (dl (a + (k + 1)) f) a (len' + 1) = f a :: lst (dl (a + 1 + k) f) (a + 1) len' := by
      show dl (a + (k + 1)) f a :: lst (dl (a + (k + 1)) f) (a + 1) len' = _
      rw [show a + (k + 1) = a + 1 + k by omega]
      show (if a < a + 1 + k then f a else f (a + 1)) :: _ = _
      rw [if_pos (by omega)]
    have e2 : lst f a (len' + 1 + 1) = f a :: lst f (a + 1) (len' + 1) := rfl
    rw [e1, e2]
    rw [show a + (k + 1) = a + 1 + k by omega] at h
    cases n with
    | zero => rw [accepted_zero, accepted_zero]
    | succ n =>
      rw [accepted_cons, accepted_cons]
      split
      · rw [ih len' n (i + 1) (a + 1) (by omega) (by omega)]
      · rw [ih len' (n + 1) i (a + 1) (by omega) (by omega)]

/-- Candidates that pass at their place are accepted in order. -/
theorem accepted_take (f : Nat → Nat) : ∀ (m n i a len : Nat), (∀ t, t < m → f (a + t) ≤ i + t) →
    accepted (m + n) i (lst f a (m + len)) = lst f a m ++ accepted n (i + m) (lst f (a + m) len) := by
  intro m
  induction m with
  | zero => intro n i a len _; simp only [Nat.zero_add, Nat.add_zero]; rfl
  | succ m ih =>
    intro n i a len h
    have h0 := h 0 (by omega)
    rw [Nat.add_zero, Nat.add_zero] at h0
    rw [show m + 1 + n = (m + n) + 1 by omega, show m + 1 + len = (m + len) + 1 by omega]
    show accepted (m + n + 1) i (f a :: lst f (a + 1) (m + len)) = f a :: (lst f (a + 1) m ++ _)
    rw [accepted_cons, if_pos h0, ih n (i + 1) (a + 1) len (fun t ht => by
      have := h (t + 1) (by omega)
      rw [show a + 1 + t = a + (t + 1) by omega]; omega),
      show i + 1 + m = i + (m + 1) by omega, show a + 1 + m = a + (m + 1) by omega]

end MLDSA.KS.Rec
