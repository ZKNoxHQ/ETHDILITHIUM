import Standards.Basic.Lemmas

/-! Strings of bytes as bits, the least significant first. -/
namespace Standards
variable {n : Nat}

theorem bitsLsb_inj {x y : BitVec n} (h : bitsLsb x = bitsLsb y) : x = y := by
  ext i hi; simpa using congrArg (·[i]) h

@[simp] theorem bitsOfBytesLsb_nil : bitsOfBytesLsb [] = [] := rfl
theorem bitsOfBytesLsb_cons (b : Byte) (X : Bytes) :
    bitsOfBytesLsb (b :: X) = (bitsLsb b).toList ++ bitsOfBytesLsb X := rfl

@[simp] theorem bitsOfBytesLsb_append (X Y : Bytes) :
    bitsOfBytesLsb (X ++ Y) = bitsOfBytesLsb X ++ bitsOfBytesLsb Y := List.flatMap_append

theorem bitsOfBytesLsb_drop (X : Bytes) (k : Nat) : bitsOfBytesLsb (X.drop k) = (bitsOfBytesLsb X).drop (8 * k) := by
  by_cases h : k ≤ X.length
  · conv => rhs; rw [← List.take_append_drop k X, bitsOfBytesLsb_append]
    rw [List.drop_left' (by simp; omega)]
  · rw [List.drop_eq_nil_of_le (by omega), List.drop_eq_nil_of_le (by simp; omega)]; rfl

theorem bitsOfBytesLsb_take (X : Bytes) (k : Nat) : bitsOfBytesLsb (X.take k) = (bitsOfBytesLsb X).take (8 * k) := by
  by_cases h : k ≤ X.length
  · conv => rhs; rw [← List.take_append_drop k X, bitsOfBytesLsb_append]
    rw [List.take_left' (by simp; omega)]
  · rw [List.take_of_length_le (by omega), List.take_of_length_le (by simp; omega)]

theorem getElem_bitsOfBytesLsb (X : Bytes) (k : Nat) (h) :
    (bitsOfBytesLsb X)[k]'h = (X[k / 8]'(by simp at h; omega))[k % 8] := by
  induction X generalizing k with
  | nil => simp at h
  | cons b X ih =>
    simp only [bitsOfBytesLsb_cons, List.getElem_append, Vector.length_toList]
    split
    · simp [show k / 8 = 0 by omega, show k % 8 = k by omega]
    · rw [ih]; simp [show k / 8 = (k - 8) / 8 + 1 by omega, show (k - 8) % 8 = k % 8 by omega]

theorem bitsOfBytesLsb_inj {X Y : Bytes} (h : bitsOfBytesLsb X = bitsOfBytesLsb Y) : X = Y := by
  induction X generalizing Y with
  | nil => cases Y with
    | nil => rfl
    | cons => simpa using congrArg List.length h
  | cons a X ih => cases Y with
    | nil => simpa using congrArg List.length h
    | cons b Y =>
      obtain ⟨h1, h2⟩ := List.append_inj (bitsOfBytesLsb_cons .. ▸ bitsOfBytesLsb_cons .. ▸ h) (by simp)
      rw [bitsLsb_inj (Vector.toList_inj.1 h1), ih h2]

end Standards
