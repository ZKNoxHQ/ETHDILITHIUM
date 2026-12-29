/- SPDX-License-Identifier: MIT
   L23d: the norm check of `unpack` on one window: bits 18, 36 and 54 of every lane of
   (g + C1) XOR (C2 − g) are all 0 iff every field of g is in [79, 262065] (`win_bad`, `tail_bad`), and the lazy
   lanes q + γ1 − f of the stored words (`zq_lanes`). -/
import L23d.Sub
set_option autoImplicit false

namespace L23d
open MLDSA.KS MLDSA.KS.Evm L21c

def c1 : Nat := 0x7ffb0ffec3ffb1
def c2 : Nat := 0x3ffb1ffec7ffb1
def t1 : Nat := 0x8000100003ffb1
def zq : Nat := 0x81e001
def MASK : Nat := 0x40001000040000004000100004000000400010000400000040001000040000
def M18 : Nat := 0x3ffff000000000003ffff000000000003ffff000000000003ffff

theorem C1_eq : (0x7ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1 : Nat) = H4 c1 c1 c1 c1 := by
  decide
theorem C2_eq : (0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1 : Nat) = H4 c2 c2 c2 c2 := by
  decide
theorem T1_eq : (0x8000100003ffb1008000100003ffb1008000100003ffb1008000100003ffb1 : Nat) = H4 t1 t1 t1 t1 := by
  decide
theorem ZQ_eq : (0x81e001000000000081e001000000000081e001000000000081e001 : Nat) = H4 zq zq zq zq := by decide

def good (f : Nat) : Prop := 79 ≤ f ∧ f ≤ 262065

/-- One lane of the check, three fields. -/
theorem lane_iso (f0 f1 f2 : Nat) (h0 : f0 < 2 ^ 18) (h1 : f1 < 2 ^ 18) (h2 : f2 < 2 ^ 18) :
    ((f0 + 2 ^ 18 * f1 + 2 ^ 36 * f2 + c1) / 2 ^ 18 % 2 = (c2 + 2 ^ 64 - (f0 + 2 ^ 18 * f1 + 2 ^ 36 * f2)) % 2 ^ 64 / 2 ^ 18 % 2 ∧
     (f0 + 2 ^ 18 * f1 + 2 ^ 36 * f2 + c1) / 2 ^ 36 % 2 = (c2 + 2 ^ 64 - (f0 + 2 ^ 18 * f1 + 2 ^ 36 * f2)) % 2 ^ 64 / 2 ^ 36 % 2 ∧
     (f0 + 2 ^ 18 * f1 + 2 ^ 36 * f2 + c1) / 2 ^ 54 % 2 = (c2 + 2 ^ 64 - (f0 + 2 ^ 18 * f1 + 2 ^ 36 * f2)) % 2 ^ 64 / 2 ^ 54 % 2) ↔
    (good f0 ∧ good f1 ∧ good f2) := by
  unfold good c1 c2
  omega

theorem lane_le (f0 f1 f2 : Nat) (h : good f0 ∧ good f1 ∧ good f2) : f0 + 2 ^ 18 * f1 + 2 ^ 36 * f2 ≤ c2 := by
  unfold good at h; unfold c2; omega

/-- One lane of the tail check, one field. -/
theorem lane_isoT (f : Nat) (h0 : f < 2 ^ 18) :
    ((f + t1) / 2 ^ 18 % 2 = (c2 + 2 ^ 64 - f) % 2 ^ 64 / 2 ^ 18 % 2 ∧
     (f + t1) / 2 ^ 36 % 2 = (c2 + 2 ^ 64 - f) % 2 ^ 64 / 2 ^ 36 % 2 ∧
     (f + t1) / 2 ^ 54 % 2 = (c2 + 2 ^ 64 - f) % 2 ^ 64 / 2 ^ 54 % 2) ↔ good f := by
  unfold good t1 c2
  omega

theorem testBit_lane (x l p : Nat) (hp : p < 64) : x.testBit (64 * l + p) = (lane x l).testBit p := by
  unfold lane
  rw [Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  simp [hp, Nat.add_comm]

theorem mask_bits : ∀ i, i < 256 → MASK.testBit i = (i % 64 == 18 || i % 64 == 36 || i % 64 == 54) := by
  decide +kernel

theorem mask_zero (B : Nat) : B &&& MASK = 0 ↔ ∀ l, l < 4 →
    B.testBit (64 * l + 18) = false ∧ B.testBit (64 * l + 36) = false ∧ B.testBit (64 * l + 54) = false := by
  constructor
  · intro h l hl
    have hb : ∀ i, i < 256 → MASK.testBit i = true → B.testBit i = false := fun i hi hm => by
      have := congrArg (fun n => n.testBit i) h
      simp only [Nat.testBit_and, Nat.zero_testBit, hm, Bool.and_true] at this
      exact this
    refine ⟨hb _ (by omega) ?_, hb _ (by omega) ?_, hb _ (by omega) ?_⟩ <;> rw [mask_bits _ (by omega)] <;> simp <;> omega
  · intro h
    apply Nat.eq_of_testBit_eq
    intro i
    rw [Nat.testBit_and, Nat.zero_testBit]
    by_cases hi : i < 256
    · rw [mask_bits i hi]
      by_cases hm : (i % 64 == 18 || i % 64 == 36 || i % 64 == 54) = true
      · simp only [Bool.or_eq_true, beq_iff_eq] at hm
        have hl : i / 64 < 4 := by omega
        obtain ⟨a, b, c⟩ := h (i / 64) hl
        rcases hm with (hm | hm) | hm
        · rw [show i = 64 * (i / 64) + 18 by omega, a]; simp
        · rw [show i = 64 * (i / 64) + 36 by omega, b]; simp
        · rw [show i = 64 * (i / 64) + 54 by omega, c]; simp
      · simp only [Bool.not_eq_true] at hm; rw [hm]; simp
    · have hM : MASK < 2 ^ i := Nat.lt_of_lt_of_le (show MASK < 2 ^ 256 by decide)
        (Nat.pow_le_pow_right (by decide) (by omega))
      rw [Nat.testBit_lt_two_pow hM]
      simp

theorem bit_eq_iff (a b p : Nat) : (a ^^^ b).testBit p = false ↔ a / 2 ^ p % 2 = b / 2 ^ p % 2 := by
  rw [Nat.testBit_xor, Nat.testBit_eq_decide_div_mod_eq, Nat.testBit_eq_decide_div_mod_eq]
  have ha := Nat.mod_two_eq_zero_or_one (a / 2 ^ p)
  have hb := Nat.mod_two_eq_zero_or_one (b / 2 ^ p)
  constructor
  · intro h; rcases ha with e | e <;> rcases hb with e' | e' <;> simp_all
  · intro h; rw [h]; simp

/-- The lanes of an addition without carries. -/
theorem add_H4 (a0 a1 a2 a3 b0 b1 b2 b3 : Nat) :
    H4 a0 a1 a2 a3 + H4 b0 b1 b2 b3 = H4 (a0 + b0) (a1 + b1) (a2 + b2) (a3 + b3) := by
  unfold H4; rw [Nat.mul_add, Nat.mul_add, Nat.mul_add, Nat.mul_add, Nat.mul_add, Nat.mul_add]; omega

end L23d

namespace L23d
open MLDSA.KS MLDSA.KS.Evm L21c

/-- The three checked bits of one lane agree. -/
def BitsEq (a b : Nat) : Prop :=
  a / 2 ^ 18 % 2 = b / 2 ^ 18 % 2 ∧ a / 2 ^ 36 % 2 = b / 2 ^ 36 % 2 ∧ a / 2 ^ 54 % 2 = b / 2 ^ 54 % 2

theorem check_lanes (A Bs : Nat) :
    wand (wxor A Bs) MASK = 0 ↔ ∀ l, l < 4 → BitsEq (lane A l) (lane Bs l) := by
  unfold wand wxor
  rw [mask_zero]
  have e : ∀ l p, p < 64 → (A ^^^ Bs).testBit (64 * l + p) = (lane A l ^^^ lane Bs l).testBit p := fun l p hp => by
    rw [Nat.testBit_xor, Nat.testBit_xor, testBit_lane _ _ _ hp, testBit_lane _ _ _ hp]
  unfold BitsEq
  simp only [e _ _ (show 18 < 64 by decide), e _ _ (show 36 < 64 by decide), e _ _ (show 54 < 64 by decide),
    bit_eq_iff]

/-- The value of a window: lane l holds fields l, l + 8, l + 4 at bits 0, 18, 36. -/
def GW (F : Nat → Nat) (l : Nat) : Nat := F l + 2 ^ 18 * F (l + 8) + 2 ^ 36 * F (l + 4)

theorem GW_lt (F : Nat → Nat) (hF : ∀ f, f < 12 → F f < 2 ^ 18) (l : Nat) (hl : l < 4) : GW F l < 2 ^ 54 := by
  unfold GW
  have := hF l (by omega); have := hF (l + 8) (by omega); have := hF (l + 4) (by omega)
  omega

/-- **The norm check of a window.** -/
theorem win_bad (F : Nat → Nat) (hF : ∀ f, f < 12 → F f < 2 ^ 18) :
    wand (wxor (wadd (H4 (GW F 0) (GW F 1) (GW F 2) (GW F 3))
        0x7ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1)
      (wsub 0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1
        (H4 (GW F 0) (GW F 1) (GW F 2) (GW F 3)))) MASK = 0 ↔ ∀ f, f < 12 → good (F f) := by
  have g0 := GW_lt F hF 0 (by decide); have g1 := GW_lt F hF 1 (by decide)
  have g2 := GW_lt F hF 2 (by decide); have g3 := GW_lt F hF 3 (by decide)
  have hc1 : c1 < 2 ^ 55 := by decide
  have hc2 : c2 < 2 ^ 64 := by decide
  rw [C1_eq, C2_eq, check_lanes]
  have hA : wadd (H4 (GW F 0) (GW F 1) (GW F 2) (GW F 3)) (H4 c1 c1 c1 c1) =
      H4 (GW F 0 + c1) (GW F 1 + c1) (GW F 2 + c1) (GW F 3 + c1) := by
    unfold wadd W
    rw [add_H4, Nat.mod_eq_of_lt (lt_H4 _ _ _ _ (by omega) (by omega) (by omega) (by omega))]
  rw [hA]
  obtain ⟨a0, a1, a2, a3⟩ := lane_H4 _ _ _ _ (show GW F 0 + c1 < 2 ^ 64 by omega) (show GW F 1 + c1 < 2 ^ 64 by omega)
    (show GW F 2 + c1 < 2 ^ 64 by omega) (show GW F 3 + c1 < 2 ^ 64 by omega)
  obtain ⟨b0, b1, b2, b3⟩ := sub4 c2 _ _ _ _ hc2 (show GW F 0 < 2 ^ 64 by omega) (show GW F 1 < 2 ^ 64 by omega)
    (show GW F 2 < 2 ^ 64 by omega) (show GW F 3 < 2 ^ 64 by omega)
  have iso : ∀ l, l < 4 → (BitsEq (GW F l + c1) ((c2 + 2 ^ 64 - GW F l) % 2 ^ 64) ↔
      good (F l) ∧ good (F (l + 8)) ∧ good (F (l + 4))) := fun l hl => by
    unfold BitsEq GW
    exact lane_iso _ _ _ (hF l (by omega)) (hF (l + 8) (by omega)) (hF (l + 4) (by omega))
  have le : ∀ l, l < 4 → good (F l) ∧ good (F (l + 8)) ∧ good (F (l + 4)) → GW F l ≤ c2 := fun l _ h => by
    unfold GW; exact lane_le _ _ _ h
  have all : (∀ f, f < 12 → good (F f)) ↔ ∀ l, l < 4 → good (F l) ∧ good (F (l + 8)) ∧ good (F (l + 4)) := by
    constructor
    · intro h l hl; exact ⟨h l (by omega), h (l + 8) (by omega), h (l + 4) (by omega)⟩
    · intro h f hf
      by_cases h1 : f < 4
      · exact (h f h1).1
      · by_cases h2 : f < 8
        · have := (h (f - 4) (by omega)).2.2; rwa [show f - 4 + 4 = f by omega] at this
        · have := (h (f - 8) (by omega)).2.1; rwa [show f - 8 + 8 = f by omega] at this
  rw [all]
  constructor
  · intro h
    have l0 := (iso 0 (by decide)).mp (by have := h 0 (by decide); rwa [a0, b0] at this)
    have l1 := (iso 1 (by decide)).mp (by have := h 1 (by decide); rwa [a1, b1 (le 0 (by decide) l0)] at this)
    have l2 := (iso 2 (by decide)).mp (by
      have := h 2 (by decide); rwa [a2, b2 (le 0 (by decide) l0) (le 1 (by decide) l1)] at this)
    have l3 := (iso 3 (by decide)).mp (by
      have := h 3 (by decide)
      rwa [a3, b3 (le 0 (by decide) l0) (le 1 (by decide) l1) (le 2 (by decide) l2)] at this)
    intro l hl
    rcases (by omega : l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3) with e | e | e | e <;> subst e <;> assumption
  · intro h l hl
    have e0 := le 0 (by decide) (h 0 (by decide))
    have e1 := le 1 (by decide) (h 1 (by decide))
    have e2 := le 2 (by decide) (h 2 (by decide))
    rcases (by omega : l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3) with e | e | e | e <;> subst e
    · rw [a0, b0]; exact (iso 0 (by decide)).mpr (h 0 (by decide))
    · rw [a1, b1 e0]; exact (iso 1 (by decide)).mpr (h 1 (by decide))
    · rw [a2, b2 e0 e1]; exact (iso 2 (by decide)).mpr (h 2 (by decide))
    · rw [a3, b3 e0 e1 e2]; exact (iso 3 (by decide)).mpr (h 3 (by decide))

/-- **The norm check of the tail window** (one field per lane). -/
theorem tail_bad (T : Nat → Nat) (hT : ∀ l, l < 4 → T l < 2 ^ 18) :
    wand (wxor (wadd (H4 (T 0) (T 1) (T 2) (T 3))
        0x8000100003ffb1008000100003ffb1008000100003ffb1008000100003ffb1)
      (wsub 0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1
        (H4 (T 0) (T 1) (T 2) (T 3)))) MASK = 0 ↔ ∀ l, l < 4 → good (T l) := by
  have g0 := hT 0 (by decide); have g1 := hT 1 (by decide)
  have g2 := hT 2 (by decide); have g3 := hT 3 (by decide)
  have ht1 : t1 < 2 ^ 56 := by decide
  have hc2 : c2 < 2 ^ 64 := by decide
  have hc2' : 2 ^ 18 ≤ c2 := by decide
  rw [T1_eq, C2_eq, check_lanes]
  have hA : wadd (H4 (T 0) (T 1) (T 2) (T 3)) (H4 t1 t1 t1 t1) = H4 (T 0 + t1) (T 1 + t1) (T 2 + t1) (T 3 + t1) := by
    unfold wadd W
    rw [add_H4, Nat.mod_eq_of_lt (lt_H4 _ _ _ _ (by omega) (by omega) (by omega) (by omega))]
  rw [hA]
  obtain ⟨a0, a1, a2, a3⟩ := lane_H4 _ _ _ _ (show T 0 + t1 < 2 ^ 64 by omega) (show T 1 + t1 < 2 ^ 64 by omega)
    (show T 2 + t1 < 2 ^ 64 by omega) (show T 3 + t1 < 2 ^ 64 by omega)
  obtain ⟨b0, b1, b2, b3⟩ := sub4 c2 _ _ _ _ hc2 (show T 0 < 2 ^ 64 by omega) (show T 1 < 2 ^ 64 by omega)
    (show T 2 < 2 ^ 64 by omega) (show T 3 < 2 ^ 64 by omega)
  have iso : ∀ l, l < 4 → (BitsEq (T l + t1) ((c2 + 2 ^ 64 - T l) % 2 ^ 64) ↔ good (T l)) := fun l hl => by
    unfold BitsEq
    exact lane_isoT _ (hT l hl)
  constructor
  · intro h l hl
    rcases (by omega : l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3) with e | e | e | e <;> subst e
    · exact (iso 0 (by decide)).mp (by have := h 0 (by decide); rwa [a0, b0] at this)
    · exact (iso 1 (by decide)).mp (by have := h 1 (by decide); rwa [a1, b1 (by omega)] at this)
    · exact (iso 2 (by decide)).mp (by have := h 2 (by decide); rwa [a2, b2 (by omega) (by omega)] at this)
    · exact (iso 3 (by decide)).mp (by
        have := h 3 (by decide); rwa [a3, b3 (by omega) (by omega) (by omega)] at this)
  · intro h l hl
    rcases (by omega : l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3) with e | e | e | e <;> subst e
    · rw [a0, b0]; exact (iso 0 (by decide)).mpr (h 0 (by decide))
    · rw [a1, b1 (by omega)]; exact (iso 1 (by decide)).mpr (h 1 (by decide))
    · rw [a2, b2 (by omega) (by omega)]; exact (iso 2 (by decide)).mpr (h 2 (by decide))
    · rw [a3, b3 (by omega) (by omega) (by omega)]; exact (iso 3 (by decide)).mpr (h 3 (by decide))

/-- **The lazy lanes**: q + γ1 − f in every lane of ZQ − A for A with four lanes below 2^18. -/
theorem zq_lanes (A : Nat) (hA : A < 2 ^ 256) (hl : ∀ l, l < 4 → lane A l < 2 ^ 18) (l : Nat) (hl4 : l < 4) :
    lane (wsub 0x81e001000000000081e001000000000081e001000000000081e001 A) l = zq - lane A l := by
  have e := H4_lanes A hA
  have h0 := hl 0 (by decide); have h1 := hl 1 (by decide); have h2 := hl 2 (by decide); have h3 := hl 3 (by decide)
  have hz : zq < 2 ^ 64 := by decide
  have hz' : 2 ^ 18 ≤ zq := by decide
  rw [ZQ_eq]
  conv => lhs; rw [e]
  obtain ⟨b0, b1, b2, b3⟩ := sub4 zq _ _ _ _ hz (show lane A 0 < 2 ^ 64 by omega) (show lane A 1 < 2 ^ 64 by omega)
    (show lane A 2 < 2 ^ 64 by omega) (show lane A 3 < 2 ^ 64 by omega)
  have m : ∀ x, x < 2 ^ 18 → (zq + 2 ^ 64 - x) % 2 ^ 64 = zq - x := fun x hx => by
    rw [show zq + 2 ^ 64 - x = (zq - x) + 2 ^ 64 * 1 by omega, Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt (by omega)]
  rcases (by omega : l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3) with e | e | e | e <;> subst e
  · rw [b0, m _ h0]
  · rw [b1 (by omega), m _ h1]
  · rw [b2 (by omega) (by omega), m _ h2]
  · rw [b3 (by omega) (by omega) (by omega), m _ h3]

end L23d
