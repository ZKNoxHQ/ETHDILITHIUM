/- SPDX-License-Identifier: MIT
   Meaning of the symbolic cells: parity of atoms, rotation of atom blocks, cell operations. -/
import MLDSA.KS.Helper.Seg

namespace MLDSA.KS.Helper

/-! XOR of a list of Booleans. -/

def xorL (l : List Bool) : Bool := l.foldl (· ^^ ·) false

theorem foldl_xor_init (l : List Bool) (b : Bool) : l.foldl (· ^^ ·) b = (b ^^ xorL l) := by
  induction l generalizing b with
  | nil => simp [xorL]
  | cons x l ih =>
    simp only [List.foldl, xorL]
    rw [ih, ih (false ^^ x)]
    cases b <;> cases x <;> simp

theorem xorL_append (a b : List Bool) : xorL (a ++ b) = (xorL a ^^ xorL b) := by
  unfold xorL
  rw [List.foldl_append, foldl_xor_init]
  rfl

theorem xorL_cons (x : Bool) (l : List Bool) : xorL (x :: l) = (x ^^ xorL l) := by
  show List.foldl _ (false ^^ x) l = _
  rw [foldl_xor_init]; cases x <;> simp

theorem xorL_map_xor {α} (l : List α) (f g : α → Bool) :
    xorL (l.map fun x => f x ^^ g x) = (xorL (l.map f) ^^ xorL (l.map g)) := by
  induction l with
  | nil => rfl
  | cons x l ih =>
    simp only [List.map_cons, xorL_cons, ih]
    cases f x <;> cases g x <;> cases xorL (l.map f) <;> cases xorL (l.map g) <;> rfl

theorem xorL_map_false {α} (l : List α) : xorL (l.map fun _ => false) = false := by
  induction l with
  | nil => rfl
  | cons x l ih => simp only [List.map_cons, xorL_cons, ih]; rfl

theorem xorL_map_congr {α} (l : List α) (f g : α → Bool) (h : ∀ x ∈ l, f x = g x) :
    xorL (l.map f) = xorL (l.map g) := by
  rw [List.map_congr_left h]

/-! Parity of the atoms of a mask under a valuation. -/

def parB (f : Nat → Bool) : Bool := xorL ((List.range 64).map f)

def par (ρ : Nat → Bool) (m : Nat) : Bool :=
  xorL ((List.range NB).map fun b => parB fun i => m.testBit (64 * b + i) && ρ (64 * b + i))

theorem par_xor (ρ : Nat → Bool) (m n : Nat) : par ρ (m ^^^ n) = (par ρ m ^^ par ρ n) := by
  unfold par parB
  rw [← xorL_map_xor]
  apply xorL_map_congr
  intro b _
  rw [← xorL_map_xor]
  apply xorL_map_congr
  intro i _
  rw [Nat.testBit_xor]
  cases m.testBit (64 * b + i) <;> cases n.testBit (64 * b + i) <;> cases ρ (64 * b + i) <;> rfl

theorem par_zero (ρ : Nat → Bool) : par ρ 0 = false := by
  unfold par parB
  rw [← xorL_map_false (List.range NB)]
  apply xorL_map_congr
  intro b _
  rw [← xorL_map_false (List.range 64)]
  apply xorL_map_congr
  intro i _
  simp

/-- Rotation of a valuation: atom 64b + i reads atom 64b + (i + d) % 64. -/
def rotV (d : Nat) (ρ : Nat → Bool) : Nat → Bool := fun a => ρ (64 * (a / 64) + (a % 64 + d) % 64)

theorem rotV_rotV (a b : Nat) (ρ : Nat → Bool) : rotV a (rotV b ρ) = rotV (a + b) ρ := by
  funext x
  unfold rotV
  congr 1
  omega

theorem rotV_mod (d : Nat) (ρ : Nat → Bool) : rotV (d % 64) ρ = rotV d ρ := by
  funext x
  unfold rotV
  congr 1
  omega

theorem rotV_zero (ρ : Nat → Bool) : rotV 0 ρ = ρ := by
  funext x
  unfold rotV
  congr 1
  omega

/-! The parity of a block is invariant under rotation of its positions. -/

theorem range_rot (t : Nat) (ht : t < 64) :
    (List.range 64).map (fun i => (i + t) % 64) = List.range' t (64 - t) ++ List.range' 0 t := by
  apply List.ext_getElem
  · simp; omega
  · intro i h1 h2
    simp only [List.getElem_map, List.getElem_range, List.length_map, List.length_range] at h1 ⊢
    by_cases hi : i < 64 - t
    · rw [List.getElem_append_left (by simp; omega), List.getElem_range']
      omega
    · rw [List.getElem_append_right (by simp; omega), List.getElem_range']
      simp only [List.length_range']
      omega

theorem range_split (t : Nat) (ht : t ≤ 64) : List.range 64 = List.range' 0 t ++ List.range' t (64 - t) := by
  apply List.ext_getElem
  · simp; omega
  · intro i h1 h2
    simp only [List.getElem_range]
    by_cases hi : i < t
    · rw [List.getElem_append_left (by simp; omega), List.getElem_range']; omega
    · rw [List.getElem_append_right (by simp; omega), List.getElem_range']; simp only [List.length_range']; omega

theorem parB_rot (g : Nat → Bool) (t : Nat) : parB (fun i => g ((i + t) % 64)) = parB g := by
  have e : (fun i => g ((i + t) % 64)) = (fun i => g ((i + t % 64) % 64)) := by
    funext i; rw [show (i + t) % 64 = (i + t % 64) % 64 by omega]
  rw [e]
  have ht : t % 64 < 64 := Nat.mod_lt _ (by decide)
  unfold parB
  rw [show (List.range 64).map (fun i => g ((i + t % 64) % 64)) = ((List.range 64).map (fun i => (i + t % 64) % 64)).map g by
    rw [List.map_map]; rfl]
  rw [range_rot _ ht, range_split (t % 64) (by omega), List.map_append, List.map_append, xorL_append, xorL_append]
  cases xorL (List.map g (List.range' (t % 64) (64 - t % 64))) <;> cases xorL (List.map g (List.range' 0 (t % 64))) <;> rfl

/-! Rotation of masks. -/

theorem testBit_repB_mul (x : Nat) (hx : x < 2 ^ 64) : ∀ (n b i : Nat), i < 64 →
    (repB n * x).testBit (64 * b + i) = (decide (b < n) && x.testBit i) := by
  intro n
  induction n with
  | zero => intro b i _; simp [repB]
  | succ n ih =>
    intro b i hi
    have e : repB (n + 1) * x = 2 ^ 64 * (repB n * x) + x := by
      simp only [repB]; rw [Nat.add_mul, Nat.one_mul, Nat.mul_assoc, Nat.add_comm]
    rw [e, Nat.testBit_two_pow_mul_add _ hx]
    by_cases hb : b = 0
    · subst hb; simp [hi]
    · rw [if_neg (by omega), show 64 * b + i - 64 = 64 * (b - 1) + i by omega, ih (b - 1) i hi]
      congr 1
      simp only [decide_eq_decide]
      omega

theorem testBit_rotM (d m b i : Nat) (hb : b < NB) (hi : i < 64) :
    (rotM d m).testBit (64 * b + i) = m.testBit (64 * b + (i + 64 - d % 64) % 64) := by
  unfold rotM
  simp only
  by_cases hd : d % 64 = 0
  · rw [if_pos hd, Nat.testBit_and, Nat.testBit_two_pow_sub_one, hd]
    have : 64 * b + i < 64 * NB := by omega
    simp only [this, decide_true, Bool.and_true]
    congr 1; omega
  · rw [if_neg hd]
    have h1 : 2 ^ 64 - 2 ^ (d % 64) < 2 ^ 64 := by have := Nat.two_pow_pos (d % 64); omega
    have h2 : 2 ^ (d % 64) - 1 < 2 ^ 64 := by
      have := Nat.pow_lt_pow_right (a := 2) (by decide) (Nat.mod_lt d (show 64 > 0 by decide)); omega
    have e1 : 2 ^ 64 - 2 ^ (d % 64) = (2 ^ (64 - d % 64) - 1) * 2 ^ (d % 64) := by
      rw [Nat.sub_mul, Nat.one_mul, ← Nat.pow_add, show 64 - d % 64 + d % 64 = 64 by omega]
    rw [Nat.testBit_or, Nat.testBit_and, Nat.testBit_and, REPB, testBit_repB_mul _ h1 _ _ _ hi,
      testBit_repB_mul _ h2 _ _ _ hi, e1, Nat.testBit_mul_two_pow, Nat.testBit_two_pow_sub_one,
      Nat.testBit_two_pow_sub_one, Nat.testBit_shiftLeft, Nat.testBit_shiftRight]
    simp only [hb, decide_true, Bool.true_and]
    have hd64 : d % 64 < 64 := Nat.mod_lt _ (by decide)
    by_cases hlt : d % 64 ≤ i
    · have e2 : (i + 64 - d % 64) % 64 = i - d % 64 := by omega
      rw [e2]
      have h3 : ¬ i < d % 64 := by omega
      have h4 : i - d % 64 < 64 - d % 64 := by omega
      have h5 : 64 * b + i ≥ d % 64 := by omega
      simp only [hlt, decide_true, Bool.true_and, h3, decide_false, Bool.and_false, Bool.or_false, h4, h5]
      simp only [Bool.and_true]; congr 1; omega
    · have e2 : (i + 64 - d % 64) % 64 = i + 64 - d % 64 := by omega
      rw [e2]
      have h3 : i < d % 64 := by omega
      simp only [hlt, decide_false, h3, decide_true, Bool.and_true]
      rw [show 64 - d % 64 + (64 * b + i) = 64 * b + (i + 64 - d % 64) by omega]
      cases m.testBit (64 * b + (i + 64 - d % 64)) <;> simp

theorem parB_congr (f g : Nat → Bool) (h : ∀ i, i < 64 → f i = g i) : parB f = parB g :=
  xorL_map_congr _ _ _ fun i hi => h i (List.mem_range.mp hi)

theorem par_rotM (ρ : Nat → Bool) (d m : Nat) : par ρ (rotM d m) = par (rotV d ρ) m := by
  unfold par
  apply xorL_map_congr
  intro b hb
  rw [List.mem_range] at hb
  let g : Nat → Bool := fun i => m.testBit (64 * b + i) && ρ (64 * b + (i + d) % 64)
  have e1 : (parB fun i => m.testBit (64 * b + i) && rotV d ρ (64 * b + i)) = parB g := by
    apply parB_congr
    intro i hi
    simp only [g, rotV]
    rw [show (64 * b + i) / 64 = b by omega, show (64 * b + i) % 64 = i by omega]
  rw [e1, ← parB_rot g (64 - d % 64)]
  apply parB_congr
  intro i hi
  simp only [g]
  rw [testBit_rotM d m b i hb hi]
  rw [show (i + 64 - d % 64) % 64 = (i + (64 - d % 64)) % 64 by omega,
    show ((i + (64 - d % 64)) % 64 + d) % 64 = i by omega]

/-! Formulas. -/

def evalF (ρ : Nat → Bool) : Form → Bool
  | .lin m c => par ρ m ^^ c
  | .and a b => evalF ρ a && evalF ρ b
  | .or a b => evalF ρ a || evalF ρ b
  | .xor a b => evalF ρ a ^^ evalF ρ b
  | .not a => !evalF ρ a

theorem evalF_rotF (d : Nat) (ρ : Nat → Bool) : ∀ f, evalF ρ (rotF d f) = evalF (rotV d ρ) f
  | .lin m c => by simp only [rotF, evalF, par_rotM]
  | .and a b => by simp only [rotF, evalF, evalF_rotF d ρ a, evalF_rotF d ρ b]
  | .or a b => by simp only [rotF, evalF, evalF_rotF d ρ a, evalF_rotF d ρ b]
  | .xor a b => by simp only [rotF, evalF, evalF_rotF d ρ a, evalF_rotF d ρ b]
  | .not a => by simp only [rotF, evalF, evalF_rotF d ρ a]

theorem evalF_fnot (ρ : Nat → Bool) (f : Form) : evalF ρ (fnot f) = !evalF ρ f := by
  cases f <;> simp [fnot, evalF]

theorem Form.beq_eq : ∀ (f g : Form), f.beq g = true → f = g
  | .lin m c, .lin n d, h => by simp [Form.beq] at h; rw [h.1, h.2]
  | .and a b, .and c d, h => by
    simp only [Form.beq, Bool.and_eq_true] at h; rw [Form.beq_eq a c h.1, Form.beq_eq b d h.2]
  | .or a b, .or c d, h => by
    simp only [Form.beq, Bool.and_eq_true] at h; rw [Form.beq_eq a c h.1, Form.beq_eq b d h.2]
  | .xor a b, .xor c d, h => by
    simp only [Form.beq, Bool.and_eq_true] at h; rw [Form.beq_eq a c h.1, Form.beq_eq b d h.2]
  | .not a, .not b, h => by simp only [Form.beq] at h; rw [Form.beq_eq a b h]
  | .lin _ _, .and _ _, h | .lin _ _, .or _ _, h | .lin _ _, .xor _ _, h | .lin _ _, .not _, h => by simp [Form.beq] at h
  | .and _ _, .lin _ _, h | .and _ _, .or _ _, h | .and _ _, .xor _ _, h | .and _ _, .not _, h => by simp [Form.beq] at h
  | .or _ _, .lin _ _, h | .or _ _, .and _ _, h | .or _ _, .xor _ _, h | .or _ _, .not _, h => by simp [Form.beq] at h
  | .xor _ _, .lin _ _, h | .xor _ _, .and _ _, h | .xor _ _, .or _ _, h | .xor _ _, .not _, h => by simp [Form.beq] at h
  | .not _, .lin _ _, h | .not _, .and _ _, h | .not _, .or _ _, h | .not _, .xor _ _, h => by simp [Form.beq] at h

theorem Cell.beq_eq : ∀ (x y : Cell), x.beq y = true → x = y
  | some f, some g, h => by rw [Form.beq_eq f g h]
  | none, none, _ => rfl
  | some _, none, h | none, some _, h => by simp [Cell.beq] at h

/-! Cells: a bit and what is known of it. -/

def cellOK (σ : Nat → Bool) (b : Bool) : Cell → Prop
  | none => True
  | some f => evalF σ f = b

theorem cellOK_rotC (σ : Nat → Bool) (b : Bool) (d : Nat) (c : Cell) :
    cellOK σ b (rotC d c) ↔ cellOK (rotV d σ) b c := by
  cases c <;> simp [rotC, cellOK, evalF_rotF]

theorem evalF_const (σ : Nat → Bool) (c : Bool) : evalF σ (.lin 0 c) = c := by
  simp [evalF, par_zero]

theorem cellOK_c0 (σ : Nat → Bool) (b : Bool) : cellOK σ b c0 ↔ b = false := by
  simp only [c0, cellOK, evalF_const]; exact eq_comm

theorem cellOK_c1 (σ : Nat → Bool) (b : Bool) : cellOK σ b c1 ↔ b = true := by
  simp only [c1, cellOK, evalF_const]; exact eq_comm

theorem cnot_ok (σ : Nat → Bool) (b : Bool) (x : Cell) (h : cellOK σ b x) : cellOK σ (!b) (cnot x) := by
  cases x with
  | none => trivial
  | some f => simp only [cnot, cellOK, evalF_fnot] at h ⊢; rw [h]

theorem cxor_ok (σ : Nat → Bool) (a b : Bool) (x y : Cell) (hx : cellOK σ a x) (hy : cellOK σ b y) :
    cellOK σ (a ^^ b) (cxor x y) := by
  unfold cxor
  split
  · simp only [cellOK, evalF_const] at hx; subst hx; simpa using hy
  · simp only [cellOK, evalF_const] at hx; subst hx; simpa using cnot_ok σ b _ hy
  · simp only [cellOK, evalF_const] at hy; subst hy; simpa using hx
  · simp only [cellOK, evalF_const] at hy; subst hy; simpa using cnot_ok σ a _ hx
  · simp only [cellOK, evalF] at hx hy ⊢; rw [par_xor, ← hx, ← hy]
    cases par σ _ <;> cases par σ _ <;> cases ‹Bool› <;> cases ‹Bool› <;> rfl
  · simp only [cellOK, evalF] at hx hy ⊢; rw [hx, hy]
  · trivial

theorem cand_ok (σ : Nat → Bool) (a b : Bool) (x y : Cell) (hx : cellOK σ a x) (hy : cellOK σ b y) :
    cellOK σ (a && b) (cand x y) := by
  unfold cand
  split
  · simp only [cellOK, evalF_const] at hx; subst hx; exact (cellOK_c0 σ _).mpr (by simp)
  · simp only [cellOK, evalF_const] at hx; subst hx; simpa using hy
  · simp only [cellOK, evalF_const] at hy; subst hy; exact (cellOK_c0 σ _).mpr (by simp)
  · simp only [cellOK, evalF_const] at hy; subst hy; simpa using hx
  · simp only [cellOK, evalF] at hx hy ⊢; rw [hx, hy]
  · trivial

theorem cor_ok (σ : Nat → Bool) (a b : Bool) (x y : Cell) (hx : cellOK σ a x) (hy : cellOK σ b y) :
    cellOK σ (a || b) (cor x y) := by
  unfold cor
  split
  · simp only [cellOK, evalF_const] at hx; subst hx; exact (cellOK_c1 σ _).mpr (by simp)
  · simp only [cellOK, evalF_const] at hx; subst hx; simpa using hy
  · simp only [cellOK, evalF_const] at hy; subst hy; exact (cellOK_c1 σ _).mpr (by simp)
  · simp only [cellOK, evalF_const] at hy; subst hy; simpa using hx
  · simp only [cellOK, evalF] at hx hy ⊢; rw [hx, hy]
  · trivial

/-- A cell that may not be nonzero is zero. -/
theorem nz_false (σ : Nat → Bool) (b : Bool) (x : Cell) (h : x.nz = false) (hx : cellOK σ b x) : b = false := by
  unfold Cell.nz at h
  split at h
  · simpa [cellOK, evalF_const] using hx.symm
  · cases h

theorem cst_ok (σ : Nat → Bool) (b c : Bool) (x : Cell) (h : x.cst = some c) (hx : cellOK σ b x) : b = c := by
  unfold Cell.cst at h
  split at h
  · cases h; simpa [cellOK, evalF_const] using hx.symm
  · cases h

end MLDSA.KS.Helper
