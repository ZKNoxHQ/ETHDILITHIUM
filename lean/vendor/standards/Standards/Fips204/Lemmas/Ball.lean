import Standards.Fips204.Lemmas.Sampling

/-! Algorithm 29 in closed form, without Mathlib. -/
namespace Standards.Fips204
variable [P : ParameterSet]

/-- What the byte `j` does to `c` and `i`: it is dropped if `j > i` or if all turns are over. -/
def place (h : Bits) (s : R × Nat) (j : Byte) : R × Nat :=
  if hi : s.2 < 256 ∧ j.toNat ≤ s.2 then
    ((s.1.set s.2 s.1[j.toNat]).set j.toNat ((-1) ^ (h.getD (s.2 + τ - 256) false).toNat), s.2 + 1)
  else s

variable [F : Fips202.Functions]

/-- The loop ends if and only if some number of bytes after the first eight place all `τ` signs. -/
theorem SampleInBall_eq_some (ρ : 𝔹 (lam / 4)) (c : R) : SampleInBall ρ = some c ↔
    ∃ n, ((List.range n).map fun t => stream H ρ (8 + t)).foldl (place (BytesToBits (H ρ 8)).toList) (0, 256 - τ) =
      (c, 256) := by
  have := P.range
  have one (p) : H.Squeeze ⟨⟨ρ⟩, p⟩ 1 = (⟨⟨ρ⟩, p + 1⟩, #v[stream H ρ p]) := by
    rw [H.Squeeze, Squeeze_eq]; rfl
  have next (i p r) : SampleInBall.while i ⟨⟨ρ⟩, p + 1⟩ #v[stream H ρ p] = some r ↔ ∃ n,
      r = (⟨⟨ρ⟩, p + n + 1⟩, #v[stream H ρ (p + n)]) ∧ (stream H ρ (p + n)).toNat ≤ i ∧
        ∀ u < n, i < (stream H ρ (p + u)).toNat := by
    rw [SampleInBall.while_eq_some]
    refine ⟨fun ⟨u, h, h₁, h₂, h₃, h₄⟩ => ?_, fun ⟨n, e, h₁, h₂⟩ => ⟨p + n, by omega, e ▸ rfl, e ▸ rfl, h₁, fun v h _ => ?_⟩⟩
    · obtain ⟨n, rfl⟩ := Nat.exists_eq_add_of_le h
      exact ⟨n, Prod.ext h₁ h₂, h₃, fun u _ => h₄ _ (by omega) (by omega)⟩
    · obtain ⟨n, rfl⟩ := Nat.exists_eq_add_of_le h
      exact h₂ n (by omega)
  have skip (h) (d : R) (i n) (s : Nat → Byte) (hs : ∀ u < n, 256 ≤ i ∨ i < (s u).toNat) :
      ((List.range n).map s).foldl (place h) (d, i) = (d, i) := by
    induction n with
    | zero => rfl
    | succ n ih =>
      rw [List.range_succ, List.map_append, List.foldl_append, ih fun u hu => hs u (by omega)]
      exact dif_no (by have := hs n (by omega); omega) ..
  have least (Q : Nat → Prop) (n) : (∀ u < n, Q u) ∨ ∃ m < n, ¬ Q m ∧ ∀ u < m, Q u := by
    induction n <;> grind
  have turns (h : Vector Bool 64) (L : List {i // 256 - τ ≤ i ∧ i ≤ 255}) (i m) (hL : L.map (·.val) = .range' i m)
      (hi : i + m = 256) (d : R) (p) : (do
        let s ← forIn L (d, (⟨⟨ρ⟩, p⟩ : Squeezing H)) fun x s => do
          let y ← SampleInBall.while x.val (H.Squeeze s.2 1).1 (H.Squeeze s.2 1).2
          pure (.yield ((s.1.set x.val s.1[y.2[0].toNat]).set y.2[0].toNat ((-1) ^ h[x.val + τ - 256].toNat), y.1))
        pure s.1) = some c ↔
      ∃ n, ((List.range n).map fun t => stream H ρ (p + t)).foldl (place h.toList) (d, i) = (c, 256) := by
    induction L generalizing i m d p with
    | nil =>
      obtain rfl : m = 0 := by simpa using congrArg List.length hL.symm
      obtain rfl : i = 256 := hi
      have z (n s) := skip h.toList d 256 n s fun _ _ => .inl (Nat.le_refl _)
      simp [z]
    | cons a L ih =>
      obtain _ | m := m
      · simp at hL
      obtain ⟨⟨i, ha⟩, rfl, hL⟩ := a, List.cons.inj hL
      have split (n k) (h1 : (stream H ρ (p + n)).toNat ≤ i) (h2 : ∀ u < n, i < (stream H ρ (p + u)).toNat) :
          ((List.range (n + 1 + k)).map fun t => stream H ρ (p + t)).foldl (place h.toList) (d, i) =
          ((List.range k).map fun t => stream H ρ (p + n + 1 + t)).foldl (place h.toList)
            ((d.set i d[(stream H ρ (p + n)).toNat]).set (stream H ρ (p + n)).toNat ((-1) ^ h[i + τ - 256].toNat),
              i + 1) := by
        rw [List.range_add, List.range_succ, List.map_append, List.map_append, List.foldl_append, List.foldl_append,
          skip _ _ _ _ _ fun u hu => .inr (h2 u hu), List.map_map]
        simp [place, show i < 256 by omega, h1, show i + τ - 256 < 64 by omega, Function.comp_def, Nat.add_assoc]
      simp only [List.forIn_cons, bind_assoc, pure_bind, one]
      rw [Option.bind_eq_bind, Option.bind_eq_some_iff]
      constructor
      · rintro ⟨_, hy, e⟩
        obtain ⟨n, rfl, h1, h2⟩ := (next ..).1 hy
        obtain ⟨k, e⟩ := (ih _ _ hL (by omega) ..).1 e
        exact ⟨_, (split n k h1 h2).trans e⟩
      · rintro ⟨n, e⟩
        obtain h1 | ⟨k, hk, h1, h2⟩ := least (fun u => i < (stream H ρ (p + u)).toNat) n
        · rw [skip _ _ _ _ _ fun u hu => .inr (h1 u hu)] at e; cases e; omega
        · obtain ⟨n, rfl⟩ := Nat.exists_eq_add_of_le (Nat.succ_le_of_lt hk)
          exact ⟨_, (next ..).2 ⟨k, rfl, Nat.not_lt.1 h1, h2⟩,
            (ih _ _ hL (by omega) ..).2 ⟨n, (split k n (Nat.not_lt.1 h1) h2).symm.trans e⟩⟩
  have eight : (H.Squeeze ⟨⟨ρ⟩, 0⟩ 8).2 = H ρ 8 := by rw [H.Squeeze, Squeeze_eq]; ext1; simp [Extendable.getElem]
  have := turns ((BytesToBits (H.Squeeze ⟨⟨ρ⟩, 0⟩ 8).2).cast (by simp)) (between (256 - τ) 255) (256 - τ) τ
    (List.ext_getElem (by simp [between]; omega) (by simp [between])) (by omega) 0 8
  rw [Vector.toList_cast, congrArg (fun s : 𝔹 8 => (BytesToBits s).toList) eight] at this
  exact this

end Standards.Fips204
