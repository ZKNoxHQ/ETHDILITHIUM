import Standards.Basic

/-! Lemmas on `Standards.Basic`, without Mathlib. -/
namespace Standards
variable {α : Type} {n : Nat}

@[scoped simp] theorem bit_zero : (0 : Bool) = false := rfl
@[scoped simp] theorem bit_one : (1 : Bool) = true := rfl

@[simp] theorem getElem_xor (X Y : Vector Bool n) (i : Nat) (h : i < n) :
    (X ^^^ Y)[i] = (X[i] ^^ Y[i]) := Vector.getElem_zipWith ..

@[simp] theorem val_mod (m : Int) (n : Nat) [NeZero n] : (m mod n).val = (m % n).toNat := rfl

@[simp] theorem toList_first (s : Nat) (X : List α) (h) : (first s X h).toList = X.take s := rfl

@[simp] theorem getElem_first (s : Nat) (X : List α) (h) (i : Nat) (hi : i < s) :
    (first s X h)[i] = X[i] := by simp [first]

@[simp] theorem toList_block (r : Nat) (X : List α) (i) :
    (block r X i).toList = (X.drop (r * i)).take r := rfl

/-! ## Numbers, bits and bytes -/

theorem testBit_natOfBitsLsb (X : Bits) (i : Nat) : (natOfBitsLsb X).testBit i = X[i]?.getD false := by
  induction X generalizing i with
  | nil => simp [natOfBitsLsb]
  | cons b X ih =>
    have e : natOfBitsLsb (b :: X) = b.toNat + 2 * natOfBitsLsb X := rfl
    cases i with
    | zero => cases b <;> simp [e, Nat.testBit_zero]
    | succ i => rw [e, Nat.testBit_succ, List.getElem?_cons_succ, ← ih]; congr 1; cases b <;> simp <;> omega

@[simp] theorem getElem_bitsLsb (x : BitVec n) (i : Nat) (h : i < n) : (bitsLsb x)[i] = x[i] := by
  simp [bitsLsb]

@[simp] theorem getElem_bitsMsb (x : BitVec n) (i : Nat) (h : i < n) : (bitsMsb x)[i] = x[n - 1 - i] := by
  simp [bitsMsb]

theorem bitsMsb_ofNat_natOfBitsMsb (X : Vector Bool n) : bitsMsb (.ofNat n (natOfBitsMsb X)) = X := by
  ext i hi
  rw [getElem_bitsMsb, ← BitVec.getLsbD_eq_getElem, BitVec.getLsbD_ofNat, natOfBitsMsb, testBit_natOfBitsLsb,
    List.getElem?_reverse (by simp; omega)]
  simp [show n - 1 - i < n by omega, show n - 1 - (n - 1 - i) = i by omega, hi]

theorem bitsMsb_inj {x y : BitVec n} (h : bitsMsb x = bitsMsb y) : x = y := by
  ext i hi
  have := congrArg (·[n - 1 - i]'(by omega)) h
  simpa [show n - 1 - (n - 1 - i) = i by omega] using this

theorem bitsMsb_append {m : Nat} (x : BitVec m) (y : BitVec n) : bitsMsb (x ++ y) = bitsMsb x ++ bitsMsb y := by
  ext i hi
  simp only [getElem_bitsMsb, Vector.getElem_append, BitVec.getElem_append]
  split <;> split <;> first | omega | (congr 1; omega)

@[simp] theorem bitsOfBytesMsb_nil : bitsOfBytesMsb [] = [] := rfl
theorem bitsOfBytesMsb_cons (b : Byte) (X : Bytes) :
    bitsOfBytesMsb (b :: X) = (bitsMsb b).toList ++ bitsOfBytesMsb X := rfl

@[simp] theorem bitsOfBytesMsb_append (X Y : Bytes) :
    bitsOfBytesMsb (X ++ Y) = bitsOfBytesMsb X ++ bitsOfBytesMsb Y := List.flatMap_append

theorem bitsOfBytesMsb_drop (X : Bytes) (k : Nat) : bitsOfBytesMsb (X.drop k) = (bitsOfBytesMsb X).drop (8 * k) := by
  by_cases h : k ≤ X.length
  · conv => rhs; rw [← List.take_append_drop k X, bitsOfBytesMsb_append]
    rw [List.drop_left' (by simp; omega)]
  · rw [List.drop_eq_nil_of_le (by omega), List.drop_eq_nil_of_le (by simp; omega)]; rfl

theorem bitsOfBytesMsb_take (X : Bytes) (k : Nat) : bitsOfBytesMsb (X.take k) = (bitsOfBytesMsb X).take (8 * k) := by
  by_cases h : k ≤ X.length
  · conv => rhs; rw [← List.take_append_drop k X, bitsOfBytesMsb_append]
    rw [List.take_left' (by simp; omega)]
  · rw [List.take_of_length_le (by omega), List.take_of_length_le (by simp; omega)]

theorem getElem_bitsOfBytesMsb (X : Bytes) (k : Nat) (h) :
    (bitsOfBytesMsb X)[k]'h = (X[k / 8]'(by simp at h; omega))[7 - k % 8] := by
  induction X generalizing k with
  | nil => simp at h
  | cons b X ih =>
    simp only [bitsOfBytesMsb_cons, List.getElem_append, Vector.length_toList]
    split
    · simp [show k / 8 = 0 by omega, show k % 8 = k by omega]
    · rw [ih]; simp [show k / 8 = (k - 8) / 8 + 1 by omega, show (k - 8) % 8 = k % 8 by omega]

theorem bitsOfBytesMsb_bytesOfBitsMsb (X : Vector Bool (8 * n)) : bitsOfBytesMsb (bytesOfBitsMsb X) = X.toList := by
  refine List.ext_getElem (by simp) fun k h _ => ?_
  have := congrArg (·[k % 8]'(by omega)) (bitsMsb_ofNat_natOfBitsMsb (n := 8)
    (Vector.ofFn fun j : Fin 8 => X[8 * (k / 8) + j]'(by simp at h; omega)))
  simpa [getElem_bitsOfBytesMsb, bytesOfBitsMsb, Nat.div_add_mod] using this

theorem bitsOfBytesLsb_bytesOfBitsLsb (X : Vector Bool (8 * n)) : bitsOfBytesLsb (bytesOfBitsLsb X) = X.toList := by
  have get (Y : Bytes) (k : Nat) (h) : (bitsOfBytesLsb Y)[k]'h = (Y[k / 8]'(by simp at h; omega))[k % 8] := by
    induction Y generalizing k with
    | nil => simp at h
    | cons b Y ih =>
      simp only [show bitsOfBytesLsb (b :: Y) = (bitsLsb b).toList ++ bitsOfBytesLsb Y from rfl,
        List.getElem_append, Vector.length_toList]
      split
      · simp [show k / 8 = 0 by omega, show k % 8 = k by omega]
      · rw [ih]; simp [show k / 8 = (k - 8) / 8 + 1 by omega, show (k - 8) % 8 = k % 8 by omega]
  refine List.ext_getElem (by simp) fun k h _ => ?_
  simp [get, bytesOfBitsLsb, ← BitVec.getLsbD_eq_getElem, BitVec.getLsbD_ofNat, testBit_natOfBitsLsb,
    show k % 8 < 8 by omega, Nat.div_add_mod]

theorem bitsOfBytesMsb_inj {X Y : Bytes} (h : bitsOfBytesMsb X = bitsOfBytesMsb Y) : X = Y := by
  induction X generalizing Y with
  | nil => cases Y with
    | nil => rfl
    | cons => simpa using congrArg List.length h
  | cons a X ih => cases Y with
    | nil => simpa using congrArg List.length h
    | cons b Y =>
      obtain ⟨h1, h2⟩ := List.append_inj (bitsOfBytesMsb_cons .. ▸ bitsOfBytesMsb_cons .. ▸ h) (by simp)
      rw [bitsMsb_inj (Vector.toList_inj.1 h1), ih h2]

theorem bitsOfBytesMsb_bytesBE (x : BitVec (8 * n)) : bitsOfBytesMsb (bytesBE x) = (bitsMsb x).toList := by
  refine List.ext_getElem (by simp) fun k h _ => ?_
  simp at h
  simp [getElem_bitsOfBytesMsb, bytesBE, bytesLE, ← BitVec.getLsbD_eq_getElem, show 7 - k % 8 < 8 by omega]
  congr 1; omega

theorem natOfBitsLsb_append (X Y : Bits) :
    natOfBitsLsb (X ++ Y) = natOfBitsLsb X + 2 ^ X.length * natOfBitsLsb Y := by
  induction X with
  | nil => simp [natOfBitsLsb]
  | cons b X ih =>
    simp only [natOfBitsLsb, List.cons_append, List.foldr_cons, List.length_cons] at *
    rw [ih, Nat.pow_succ, Nat.mul_add, Nat.mul_comm _ 2, Nat.mul_assoc]; omega

theorem natOfBitsLsb_bitsLsb (x : BitVec n) : natOfBitsLsb (bitsLsb x) = x.toNat := by
  refine Nat.eq_of_testBit_eq fun i => ?_
  by_cases h : i < n <;> simp [testBit_natOfBitsLsb, h, BitVec.testBit_toNat, BitVec.getLsbD_of_ge, Nat.not_lt.1]

theorem natOfBitsMsb_bitsOfBytesMsb (X : Bytes) : natOfBitsMsb (bitsOfBytesMsb X) = natOfBytesBE X := by
  have (Y : Bytes) : natOfBitsLsb (bitsOfBytesMsb Y.reverse).reverse = natOfBytesLE Y := by
    induction Y with
    | nil => rfl
    | cons b Y ih =>
      rw [List.reverse_cons, bitsOfBytesMsb_append, List.reverse_append, natOfBitsLsb_append, ih]
      simp [bitsOfBytesMsb, bitsMsb, natOfBitsLsb_bitsLsb, natOfBytesLE]
  simpa [natOfBitsMsb, natOfBytesBE] using this X.reverse

theorem if_yes {c : Prop} [Decidable c] (h : c) (a b : α) : (if c then a else b) = a := by simp [h]
theorem if_no {c : Prop} [Decidable c] (h : ¬c) (a b : α) : (if c then a else b) = b := by simp [h]
theorem dif_yes {c : Prop} [Decidable c] (h : c) (a : c → α) (b) : dite c a b = a h := by simp [h]
theorem dif_no {c : Prop} [Decidable c] (h : ¬c) (a : c → α) (b) : dite c a b = b h := by simp [h]

/-- Brings a loop whose body has a condition into the form of `List.forIn_pure_yield_eq_foldl`. -/
theorem ite_pure_yield (c : Prop) [Decidable c] (a b : α) :
    (if c then pure (.yield a) else pure (.yield b) : Id (ForInStep α)) = pure (.yield (if c then a else b)) := by
  split <;> rfl

/-- A loop from `a` to `b` keeps an invariant `P i`, which holds before the pass for `i`. -/
theorem foldl_between {a b : Nat} (P : Nat → α → Prop) (f : α → {i // a ≤ i ∧ i ≤ b} → α) {s : α} (hab : a ≤ b + 1)
    (start : P a s) (step : ∀ i h s, P i s → P (i + 1) (f s ⟨i, h⟩)) : P (b + 1) ((between a b).foldl f s) := by
  have (k : Nat) (hk : k ≤ b + 1 - a) : P (a + k) (((between a b).take k).foldl f s) := by
    induction k with
    | zero => exact start
    | succ k ih =>
      rw [List.take_succ_eq_append_getElem (by simp [between]; omega), List.foldl_append]
      simpa [between, Nat.add_assoc] using step (a + k) (by omega) _ (ih (by omega))
  have := this _ (Nat.le_refl _)
  rwa [List.take_of_length_le (by simp [between]), Nat.add_sub_cancel' hab] at this

end Standards
