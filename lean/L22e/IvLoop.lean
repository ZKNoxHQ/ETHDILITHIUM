/- SPDX-License-Identifier: MIT
   L22e: the two loops of `nttInvPhaseTailTb` (L21d's `iv1M`, `iv1Out`, `iv2M`, `ivOut`): after the first loop
   word c of block j holds the octet lanes `zNc c (ivR j)` of the block's input words, the 80q lift word sits at 0;
   after the second loop word c of block j holds MLDSA.Phase's word `colW (outOf j)` of column c. -/
import L22e.IvBlk
import L22e.IvCol
import L22e.IvBridge
import L22e.MvSpec
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS MLDSA.KS.Inv MLDSA.KS.Evm L21d L19f
open MLDSA.KS.Evm3 (Env3)

/-- Slot c of the first-loop octet. -/
def zNc (c : Nat) (R : Nat → Nat) (x : Nat → Nat) : Nat :=
  if c = 0 then zN0 R x else if c = 1 then zN1 R x else if c = 2 then zN2 R x else if c = 3 then zN3 R x else
  if c = 4 then zN4 R x else if c = 5 then zN5 R x else if c = 6 then zN6 R x else zN7 R x

theorem zNc_0 (R : Nat → Nat) (x : Nat → Nat) : zNc 0 R x = zN0 R x := by unfold zNc; rw [if_pos rfl]
theorem zNc_1 (R : Nat → Nat) (x : Nat → Nat) : zNc 1 R x = zN1 R x := by
  unfold zNc; rw [if_neg (by decide), if_pos rfl]
theorem zNc_2 (R : Nat → Nat) (x : Nat → Nat) : zNc 2 R x = zN2 R x := by
  unfold zNc; rw [if_neg (by decide), if_neg (by decide), if_pos rfl]
theorem zNc_3 (R : Nat → Nat) (x : Nat → Nat) : zNc 3 R x = zN3 R x := by
  unfold zNc; rw [if_neg (by decide), if_neg (by decide), if_neg (by decide), if_pos rfl]
theorem zNc_4 (R : Nat → Nat) (x : Nat → Nat) : zNc 4 R x = zN4 R x := by
  unfold zNc; rw [if_neg (by decide), if_neg (by decide), if_neg (by decide), if_neg (by decide), if_pos rfl]
theorem zNc_5 (R : Nat → Nat) (x : Nat → Nat) : zNc 5 R x = zN5 R x := by
  unfold zNc
  rw [if_neg (by decide), if_neg (by decide), if_neg (by decide), if_neg (by decide), if_neg (by decide), if_pos rfl]
theorem zNc_6 (R : Nat → Nat) (x : Nat → Nat) : zNc 6 R x = zN6 R x := by
  unfold zNc
  rw [if_neg (by decide), if_neg (by decide), if_neg (by decide), if_neg (by decide), if_neg (by decide),
    if_neg (by decide), if_pos rfl]
theorem zNc_7 (R : Nat → Nat) (x : Nat → Nat) : zNc 7 R x = zN7 R x := by
  unfold zNc
  rw [if_neg (by decide), if_neg (by decide), if_neg (by decide), if_neg (by decide), if_neg (by decide),
    if_neg (by decide), if_neg (by decide)]

theorem zNc_le (c : Nat) (hc : c < 8) (R : Nat → Nat) (x : Nat → Nat) (hx : ∀ i, i < 8 → x i < 8380417) :
    zNc c R x ≤ 8 * 8380417 := by
  have h := zN_le R x hx
  rcases (show c = 0 ∨ c = 1 ∨ c = 2 ∨ c = 3 ∨ c = 4 ∨ c = 5 ∨ c = 6 ∨ c = 7 by omega) with
    rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
  · rw [zNc_0]; exact h.1
  · rw [zNc_1]; exact h.2.1
  · rw [zNc_2]; exact h.2.2.1
  · rw [zNc_3]; exact h.2.2.2.1
  · rw [zNc_4]; exact h.2.2.2.2.1
  · rw [zNc_5]; exact h.2.2.2.2.2.1
  · rw [zNc_6]; exact h.2.2.2.2.2.2.1
  · rw [zNc_7]; exact h.2.2.2.2.2.2.2

theorem wordAt_mstore_eq (m : Nat → Nat) (a v b : Nat) (h : a = b) : wordAt (mstore m a v) b = v % 2 ^ 256 := by
  subst h; exact wordAt_mstore_same m a v

/-! Reading the stores of a block and of a column. -/

theorem blk_read (m : Nat → Nat) (y1 : Nat) (R : Nat → Nat) (x : Nat → Nat → Nat)
    (hx : ∀ i l, i < 8 → l < 4 → x i l < 8380417) (c : Nat) (hc : c < 8) :
    wordAt (blkStores m y1 R x) (y1 + 32 * c) = P4 (fun l => zNc c R (fun i => x i l)) := by
  have hL : L4 (fun l => zNc c R (fun i => x i l)) := fun l hl => by
    have := zNc_le c hc R (fun i => x i l) (fun i hi => hx i l hi hl); show zNc c R (fun i => x i l) < 2 ^ 64; omega
  rw [← Nat.mod_eq_of_lt (P4_lt _ hL)]
  unfold blkStores
  rcases (show c = 0 ∨ c = 1 ∨ c = 2 ∨ c = 3 ∨ c = 4 ∨ c = 5 ∨ c = 6 ∨ c = 7 by omega) with
    rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
  · simp (disch := omega) only [wordAt_mst_ne, wordAt_mstore_eq, zNc_0]
  · simp (disch := omega) only [wordAt_mst_ne, wordAt_mstore_eq, zNc_1]
  · simp (disch := omega) only [wordAt_mst_ne, wordAt_mstore_eq, zNc_2]
  · simp (disch := omega) only [wordAt_mst_ne, wordAt_mstore_eq, zNc_3]
  · simp (disch := omega) only [wordAt_mst_ne, wordAt_mstore_eq, zNc_4]
  · simp (disch := omega) only [wordAt_mst_ne, wordAt_mstore_eq, zNc_5]
  · simp (disch := omega) only [wordAt_mst_ne, wordAt_mstore_eq, zNc_6]
  · simp (disch := omega) only [wordAt_mst_ne, wordAt_mstore_eq, zNc_7]

theorem blk_frame (m : Nat → Nat) (y1 : Nat) (R : Nat → Nat) (x : Nat → Nat → Nat) (a : Nat)
    (h : a + 32 ≤ y1 ∨ y1 + 256 ≤ a) : wordAt (blkStores m y1 R x) a = wordAt m a := by
  unfold blkStores
  simp (disch := omega) only [wordAt_mst_ne]

theorem colW_lt (o : Phase.Out) (v : Nat → Nat → Nat) : colW o v < 2 ^ 256 := by
  unfold colW
  have h1 := Int.emod_nonneg (Phase.factored o (Phase.pack (lift4 o v))) (show (2 : Int) ^ 256 ≠ 0 by decide)
  have h2 := Int.emod_lt_of_pos (Phase.factored o (Phase.pack (lift4 o v))) (show (0 : Int) < 2 ^ 256 by decide)
  omega

theorem col_read (m : Nat → Nat) (y0 : Nat) (v : Nat → Nat → Nat) (j : Nat) (hj : j < 8) :
    wordAt (colStores m y0 v) (y0 + 256 * j) = colW (outOf j) v := by
  rw [← Nat.mod_eq_of_lt (colW_lt (outOf j) v)]
  unfold colStores
  rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 ∨ j = 5 ∨ j = 6 ∨ j = 7 by omega) with
    rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
  · simp (disch := omega) only [wordAt_mst_ne, wordAt_mstore_eq]; rfl

theorem col_frame (m : Nat → Nat) (y0 : Nat) (v : Nat → Nat → Nat) (a : Nat)
    (h : ∀ j, j < 8 → a + 32 ≤ y0 + 256 * j ∨ y0 + 256 * j + 32 ≤ a) : wordAt (colStores m y0 v) a = wordAt m a := by
  have h0 := h 0 (by decide); have h1 := h 1 (by decide); have h2 := h 2 (by decide); have h3 := h 3 (by decide)
  have h4 := h 4 (by decide); have h5 := h 5 (by decide); have h6 := h 6 (by decide); have h7 := h 7 (by decide)
  unfold colStores
  simp (disch := omega) only [wordAt_mst_ne]

/-! The inputs of the routine. -/

/-- What the inverse routine needs in memory: the 64 row words of canonical lanes y at A + 32, the factor words
    of the first loop at ti − 256 .. ti + 256 (`ivR`), a layout with the row and the factor words apart. -/
structure IvIn (mem : Nat → Nat) (A ti : Nat) (y : Nat → Nat → Nat) : Prop where
  a0 : 64 ≤ A
  a1 : A + 2080 < 2 ^ 32
  t0 : 320 ≤ ti
  t1 : ti + 256 < 2 ^ 32
  disj : ti + 256 ≤ A ∨ A + 2080 ≤ ti - 256
  ylt : ∀ n l, n < 64 → l < 4 → y n l < 8380417
  row : ∀ n, n < 64 → wordAt mem (A + 32 + 32 * n) = P4 (y n)
  tw0 : ∀ k, k < 8 → wordAt mem (ti - 256 + 64 * k) = pk (factor (ivR k 4)) (factor (ivR k 5)) (factor (ivR k 6)) 0
  tw1 : ∀ k, k < 8 → wordAt mem (ti - 256 + 64 * k + 32) =
    pk (factor (ivR k 0)) (factor (ivR k 1)) (factor (ivR k 2)) (factor (ivR k 3))
  rlt : ∀ k i, k < 8 → i < 7 → ivR k i < 8380417

/-- The lanes of block j after the first loop, slot c. -/
def blkV (y : Nat → Nat → Nat) (c j l : Nat) : Nat := zNc c (ivR j) (fun i => y (8 * j + i) l)

theorem iv1M_spec (E : Env3) (A ti : Nat) (mem : Nat → Nat) (y : Nat → Nat → Nat) (I : IvIn mem A ti y) :
    ∀ k, k ≤ 8 → (∀ j c, j < k → c < 8 →
      wordAt (iv1M E A ti mem k) (A + 32 + 256 * j + 32 * c) = P4 (fun l => blkV y c j l)) ∧
      (∀ a, 64 ≤ a → (a + 32 ≤ A + 32 ∨ A + 32 + 256 * k ≤ a) → wordAt (iv1M E A ti mem k) a = wordAt mem a) := by
  have a0 := I.a0; have a1 := I.a1; have t0 := I.t0; have t1 := I.t1; have dj := I.disj
  intro k
  induction k with
  | zero =>
    intro _
    exact ⟨fun j c hj _ => absurd hj (Nat.not_lt_zero _), fun a _ _ => rfl⟩
  | succ k ih =>
    intro hk
    obtain ⟨ihw, ihf⟩ := ih (by omega)
    have hx : ∀ i l, i < 8 → l < 4 → y (8 * k + i) l < 8380417 := fun i l hi hl => I.ylt _ l (by omega) hl
    have heq : iv1M E A ti mem (k + 1) = blkStores (iv1M E A ti mem k) (A + 32 + 256 * k) (ivR k)
        (fun c l => y (8 * k + c) l) := by
      show iv1Next_mem E (ti - 256 + 64 * k) (A + 32 + 256 * k) (A + 2080) (A + 32) 638 (iv1M E A ti mem k) = _
      refine iv1Next_eq E _ _ _ _ _ _ (ivR k) (fun c l => y (8 * k + c) l) (by omega) (by omega)
        (fun i hi => I.rlt k i (by omega) hi) hx (fun c hc => ?_) ?_ ?_
      · rw [ihf _ (by omega) (by omega), show A + 32 + 256 * k + 32 * c = A + 32 + 32 * (8 * k + c) by omega,
          I.row _ (by omega)]
      · rw [ihf _ (by omega) (by omega)]; exact I.tw0 k (by omega)
      · rw [ihf _ (by omega) (by omega)]; exact I.tw1 k (by omega)
    rw [heq]
    refine ⟨fun j c hj hc => ?_, fun a h64 ha => ?_⟩
    · by_cases hjk : j = k
      · subst hjk
        rw [show A + 32 + 256 * j + 32 * c = A + 32 + 256 * j + 32 * c from rfl, blk_read _ _ _ _ hx c hc]
        rfl
      · rw [blk_frame _ _ _ _ _ (by omega), ihw j c (by omega) hc]
    · rw [blk_frame _ _ _ _ _ (by omega), ihf a h64 (by omega)]

/-- After the first loop (with the last block and the lift word at 0). -/
theorem iv1Out_spec (E : Env3) (A ti : Nat) (mem : Nat → Nat) (y : Nat → Nat → Nat) (I : IvIn mem A ti y) :
    (∀ j c, j < 8 → c < 8 → wordAt (iv1Out E A ti mem) (A + 32 + 256 * j + 32 * c) = P4 (fun l => blkV y c j l)) ∧
      wordAt (iv1Out E A ti mem) 0 = P4 (fun _ => 670433360) := by
  have a0 := I.a0; have a1 := I.a1; have t0 := I.t0; have t1 := I.t1; have dj := I.disj
  obtain ⟨ihw, ihf⟩ := iv1M_spec E A ti mem y I 7 (by omega)
  have hx : ∀ i l, i < 8 → l < 4 → y (8 * 7 + i) l < 8380417 := fun i l hi hl => I.ylt _ l (by omega) hl
  have heq : iv1Out E A ti mem = mstore (blkStores (iv1M E A ti mem 7) (A + 32 + 256 * 7) (ivR 7)
      (fun c l => y (8 * 7 + c) l)) 0 (P4 (fun _ => 670433360)) := by
    show iv1Last_mem E (ti - 256 + 64 * 7) (A + 32 + 256 * 7) (A + 2080) (A + 32) 638 (iv1M E A ti mem 7) = _
    refine iv1Last_eq E _ _ _ _ _ _ (ivR 7) (fun c l => y (8 * 7 + c) l) (by omega) (by omega)
      (fun i hi => I.rlt 7 i (by omega) hi) hx (fun c hc => ?_) ?_ ?_
    · rw [ihf _ (by omega) (by omega), show A + 32 + 256 * 7 + 32 * c = A + 32 + 32 * (8 * 7 + c) by omega,
        I.row _ (by omega)]
    · rw [ihf _ (by omega) (by omega)]; exact I.tw0 7 (by omega)
    · rw [ihf _ (by omega) (by omega)]; exact I.tw1 7 (by omega)
  rw [heq]
  refine ⟨fun j c hj hc => ?_, ?_⟩
  · rw [wordAt_mst_ne _ _ _ _ (by omega)]
    by_cases hj7 : j = 7
    · subst hj7
      rw [blk_read _ _ _ _ hx c hc]
      rfl
    · rw [blk_frame _ _ _ _ _ (by omega), ihw j c (by omega) hc]
  · rw [wordAt_mstore_same]
    exact Nat.mod_eq_of_lt (P4_lt _ (fun l _ => by decide))

/-- Column c of the block values (input of the second loop). -/
def vcol (y : Nat → Nat → Nat) (c : Nat) : Nat → Nat → Nat := fun j l => blkV y c j l

theorem vcol_le (y : Nat → Nat → Nat) (hy : ∀ n l, n < 64 → l < 4 → y n l < 8380417) (c : Nat) (hc : c < 8) :
    ∀ j l, j < 8 → l < 4 → vcol y c j l ≤ 8 * 8380417 :=
  fun j l hj hl => zNc_le c hc _ _ (fun i hi => hy _ l (by omega) hl)

theorem iv2M_spec (E : Env3) (A ti : Nat) (mem : Nat → Nat) (y : Nat → Nat → Nat) (I : IvIn mem A ti y) :
    ∀ k, k ≤ 8 →
      (∀ c j, c < k → j < 8 → wordAt (iv2M E A ti mem k) (A + 32 + 32 * c + 256 * j) = colW (outOf j) (vcol y c)) ∧
      (∀ c j, k ≤ c → c < 8 → j < 8 → wordAt (iv2M E A ti mem k) (A + 32 + 32 * c + 256 * j) = P4 (vcol y c j)) ∧
      wordAt (iv2M E A ti mem k) 0 = P4 (fun _ => 670433360) := by
  have a0 := I.a0; have a1 := I.a1
  obtain ⟨hw1, h01⟩ := iv1Out_spec E A ti mem y I
  intro k
  induction k with
  | zero =>
    intro _
    refine ⟨fun c j hc _ => absurd hc (Nat.not_lt_zero _), fun c j _ hc hj => ?_, h01⟩
    show wordAt (iv1Out E A ti mem) _ = _
    rw [show A + 32 + 32 * c + 256 * j = A + 32 + 256 * j + 32 * c by omega, hw1 j c hj hc]
    rfl
  | succ k ih =>
    intro hk
    obtain ⟨ihd, ihu, ih0⟩ := ih (by omega)
    have heq : iv2M E A ti mem (k + 1) = colStores (iv2M E A ti mem k) (A + 32 + 32 * k) (vcol y k) := by
      show iv2Next_mem E (A + 32 + 32 * k) (A + 288) 638 (iv2M E A ti mem k) = _
      exact iv2Next_eq E _ _ _ _ (vcol y k) (by omega) (vcol_le y I.ylt k (by omega))
        (fun j hj => ihu k j (Nat.le_refl _) (by omega) hj) ih0
    rw [heq]
    refine ⟨fun c j hc hj => ?_, fun c j hc hc8 hj => ?_, ?_⟩
    · by_cases hck : c = k
      · subst hck; exact col_read _ _ _ j hj
      · rw [col_frame _ _ _ _ (fun j' _ => by omega), ihd c j (by omega) hj]
    · rw [col_frame _ _ _ _ (fun j' _ => by omega), ihu c j (by omega) hc8 hj]
    · rw [col_frame _ _ _ _ (fun j' _ => by omega), ih0]

/-- **After the inverse routine**: word c of block j holds MLDSA.Phase's word of output o_j for column c. -/
theorem ivOut_spec (E : Env3) (A ti : Nat) (mem : Nat → Nat) (y : Nat → Nat → Nat) (I : IvIn mem A ti y)
    (c j : Nat) (hc : c < 8) (hj : j < 8) :
    wordAt (ivOut E A ti mem) (A + 32 + 32 * c + 256 * j) = colW (outOf j) (vcol y c) := by
  have a0 := I.a0; have a1 := I.a1
  obtain ⟨ihd, ihu, ih0⟩ := iv2M_spec E A ti mem y I 7 (by omega)
  have heq : ivOut E A ti mem = colStores (iv2M E A ti mem 7) (A + 32 + 32 * 7) (vcol y 7) := by
    show iv2Last_mem E (A + 32 + 32 * 7) (A + 288) 638 (iv2M E A ti mem 7) = _
    exact iv2Last_eq E _ _ _ _ (vcol y 7) (by omega) (vcol_le y I.ylt 7 (by omega))
      (fun j hj => ihu 7 j (Nat.le_refl _) (by omega) hj) ih0
  rw [heq]
  by_cases hc7 : c = 7
  · subst hc7; exact col_read _ _ _ j hj
  · rw [col_frame _ _ _ _ (fun j' _ => by omega), ihd c j (by omega) hj]

end L22e
