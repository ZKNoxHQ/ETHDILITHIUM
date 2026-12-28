import Standards.Fips202.Lemmas
import Standards.Pseudocode.Lemmas
import Standards.Fips204

/-! The incremental interface and the unbounded loops of FIPS 204 in closed form, without Mathlib. -/
namespace Standards.Fips204

/-! ## H and G -/

/-- Byte `i` of the output of `X`. -/
def stream (X : XOF) (M : Bytes) (i : Nat) : Byte := (X M (i + 1))[i]

/-- A byte of the output does not depend on the length of the output. -/
class Extendable (X : XOF) : Prop where
  getElem (M ℓ) (i : Nat) (hi : i < ℓ) : (X M ℓ)[i] = stream X M i

instance [F : Fips202.Functions] : Extendable H := ⟨fun M ℓ i hi => by
  simp only [stream, H, SHAKE256, bytesOfBitsLsb, Vector.getElem_ofFn, Vector.getElem_cast]
  congr 4; funext j; exact (F.extend ..).2⟩

instance [F : Fips202.Functions] : Extendable G := ⟨fun M ℓ i hi => by
  simp only [stream, G, SHAKE128, bytesOfBitsLsb, Vector.getElem_ofFn, Vector.getElem_cast]
  congr 4; funext j; exact (F.extend ..).1⟩

theorem Squeeze_eq (X : XOF) [Extendable X] (ctx : Squeezing X) (ℓ) : Squeeze X ctx ℓ =
    ({ctx with extracted := ctx.extracted + ℓ}, .ofFn fun i => stream X ctx.str (ctx.extracted + i)) := by
  simp only [Squeeze, split, Prod.mk.injEq, true_and]
  ext1; simp [Extendable.getElem]

/-- The outputs of a series of calls of `Squeeze`, concatenated. -/
def squeezes (X : XOF) (ctx : Squeezing X) : List Nat → Bytes
  | [] => []
  | b :: bs => (Squeeze X ctx b).2 ++ squeezes X (Squeeze X ctx b).1 bs

/-- 3.7: a series of commands yields the same output as a single call. -/
theorem incremental_eq (X : XOF) [Extendable X] (str : List Bytes) (b : List Nat) :
    squeezes X (str.foldl (Absorb X) (Init X) :) b = (X str.flatten b.sum).toList := by
  have absorb (c : Absorbing X) : (str.foldl (Absorb X) c).str = c.str ++ str.flatten := by
    induction str generalizing c <;> simp_all [Absorb]
  have squeeze (c : Squeezing X) :
      squeezes X c b = (List.range b.sum).map fun i => stream X c.str (c.extracted + i) := by
    induction b generalizing c with
    | nil => rfl
    | cons x b ih =>
      rw [squeezes, ih, Squeeze_eq, List.sum_cons, List.range_add, List.map_append, List.map_map]
      congr 1
      · exact List.ext_getElem (by simp) (by simp)
      · simp [Nat.add_assoc]
  rw [squeeze, absorb]
  exact List.ext_getElem (by simp) (by simp [Extendable.getElem, Init])

/-! ## Rejection sampling of 256 coefficients -/

section
variable {α : Type} (c : Nat → List (Option α))

/-- The values that are accepted in the first `t` passes, where `c i` are the candidates of pass `i`. -/
def accepted (t : Nat) : List α := ((List.range t).flatMap c).filterMap id

private def push (s : Vector α 256 × Nat) (z : Option α) : Vector α 256 × Nat :=
  if let some z := z then if h : s.2 < 256 then (s.1.set s.2 z, s.2 + 1) else s else s

private def Holds (s : Vector α 256 × Nat) (l : List α) : Prop := s.2 ≤ 256 ∧ s.1.toList.take s.2 = l.take 256

private theorem Holds.push {s : Vector α 256 × Nat} {l} (h : Holds s l) (z : List (Option α)) :
    Holds (z.foldl push s) (l ++ z.filterMap id) := by
  induction z generalizing s l with
  | nil => simpa using h
  | cons z zs ih =>
    rw [List.foldl_cons, ← List.singleton_append, List.filterMap_append, ← List.append_assoc]
    refine ih ?_
    obtain ⟨h₁, h₂⟩ := h
    have len := congrArg List.length h₂
    simp only [List.length_take, Vector.length_toList] at len
    cases z with
    | none => exact ⟨h₁, by simpa [Fips204.push] using h₂⟩
    | some z =>
      simp only [Fips204.push]
      split
      next h =>
        refine ⟨h, ?_⟩
        rw [List.take_of_length_le (l := l) (by omega)] at h₂
        rw [List.take_succ_eq_append_getElem (by simpa using h), List.take_of_length_le (l := _ ++ _) (by simp; omega)]
        simp [← h₂, Vector.toList_set, List.take_set_of_le]
      next h => exact ⟨h₁, h₂.trans (by rw [List.take_append_of_le_length (by omega)])⟩

private theorem Holds.next {s t} (h : Holds s (accepted c t)) : Holds ((c t).foldl Fips204.push s) (accepted c (t + 1)) := by
  rw [accepted, List.range_succ, List.flatMap_append, List.filterMap_append, List.flatMap_singleton]
  exact h.push _

private theorem Holds.last {a : Vector α 256} {j l} (h : Holds (a, j) l) (hj : ¬ j < 256) : a.toList <+: l := by
  rw [← List.take_of_length_le (l := a.toList) (i := j) (by simp; omega), h.2]
  exact List.take_prefix ..

theorem accepted_prefix {t u : Nat} (h : t ≤ u) : accepted c t <+: accepted c u := by
  obtain ⟨u, rfl⟩ := Nat.exists_eq_add_of_le h
  simp [accepted, List.range_add]

/-- A loop `W` that stores the accepted candidates, and whose results are sound, gives the first 256 of them. -/
private theorem fill_eq_some (W : Nat → Vector α 256 → Nat → IfEnds (Vector α 256))
    (turn : ∀ t a j, W t a j =
      if j < 256 then W (t + 1) ((c t).foldl push (a, j)).1 ((c t).foldl push (a, j)).2 else some a)
    (sound : ∀ t a j r, W t a j = some r → Holds (a, j) (accepted c t) → ∃ u, r.toList <+: accepted c u) (a r) :
    W 0 a 0 = some r ↔ ∃ t, r.toList <+: accepted c t := by
  have zero : Holds (a, 0) (accepted c 0) := ⟨by simp, rfl⟩
  have ends (u t : Nat) (h : 256 ≤ (accepted c (t + u)).length) (a j) (hold : Holds (a, j) (accepted c t)) :
      (W t a j).isSome := by
    induction u generalizing t a j with
    | zero =>
      have := congrArg List.length hold.2
      rw [turn]; simp at this h; simp [show ¬ j < 256 by omega]
    | succ u ih =>
      rw [turn]
      split
      · exact ih (t + 1) (by rwa [Nat.add_right_comm]) _ _ (hold.next c)
      · rfl
  refine ⟨fun h => sound _ _ _ _ h zero, fun ⟨t, h⟩ => ?_⟩
  obtain ⟨r', hr⟩ := Option.isSome_iff_exists.1 (ends t 0 (by simpa using h.length_le) _ _ zero)
  obtain ⟨u, hu⟩ := sound _ _ _ _ hr zero
  refine hr.trans (congrArg _ (Vector.toList_inj.1 ?_))
  exact (List.prefix_of_prefix_length_le (hu.trans (accepted_prefix c (Nat.le_max_left u t)))
    (h.trans (accepted_prefix c (Nat.le_max_right u t))) (by simp)).eq_of_length (by simp)
end

variable [F : Fips202.Functions]

/-- The candidate in pass `t` of Algorithm 30, counted from 0. -/
def RejNTTPoly.candidates (ρ : Bytes) (t : Nat) : List (Option (Z q)) :=
  [CoeffFromThreeBytes (stream G ρ (3 * t)) (stream G ρ (3 * t + 1)) (stream G ρ (3 * t + 2))]

/-- The loop ends if and only if 256 candidates are accepted, and then the output is the first 256 of them. -/
theorem RejNTTPoly_eq_some (ρ : 𝔹 34) (â : Tq) :
    RejNTTPoly ρ = some â ↔ ∃ t, â.toList <+: accepted (RejNTTPoly.candidates ρ) t := by
  have turn (next : Squeezing G → Tq → Nat → IfEnds Tq) (t â j) (hj : j < 256) :
      (let (ctx, s) := G.Squeeze ⟨⟨ρ⟩, 3 * t⟩ 3
        let (â, j) := if let some z := CoeffFromThreeBytes s[0] s[1] s[2] then (â.set j z, j + 1) else (â, j)
        next ctx â j) = next ⟨⟨ρ⟩, 3 * (t + 1)⟩ ((RejNTTPoly.candidates ρ t).foldl push (â, j)).1
          ((RejNTTPoly.candidates ρ t).foldl push (â, j)).2 := by
    simp only [G.Squeeze, Squeeze_eq, RejNTTPoly.candidates, List.foldl, push, hj, Vector.getElem_ofFn]
    split <;> simp_all [Nat.mul_succ]
  refine fill_eq_some _ (fun t => RejNTTPoly.while ⟨⟨ρ⟩, 3 * t⟩) (fun t a j => ?_) (fun t a j r h => ?_) _ _
  · rw [RejNTTPoly.while]
    split
    · exact turn _ _ _ _ ‹_›
    · rfl
  · refine RejNTTPoly.while.partial_correctness (fun ctx a j r => ∀ t, ctx = ⟨⟨ρ⟩, 3 * t⟩ →
      Holds (a, j) (accepted _ t) → ∃ u, r.toList <+: accepted _ u) ?_ _ a j r h t rfl
    rintro next ih _ a j r h t rfl hold
    split at h
    next hj => exact ih _ _ _ _ (turn next t a j hj ▸ h) (t + 1) rfl (hold.next _)
    next hj => exact ⟨t, Option.some.inj h ▸ hold.last hj⟩

variable [P : ParameterSet]

/-- The candidates in pass `t` of Algorithm 31, counted from 0. -/
def RejBoundedPoly.candidates (ρ : Bytes) (t : Nat) : List (Option (Range (-η) η)) :=
  [CoeffFromHalfByte ((stream H ρ t).toNat mod 16), CoeffFromHalfByte ⟨(stream H ρ t).toNat / 16, by omega⟩]

/-- The loop ends if and only if 256 candidates are accepted, and then the output is the first 256 of them. -/
theorem RejBoundedPoly_eq_some (ρ : 𝔹 66) (a : Bounded) :
    RejBoundedPoly ρ = some a ↔ ∃ t, a.toList <+: accepted (RejBoundedPoly.candidates ρ) t := by
  have turn (next : Squeezing H → Bounded → Nat → IfEnds Bounded) (t a j) (hj : j < 256) :
      (let (ctx, z) := H.Squeeze ⟨⟨ρ⟩, t⟩ 1
        let z₀ := CoeffFromHalfByte (z[0].toNat mod 16)
        let z₁ := CoeffFromHalfByte ⟨z[0].toNat / 16, by omega⟩
        let (a, j) := if let some z₀ := z₀ then (a.set j z₀, j + 1) else (a, j)
        let (a, j) := if let some z₁ := z₁ then if hj : j < 256 then (a.set j z₁, j + 1) else (a, j) else (a, j)
        next ctx a j) = next ⟨⟨ρ⟩, t + 1⟩ ((RejBoundedPoly.candidates ρ t).foldl push (a, j)).1
          ((RejBoundedPoly.candidates ρ t).foldl push (a, j)).2 := by
    have (z₀ : Option (Range (-η) η)) : (if let some z₀ := z₀ then (a.set j z₀, j + 1) else (a, j)) = push (a, j) z₀ := by
      cases z₀ <;> simp [push, hj]
    have (s : Bounded × Nat) (z₁ : Option (Range (-η) η)) : (if let some z₁ := z₁ then
        if _ : s.2 < 256 then (s.1.set s.2 z₁, s.2 + 1) else (s.1, s.2) else (s.1, s.2)) = push s z₁ := by
      cases z₁ <;> rfl
    simp only [H.Squeeze, Squeeze_eq, RejBoundedPoly.candidates, List.foldl, Vector.getElem_ofFn, Nat.add_zero, *]
  refine fill_eq_some _ (fun t => RejBoundedPoly.while ⟨⟨ρ⟩, t⟩) (fun t a j => ?_) (fun t a j r h => ?_) _ _
  · rw [RejBoundedPoly.while]
    split
    · exact turn _ _ _ _ ‹_›
    · rfl
  · refine RejBoundedPoly.while.partial_correctness (fun ctx a j r => ∀ t, ctx = ⟨⟨ρ⟩, t⟩ →
      Holds (a, j) (accepted _ t) → ∃ u, r.toList <+: accepted _ u) ?_ _ a j r h t rfl
    rintro next ih _ a j r h t rfl hold
    split at h
    next hj => exact ih _ _ _ _ (turn next t a j hj ▸ h) (t + 1) rfl (hold.next _)
    next hj => exact ⟨t, Option.some.inj h ▸ hold.last hj⟩

/-! ## Loops whose bodies may not end -/

omit P F in
/-- An invariant `I n`, which holds after `n` passes. -/
theorem forIn_invariant {ι σ : Type} {l : List ι} {f : ι → σ → Option (ForInStep σ)} (I : Nat → σ → Prop) {s r}
    (h : forIn l s f = some r) (h0 : I 0 s)
    (step : ∀ n (hn : n < l.length) s r, I n s → f l[n] s = some r → ∃ s', r = .yield s' ∧ I (n + 1) s') :
    I l.length r := by
  induction l generalizing I s with
  | nil => exact Option.some.inj h ▸ h0
  | cons a l ih =>
    rw [List.forIn_cons] at h
    obtain ⟨x, e, h⟩ := Option.bind_eq_some_iff.1 h
    obtain ⟨s', rfl, hs⟩ := step 0 (by simp) _ _ h0 e
    exact ih (fun n => I (n + 1)) h hs fun n hn => step (n + 1) (by simpa using hn)

omit P F in
/-- A loop that sets entry `i` to the result of `f i`. -/
theorem forIn_set_eq_some {α : Type} {n : Nat} (f : Fin n → α → Option α) (v r : Vector α n) :
    (forIn (List.finRange n) v fun (i : Fin n) v => (fun a => .yield (v.set i a)) <$> f i v[i]) = some r ↔
      ∀ i, f i v[i] = some r[i] := by
  have sound (r) (h : (forIn (List.finRange n) v fun (i : Fin n) v => (fun a => .yield (v.set i a)) <$> f i v[i]) = some r) :
      ∀ i, f i v[i] = some r[i] := fun i => by
    have := forIn_invariant (fun t (s : Vector α n) => ∀ i : Fin n, if i < t then f i v[i] = some s[i] else s[i] = v[i])
      h (by simp) (fun t ht s x hs e => by
        obtain ⟨a, ha, rfl⟩ := Option.map_eq_some_iff.1 e
        refine ⟨_, rfl, fun i => ?_⟩
        have := hs i; have := hs (List.finRange n)[t]
        simp only [Fin.getElem_fin, Vector.getElem_set, List.getElem_finRange, Fin.cast_mk] at *
        grind) i
    simpa using this
  refine ⟨sound r, fun h => ?_⟩
  have ends (l : List (Fin n)) (nodup : l.Nodup) (s : Vector α n) (hs : ∀ i ∈ l, s[i] = v[i]) :
      (forIn l s fun (i : Fin n) v => (fun a => .yield (v.set i a)) <$> f i v[i]).isSome := by
    induction l generalizing s with
    | nil => rfl
    | cons a l ih =>
      simp only [List.forIn_cons, hs a (by simp), h, Option.map_eq_map, Option.map_some, Option.bind_eq_bind,
        Option.bind_some]
      exact ih (by grind) _ fun i hi => by have := hs i; simp only [Fin.getElem_fin, Vector.getElem_set] at *; grind
  obtain ⟨r', e⟩ := Option.isSome_iff_exists.1 (ends _ (List.nodup_finRange n) v fun _ _ => rfl)
  rw [e]; congr 1; ext1 i hi
  exact Option.some.inj ((sound _ e ⟨i, hi⟩).symm.trans (h _))

theorem ExpandS_eq_some (ρ : 𝔹 64) (s₁ s₂) : ExpandS ρ = some (s₁, s₂) ↔
    (∀ r : Fin ℓ, RejBoundedPoly (ρ ++ IntegerToBytes r 2) = some s₁[r]) ∧
      ∀ r : Fin k, RejBoundedPoly (ρ ++ IntegerToBytes (r + ℓ) 2) = some s₂[r] := by
  rw [← forIn_set_eq_some (fun r _ => RejBoundedPoly (ρ ++ IntegerToBytes r 2)) 0,
    ← forIn_set_eq_some (fun r _ => RejBoundedPoly (ρ ++ IntegerToBytes (r + ℓ) 2)) 0]
  simp only [ExpandS, bind_pure_comp]
  simp [Option.bind_eq_some_iff]

theorem ExpandA_eq_some (ρ : 𝔹 32) (Â) : ExpandA ρ = some Â ↔
    ∀ (r : Fin k) (s : Fin ℓ), RejNTTPoly (ρ ++ IntegerToBytes s 1 ++ IntegerToBytes r 1) = some Â[r][s] := by
  have row (g : Fin ℓ → Option Tq) (r : Fin k) (l : List (Fin ℓ)) (A : Vector (Vector Tq ℓ) k) :
      (forIn l A fun (s : Fin ℓ) A => (fun a => .yield (A.set r (A[r].set s a))) <$> g s) =
        (A.set r ·) <$> forIn l A[r] fun (s : Fin ℓ) v => (fun a => .yield (v.set s a)) <$> g s := by
    induction l generalizing A with
    | nil => simp
    | cons s l ih =>
      cases e : g s with
      | none => simp [e]
      | some a => simpa [e] using ih (A.set r (A[r].set s a))
  simp only [ExpandA, bind_pure_comp, row, Functor.map_map, bind_pure]
  show (forIn _ _ fun (r : Fin k) (A : Vector (Vector Tq ℓ) k) => (fun a => .yield (A.set r a)) <$> _) = _ ↔ _
  exact (forIn_set_eq_some (fun (r : Fin k) (v : Vector Tq ℓ) => forIn (List.finRange ℓ) v fun (s : Fin ℓ) v =>
    (fun a => .yield (v.set s a)) <$> RejNTTPoly (ρ ++ IntegerToBytes s 1 ++ IntegerToBytes r 1)) ..).trans <|
    forall_congr' fun r => forIn_set_eq_some (fun s _ => RejNTTPoly (ρ ++ IntegerToBytes s 1 ++ IntegerToBytes r 1)) ..

/-! ## SampleInBall -/

omit P in
/-- The loop at step 8 ends with the first byte from `j` on that is at most `i`. -/
theorem SampleInBall.while_eq_some (i : Nat) (ρ : Bytes) (t : Nat) (ctx j) :
    SampleInBall.while i ⟨⟨ρ⟩, t + 1⟩ #v[stream H ρ t] = some (ctx, j) ↔ ∃ u, t ≤ u ∧ ctx = ⟨⟨ρ⟩, u + 1⟩ ∧
      j = #v[stream H ρ u] ∧ (stream H ρ u).toNat ≤ i ∧ ∀ v, t ≤ v → v < u → i < (stream H ρ v).toNat := by
  have squeeze (t) : H.Squeeze ⟨⟨ρ⟩, t⟩ 1 = (⟨⟨ρ⟩, t + 1⟩, #v[stream H ρ t]) := by
    rw [H.Squeeze, Squeeze_eq]; rfl
  constructor
  · intro h
    refine SampleInBall.while.partial_correctness i (fun ctx' j' r => ∀ t, ctx' = ⟨⟨ρ⟩, t + 1⟩ → j' = #v[stream H ρ t] →
      ∃ u, t ≤ u ∧ r.1 = ⟨⟨ρ⟩, u + 1⟩ ∧ r.2 = #v[stream H ρ u] ∧ (stream H ρ u).toNat ≤ i ∧
        ∀ v, t ≤ v → v < u → i < (stream H ρ v).toNat) ?_ _ _ _ h t rfl rfl
    rintro next ih _ _ r h t rfl rfl
    split at h
    next hj =>
      obtain ⟨u, h₁, h₂, h₃, h₄, h₅⟩ := ih _ _ _ (squeeze _ ▸ h) (t + 1) rfl rfl
      exact ⟨u, by omega, h₂, h₃, h₄, fun v _ _ => if e : v = t then e ▸ hj else h₅ v (by omega) ‹_›⟩
    next hj => exact Option.some.inj h ▸ ⟨t, Nat.le_refl _, rfl, rfl, Nat.le_of_not_lt hj, by omega⟩
  · rintro ⟨u, h, rfl, rfl, h₁, h₂⟩
    obtain ⟨n, rfl⟩ := Nat.exists_eq_add_of_le h
    induction n generalizing t with
    | zero => rw [SampleInBall.while]; exact if_no (Nat.not_lt.2 h₁) ..
    | succ n ih =>
      rw [SampleInBall.while]
      refine (if_yes (h₂ t (by omega) (by omega)) ..).trans ?_
      rw [squeeze, show t + (n + 1) = t + 1 + n by omega] at *
      exact ih (t + 1) (by omega) h₁ fun v _ _ => h₂ v (by omega) ‹_›

omit P in
/-- 2.3 and 7.3: `B_τ`. -/
def Ball (τ : Nat) (c : R) : Prop := Within (-1) 1 c ∧ c.countP (· ≠ 0) = τ

omit P F in
private theorem Ball.swap {n c} (h : Ball n c) {i j : Nat} (hi : i < 256) (hj : j < 256) (_ : j ≤ i) (zero : c[i] = 0)
    (b : Bool) : Ball (n + 1) ((c.set i c[j]).set j ((-1) ^ b.toNat)) := by
  have one : (-1 : Int) ^ b.toNat = 1 ∨ (-1 : Int) ^ b.toNat = -1 := by cases b <;> simp
  refine ⟨fun x => ?_, ?_⟩
  · have := h.1 x; have := h.1 ⟨j, hj⟩
    simp only [Fin.getElem_fin, Vector.getElem_set] at *; grind
  · have := h.2
    have : c[j] ≠ 0 → 0 < n := fun _ => this ▸ Vector.countP_pos_iff.2 ⟨_, c.getElem_mem hj, by simpa⟩
    rw [Vector.countP_set, Vector.countP_set, Vector.getElem_set]; grind

theorem SampleInBall_mem {ρ c} (h : SampleInBall ρ = some c) : Ball τ c := by
  have range := P.range
  have small {i ctx j r} (h : SampleInBall.while i ctx j = some r) : r.2[0].toNat ≤ i := by
    refine SampleInBall.while.partial_correctness i (fun _ _ r => r.2[0].toNat ≤ i) ?_ _ _ _ h
    rintro next ih _ _ r h
    split at h
    · exact ih _ _ _ h
    · exact Option.some.inj h ▸ Nat.le_of_not_lt ‹_›
  simp only [SampleInBall, bind_pure_comp, Option.map_eq_map, Option.map_eq_some_iff] at h
  obtain ⟨s, h, rfl⟩ := h
  have := forIn_invariant (fun n (s : R × _) => Ball n s.1 ∧ ∀ i : Fin 256, 256 - τ + n ≤ i → s.1[i] = 0) h
    ⟨⟨by simp [Within], by simp [Vector.mem_iff_getElem]⟩, by simp⟩ fun n hn ⟨c, _⟩ r ⟨hc, zero⟩ e => by
      obtain ⟨a, ha, rfl⟩ := Option.map_eq_some_iff.1 e
      have hi : ((between (256 - τ) 255)[n]).val = 256 - τ + n := by simp [between]
      have hj := small ha
      refine ⟨_, rfl, hc.swap _ _ (by omega) (zero ⟨_, Nat.lt_succ_of_le (between _ _)[n].2.2⟩ (Nat.le_of_eq hi.symm)) _, fun i _ => ?_⟩
      simp only [Fin.getElem_fin]
      rw [Vector.getElem_set_ne _ _ (by omega), Vector.getElem_set_ne _ _ (by omega)]
      exact zero i (by omega)
  simpa [between, show 256 - (256 - τ) = τ by omega] using this.1

/-! ## The rejection sampling loop of Algorithm 7 -/

open ML_DSA.Sign_internal in
/-- The loop ends with the result of the first attempt that passes the checks. -/
theorem Sign_while_eq_some (ŝ₁ ŝ₂ th₀ Â μ ρ'') (κ : Nat) (a : Accepted) :
    ML_DSA.Sign_internal.while ŝ₁ ŝ₂ th₀ Â μ ρ'' κ none = some a ↔ ∃ n,
      attempt ŝ₁ ŝ₂ th₀ Â μ ρ'' (κ + n * ℓ) = some (some a) ∧
      ∀ i < n, attempt ŝ₁ ŝ₂ th₀ Â μ ρ'' (κ + i * ℓ) = some none := by
  constructor
  · intro h
    refine ML_DSA.Sign_internal.while.partial_correctness ŝ₁ ŝ₂ th₀ Â μ ρ'' (fun κ zh r => (∀ b, zh = some b → r = b) ∧
      (zh = none → ∃ n, attempt ŝ₁ ŝ₂ th₀ Â μ ρ'' (κ + n * ℓ) = some (some r) ∧
        ∀ i < n, attempt ŝ₁ ŝ₂ th₀ Â μ ρ'' (κ + i * ℓ) = some none)) ?_ _ _ _ h |>.2 rfl
    rintro next ih κ (_ | b) r h
    · obtain ⟨zh, e, h⟩ := Option.bind_eq_some_iff.1 h
      refine ⟨nofun, fun _ => ?_⟩
      cases zh with
      | some b => exact ⟨0, by simpa [(ih _ _ _ h).1 b rfl] using e, nofun⟩
      | none =>
        obtain ⟨n, h₁, h₂⟩ := (ih _ _ _ h).2 rfl
        refine ⟨n + 1, by rwa [Nat.succ_mul, Nat.add_comm _ ℓ, ← Nat.add_assoc], fun i hi => ?_⟩
        cases i with
        | zero => simpa using e
        | succ i => rw [Nat.succ_mul, Nat.add_comm _ ℓ, ← Nat.add_assoc]; exact h₂ i (by omega)
    · exact ⟨fun _ e => Option.some.inj (h.symm.trans e), nofun⟩
  · rintro ⟨n, h₁, h₂⟩
    induction n generalizing κ with
    | zero => 
      rw [ML_DSA.Sign_internal.while, show attempt _ _ _ _ _ _ κ = _ by simpa using h₁]
      exact ML_DSA.Sign_internal.while.eq_def ..
    | succ n ih =>
      rw [ML_DSA.Sign_internal.while, show attempt _ _ _ _ _ _ κ = _ by simpa using h₂ 0 (by omega)]
      refine ih (κ + ℓ) (by rwa [Nat.add_assoc, Nat.add_comm ℓ, ← Nat.succ_mul]) fun i hi => ?_
      rw [Nat.add_assoc, Nat.add_comm ℓ, ← Nat.succ_mul]; exact h₂ _ (by omega)

end Standards.Fips204
