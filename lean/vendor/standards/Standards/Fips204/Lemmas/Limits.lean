import Standards.Fips204.Lemmas.Ball
import Standards.Fips204.Lemmas.Bits

/-! Appendix C: the four loops of FIPS 204 with a limit, and `none` if it is exceeded. Without Mathlib. -/
namespace Standards.Fips204

/-- A loop `W` that stores accepted candidates, cut off after `limit` passes. -/
private theorem repeat_eq {σ α : Type} (c : Nat → List (Option α)) (ctx : Nat → σ)
    (step : σ × Vector α 256 × Nat → σ × Vector α 256 × Nat) (W : σ × Vector α 256 × Nat → IfEnds (Vector α 256))
    (turn : ∀ s, W s = if s.2.2 < 256 then W (step s) else some s.2.1) (stop : ∀ s, ¬ s.2.2 < 256 → step s = s)
    (count : ∀ t a j, j < 256 → (step (ctx t, a, j)).1 = ctx (t + 1) ∧
      (step (ctx t, a, j)).2.2 = min 256 (j + ((c t).filterMap id).length)) (limit a) :
    (let s := limit.repeat step (ctx 0, a, 0); if s.2.2 < 256 then none else some s.2.1) =
      if (accepted c limit).length < 256 then none else W (ctx 0, a, 0) := by
  have inv (t : Nat) : let s := t.repeat step (ctx 0, a, 0)
      W (ctx 0, a, 0) = W s ∧ s.2.2 = min 256 (accepted c t).length ∧ (s.2.2 < 256 → s.1 = ctx t) := by
    induction t with
    | zero => exact ⟨rfl, rfl, fun _ => rfl⟩
    | succ t ih =>
      rw [Nat.repeat]
      generalize t.repeat step _ = s at *
      obtain ⟨x, a, j⟩ := s
      have len : (accepted c (t + 1)).length = (accepted c t).length + ((c t).filterMap id).length := by
        simp [accepted, List.range_succ]
      obtain ⟨h₁, h₂, h₃⟩ := ih
      by_cases hj : j < 256
      · obtain rfl : x = _ := h₃ hj
        have := count t a j hj
        exact ⟨by rw [h₁, turn, if_yes hj], by simp only at *; omega, fun _ => this.1⟩
      · rw [stop _ hj]; exact ⟨h₁, by simp only at *; omega, (absurd · hj)⟩
  obtain ⟨h₁, h₂, -⟩ := inv limit
  rw [h₁, turn]; dsimp only
  split <;> split <;> first | rfl | omega

variable [F : Fips202.Functions]

/-- One pass of the loop of Algorithm 30, if its condition holds. -/
def RejNTTPoly.iteration (s : Squeezing G × Tq × Nat) : Squeezing G × Tq × Nat :=
  let (ctx, â, j) := s
  if hj : j < 256 then
    let (ctx, s) := G.Squeeze ctx 3
    (ctx, if let some z := CoeffFromThreeBytes s[0] s[1] s[2] then (â.set j z, j + 1) else (â, j))
  else s

theorem RejNTTPoly.while_eq (ctx â j) : RejNTTPoly.while ctx â j = if j < 256 then
    let (ctx, â, j) := iteration (ctx, â, j); RejNTTPoly.while ctx â j else some â := by
  rw [RejNTTPoly.while, iteration]; split <;> simp [*]; rfl

/-- Algorithm 30 with a limit on the number of iterations. -/
def RejNTTPoly.bounded (limit : Nat) (ρ : 𝔹 34) : Option Tq :=
  let (_, â, j) := limit.repeat iteration (G.Absorb G.Init ρ, 0, 0)
  if j < 256 then none else some â

/-- The limit is exceeded if and only if fewer than 256 candidates are accepted. Otherwise the output is that of
Algorithm 30. -/
theorem RejNTTPoly.bounded_eq (limit : Nat) (ρ : 𝔹 34) : bounded limit ρ =
    if (accepted (candidates ρ) limit).length < 256 then none else RejNTTPoly ρ :=
  repeat_eq (candidates ρ) (fun t => (⟨⟨ρ⟩, 3 * t⟩ : Squeezing G)) iteration (fun s => RejNTTPoly.while s.1 s.2.1 s.2.2) (fun _ => while_eq ..)
    (fun _ h => dif_no h ..) (fun t a j h => by
      simp only [iteration, h, G.Squeeze, Squeeze_eq, candidates, Vector.getElem_ofFn, ↓reduceDIte, Nat.add_zero]
      cases CoeffFromThreeBytes .. <;> simp [Nat.mul_succ] <;> omega) limit 0

variable [P : ParameterSet]

/-- One pass of the loop of Algorithm 31, if its condition holds. -/
def RejBoundedPoly.iteration (s : Squeezing H × Bounded × Nat) : Squeezing H × Bounded × Nat :=
  let (ctx, a, j) := s
  if hj : j < 256 then
    let (ctx, z) := H.Squeeze ctx 1
    let z₀ := CoeffFromHalfByte (z[0].toNat mod 16)
    let z₁ := CoeffFromHalfByte ⟨z[0].toNat / 16, by omega⟩
    let (a, j) := if let some z₀ := z₀ then (a.set j z₀, j + 1) else (a, j)
    (ctx, if let some z₁ := z₁ then if hj : j < 256 then (a.set j z₁, j + 1) else (a, j) else (a, j))
  else s

theorem RejBoundedPoly.while_eq (ctx a j) : RejBoundedPoly.while ctx a j = if j < 256 then
    let (ctx, a, j) := iteration (ctx, a, j); RejBoundedPoly.while ctx a j else some a := by
  rw [RejBoundedPoly.while, iteration]; split <;> simp [*]; rfl

/-- Algorithm 31 with a limit on the number of iterations. -/
def RejBoundedPoly.bounded (limit : Nat) (ρ : 𝔹 66) : Option Bounded :=
  let (_, a, j) := limit.repeat iteration (H.Absorb H.Init ρ, 0, 0)
  if j < 256 then none else some a

theorem RejBoundedPoly.bounded_eq (limit : Nat) (ρ : 𝔹 66) : bounded limit ρ =
    if (accepted (candidates ρ) limit).length < 256 then none else RejBoundedPoly ρ :=
  repeat_eq (candidates ρ) (fun t => (⟨⟨ρ⟩, t⟩ : Squeezing H)) iteration (fun s => RejBoundedPoly.while s.1 s.2.1 s.2.2) (fun _ => while_eq ..)
    (fun _ h => dif_no h ..) (fun t a j h => by
      have two (z₀ z₁ : Option (Range (-η) η)) :
          (let (a, j) := if let some z₀ := z₀ then (a.set j z₀, j + 1) else (a, j)
            if let some z₁ := z₁ then if hj : j < 256 then (a.set j z₁, j + 1) else (a, j) else (a, j)).2 =
          min 256 (j + ([z₀, z₁].filterMap id).length) := by
        cases z₀ <;> cases z₁ <;> simp [h] <;> (try split) <;> omega
      simp only [iteration, h, H.Squeeze, Squeeze_eq, candidates, Vector.getElem_ofFn, ↓reduceDIte, Nat.add_zero]
      exact ⟨trivial, two ..⟩) limit 0

/-- Algorithm 29 with a limit on the number of bytes that are extracted from H. -/
def SampleInBall.bounded (limit : Nat) (ρ : 𝔹 (lam / 4)) : Option R :=
  let (c, i) := ((H ρ limit).toList.drop 8).foldl (place (BytesToBits (H ρ 8))) (0, 256 - τ)
  if i < 256 then none else some c

/-- The output is that of Algorithm 29, and every output of Algorithm 29 is reached within some limit. -/
theorem SampleInBall.bounded_eq (ρ c) : SampleInBall ρ = some c ↔ ∃ limit, bounded limit ρ = some c := by
  have le (h) (l : Bytes) (s : R × Nat) (hs : s.2 ≤ 256) : (l.foldl (place h) s).2 ≤ 256 := by
    induction l generalizing s with
    | nil => exact hs
    | cons j l ih => exact ih _ (by unfold place; split <;> omega)
  have drop (n) : (H ρ n).toList.drop 8 = (List.range (n - 8)).map fun t => stream H ρ (8 + t) :=
    List.ext_getElem (by simp) (by simp [Extendable.getElem])
  simp only [SampleInBall_eq_some, bounded, drop]
  refine ⟨fun ⟨n, h⟩ => ⟨n + 8, by simp [h]⟩, fun ⟨n, h⟩ => ⟨n - 8, ?_⟩⟩
  have := le (BytesToBits (H ρ 8)) ((List.range (n - 8)).map fun t => stream H ρ (8 + t)) (0, 256 - τ) (by omega)
  split at h
  · cases h
  · exact Prod.ext (Option.some.inj h) (by omega)

section
variable (ŝ₁ : Vector Tq ℓ) (ŝ₂ th₀ : Vector Tq k) (Â : Vector (Vector Tq ℓ) k) (μ ρ'' : 𝔹 64)
open ML_DSA.Sign_internal

/-- Steps 10 to 32 of Algorithm 7 with a limit on the number of iterations. -/
def ML_DSA.Sign_internal.bounded : (limit κ : Nat) → IfEnds (Option Accepted)
  | 0, _ => some none
  | limit + 1, κ => do
    let some zh ← attempt ŝ₁ ŝ₂ th₀ Â μ ρ'' κ | bounded limit (κ + ℓ)
    return some zh

/-- The limit is exceeded if all attempts within it are rejected. Otherwise the outcome is that of Algorithm 7. -/
theorem ML_DSA.Sign_internal.bounded_eq (limit κ : Nat) :
    let rejected := ∀ i < limit, attempt ŝ₁ ŝ₂ th₀ Â μ ρ'' (κ + i * ℓ) = some none
    (rejected → bounded ŝ₁ ŝ₂ th₀ Â μ ρ'' limit κ = some none) ∧
    (¬rejected → bounded ŝ₁ ŝ₂ th₀ Â μ ρ'' limit κ = some <$> Sign_internal.while ŝ₁ ŝ₂ th₀ Â μ ρ'' κ none) := by
  induction limit generalizing κ with
  | zero => simp [bounded]
  | succ limit ih =>
    rw [bounded, Sign_internal.while]
    simp only [Nat.forall_lt_succ_left, Nat.zero_mul, Nat.add_zero, Nat.succ_mul, Nat.add_comm _ ℓ, ← Nat.add_assoc]
    rcases attempt ŝ₁ ŝ₂ th₀ Â μ ρ'' κ with _ | _ | zh
    · simp
    · simpa [Nat.add_comm ℓ] using ih (κ + ℓ)
    · simp [Sign_internal.while.eq_def ŝ₁ ŝ₂ th₀ Â μ ρ'' _ (some zh)]

/-- The counter enters Algorithm 34 modulo `2^16`, so attempts recur. -/
theorem attempt_add (κ : Nat) : attempt ŝ₁ ŝ₂ th₀ Â μ ρ'' (κ + 2 ^ 16) = attempt ŝ₁ ŝ₂ th₀ Â μ ρ'' κ := by
  have (r : Nat) : IntegerToBytes (κ + 2 ^ 16 + r) 2 = IntegerToBytes (κ + r) 2 := by
    ext1 i hi
    rw [← BitVec.toNat_inj, toNat_IntegerToBytes, toNat_IntegerToBytes]
    obtain rfl | rfl : i = 0 ∨ i = 1 := by omega
    all_goals omega
  have : ExpandMask ρ'' (κ + 2 ^ 16) = ExpandMask ρ'' κ := by unfold ExpandMask; simp only [this]
  simp only [attempt, this]
end

end Standards.Fips204
