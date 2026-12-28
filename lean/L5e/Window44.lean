/- SPDX-License-Identifier: MIT
   The range check of the 44 response decoder, lane by lane.

   A lane of the routed word holds three 18-bit fields at bits 0, 26 and 44
   (`lane3 fB fA fC`). The decoder adds the lane constant `la` (no lane
   overflows: S < 2^64), subtracts the sum from the lane constant `lb`
   across the whole word (D = B - S, with borrows between lanes), and tests
   bits 18, 44 and 62 of every lane of D XOR S. As long as the fields are
   in [79, 2^18 - 79], the lanes of S and D are

     S = (2^19 + u_B) + 2^26 u_A + 2^44 (2^19 + u_C),   u = f - 79,
     D = v_B + 2^26 v_A + 2^44 v_C,                     v = 2^18 - 79 - f,

   with no borrow, and D and S agree on the tested bits (u_C + v_C is even).
   At the lowest field out of range, the lanes below it borrow nothing and
   the tested bit of its window differs (`lane_in`, `lane_out`).

   chainN: over n lanes, the masked D XOR S is zero exactly when every lane
   is in range (a borrow only follows a lane out of range). -/
import L5e.Words44
import MLDSA.KS.Dec.Window

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Inv (pk)

def la : Nat := 0x7ffb0ffec407ffb1
def lb : Nat := 0xbff62ffd880bff62
def lm3 : Nat := 0x4000100000040000
def lal : Nat := 0x800010000407ffb1
def lbl : Nat := 0xbffb2ffec80bff62

/-- The bound of ML-DSA-44 on a field of the response: 2^17 - f lies in (-(γ1 - β), γ1 - β). -/
def InR (f : Nat) : Prop := 79 ≤ f ∧ f ≤ 2^18 - 79

/-! Bits. -/

theorem lm3_bits : ∀ j, j < 64 → lm3.testBit j = (j == 18 || j == 44 || j == 62) := by decide

theorem tb (x i : Nat) : x.testBit i = decide (x / 2^i % 2 = 1) := Nat.testBit_eq_decide_div_mod_eq

theorem tb_eq (x y i : Nat) : x.testBit i = y.testBit i ↔ x / 2^i % 2 = y / 2^i % 2 := by
  rw [tb, tb]
  constructor
  · intro h
    by_cases hx : x / 2^i % 2 = 1
    · have : y / 2^i % 2 = 1 := by
        rw [hx] at h; exact of_decide_eq_true (by rw [← h]; rfl)
      omega
    · have : ¬ y / 2^i % 2 = 1 := by
        intro hy; apply hx; rw [hy] at h; exact of_decide_eq_true h
      omega
  · intro h; rw [h]

theorem mask3 (x y : Nat) (hx : x < 2^64) (hy : y < 2^64) :
    (x ^^^ y) &&& lm3 = 0 ↔
      (x / 2^18 % 2 = y / 2^18 % 2 ∧ x / 2^44 % 2 = y / 2^44 % 2 ∧ x / 2^62 % 2 = y / 2^62 % 2) := by
  rw [← tb_eq, ← tb_eq, ← tb_eq]
  have hb (i : Nat) (hi : lm3.testBit i = true) (h : (x ^^^ y) &&& lm3 = 0) : x.testBit i = y.testBit i := by
    have := congrArg (fun z => z.testBit i) h
    simp only [Nat.testBit_and, Nat.testBit_xor, hi, Bool.and_true, Nat.zero_testBit] at this
    revert this
    cases x.testBit i <;> cases y.testBit i <;> simp
  constructor
  · intro h
    exact ⟨hb 18 (by decide) h, hb 44 (by decide) h, hb 62 (by decide) h⟩
  · rintro ⟨h1, h2, h3⟩
    apply Nat.eq_of_testBit_eq
    intro j
    rw [Nat.testBit_and, Nat.testBit_xor, Nat.zero_testBit]
    by_cases hj : j < 64
    · rw [lm3_bits j hj]
      by_cases e18 : j = 18
      · subst e18; rw [h1]; simp
      by_cases e44 : j = 44
      · subst e44; rw [h2]; simp
      by_cases e62 : j = 62
      · subst e62; rw [h3]; simp
      have : (j == 18 || j == 44 || j == 62) = false := by
        simp [e18, e44, e62]
      rw [this, Bool.and_false]
    · have : lm3.testBit j = false :=
        Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (show lm3 < 2^64 by decide) (Nat.pow_le_pow_right (by decide) (by omega)))
      rw [this, Bool.and_false]

/-! One lane. -/

theorem lane_lt (fB fA fC : Nat) (hB : fB < 2^18) (hA : fA < 2^18) (hC : fC < 2^18) :
    la + lane3 fB fA fC < 2^64 := by
  unfold la lane3; simp only [Nat.reducePow]; omega

theorem lane_in (fB fA fC : Nat) (h : InR fB ∧ InR fA ∧ InR fC) :
    la + lane3 fB fA fC ≤ lb ∧ ((lb - (la + lane3 fB fA fC)) ^^^ (la + lane3 fB fA fC)) &&& lm3 = 0 := by
  obtain ⟨⟨b1, b2⟩, ⟨a1, a2⟩, ⟨c1, c2⟩⟩ := h
  simp only [Nat.reducePow] at b2 a2 c2
  have hle : la + lane3 fB fA fC ≤ lb := by unfold la lb lane3; simp only [Nat.reducePow]; omega
  refine ⟨hle, ?_⟩
  rw [mask3 _ _ (by unfold lb; omega) (lane_lt _ _ _ (by omega) (by omega) (by omega))]
  unfold la lb lane3
  simp only [Nat.reducePow]
  omega

theorem lane_out (fB fA fC : Nat) (hB : fB < 2^18) (hA : fA < 2^18) (hC : fC < 2^18)
    (h : ¬ (InR fB ∧ InR fA ∧ InR fC)) :
    (((lb + 2^64 - (la + lane3 fB fA fC)) % 2^64) ^^^ (la + lane3 fB fA fC)) &&& lm3 ≠ 0 := by
  intro h0
  rw [mask3 _ _ (Nat.mod_lt _ (by decide)) (lane_lt _ _ _ hB hA hC)] at h0
  obtain ⟨e18, e44, e62⟩ := h0
  unfold la lb lane3 at e18 e44 e62
  simp only [Nat.reducePow] at e18 e44 e62 hB hA hC
  unfold InR at h
  simp only [Nat.reducePow] at h
  by_cases gB : 79 ≤ fB ∧ fB ≤ 262065
  · by_cases gA : 79 ≤ fA ∧ fA ≤ 262065
    · have gC : ¬ (79 ≤ fC ∧ fC ≤ 262065) := fun gC => h ⟨gB, gA, gC⟩
      clear e18 e44 h
      by_cases lC : fC < 79
      · omega
      · omega
    · clear e18 e62 h
      by_cases lA : fA < 79
      · omega
      · omega
  · clear e44 e62 h
    by_cases lB : fB < 79
    · omega
    · omega

/-- The last block: one field per lane, at bit 0. -/
theorem laneL_lt (f : Nat) (hf : f < 2^18) : lal + f < 2^64 := by
  unfold lal; simp only [Nat.reducePow]; omega

theorem laneL_in (f : Nat) (h : InR f) : lal + f ≤ lbl ∧ ((lbl - (lal + f)) ^^^ (lal + f)) &&& lm3 = 0 := by
  obtain ⟨h1, h2⟩ := h
  simp only [Nat.reducePow] at h2
  have hle : lal + f ≤ lbl := by unfold lal lbl; omega
  refine ⟨hle, ?_⟩
  rw [mask3 _ _ (by unfold lbl; omega) (laneL_lt _ (by simp only [Nat.reducePow]; omega))]
  unfold lal lbl
  omega

theorem laneL_out (f : Nat) (hf : f < 2^18) (h : ¬ InR f) :
    (((lbl + 2^64 - (lal + f)) % 2^64) ^^^ (lal + f)) &&& lm3 ≠ 0 := by
  intro h0
  rw [mask3 _ _ (Nat.mod_lt _ (by decide)) (laneL_lt _ hf)] at h0
  obtain ⟨e18, e44, e62⟩ := h0
  unfold lal lbl at e18 e44 e62
  unfold InR at h
  simp only [Nat.reducePow] at e18 e44 e62 hf h
  omega

/-! The chain of lanes. -/

/-- The lanes f 0, ..., f (n-1), lowest first. -/
def catF (f : Nat → Nat) : Nat → Nat
  | 0 => 0
  | n+1 => f 0 + 2^64 * catF (fun i => f (i + 1)) n

theorem catF_lt (f : Nat → Nat) (n : Nat) (h : ∀ i, i < n → f i < 2^64) : catF f n < 2^(64 * n) := by
  induction n generalizing f with
  | zero => simp [catF]
  | succ n ih =>
    have h0 := h 0 (by omega)
    have hr := ih (fun i => f (i + 1)) (fun i hi => h (i + 1) (by omega))
    show f 0 + 2^64 * catF (fun i => f (i + 1)) n < 2^(64 * (n + 1))
    rw [show 64 * (n + 1) = 64 + 64 * n by omega, Nat.pow_add]
    have : 2^64 * (catF (fun i => f (i + 1)) n + 1) ≤ 2^64 * 2^(64 * n) := Nat.mul_le_mul_left _ (by omega)
    rw [Nat.mul_add, Nat.mul_one] at this
    omega

theorem split64 (g h m X Y Z : Nat) (hg : g < 2^64) (hh : h < 2^64) (hm : m < 2^64) :
    ((g + 2^64 * X) ^^^ (h + 2^64 * Y)) &&& (m + 2^64 * Z) = ((g ^^^ h) &&& m) + 2^64 * ((X ^^^ Y) &&& Z) := by
  have hgh : g ^^^ h < 2^64 := Nat.xor_lt_two_pow hg hh
  have hx : (g + 2^64 * X) ^^^ (h + 2^64 * Y) = (g ^^^ h) + 2^64 * (X ^^^ Y) := by
    apply Nat.eq_of_testBit_eq
    intro j
    rw [Nat.testBit_xor, Nat.add_comm g, Nat.add_comm h, Nat.add_comm (g ^^^ h),
      Nat.testBit_two_pow_mul_add _ hg, Nat.testBit_two_pow_mul_add _ hh, Nat.testBit_two_pow_mul_add _ hgh]
    by_cases hj : j < 64
    · simp only [hj, if_true, Nat.testBit_xor]
    · simp only [hj, if_false, Nat.testBit_xor]
  rw [hx]
  exact Dec.and_split _ _ _ _ 64 hgh hm

/-- Over n lanes: the masked D XOR S vanishes exactly when every lane is good. -/
theorem chainN (n : Nat) : ∀ (S B M : Nat → Nat) (G : Nat → Prop),
    (∀ i, i < n → S i < 2^64 ∧ B i < 2^64 ∧ M i < 2^64) →
    (∀ i, i < n → (G i → S i ≤ B i ∧ ((B i - S i) ^^^ S i) &&& M i = 0) ∧
      (¬ G i → (((B i + 2^64 - S i) % 2^64) ^^^ S i) &&& M i ≠ 0)) →
    ((((catF B n + 2^(64 * n) - catF S n) % 2^(64 * n)) ^^^ catF S n) &&& catF M n = 0 ↔ ∀ i, i < n → G i) := by
  induction n with
  | zero =>
    intro S B M G _ _
    simp [catF]
  | succ n ih =>
    intro S B M G hb hl
    obtain ⟨s0, b0, m0⟩ := hb 0 (by omega)
    have ih' := ih (fun i => S (i + 1)) (fun i => B (i + 1)) (fun i => M (i + 1)) (fun i => G (i + 1))
      (fun i hi => hb (i + 1) (by omega)) (fun i hi => hl (i + 1) (by omega))
    have hX := catF_lt (fun i => B (i + 1)) n (fun i hi => (hb (i + 1) (by omega)).2.1)
    have hY := catF_lt (fun i => S (i + 1)) n (fun i hi => (hb (i + 1) (by omega)).1)
    have eS : catF S (n + 1) = S 0 + 2^64 * catF (fun i => S (i + 1)) n := rfl
    have eB : catF B (n + 1) = B 0 + 2^64 * catF (fun i => B (i + 1)) n := rfl
    have eM : catF M (n + 1) = M 0 + 2^64 * catF (fun i => M (i + 1)) n := rfl
    rw [eS, eB, eM, show 64 * (n + 1) = 64 + 64 * n by omega, Nat.pow_add]
    generalize catF (fun i => B (i + 1)) n = X at hX ih' ⊢
    generalize catF (fun i => S (i + 1)) n = Y at hY ih' ⊢
    generalize catF (fun i => M (i + 1)) n = Z at ih' ⊢
    generalize hP : 2^(64 * n) = P at hX hY ih'
    have hP0 : 0 < P := by rw [← hP]; exact Nat.two_pow_pos _
    have hTY : 2^64 * Y + 2^64 ≤ 2^64 * P := by
      have := Nat.mul_le_mul_left (2^64) (show Y + 1 ≤ P by omega)
      rwa [Nat.mul_add, Nat.mul_one] at this
    have hTX : 2^64 * X < 2^64 * P := Nat.mul_lt_mul_of_pos_left hX (by decide)
    have hTP : 2^64 * (X + P - Y) = 2^64 * X + 2^64 * P - 2^64 * Y := by rw [Nat.mul_sub, Nat.mul_add]
    have hTP1 : 2^64 * (X + P - Y - 1) = 2^64 * X + 2^64 * P - 2^64 * Y - 2^64 := by
      rw [Nat.mul_sub, Nat.mul_sub, Nat.mul_add, Nat.mul_one]
    by_cases g0 : G 0
    · obtain ⟨hle, hz⟩ := (hl 0 (by omega)).1 g0
      have e : (B 0 + 2^64 * X + 2^64 * P - (S 0 + 2^64 * Y)) % (2^64 * P) =
          (B 0 - S 0) + 2^64 * ((X + P - Y) % P) := by
        rw [← Dec.mod_split _ _ _ _ (by omega) hP0, hTP]
        congr 1
        generalize 2^64 * X = tx at *
        generalize 2^64 * P = tp at *
        generalize 2^64 * Y = ty at *
        omega
      rw [e, split64 _ _ _ _ _ _ (by omega) s0 m0, hz, Nat.zero_add]
      constructor
      · intro h i hi
        have h' : ((((X + P - Y) % P) ^^^ Y) &&& Z) = 0 := by
          rcases Nat.mul_eq_zero.mp h with h | h
          · exact absurd h (by decide)
          · exact h
        rcases i with _ | i
        · exact g0
        · exact (ih'.mp h') i (by omega)
      · intro h
        rw [ih'.mpr (fun i hi => h (i + 1) (by omega)), Nat.mul_zero]
    · have hne := (hl 0 (by omega)).2 g0
      have e : (B 0 + 2^64 * X + 2^64 * P - (S 0 + 2^64 * Y)) % (2^64 * P) =
          (B 0 + 2^64 - S 0) % 2^64 + 2^64 * ((B 0 + 2^64 * X + 2^64 * P - (S 0 + 2^64 * Y)) % (2^64 * P) / 2^64) := by
        have h1 := Nat.mod_add_div ((B 0 + 2^64 * X + 2^64 * P - (S 0 + 2^64 * Y)) % (2^64 * P)) (2^64)
        rw [Nat.mod_mod_of_dvd _ (Nat.dvd_mul_right _ _)] at h1
        have h2 : (B 0 + 2^64 * X + 2^64 * P - (S 0 + 2^64 * Y)) % 2^64 = (B 0 + 2^64 - S 0) % 2^64 := by
          have : B 0 + 2^64 * X + 2^64 * P - (S 0 + 2^64 * Y) = (B 0 + 2^64 - S 0) + 2^64 * (X + P - Y - 1) := by
            rw [hTP1]
            generalize 2^64 * X = tx at *
            generalize 2^64 * P = tp at *
            generalize 2^64 * Y = ty at *
            omega
          rw [this, Nat.add_mul_mod_self_left]
        rw [h2] at h1
        omega
      rw [e, split64 _ _ _ _ _ _ (Nat.mod_lt _ (by decide)) s0 m0]
      constructor
      · intro h
        exfalso
        apply hne
        omega
      · intro h; exact absurd (h 0 (by omega)) g0

theorem catF4 (f : Nat → Nat) : catF f 4 = pk (f 0) (f 1) (f 2) (f 3) := by
  simp only [catF, pk, Nat.reduceAdd]; omega

end MLDSA.KS.L5e
