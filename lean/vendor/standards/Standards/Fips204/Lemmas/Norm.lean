import Standards.Fips204
import Standards.Basic.Lemmas

/-! `mod±` and the infinity norm of FIPS 204, without Mathlib. -/
namespace Standards.Fips204

/-- `m mod± α` is the only number with the properties in `modPM_spec`. -/
theorem modPM_unique {m r : Int} {α : Nat} [NeZero α] (h : -α < 2 * r ∧ 2 * r ≤ α) (hd : (α : Int) ∣ m - r) :
    m mod± α = r := by
  obtain ⟨h₁, h₂, h₃⟩ := modPM_spec m α
  have := Int.dvd_sub hd h₃
  have := Int.eq_zero_of_dvd_of_natAbs_lt_natAbs this (by omega)
  omega

/-- No number congruent to `m` is smaller in size than `m mod± α`. -/
theorem natAbs_modPM_le {m r : Int} {α : Nat} [NeZero α] (hd : (α : Int) ∣ m - r) : (m mod± α).natAbs ≤ r.natAbs := by
  obtain ⟨h₁, h₂, h₃⟩ := modPM_spec m α
  refine Nat.le_of_not_lt fun h => ?_
  have := Int.eq_zero_of_dvd_of_natAbs_lt_natAbs (Int.dvd_sub hd h₃) (by omega)
  omega

theorem norm_int (w : Int) : ‖w‖∞ = w.natAbs := rfl
theorem norm_Z (w : Z q) : ‖w‖∞ = (w.val mod± q).natAbs := rfl

/-- The norm of a vector is the least upper bound of the norms of its entries. -/
theorem norm_le_iff {S : Type} {m : Nat} [InfinityNorm S] (w : Vector S m) (b : Nat) :
    ‖w‖∞ ≤ b ↔ ∀ i : Fin m, ‖w[i]‖∞ ≤ b := by
  refine ⟨fun h i => Nat.le_trans (le_norm w i) h, fun h => ?_⟩
  have (l : List Nat) (a : Nat) (ha : a ≤ b) (hl : ∀ x ∈ l, x ≤ b) : l.foldl max a ≤ b := by
    induction l generalizing a <;> grind
  refine Nat.le_trans (Nat.le_of_eq (Vector.foldl_toList _).symm) (this _ 0 (Nat.zero_le _) fun x hx => ?_)
  simp only [Vector.toList_map, List.mem_map, Vector.mem_toList_iff, Vector.mem_iff_getElem] at hx
  obtain ⟨_, ⟨i, hi, rfl⟩, rfl⟩ := hx
  exact h ⟨i, hi⟩

theorem norm_lt_iff {S : Type} {m : Nat} [InfinityNorm S] (w : Vector S m) {b : Nat} (pos : 0 < b) :
    ‖w‖∞ < b ↔ ∀ i : Fin m, ‖w[i]‖∞ < b := by
  obtain ⟨b, rfl⟩ : ∃ c, b = c + 1 := ⟨b - 1, by omega⟩
  simp only [Nat.lt_succ_iff, norm_le_iff]

/-- The cast to `ℤ_q` does not increase the norm. -/
theorem norm_mod_le (w : Int) : ‖w mod q‖∞ ≤ ‖w‖∞ :=
  natAbs_modPM_le (by simp only [val_mod, q]; omega)

end Standards.Fips204
