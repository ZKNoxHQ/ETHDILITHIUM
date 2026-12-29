/- SPDX-License-Identifier: MIT
   L22c: the UseHint arithmetic of `writePhaseHint44` on one 64-bit lane. The lane holds the phase
   x = ⌊r·2^64/q⌋ + e (mod 2^64) of r < q (`PhaseLane`, −2^30 ≤ e ≤ 2^30 + 1); the code adds the bias
   ⌊2^64/88⌋ − 2^33 (plus at most one carry from the lane below), keeps the high 32 bits and multiplies by 88:
   the cell `cellOf r` = 2·HighBits + (LowBits > 0) (`code_cell`). The adjustment with the hint bit and the drop
   of the low bit give UseHint (`adj_hint`: `hintNoble .l44`), through `MLDSA.hint_eq_with_error`. -/
import MLDSA.Hint
import L21c.Kernels
set_option autoImplicit false

namespace L22c
open MLDSA

/-- The cell of r (0 ≤ cell < 88). -/
def cellOf (r : Nat) : Nat := if r = 0 then 0 else ((r - 1) / 95232 + 1) % 88

theorem cellOf_lt (r : Nat) : cellOf r < 88 := by unfold cellOf; split <;> omega

/-- The code of one lane, with a carry c from the lane below. -/
def code1 (x c : Nat) : Nat := (x + 0x02e8ba2c8ba2e8ba + c) % 2 ^ 64 / 2 ^ 32 * 88 / 2 ^ 32

theorem code1_pos (r s : Nat) (e : Int) (hr : r < 8380417) (h0 : 0 < r) (lo : -1073741824 ≤ e) (hi : e ≤ 1073741826)
    (hs : (s : Int) = (r * 2 ^ 64 / 8380417 : Nat) + e) :
    (s + 0x02e8ba2c8ba2e8ba) % 2 ^ 64 / 2 ^ 32 * 88 / 2 ^ 32 = ((r - 1) / 95232 + 1) % 88 := by
  have hb : (r - 1) / 95232 ≤ 87 := by omega
  obtain ⟨k, hk⟩ : ∃ k, k = (r - 1) / 95232 := ⟨_, rfl⟩
  rw [← hk]
  have hk1 : 95232 * k + 1 ≤ r := by omega
  have hk2 : r ≤ 95232 * k + 95232 := by omega
  obtain ⟨a, ha⟩ : ∃ a, a = r * 2 ^ 64 / 8380417 := ⟨_, rfl⟩
  rw [← ha] at hs
  have ha1 : 8380417 * a ≤ r * 2 ^ 64 := by omega
  have ha2 : r * 2 ^ 64 < 8380417 * a + 8380417 := by omega
  rcases Nat.lt_or_ge k 87 with h87 | h87
  · rw [Nat.mod_eq_of_lt (show k + 1 < 88 by omega)]
    have hsb : s + 0x02e8ba2c8ba2e8ba < 2 ^ 64 := by omega
    rw [Nat.mod_eq_of_lt hsb]
    omega
  · have hk87 : k = 87 := by omega
    subst hk87
    rw [show (87 + 1) % 88 = 0 by rfl]
    omega

/-- **The code of a phase lane is the cell**, whatever the carry (0 or 1) from the lane below. -/
theorem code_cell (r x c : Nat) (hr : r < q) (hx : L21c.PhaseLane x r) (hc : c ≤ 1) : code1 x c = cellOf r := by
  obtain ⟨e, lo, hi, hxe⟩ := hx
  unfold code1 cellOf
  unfold q at hr
  by_cases h0 : r = 0
  · subst h0
    rw [if_pos rfl]
    simp only [Nat.zero_mul, Nat.zero_div] at hxe
    omega
  · rw [if_neg h0]
    have hxa : (x : Int) = (r * 2 ^ 64 / 8380417 : Nat) + e := by
      unfold q at hxe
      have : ((r * 2 ^ 64 / 8380417 : Nat) : Int) + e ≥ 0 ∧ ((r * 2 ^ 64 / 8380417 : Nat) : Int) + e < 2 ^ 64 := by
        omega
      rw [hxe]; exact Int.emod_eq_of_lt this.1 this.2
    rw [show x + 0x02e8ba2c8ba2e8ba + c = (x + c) + 0x02e8ba2c8ba2e8ba by omega]
    exact code1_pos r (x + c) (e + c) hr (by omega) (by omega) (by omega) (by omega)

def gK (a : Nat) : Nat := (a - 8589934592) / 4294967296 * 88 / 4294967296
theorem gK_mono {a b : Nat} (h : a ≤ b) : gK a ≤ gK b :=
  Nat.div_le_div_right (Nat.mul_le_mul_right _ (Nat.div_le_div_right (Nat.sub_le_sub_right h _)))
theorem gK_table : ∀ k, k < 88 → gK ((95232 * k + 1) * 18446744073709551616 / 8380417) = k ∧
    gK ((95232 * k + 95232) * 18446744073709551616 / 8380417) = k := by decide
theorem phase_core (r k a : Nat) (hr : r < 8380417) (hk1 : 95232 * k + 1 ≤ r) (hk2 : r ≤ 95232 * k + 95232)
    (ha1 : 8380417 * a ≤ r * 18446744073709551616) (ha2 : r * 18446744073709551616 < 8380417 * a + 8380417) :
    (a - 8589934592) / 4294967296 * 88 / 4294967296 = k := by
  have hk : k < 88 := by omega
  have hA : a = r * 18446744073709551616 / 8380417 := by
    apply Nat.le_antisymm
    · exact (Nat.le_div_iff_mul_le (by decide)).2 (by rw [Nat.mul_comm]; exact ha1)
    · have e1 : (a+1) * 8380417 = 8380417 * a + 8380417 := by rw [Nat.succ_mul, Nat.mul_comm]
      have e2 : r * 18446744073709551616 < (a+1) * 8380417 := by rw [e1]; exact ha2
      exact Nat.lt_succ_iff.1 ((Nat.div_lt_iff_lt_mul (by decide)).2 e2)
  show gK a = k
  have l := gK_mono (a := (95232 * k + 1) * 18446744073709551616 / 8380417) (b := a)
    (by rw [hA]; exact Nat.div_le_div_right (Nat.mul_le_mul_right _ hk1))
  have u := gK_mono (a := a) (b := (95232 * k + 95232) * 18446744073709551616 / 8380417)
    (by rw [hA]; exact Nat.div_le_div_right (Nat.mul_le_mul_right _ hk2))
  have t := gK_table k hk
  omega

/-- The phase cell of `MLDSA.phaseCell` (bias −2^33) at error 0 is the cell before. -/
theorem phaseCell_cell (r : Nat) (hr : r < q) : phaseCell .l44 r 0 = (cellOf r + 87) % 88 := by
  unfold phaseCell cellOf
  simp only [Level.m, if_pos]
  unfold q at *
  by_cases h0 : r = 0
  · subst h0; rw [if_pos rfl]; decide
  · rw [if_neg h0]
    have hb : (r - 1) / 95232 ≤ 87 := by omega
    obtain ⟨k, hk⟩ : ∃ k, k = (r - 1) / 95232 := ⟨_, rfl⟩
    rw [← hk]
    have hk1 : 95232 * k + 1 ≤ r := by omega
    have hk2 : r ≤ 95232 * k + 95232 := by omega
    obtain ⟨a, ha⟩ : ∃ a, a = r * 18446744073709551616 / 8380417 := ⟨_, rfl⟩
    have ha1 : 8380417 * a ≤ r * 18446744073709551616 := by omega
    have ha2 : r * 18446744073709551616 < 8380417 * a + 8380417 := by omega
    have hI : ((r : Int) * 18446744073709551616 / ((8380417 : Nat) : Int)) = (a : Int) := by omega
    have hw : (((a : Int) + 0 + 18446744065119617024) % 18446744073709551616).toNat = a - 8589934592 := by omega
    rw [hI, hw, phase_core r k a hr hk1 hk2 ha1 ha2]
    omega

/-- The adjustment of `writePhaseHint44` on one lane: with the hint bit, ±2 on the cell (mod 88). -/
def adjL (f : Nat) (b : Bool) : Nat :=
  if b then
    (f + 88 + 4 * (f % 2) - 2) - 88 * ((f + 88 + 4 * (f % 2) - 2) * 187 / 2 ^ 14 % 4)
  else f

theorem adjL_table : ∀ f, f < 88 → ∀ b : Bool, adjL f b / 2 = correctCell 44 ((f + 87) % 88) b := by decide

/-- **UseHint from the cell**: the adjusted cell without its low bit is `hintNoble .l44`. -/
theorem adj_hint (r : Nat) (b : Bool) (hr : r < q) : adjL (cellOf r) b / 2 = hintNoble .l44 r b := by
  rw [adjL_table _ (cellOf_lt r) b, ← hint_eq_with_error .l44 r b 0 hr (by decide) (by decide)]
  unfold hintPhaseWithError
  rw [phaseCell_cell r hr]
  rfl

theorem adjL_lt (f : Nat) (hf : f < 88) (b : Bool) : adjL f b < 88 := by
  revert f b; decide

end L22c
