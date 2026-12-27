/- SPDX-License-Identifier: MIT
   The range check of the response decoder, on windows.

   A word is a sequence of windows, lowest first: a window of w ≥ 20 bits
   holds a field f < 2^20 in its low bits. The decoder adds the constant
   whose windows hold 2^w - 198 (2^w - 197 for the lowest one), subtracts
   the sum from the constant whose windows hold 2^20 - 394, and tests bit 19
   of every window in the AND of both words.

   window_flags: the masked AND is zero exactly when every field lies in
   [197, 2^20 - 197]. As long as the fields are in range, each addition
   carries into the next window and no subtraction borrows, so the windows
   hold f - 197 and 2^20 - 197 - f; at the first field out of range both
   have bit 19 set. -/
import MLDSA.KS.Mem

namespace MLDSA.KS.Dec

/-- A window: width, field, mask of the tested bits. -/
abbrev Win := Nat × Nat × Nat

def tot : List Win → Nat
  | [] => 0
  | p :: r => p.1 + tot r

/-- Concatenation of the windows, with digit g p in the window of p. -/
def cat (g : Win → Nat) : List Win → Nat
  | [] => 0
  | p :: r => g p + 2^p.1 * cat g r

def dF (p : Win) : Nat := p.2.1
def dA (p : Win) : Nat := 2^p.1 - 198
def dB (_ : Win) : Nat := 2^20 - 394
def dM (p : Win) : Nat := p.2.2

def Y1 (L : List Win) : Nat := (cat dF L + cat dA L + 1) % 2^(tot L)
def Y2 (L : List Win) : Nat := (cat dB L + 2^(tot L) - Y1 L) % 2^(tot L)
def flags (L : List Win) : Nat := Y1 L &&& Y2 L &&& cat dM L

def WinOK (p : Win) : Prop := 20 ≤ p.1 ∧ p.2.1 < 2^20 ∧ p.2.2 < 2^p.1 ∧ p.2.2 % 2^20 = 2^19

def InRange (p : Win) : Prop := 197 ≤ p.2.1 ∧ p.2.1 ≤ 2^20 - 197

theorem mod_split (g X P Q : Nat) (hg : g < P) (hQ : 0 < Q) : (g + P * X) % (P * Q) = g + P * (X % Q) := by
  have hr : X % Q < Q := Nat.mod_lt _ hQ
  have e : g + P * X = (g + P * (X % Q)) + (P * Q) * (X / Q) := by
    have hx : P * X = P * (Q * (X / Q) + X % Q) := by rw [Nat.div_add_mod]
    rw [hx, Nat.mul_add, ← Nat.mul_assoc]
    omega
  rw [e, Nat.add_mul_mod_self_left]
  apply Nat.mod_eq_of_lt
  have h1 : P * (X % Q) + P ≤ P * Q := by
    have : P * (X % Q + 1) ≤ P * Q := Nat.mul_le_mul_left _ (by omega)
    rw [Nat.mul_add, Nat.mul_one] at this
    exact this
  omega

theorem and_split (g h X Y w : Nat) (hg : g < 2^w) (hh : h < 2^w) :
    (g + 2^w * X) &&& (h + 2^w * Y) = (g &&& h) + 2^w * (X &&& Y) := by
  have hgh : g &&& h < 2^w := Nat.and_lt_two_pow _ hh
  apply Nat.eq_of_testBit_eq
  intro j
  rw [Nat.testBit_and, Nat.add_comm g, Nat.add_comm h, Nat.add_comm (g &&& h),
    Nat.testBit_two_pow_mul_add _ hg, Nat.testBit_two_pow_mul_add _ hh, Nat.testBit_two_pow_mul_add _ hgh]
  by_cases hj : j < w
  · simp only [hj, if_true, Nat.testBit_and]
  · simp only [hj, if_false, Nat.testBit_and]

theorem pow_split (w : Nat) (hw : 20 ≤ w) : ∃ P, 0 < P ∧ 2^w = 1048576 * P := by
  refine ⟨2^(w - 20), Nat.two_pow_pos _, ?_⟩
  rw [show (1048576 : Nat) = 2^20 from rfl, ← Nat.pow_add]
  congr 1; omega

theorem bit19 (x : Nat) : x.testBit 19 = decide (x / 524288 % 2 = 1) := by
  rw [Nat.testBit_eq_decide_div_mod_eq]

theorem cat_lt (g : Win → Nat) (L : List Win) (hg : ∀ p ∈ L, g p < 2^p.1) : cat g L < 2^(tot L) := by
  induction L with
  | nil => simp [cat, tot]
  | cons p r ih =>
    have h1 := hg p (List.mem_cons_self)
    have h2 := ih (fun q hq => hg q (List.mem_cons_of_mem _ hq))
    simp only [cat, tot, Nat.pow_add]
    have : 2^p.1 * (cat g r + 1) ≤ 2^p.1 * 2^(tot r) := Nat.mul_le_mul_left _ (by omega)
    rw [Nat.mul_add, Nat.mul_one] at this
    omega

theorem Y1_lt (L : List Win) : Y1 L < 2^(tot L) := Nat.mod_lt _ (Nat.two_pow_pos _)

/-- The low window of Y1: f - 197 modulo 2^w. -/
theorem Y1_cons (p : Win) (r : List Win) (hp : WinOK p) :
    (InRange p ∨ (197 ≤ p.2.1 ∧ True) → 197 ≤ p.2.1 → Y1 (p :: r) = (p.2.1 - 197) + 2^p.1 * Y1 r) ∧
    (p.2.1 < 197 → ∃ X, X < 2^(tot r) ∧ Y1 (p :: r) = (p.2.1 + 2^p.1 - 197) + 2^p.1 * X) := by
  obtain ⟨hw, hf, _, _⟩ := hp
  obtain ⟨P, hP, hpw⟩ := pow_split p.1 hw
  have hQ : 0 < 2^(tot r) := Nat.two_pow_pos _
  constructor
  · intro _ h197
    unfold Y1
    simp only [cat, tot, dF, dA, Nat.pow_add]
    have e : p.2.1 + 2^p.1 * cat dF r + (2^p.1 - 198 + 2^p.1 * cat dA r) + 1 =
        (p.2.1 - 197) + 2^p.1 * (cat dF r + cat dA r + 1) := by
      simp only [Nat.mul_add, Nat.mul_one]
      generalize 2^p.1 * cat dF r = a
      generalize 2^p.1 * cat dA r = b
      omega
    rw [e, mod_split _ _ _ _ (by omega) hQ]
  · intro hlt
    refine ⟨(cat dF r + cat dA r) % 2^(tot r), Nat.mod_lt _ hQ, ?_⟩
    unfold Y1
    simp only [cat, tot, dF, dA, Nat.pow_add]
    have e : p.2.1 + 2^p.1 * cat dF r + (2^p.1 - 198 + 2^p.1 * cat dA r) + 1 =
        (p.2.1 + 2^p.1 - 197) + 2^p.1 * (cat dF r + cat dA r) := by
      simp only [Nat.mul_add]
      generalize 2^p.1 * cat dF r = a
      generalize 2^p.1 * cat dA r = b
      omega
    rw [e, mod_split _ _ _ _ (by omega) hQ]

/-- Y2 when the low window of Y1 is g and its upper part X. -/
theorem Y2_low (p : Win) (r : List Win) (hp : WinOK p) (g X : Nat) (hg : g < 2^p.1) (hX : X < 2^(tot r))
    (hy : Y1 (p :: r) = g + 2^p.1 * X) :
    (g ≤ 2^20 - 394 → Y2 (p :: r) = (2^20 - 394 - g) + 2^p.1 * ((cat dB r + 2^(tot r) - X) % 2^(tot r))) ∧
    (2^20 - 394 < g → ∃ Z, Y2 (p :: r) = (2^20 - 394 + 2^p.1 - g) + 2^p.1 * Z) := by
  obtain ⟨hw, hf, _, _⟩ := hp
  obtain ⟨P, hP, hpw⟩ := pow_split p.1 hw
  have hQ : 0 < 2^(tot r) := Nat.two_pow_pos _
  constructor
  · intro hle
    unfold Y2
    rw [hy]
    simp only [cat, tot, dB, Nat.pow_add]
    have e : 2^20 - 394 + 2^p.1 * cat dB r + 2^p.1 * 2^(tot r) - (g + 2^p.1 * X) =
        (2^20 - 394 - g) + 2^p.1 * (cat dB r + 2^(tot r) - X) := by
      have hsub : 2^p.1 * (cat dB r + 2^(tot r) - X) = 2^p.1 * cat dB r + 2^p.1 * 2^(tot r) - 2^p.1 * X := by
        rw [Nat.mul_sub, Nat.mul_add]
      have hle2 : 2^p.1 * X ≤ 2^p.1 * 2^(tot r) := Nat.mul_le_mul_left _ (by omega)
      rw [hsub]
      generalize 2^p.1 * cat dB r = a at *
      generalize 2^p.1 * 2^(tot r) = c at *
      generalize 2^p.1 * X = d at *
      omega
    rw [e, mod_split _ _ _ _ (by omega) hQ]
  · intro hgt
    refine ⟨(cat dB r + 2^(tot r) - X - 1) % 2^(tot r), ?_⟩
    unfold Y2
    rw [hy]
    simp only [cat, tot, dB, Nat.pow_add]
    have hX1 : X + 1 ≤ cat dB r + 2^(tot r) := by omega
    have e : 2^20 - 394 + 2^p.1 * cat dB r + 2^p.1 * 2^(tot r) - (g + 2^p.1 * X) =
        (2^20 - 394 + 2^p.1 - g) + 2^p.1 * (cat dB r + 2^(tot r) - X - 1) := by
      have hsub : 2^p.1 * (cat dB r + 2^(tot r) - X - 1) =
          2^p.1 * cat dB r + 2^p.1 * 2^(tot r) - 2^p.1 * X - 2^p.1 := by
        rw [Nat.mul_sub, Nat.mul_sub, Nat.mul_add, Nat.mul_one]
      have hle2 : 2^p.1 * X + 2^p.1 ≤ 2^p.1 * cat dB r + 2^p.1 * 2^(tot r) := by
        have := Nat.mul_le_mul_left (2^p.1) hX1
        rw [Nat.mul_add, Nat.mul_one, Nat.mul_add] at this
        exact this
      rw [hsub]
      generalize 2^p.1 * cat dB r = a at *
      generalize 2^p.1 * 2^(tot r) = c at *
      generalize 2^p.1 * X = d at *
      omega
    rw [e, mod_split _ _ _ _ (by omega) hQ]

theorem and3_low (g h m X Y Z w : Nat) (hg : g < 2^w) (hh : h < 2^w) (hm : m < 2^w) :
    (g + 2^w * X) &&& (h + 2^w * Y) &&& (m + 2^w * Z) = (g &&& h &&& m) + 2^w * (X &&& Y &&& Z) := by
  rw [and_split g h X Y w hg hh, and_split (g &&& h) m (X &&& Y) Z w (Nat.and_lt_two_pow _ hh) hm]

/-- In range: the low windows of both words never share bit 19. -/
theorem and3_zero (g h m : Nat) (hsum : g + h = 2^20 - 394) (hm : m % 2^20 = 2^19) : g &&& h &&& m = 0 := by
  apply Nat.eq_of_testBit_eq
  intro j
  rw [Nat.testBit_and, Nat.testBit_and, Nat.zero_testBit]
  by_cases hj : j < 20
  · by_cases h19 : j = 19
    · subst h19
      rw [bit19 g, bit19 h]
      have : ¬ (g / 524288 % 2 = 1 ∧ h / 524288 % 2 = 1) := by omega
      by_cases a : g / 524288 % 2 = 1
      · have b : ¬ h / 524288 % 2 = 1 := fun b => this ⟨a, b⟩
        simp [a, b]
      · simp [a]
    · have hmj : m.testBit j = false := by
        have e : (m % 2^20).testBit j = (decide (j < 20) && m.testBit j) := Nat.testBit_mod_two_pow ..
        rw [hm, Nat.testBit_two_pow] at e
        simp only [hj, decide_true, Bool.true_and] at e
        rw [← e]
        exact decide_eq_false (fun h => h19 h.symm)
      rw [hmj, Bool.and_false]
  · have hg : g < 2^j := Nat.lt_of_lt_of_le (show g < 2^20 by omega) (Nat.pow_le_pow_right (by decide) (by omega))
    rw [Nat.testBit_lt_two_pow hg, Bool.false_and, Bool.false_and]

theorem bit19_of (x P x0 : Nat) (hx : x = 1048576 * P + x0) (h0 : x0 / 524288 % 2 = 1) :
    x.testBit 19 = true := by
  rw [bit19, hx]
  exact decide_eq_true (by omega)

/-! Digits of the two words by case, for T = 2^w ≥ 2^20. -/

theorem lo_lt (f T : Nat) (hT : 1048576 ≤ T) (hf : f < 2^20) (h : 197 ≤ f) : f - 197 < T := by omega
theorem lo_lt' (f T : Nat) (hT : 1048576 ≤ T) (h : f < 197) : f + T - 197 < T := by omega
theorem in_lt (f T : Nat) (hT : 1048576 ≤ T) : 2^20 - 394 - (f - 197) < T := by omega
theorem in_le (f : Nat) (h : f ≤ 2^20 - 197) : f - 197 ≤ 2^20 - 394 := by omega
theorem in_sum (f : Nat) (h1 : 197 ≤ f) (h2 : f ≤ 2^20 - 197) :
    f - 197 + (2^20 - 394 - (f - 197)) = 2^20 - 394 := by omega
theorem hi_gt (f : Nat) (h : ¬ f ≤ 2^20 - 197) : 2^20 - 394 < f - 197 := by omega
theorem hi_lt (f T : Nat) (hT : 1048576 ≤ T) (hf : f < 2^20) (h : ¬ f ≤ 2^20 - 197) :
    2^20 - 394 + T - (f - 197) < T := by omega
theorem lo_gt (f T : Nat) (hT : 1048576 ≤ T) (h : f < 197) : 2^20 - 394 < f + T - 197 := by omega
theorem lo2_lt (f T : Nat) (hT : 1048576 ≤ T) (h : f < 197) : 2^20 - 394 + T - (f + T - 197) < T := by omega

theorem b19_hi (f : Nat) (hf : f < 2^20) (h : ¬ f ≤ 2^20 - 197) : (f - 197).testBit 19 = true :=
  bit19_of _ 0 (f - 197) (by omega) (by omega)

theorem b19_hi2 (f T P : Nat) (hT : T = 1048576 * P) (hP : 0 < P) (hf : f < 2^20) (h : ¬ f ≤ 2^20 - 197) :
    (2^20 - 394 + T - (f - 197)).testBit 19 = true :=
  bit19_of _ (P - 1) (2^20 - 394 + 1048576 - (f - 197)) (by omega) (by omega)

theorem b19_lo (f T P : Nat) (hT : T = 1048576 * P) (hP : 0 < P) (h : f < 197) :
    (f + T - 197).testBit 19 = true :=
  bit19_of _ (P - 1) (f + 1048576 - 197) (by omega) (by omega)

theorem b19_lo2 (f T : Nat) (hT : 1048576 ≤ T) (h : f < 197) :
    (2^20 - 394 + T - (f + T - 197)).testBit 19 = true :=
  bit19_of _ 0 (2^20 - 197 - f) (by omega) (by omega)

theorem m19_of (m : Nat) (h : m % 2^20 = 2^19) : m.testBit 19 = true := by
  rw [bit19]
  have := Nat.div_add_mod m (2^20)
  rw [h] at this
  exact decide_eq_true (by omega)

theorem window_flags (L : List Win) (hL : ∀ p ∈ L, WinOK p) : flags L = 0 ↔ ∀ p ∈ L, InRange p := by
  induction L with
  | nil =>
    constructor
    · intro _ p hp; cases hp
    · intro _
      show (0 + 0 + 1) % 2^0 &&& _ &&& 0 = 0
      exact Nat.and_zero _
  | cons p r ih =>
    have hp := hL p (List.mem_cons_self)
    have hr : ∀ q ∈ r, WinOK q := fun q hq => hL q (List.mem_cons_of_mem _ hq)
    have ih := ih hr
    obtain ⟨hw, hf, hm, hm19⟩ := hp
    obtain ⟨P, hP, hpw⟩ := pow_split p.1 hw
    have hT : 1048576 ≤ 2^p.1 := by rw [hpw]; omega
    have hmm : cat dM (p :: r) = p.2.2 + 2^p.1 * cat dM r := rfl
    have m19 := m19_of p.2.2 hm19
    have low19 (g h : Nat) (hg : g < 2^p.1) (hh : h < 2^p.1) (X Y : Nat) (bg : g.testBit 19 = true)
        (bh : h.testBit 19 = true) :
        ((g + 2^p.1 * X) &&& (h + 2^p.1 * Y) &&& (p.2.2 + 2^p.1 * cat dM r)).testBit 19 = true := by
      rw [and3_low _ _ _ _ _ _ _ hg hh hm, Nat.add_comm,
        Nat.testBit_two_pow_mul_add _ (Nat.lt_of_le_of_lt (Nat.and_le_right) hm), if_pos (by omega),
        Nat.testBit_and, Nat.testBit_and, m19, bg, bh]
      rfl
    by_cases hlo : 197 ≤ p.2.1
    · have y1 := (Y1_cons p r ⟨hw, hf, hm, hm19⟩).1 (Or.inr ⟨hlo, trivial⟩) hlo
      have d := Y2_low p r ⟨hw, hf, hm, hm19⟩ (p.2.1 - 197) (Y1 r) (lo_lt _ _ hT hf hlo) (Y1_lt r) y1
      by_cases hhi : p.2.1 ≤ 2^20 - 197
      · -- in range: the flags of the rest decide
        have y2 := d.1 (in_le _ hhi)
        have e : flags (p :: r) = 2^p.1 * flags r := by
          show Y1 (p :: r) &&& Y2 (p :: r) &&& cat dM (p :: r) = _
          rw [y1, y2, hmm, and3_low _ _ _ _ _ _ _ (lo_lt _ _ hT hf hlo) (in_lt _ _ hT) hm,
            and3_zero _ _ _ (in_sum _ hlo hhi) hm19, Nat.zero_add]
          rfl
        rw [e]
        constructor
        · intro h q hq
          have hz : flags r = 0 := by
            rcases Nat.mul_eq_zero.mp h with h | h
            · exact absurd h (Nat.pos_iff_ne_zero.mp (Nat.two_pow_pos _))
            · exact h
          rcases List.mem_cons.mp hq with rfl | hq
          · exact ⟨hlo, hhi⟩
          · exact ih.mp hz q hq
        · intro h
          rw [ih.mpr (fun q hq => h q (List.mem_cons_of_mem _ hq)), Nat.mul_zero]
      · -- above the range
        have hne : flags (p :: r) ≠ 0 := by
          intro h0
          obtain ⟨Z, y2⟩ := d.2 (hi_gt _ hhi)
          have hb : (flags (p :: r)).testBit 19 = true := by
            show (Y1 (p :: r) &&& Y2 (p :: r) &&& cat dM (p :: r)).testBit 19 = true
            rw [y1, y2, hmm]
            exact low19 _ _ (lo_lt _ _ hT hf hlo) (hi_lt _ _ hT hf hhi) _ _ (b19_hi _ hf hhi)
              (b19_hi2 _ _ P hpw hP hf hhi)
          rw [h0, Nat.zero_testBit] at hb
          cases hb
        constructor
        · intro h; exact absurd h hne
        · intro h; exact absurd (h p (List.mem_cons_self)).2 hhi
    · -- below the range
      have hlt : p.2.1 < 197 := by omega
      have hne : flags (p :: r) ≠ 0 := by
        intro h0
        obtain ⟨X, hX, y1⟩ := (Y1_cons p r ⟨hw, hf, hm, hm19⟩).2 hlt
        obtain ⟨Z, y2⟩ := (Y2_low p r ⟨hw, hf, hm, hm19⟩ (p.2.1 + 2^p.1 - 197) X (lo_lt' _ _ hT hlt) hX y1).2
          (lo_gt _ _ hT hlt)
        have hb : (flags (p :: r)).testBit 19 = true := by
          show (Y1 (p :: r) &&& Y2 (p :: r) &&& cat dM (p :: r)).testBit 19 = true
          rw [y1, y2, hmm]
          exact low19 _ _ (lo_lt' _ _ hT hlt) (lo2_lt _ _ hT hlt) _ _ (b19_lo _ _ P hpw hP hlt)
            (b19_lo2 _ _ hT hlt)
        rw [h0, Nat.zero_testBit] at hb
        cases hb
      constructor
      · intro h; exact absurd h hne
      · intro h; exact absurd (h p (List.mem_cons_self)).1 hlo

end MLDSA.KS.Dec
