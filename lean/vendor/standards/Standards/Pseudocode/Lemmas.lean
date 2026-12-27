import Standards.Basic.Lemmas
import Standards.Pseudocode

/-! Lemmas on `Standards.Pseudocode`, without Mathlib. -/
namespace Standards

/-- An invariant of a loop over `0, …, n - 1`. -/
theorem foldl_finRange {σ : Type} {n : Nat} (I : Nat → σ → Prop) {f : σ → Fin n → σ} {s : σ} (h0 : I 0 s)
    (step : ∀ (i : Fin n) s, I i s → I (i + 1) (f s i)) : I n ((List.finRange n).foldl f s) := by
  induction n generalizing I s with
  | zero => exact h0
  | succ n ih =>
    rw [List.finRange_succ, List.foldl_cons, List.foldl_map]
    exact ih (fun i => I (i + 1)) (step 0 s h0) fun i => step i.succ

@[simp] theorem getElem_slice {α ℓ} (B : Vector α ℓ) (k m s h) (i : Nat) (hi : i < s) :
    (slice B k m (s := s) h)[i] = B[k + i] := by simp [slice]

theorem toList_slice {α ℓ} (B : Vector α ℓ) (k m s h) :
    (slice B k m (s := s) h).toList = (B.toList.take m).drop k :=
  List.ext_getElem (by simp; omega) (by simp)

theorem sum_succ {α} [Add α] [Zero α] (ℓ : Nat) (f : Fin (ℓ + 1) → α) :
    sum (ℓ + 1) f = f 0 + sum ℓ fun j => f j.succ := by
  simp [sum, List.finRange_succ, Function.comp_def]

/-- An invariant of a loop in the style of C. -/
theorem foldl_loop {σ : Type} {a c s μ I} [DecidablePred c] {h} (J : Nat → σ → Prop)
    {f : σ → {i // i ∈ loop a c s μ I h} → σ} {x : σ} (h0 : J a x)
    (step : ∀ i x, J i.val x → J (s i.val) (f x i)) :
    ∃ e, I e ∧ ¬ c e ∧ J e ((loop a c s μ I h).attach.foldl f x) := by
  have (p : Nat → Prop) (f : σ → Subtype p → σ) (step : ∀ i x, J i.val x → J (s i.val) (f x i)) a h x (h0 : J a x)
      (hp : ∀ i ∈ loop a c s μ I h, p i) : ∃ e, I e ∧ ¬ c e ∧ J e (((loop a c s μ I h).attachWith p hp).foldl f x) := by
    fun_induction loop a c s μ I h generalizing x with
    | case1 a h hc ih => exact ih _ (step ⟨a, hp a (by simp)⟩ x h0) _
    | case2 a h hc => exact ⟨a, h.1, hc, h0⟩
  exact this _ f step _ _ _ h0 _

end Standards
