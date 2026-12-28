import Standards.Fips204.Lemmas
/-! A copy of the private part of `Standards/Fips204/Lemmas/Hints.lean` (vendored from
Anthropic's notes, commit a9d52cd): the characterization of Algorithm 21 by its checks.
The upstream lemmas are `private`, so they are restated here, with an `a` prefix,
by the same proofs. Nothing upstream is changed. -/
namespace L7.HU
open Standards Standards.Fips204

variable [P : ParameterSet]

omit P in
theorem byteAt_eq {n} (y : 𝔹 n) (t : Nat) (h : t < n) : y[t].toNat = byteAt y t := by simp [byteAt, h]

section
variable (y : 𝔹 (ω + k))

/-- The bytes from `a` up to `b`. -/
def aseg (a b : Nat) : List Nat := (List.range' a (b - a)).map (byteAt y)

omit P in
def arow (l : List Nat) : R₂ := .ofFn fun j => j.val ∈ l

theorem aseg_append {a b c} (h : a ≤ b ∧ b ≤ c) : aseg y a c = aseg y a b ++ aseg y b c := by
  rw [aseg, aseg, aseg, ← List.map_append, show c - a = b - a + (c - b) by omega, ← List.range'_append_1,
    show a + (b - a) = b by omega]

theorem awhile_eq_some (i : Fin k) (hy) (First : Nat) (H : Vector R₂ k) (Index : Nat) (r)
    (hI : First ≤ Index ∧ Index ≤ byteAt y (ω + i)) (rising : (aseg y First Index).Pairwise (· < ·)) :
    HintBitUnpack.while y i hy First (H.set i (arow (aseg y First Index))) Index = some r ↔
      (aseg y First (byteAt y (ω + i))).Pairwise (· < ·) ∧
        r = (H.set i (arow (aseg y First (byteAt y (ω + i)))), byteAt y (ω + i)) := by
  obtain ⟨n, hn⟩ := Nat.exists_eq_add_of_le hI.2
  have e := byteAt_eq y (ω + i) (by omega)
  induction n generalizing Index with
  | zero => rw [HintBitUnpack.while, dif_no (by omega), hn]; simp [rising, eq_comm]
  | succ n ih =>
    have next : aseg y First (Index + 1) = aseg y First Index ++ [byteAt y Index] := by
      rw [aseg_append y ⟨hI.1, Nat.le_succ _⟩]; simp [aseg]
    have last (c : First < Index) : aseg y First Index = aseg y First (Index - 1) ++ [byteAt y (Index - 1)] := by
      rw [aseg_append y (b := Index - 1) (by omega)]; simp [aseg, show Index - (Index - 1) = 1 by omega]
    rw [HintBitUnpack.while, dif_yes (by omega)]
    simp only [byteAt_eq]
    split
    next c =>
      rw [aseg_append y (b := Index + 1) (c := byteAt y (ω + i)) (by omega), next, last c.1]
      simp [List.pairwise_append]; omega
    next c =>
      refine .trans (Iff.of_eq ?_) (ih (Index + 1) (by omega) ?_ (by omega) e)
      · congr 2; ext1 j hj; simp only [Vector.set_set, Vector.getElem_set]; split
        · ext1; simp [arow, next, Vector.getElem_set]; grind
        · rfl
      · rw [next]
        by_cases c' : First < Index
        · rw [last c'] at rising ⊢; simp [List.pairwise_append] at rising ⊢
          -- 4.36 port: `grind` no longer closes this goal; the same argument by hand.
          have hlt : byteAt y (Index - 1) < byteAt y Index := by omega
          exact ⟨rising.1, hlt, fun a ha => ⟨rising.2 a ha, Nat.lt_trans (rising.2 a ha) hlt⟩⟩
        · simp [aseg, show Index - First = 0 by omega]

omit P in
/-- A loop that can stop with `⊥`, whose state before pass `i` is `S i` as long as the checks `V` have held. -/
theorem aforIn_eq_some {σ : Type} {n : Nat} (S : Nat → σ) (V : Nat → Prop)
    (f : Fin n → σ → Option (ForInStep σ)) (hf : ∀ i r, f i (S i) = some r ↔ V i ∧ r = .yield (S (i + 1))) (r) :
    forIn (List.finRange n) (S 0) f = some r ↔ (∀ i < n, V i) ∧ r = S n := by
  induction n generalizing S V with
  | zero => simp [eq_comm]
  | succ n ih =>
    have := ih (fun i => S (i + 1)) (fun i => V (i + 1)) (fun i => f i.succ) fun i => hf i.succ
    simp only [List.finRange_succ, List.forIn_cons, List.forIn_map, Option.bind_eq_bind, Option.bind_eq_some_iff,
      Nat.forall_lt_succ_left']
    refine ⟨fun ⟨a, h₁, h₂⟩ => ?_, fun h => ⟨_, (hf 0 _).2 ⟨h.1.1, rfl⟩, this.2 ⟨h.1.2, h.2⟩⟩⟩
    obtain ⟨v, rfl⟩ := (hf 0 a).1 h₁
    exact ⟨⟨v, (this.1 h₂).1⟩, (this.1 h₂).2⟩

omit P in
theorem aforIn_check {ι : Type} (l : List ι) (c : ι → Prop) [DecidablePred c] (r) :
    (forIn l () fun x _ => if c x then some (ForInStep.yield ()) else none) = some r ↔ ∀ x ∈ l, c x := by
  induction l with
  | nil => simp
  | cons a l ih => by_cases h : c a <;> simp [h, ih]

/-- Where the places for polynomial `i` begin. -/
def acut : Nat → Nat
  | 0 => 0
  | i + 1 => byteAt y (ω + i)

def arows (i : Nat) : Vector R₂ k :=
  .ofFn fun r => if r < i then arow (aseg y (acut y r) (acut y (r + 1))) else 0

def AChecks (i : Nat) : Prop :=
  (acut y i ≤ acut y (i + 1) ∧ acut y (i + 1) ≤ ω) ∧ (aseg y (acut y i) (acut y (i + 1))).Pairwise (· < ·)

theorem aunpack_eq_some (h) : HintBitUnpack y = some h ↔
    (∀ i < k, AChecks y i) ∧ (∀ t, acut y k ≤ t → t < ω → byteAt y t = 0) ∧ h = arows y k := by
  have := P.range
  have zero : ((0, 0) : Vector R₂ k × Nat) = (arows y 0, acut y 0) := Prod.ext (by ext1; simp [arows]) rfl
  simp only [HintBitUnpack, Option.bind_eq_bind, Option.bind_none, Option.pure_def, Option.bind_eq_some_iff, zero,
    ne_eq, ite_not, aforIn_check]
  refine .trans (exists_congr fun r => and_congr_left' (aforIn_eq_some (fun i => (arows y i, acut y i)) (AChecks y) _
    (fun i r => ?_) r)) ?_
  rotate_left
  · simp only [between, List.mem_map, List.mem_finRange, ← BitVec.toNat_inj, byteAt_eq]
    refine ⟨?_, fun ⟨h₁, h₂, h₃⟩ => ⟨_, ⟨h₁, rfl⟩, (), ?_, by rw [h₃]⟩⟩
    · rintro ⟨_, ⟨h₁, rfl⟩, _, h₂, h₃⟩
      refine ⟨h₁, fun t _ _ => h₂ ⟨t, by omega⟩ ⟨⟨t - acut y k, by omega⟩, trivial, by simp; omega⟩, ?_⟩
      exact (Option.some.inj h₃).symm
    · rintro ⟨t, ht⟩ -; exact h₂ t ht.1 (by omega)
  · have old : arows y i = (arows y i).set i (arow (aseg y (acut y i) (acut y i))) := by
      ext1 j hj; simp only [Vector.getElem_set]; split
      next c => subst c; ext1; simp [arows, arow, aseg]
      · rfl
    have new : (arows y i).set i (arow (aseg y (acut y i) (byteAt y (ω + i)))) = arows y (i + 1) := by
      ext1; simp only [Vector.getElem_set, arows, Vector.getElem_ofFn]; grind [acut]
    have e := byteAt_eq y (ω + i) (by omega)
    rw [AChecks, show acut y (i + 1) = byteAt y (ω + i) from rfl]
    dsimp only
    split
    · simp; omega
    · have w (r) := awhile_eq_some y i (by omega) (acut y i) (arows y i) (acut y i) r (by omega) (by simp [aseg])
      simp only [← old, new] at w
      simp only [Option.bind_eq_some_iff, w]
      exact ⟨by rintro ⟨_, ⟨c, rfl⟩, ⟨⟩⟩; exact ⟨⟨by omega, c⟩, rfl⟩, fun c => ⟨_, ⟨c.1.2, rfl⟩, c.2 ▸ rfl⟩⟩

end

end L7.HU
