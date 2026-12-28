import Standards.Fips204
import Standards.Pseudocode.Lemmas

/-! Type casts and Algorithms 9 to 15 of FIPS 204 in closed form, without Mathlib. -/
namespace Standards.Fips204

/-! ## Type casts -/

section
variable {S : Type} {n : Nat}

@[simp] theorem getElem_split_fst (a b : Nat) (y : Vector S n) (h) (i : Nat) (hi : i < a) :
    (split a b y h).1[i] = y[i] := by simp [split]

@[simp] theorem getElem_split_snd (a b : Nat) (y : Vector S n) (h) (i : Nat) (hi : i < b) :
    (split a b y h).2[i] = y[a + i] := by simp [split]

/-- Splitting undoes concatenation. -/
theorem split_append {a b : Nat} (x : Vector S a) (y : Vector S b) (h : a + b = n) (h') :
    split a b ((x ++ y).cast h) h' = (x, y) := by
  refine Prod.ext ?_ ?_ <;> ext1 <;> simp [*]

theorem split_append' {a b : Nat} (x : Vector S a) (y : Vector S b) (h) : split a b (x ++ y) h = (x, y) :=
  split_append x y rfl h

/-- Concatenation undoes splitting. -/
theorem append_split (a b : Nat) (y : Vector S n) (h) :
    (split a b y h).1 ++ (split a b y h).2 = y.cast h := by
  ext1 i hi; simp only [Vector.getElem_append]; split <;> simp
  congr 1; omega

@[simp] theorem getElem_parts (m r : Nat) (y : Vector S (m * r)) (i j : Nat) (hi : i < m) (hj : j < r) :
    (parts m r y)[i][j] = y[i * r + j]'(parts_lt ⟨i, hi⟩ ⟨j, hj⟩) := by simp [parts]

theorem parts_flatten {m r : Nat} (x : Vector (Vector S r) m) : parts m r x.flatten = x := by
  ext1 i hi; ext1 j hj
  simp [Vector.getElem_flatten, Nat.mul_comm i r, Nat.mul_add_div (show 0 < r by omega), Nat.div_eq_of_lt hj,
    Nat.mod_eq_of_lt hj]

theorem flatten_parts (m r : Nat) (y : Vector S (m * r)) : (parts m r y).flatten = y := by
  ext1 t ht; simp [Vector.getElem_flatten, Nat.div_add_mod']
end

/-! ## Integers, bits and bytes -/

/-- Algorithm 9 gives the binary digits of `x`. -/
@[simp] theorem getElem_IntegerToBits (x α i : Nat) (hi : i < α) : (IntegerToBits x α)[i] = x.testBit i := by
  simp only [IntegerToBits, List.forIn_pure_yield_eq_foldl, bind_pure_comp, map_pure, Id.run_pure]
  refine (foldl_finRange (fun t (s : Vector Bool α × Nat) => (∀ i (hi : i < α), i < t → s.1[i] = x.testBit i) ∧
    s.2 = x / 2 ^ t) (by simp) fun t s ⟨h₁, h₂⟩ => ⟨fun i hi _ => ?_, ?_⟩).1 i hi hi
  · rw [Vector.getElem_set]
    split
    next e => rw [h₂, ← e, Nat.testBit_eq_decide_div_mod_eq]
    next => exact h₁ i hi (by omega)
  · rw [h₂, Nat.div_div_eq_div_mul, Nat.pow_succ]

theorem BitsToInteger_eq {α : Nat} (y : Vector Bool α) : BitsToInteger y = natOfBitsLsb y := by
  simp only [BitsToInteger, List.forIn_pure_yield_eq_foldl, pure_bind, Id.run_pure]
  refine (foldl_between (fun i x => x = natOfBitsLsb (y.toList.drop (α + 1 - i))) _ (by omega)
    (by rw [List.drop_of_length_le (by simp)]; rfl) fun i h x e => ?_).trans (by simp)
  rw [List.drop_eq_getElem_cons (by simp; omega), e, show α + 1 - (i + 1) + 1 = α + 1 - i by omega]
  simp [natOfBitsLsb, Nat.add_comm]

theorem testBit_BitsToInteger {α : Nat} (y : Vector Bool α) (i : Nat) :
    (BitsToInteger y).testBit i = if h : i < α then y[i] else false := by
  rw [BitsToInteger_eq, testBit_natOfBitsLsb]; split <;> simp [*]

theorem BitsToInteger_lt {α : Nat} (y : Vector Bool α) : BitsToInteger y < 2 ^ α :=
  Nat.lt_pow_two_of_testBit _ fun i hi => by rw [testBit_BitsToInteger, dif_no (by omega)]

/-- Algorithm 9 represents `x mod 2^α`. -/
theorem BitsToInteger_IntegerToBits (x α : Nat) : BitsToInteger (IntegerToBits x α) = x % 2 ^ α :=
  Nat.eq_of_testBit_eq fun i => by rw [testBit_BitsToInteger]; split <;> simp [*]

theorem IntegerToBits_BitsToInteger {α : Nat} (y : Vector Bool α) : IntegerToBits (BitsToInteger y) α = y := by
  ext1 i hi; simp [testBit_BitsToInteger, hi]

/-- Algorithm 11 gives the digits of `x` in base 256. -/
theorem toNat_IntegerToBytes (x α i : Nat) (hi : i < α) : (IntegerToBytes x α)[i].toNat = x / 256 ^ i % 256 := by
  simp only [IntegerToBytes, List.forIn_pure_yield_eq_foldl, bind_pure_comp, map_pure, Id.run_pure]
  refine (foldl_finRange (fun t (s : 𝔹 α × Nat) => (∀ i (hi : i < α), i < t → s.1[i].toNat = x / 256 ^ i % 256) ∧
    s.2 = x / 256 ^ t) (by simp) fun t s ⟨h₁, h₂⟩ => ⟨fun i hi _ => ?_, ?_⟩).1 i hi hi
  · rw [Vector.getElem_set]
    split
    next e => rw [← e, ← h₂, BitVec.toNat_ofFin, val_mod]; omega
    next => exact h₁ i hi (by omega)
  · rw [h₂, Nat.div_div_eq_div_mul, Nat.pow_succ]

/-- Algorithm 11 represents `x mod 256^α`. -/
theorem IntegerToBytes_eq (x α : Nat) : IntegerToBytes x α = bytesLE (.ofNat (8 * α) x) := by
  ext i hi j hj
  rw [← BitVec.getLsbD_eq_getElem, BitVec.getLsbD, toNat_IntegerToBytes, show 256 = 2 ^ 8 from rfl, ← Nat.pow_mul,
    Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  simp [bytesLE, hj, ← BitVec.getLsbD_eq_getElem, BitVec.getLsbD_ofNat, show j + 8 * i < 8 * α by omega, Nat.add_comm]

private theorem add_bit : ∀ (x : Byte) (e : Fin 8) (c : Bool), (∀ j : Fin 8, e ≤ j → x[j] = false) →
    ∀ j : Fin 8, (x + (c.toNat * 2 ^ e.val : Nat))[j] = if j = e then c else x[j] := by decide +kernel

private theorem half : ∀ (x : Byte) (j : Fin 8),
    decide (x >>> j.val % 2 = 1) = x[j] ∧ x >>> j.val / 2 = x >>> (j.val + 1) := by decide +kernel

/-- Bit `j` of byte `i` is bit `8i + j` of the string, and the last byte is filled with zeros. -/
theorem getElem_BitsToBytes {α : Nat} (y : Vector Bool α) (i j : Nat) (hi : i < ceilDiv α 8) (hj : j < 8) :
    (BitsToBytes y)[i][j] = if h : 8 * i + j < α then y[8 * i + j] else false := by
  simp only [BitsToBytes, List.forIn_pure_yield_eq_foldl, pure_bind, Id.run_pure]
  refine foldl_finRange (fun t (z : 𝔹 (ceilDiv α 8)) => ∀ i j (hi : i < ceilDiv α 8) (hj : j < 8),
    z[i][j] = if h : 8 * i + j < t ∧ 8 * i + j < α then y[8 * i + j] else false) (by simp)
    (fun t z ih i j hi hj => ?_) i j hi hj |>.trans (by simp)
  rw [Vector.getElem_set]
  split
  next e =>
    subst e
    refine (add_bit _ ⟨t % 8, by omega⟩ _ (fun j (h : t.val % 8 ≤ j.val) =>
      (ih _ j _ j.isLt).trans (by simp; omega)) ⟨j, hj⟩).trans ?_
    simp only [Fin.mk.injEq, Fin.getElem_fin, ih]
    grind
  next e => rw [ih]; grind

theorem getElem_bytesOfBitsLsb {ℓ} (b : Vector Bool (8 * ℓ)) (i j : Nat) (hi : i < ℓ) (hj : j < 8) :
    (bytesOfBitsLsb b)[i][j] = b[8 * i + j] := by
  simp [bytesOfBitsLsb, ← BitVec.getLsbD_eq_getElem, BitVec.getLsbD_ofNat, testBit_natOfBitsLsb, hj]

/-- On whole bytes, Algorithm 12 is the conversion that 3.7 uses. -/
theorem BitsToBytes_eq {ℓ : Nat} (y : Vector Bool (8 * ℓ)) :
    BitsToBytes y = (bytesOfBitsLsb y).cast (by unfold ceilDiv; omega) := by
  ext i hi j hj
  have : i < ℓ := by unfold ceilDiv at hi; omega
  rw [getElem_BitsToBytes, dif_yes (by omega), Vector.getElem_cast, getElem_bytesOfBitsLsb]

@[simp] theorem getElem_BytesToBits (z : Bytes) (t : Nat) (h : t < 8 * z.length) :
    (BytesToBits z)[t] = z[t / 8][t % 8] := by
  simp only [BytesToBits, List.forIn_pure_yield_eq_foldl, bind_pure_comp, map_pure, Id.run_pure]
  refine (foldl_finRange (fun i (s : Vector Bool (8 * z.length) × 𝔹 z.length) =>
    (∀ t (h : t < 8 * z.length), t < 8 * i → s.1[t] = z[t / 8][t % 8]) ∧
      ∀ i' (h : i' < z.length), i ≤ i' → s.2[i'] = z[i']) (by simp) fun i s ih => ?_).1 t h h
  have := foldl_finRange (n := 8) (fun j (s : Vector Bool (8 * z.length) × 𝔹 z.length) =>
    (∀ t (h : t < 8 * z.length), t < 8 * i + j → s.1[t] = z[t / 8][t % 8]) ∧ s.2[i] = z[i] >>> j ∧
      ∀ i' (h : i' < z.length), i + 1 ≤ i' → s.2[i'] = z[i']) (s := s)
    (f := fun s j => (s.1.set (8 * i + j) (s.2[i] % 2 = 1), s.2.set i (s.2[i] / 2)))
    ⟨ih.1, ih.2 i i.isLt (Nat.le_refl _), fun i' h _ => ih.2 i' h (by omega)⟩ fun j s ⟨h₁, h₂, h₃⟩ => by
      refine ⟨fun t h ht => ?_, ?_, fun i' h _ => ?_⟩
      · rw [Vector.getElem_set]
        split
        next e =>
          subst e; rw [h₂, (half _ j).1]; simp [Nat.mul_add_div, Nat.div_eq_of_lt j.isLt, Nat.mod_eq_of_lt j.isLt]
        next => exact h₁ t h (by omega)
      · simp only [Fin.getElem_fin, Vector.getElem_set_self] at h₂ ⊢; rw [h₂, (half _ j).2]
      · rw [Vector.getElem_set_ne _ _ (by omega), h₃ i' h (by omega)]
  exact ⟨this.1, this.2.2⟩

theorem getElem_bitsOfBytesLsb (z : Bytes) (t : Nat) (h) :
    (bitsOfBytesLsb z)[t] = (z[t / 8]'(by simp at h; omega))[t % 8] := by
  induction z generalizing t with
  | nil => simp [bitsOfBytesLsb] at h
  | cons b z ih =>
    have e : bitsOfBytesLsb (b :: z) = (bitsLsb b).toList ++ bitsOfBytesLsb z := rfl
    simp only [e, List.getElem_append, Vector.length_toList]
    split
    next h => simp [bitsLsb, Nat.div_eq_of_lt h, Nat.mod_eq_of_lt h]
    next h =>
      obtain ⟨t, rfl⟩ : ∃ u, t = u + 8 := ⟨t - 8, by omega⟩
      simp [ih]

/-- Algorithm 13 is the conversion that 3.7 uses. -/
theorem BytesToBits_eq (z : Bytes) : (BytesToBits z).toList = bitsOfBytesLsb z :=
  List.ext_getElem (by simp) fun t _ _ => by simp [getElem_bitsOfBytesLsb]

theorem BitsToBytes_BytesToBits (z : Bytes) : (BitsToBytes (BytesToBits z)).toList = z := by
  refine List.ext_getElem (by rw [Vector.length_toList, ceilDiv]; omega) fun i _ hi =>
    BitVec.eq_of_getElem_eq fun j hj => ?_
  simp [getElem_BitsToBytes, show 8 * i + j < 8 * z.length by omega, Nat.mul_add_div, Nat.div_eq_of_lt hj,
    Nat.mod_eq_of_lt hj]

/-- Algorithm 13 undoes Algorithm 12, up to the zeros that fill the last byte. -/
theorem BytesToBits_BitsToBytes {α : Nat} (y : Vector Bool α) :
    (BytesToBits (BitsToBytes y)).toList = y.toList ++ (zeros (8 * ceilDiv α 8 - α)).toList := by
  have := le_ceilDiv_mul α 8
  refine List.ext_getElem (by simp; omega) fun t _ _ => ?_
  simp [getElem_BitsToBytes, Nat.div_add_mod, List.getElem_append]

theorem BytesToBits_inj {z z' : Bytes} (h : (BytesToBits z).toList = (BytesToBits z').toList) : z = z' := by
  have e : z.length = z'.length := by have := congrArg List.length h; simp at this; omega
  refine List.ext_getElem e fun i hi _ => BitVec.eq_of_getElem_eq fun j hj => ?_
  have := List.getElem_of_eq h (i := 8 * i + j) (by simp; omega)
  simpa [Nat.mul_add_div, Nat.div_eq_of_lt hj, Nat.mod_eq_of_lt hj] using this

/-! ## Coefficients -/

/-- Algorithm 14 takes the number that the bytes represent, modulo `2^23`, if it is below `q`. -/
theorem CoeffFromThreeBytes_eq_some (b₀ b₁ b₂ : Byte) (z : Z q) :
    CoeffFromThreeBytes b₀ b₁ b₂ = some z ↔ natOfBytesLE [b₀, b₁, b₂] % 2 ^ 23 = z := by
  have := And.intro (And.intro b₀.isLt b₁.isLt) (And.intro b₂.isLt z.isLt)
  simp only [CoeffFromThreeBytes, natOfBytesLE, List.foldr]
  split <;> split <;> simp [Fin.ext_iff] <;> omega

/-- Each element of `ℤ_q` comes from exactly two triples, which differ in the top bit. -/
theorem CoeffFromThreeBytes_preimage (b₀ b₁ b₂ : Byte) (z : Z q) : CoeffFromThreeBytes b₀ b₁ b₂ = some z ↔
    b₀ = .ofNat 8 z ∧ b₁ = .ofNat 8 (z / 2 ^ 8) ∧ (b₂ = .ofNat 8 (z / 2 ^ 16) ∨ b₂ = .ofNat 8 (z / 2 ^ 16 + 128)) := by
  have := And.intro (And.intro b₀.isLt b₁.isLt) (And.intro b₂.isLt z.isLt)
  simp only [CoeffFromThreeBytes_eq_some, natOfBytesLE, List.foldr, ← BitVec.toNat_inj, BitVec.toNat_ofNat, q] at *
  omega

/-- Each element of `[-η, η]` comes from three half bytes if `η = 2`, and from one if `η = 4`. -/
theorem CoeffFromHalfByte_count [P : ParameterSet] (x : Range (-η) η) :
    (List.finRange 16).countP (CoeffFromHalfByte · = some x) = if η = 2 then 3 else 1 := by
  have e (b) : CoeffFromHalfByte b = some x ↔
      η = 2 ∧ b < 15 ∧ 2 - b.val % 5 = x.val ∨ η = 4 ∧ b < 9 ∧ 4 - b.val = x.val := by
    unfold CoeffFromHalfByte; split <;> (try split) <;> simp [Subtype.ext_iff] <;> grind
  obtain ⟨x, hx⟩ := x
  simp only [e]
  rcases P.range.2.2.2.2.1 with h | h <;> simp only [h] at hx ⊢
  · obtain rfl | rfl | rfl | rfl | rfl : x = -2 ∨ x = -1 ∨ x = 0 ∨ x = 1 ∨ x = 2 := by omega
    all_goals decide
  · obtain rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl :
      x = -4 ∨ x = -3 ∨ x = -2 ∨ x = -1 ∨ x = 0 ∨ x = 1 ∨ x = 2 ∨ x = 3 ∨ x = 4 := by omega
    all_goals decide

end Standards.Fips204
