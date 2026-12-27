import Standards.Basic.Lemmas
import Standards.Fips202

/-! The loops of FIPS 202 in closed form, without Mathlib. -/
namespace Standards.Fips202
variable {b : Nat}

@[simp] theorem get_array (f : Fin 5 → Fin 5 → Fin (w b) → Bool) (x y z) :
    (array f)[x, y, z] = f x y z := by simp [array]

theorem StateArray.ext {A A' : StateArray b} (h : ∀ x y z, A[x, y, z] = A'[x, y, z]) : A = A' := by
  ext x hx y hy z hz; exact h ⟨x, hx⟩ ⟨y, hy⟩ ⟨z, hz⟩

theorem get_setLane (A : StateArray b) (x y f x' y' z) :
    (setLane A x y f)[x', y', z] = if x' = x ∧ y' = y then f z else A[x', y', z] := by
  simp only [setLane, Fin.getElem_fin, Vector.getElem_set, Fin.ext_iff]
  by_cases hx : x.val = x'.val <;> by_cases hy : y.val = y'.val <;>
    simp [hx, hy, @eq_comm _ x'.val, @eq_comm _ y'.val]

theorem getElem_append5 {α n} (f : Fin 5 → Vector α n) (i : Fin 5) (k z : Nat) (hz : z < n)
    (hk : k = n * i + z) (h) : (f 0 ++ f 1 ++ f 2 ++ f 3 ++ f 4)[k]'h = (f i)[z] := by
  match i with
  | ⟨0, _⟩ | ⟨1, _⟩ | ⟨2, _⟩ | ⟨3, _⟩ | ⟨4, _⟩ =>
    dsimp only at hk
    simp only [Vector.getElem_append]
    repeat' split
    all_goals first | omega | (congr 1 <;> omega)

variable [Width b]

theorem getElem_toBitString (A : StateArray b) (x y : Fin 5) (z : Fin (w b)) (k : Nat)
    (hk : k = w b * (5 * y + x) + z) (h) : (toBitString A)[k]'h = A[x, y, z] := by
  have := Nat.mul_le_mul_left (w b) (show x.val ≤ 4 by omega)
  rw [toBitString, Vector.getElem_cast, getElem_append5 (Plane A) y k (w b * x + z) (by omega)
    (by simp only [hk, Nat.mul_add, Nat.add_mul, ← Nat.mul_assoc, Nat.mul_succ]; omega),
    Plane, getElem_append5 (Lane A · y) x _ z z.isLt rfl]
  simp [Lane]

theorem toStateArray_toBitString (A : StateArray b) : toStateArray (toBitString A) = A := by
  refine StateArray.ext fun x y z => ?_
  rw [toStateArray, get_array, getElem_toBitString A x y z _ rfl]

theorem toBitString_toStateArray (S : Vector Bool b) : toBitString (toStateArray S) = S := by
  ext k hk
  have hw := Nat.pos_of_ne_zero (NeZero.ne (w b))
  have : k / w b < 25 := Nat.div_lt_of_lt_mul (by have := table1 b; omega)
  have e : k = w b * (5 * (k / w b / 5) + k / w b % 5) + k % w b := by
    rw [Nat.div_add_mod, Nat.div_add_mod]
  rw [getElem_toBitString _ ⟨k / w b % 5, by omega⟩ ⟨k / w b / 5, by omega⟩ ⟨k % w b, Nat.mod_lt _ hw⟩ k e,
    toStateArray, get_array]
  simp only [← e]

/-- Table 2, laid out as printed: the columns are x = 3, 4, 0, 1, 2 and the rows y = 2, 1, 0, 4, 3. -/
def table2 : Vector (Vector Nat 5) 5 := #v[
  #v[153, 231,   3,  10, 171],
  #v[ 55, 276,  36, 300,   6],
  #v[ 28,  91,   0,   1, 190],
  #v[120,  78, 210,  66, 253],
  #v[ 21, 136, 105,  45,  15]]

/-- The offset of lane `(x, y)` in Table 2. -/
def offset (x y : Fin 5) : Nat := table2[(2 - y) mod 5][(x + 2) mod 5]

/-- Step 3 of Algorithm 2 on the offsets alone: which lanes are set so far, and with which offset. -/
private def walk (s : (Fin 5 → Fin 5 → Option Int) × Fin 5 × Fin 5) (t : Int) :
    (Fin 5 → Fin 5 → Option Int) × Fin 5 × Fin 5 :=
  (fun x y => if x = s.2.1 ∧ y = s.2.2 then some ((t + 1) * (t + 2) / 2) else s.1 x y,
    s.2.2, (2 * s.2.1 + 3 * s.2.2) mod 5)

/-- ρ sets every bit, and rotates each lane by the offset in Table 2. -/
theorem get_ρ (A : StateArray b) (x y z) : (ρ A)[x, y, z] = A[x, y, (z - offset x y) mod w b] := by
  have loop (ts : List Int) (A' : StateArray b) (o : Fin 5 → Fin 5 → Option Int) (p : Fin 5 × Fin 5)
      (h : ∀ t, o x y = some t → A'[x, y, z] = A[x, y, (z - t) mod w b]) :
      ∀ t, (ts.foldl walk (o, p)).1 x y = some t → (ts.foldl (fun (s : StateArray b × Fin 5 × Fin 5) t =>
        (setLane s.1 s.2.1 s.2.2 fun z => A[s.2.1, s.2.2, (z - (t + 1) * (t + 2) / 2) mod w b],
          s.2.2, (2 * s.2.1 + 3 * s.2.2) mod 5)) (A', p)).1[x, y, z] = A[x, y, (z - t) mod w b] := by
    induction ts generalizing A' o p with
    | nil => exact h
    | cons t ts ih =>
      refine ih _ _ _ fun t' => ?_
      rw [get_setLane]
      dsimp only
      split
      next e => obtain ⟨rfl, rfl⟩ := e; rintro ⟨⟩; rfl
      next => exact h t'
  simp only [ρ, List.forIn_pure_yield_eq_foldl, pure_bind, Id.run_pure]
  refine loop _ _ (fun x y => if x = 0 ∧ y = 0 then some 0 else none) _ (fun t => ?_) _ ?_
  · rw [get_setLane]
    split
    next e =>
      obtain ⟨rfl, rfl⟩ := e; rintro ⟨⟩
      congr 1; ext; rw [val_mod, Int.emod_eq_of_lt] <;> omega
    next => nofun
  · clear loop; revert x y; decide +kernel

/-- Bit `z` of the round constant. -/
def RC (b : Nat) (ir : Int) (z : Nat) : Bool :=
  (List.range (l b + 1)).any fun j => z == 2 ^ j - 1 && rc (j + 7 * ir)

theorem get_ι (A : StateArray b) (ir x y z) :
    (ι A ir)[x, y, z] = if x = 0 ∧ y = 0 then A[x, y, z] ^^ RC b ir z else A[x, y, z] := by
  have loop (js : List (Fin (l b + 1))) (R : Vector Bool (w b)) (h : ∀ j : Fin (l b + 1), 2 ^ j.val - 1 < w b) :
      (js.foldl (fun R j => R.set (2 ^ j.val - 1) (rc (j + 7 * ir)) (h j)) R)[z] = (js.map (·.val)).foldl
        (fun bit (j : Nat) => if 2 ^ j - 1 = z.val then rc (j + 7 * ir) else bit) R[z] := by
    induction js generalizing R with
    | nil => rfl
    | cons j js ih => simp [ih, Vector.getElem_set]
  have any (n : Nat) : (List.range n).foldl (fun bit (j : Nat) => if 2 ^ j - 1 = z.val then rc (j + 7 * ir) else bit)
      false = (List.range n).any fun j => z.val == 2 ^ j - 1 && rc (j + 7 * ir) := by
    induction n with
    | zero => rfl
    | succ n ih =>
      simp only [List.range_succ, List.foldl_append, List.any_append, ih, List.foldl, List.any, Bool.or_false]
      split
      next e =>
        have : ∀ j < n, z.val ≠ 2 ^ j - 1 := fun j hj => by
          have := Nat.pow_lt_pow_right (a := 2) (by omega) hj; have := Nat.two_pow_pos j; omega
        rw [List.any_eq_false.2 (by simp +contextual [this])]; simp [e]
      next e => simp [Ne.symm e]
  simp only [ι, List.forIn_pure_yield_eq_foldl, pure_bind, Id.run_pure, get_setLane, loop]
  split
  next e =>
    have : (List.finRange (l b + 1)).map (·.val) = List.range (l b + 1) := List.ext_getElem (by simp) (by simp)
    obtain ⟨rfl, rfl⟩ := e; simp [RC, ← any, this]
  next => rfl

theorem KECCAK_p_eq (nr : Nat) (S : Vector Bool b) : KECCAK_p b nr S =
    toBitString ((fromTo (12 + 2 * l b - nr) (12 + 2 * l b - 1)).foldl Rnd (toStateArray S)) := by
  simp [KECCAK_p]

omit [Width b]

/-- The state after step 6 of Algorithm 8, for the padded string `P`. -/
def absorb (f : Vector Bool b → Vector Bool b) (r : Nat) (hr : r < b) (P : Bits) : Vector Bool b :=
  (List.finRange (P.length / r)).foldl
    (fun S i => f (S ^^^ (block r P i ++ zeros (b - r)).cast (by omega))) (zeros b)

theorem getElem_squeeze (f : Vector Bool b → Vector Bool b) (r d hr S Z) (i : Nat) (hi : i < d) :
    (squeeze f r d hr S Z)[i] = if h : i < Z.length then Z[i] else
      (Nat.repeat f ((i - Z.length) / r) S)[(i - Z.length) % r]'(by
        have := Nat.mod_lt (i - Z.length) hr.1; omega) := by
  have shift (n : Nat) (S) : Nat.repeat f n (f S) = Nat.repeat f (n + 1) S := by
    induction n <;> simp_all [Nat.repeat]
  have last (S : Vector Bool b) (Z : Bits) (hS) (h : i < (Z ++ (Trunc r S hS).toList).length) (h') :
      (Z ++ (Trunc r S hS).toList)[i] = if h : i < Z.length then Z[i] else
        (Nat.repeat f ((i - Z.length) / r) S)[(i - Z.length) % r]'h' := by
    have : i - Z.length < r := by have := hr.1; simp at h; omega
    simp [List.getElem_append, Nat.div_eq_of_lt this, Nat.mod_eq_of_lt this, Nat.repeat]
  fun_induction squeeze f r d hr S Z with
  | case1 S Z Z' h => rw [getElem_first, last]
  | case2 S Z Z' h ih =>
    rw [ih]
    split
    next h' => exact last S Z _ h' _
    next h' =>
      have len : Z'.length = Z.length + r := by bound
      have e : i - Z.length = i - Z'.length + r := by omega
      simp only [show ¬ i < Z.length by omega, ↓reduceDIte, e, Nat.add_div_right _ hr.1, Nat.add_mod_right, shift]

/-- Bit `i` of the output is bit `i mod r` of the state after `⌊i / r⌋` more calls of `f`. -/
theorem getElem_SPONGE (f : Vector Bool b → Vector Bool b) (pad : Pad) [pad.IsRule] (r N d) (hr : 0 < r ∧ r < b)
    (i : Nat) (hi : i < d) :
    have : NeZero r := ⟨by omega⟩
    (SPONGE f pad r N d hr)[i] = (Nat.repeat f (i / r) (absorb f r hr.2 (N ++ pad r N.length)))[i % r]'(by
      have := Nat.mod_lt i hr.1; omega) := by
  simp [SPONGE, absorb, getElem_squeeze]

end Standards.Fips202
