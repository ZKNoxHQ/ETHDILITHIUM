import Standards.Basic

/-! # The pseudocode of FIPS 203, 204 and 205 -/
namespace Standards

/-- `B[k : m]`, of length `s`. -/
def slice {α : Type} {ℓ : Nat} (B : Vector α ℓ) (k m : Nat) {s : Nat} (h : k + s = m ∧ m ≤ ℓ := by bound) :
    Vector α s :=
  .ofFn fun i => B[k + i.val]

/-- The values of `i` in `for (i ← a; c i; i ← s i)`. The loop ends because `μ` falls on values with
the property `I`, which the loop keeps. -/
def loop (a : Nat) (c : Nat → Prop) [DecidablePred c] (s μ : Nat → Nat) (I : Nat → Prop := fun _ => True)
    (h : I a ∧ ∀ i, I i → c i → I (s i) ∧ μ (s i) < μ i := by bound) : List Nat :=
  if hc : c a then a :: loop (s a) c s μ I ⟨(h.2 a h.1 hc).1, h.2⟩ else []
termination_by μ a
decreasing_by exact (h.2 a h.1 hc).2

theorem loop_cond {a i c s μ I} [DecidablePred c] {h} (hi : i ∈ loop a c s μ I h) : I i ∧ c i := by
  fun_induction loop a c s μ I h <;> grind

/-- The sum of `f j` for `j` from 0 to `ℓ - 1`. -/
def sum {α : Type} [Add α] [Zero α] (ℓ : Nat) (f : Fin ℓ → α) : α := ((List.finRange ℓ).map f).sum

end Standards
