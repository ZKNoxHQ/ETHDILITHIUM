/- SPDX-License-Identifier: MIT
   L23d: lane arithmetic of the norm check and of the lazy lanes: 256-bit words as four 64-bit lanes, ADD of a
   lane-repeated constant without carries, SUB from a lane-repeated constant with borrows only after a lane whose
   value exceeds the constant, and the in-lane check of three 18-bit fields (`lane_iso`). -/
import L21c.Kernels
set_option autoImplicit false

namespace L23d
open MLDSA.KS MLDSA.KS.Evm L21c

/-- Four lanes, least significant first. -/
def H4 (a0 a1 a2 a3 : Nat) : Nat := a0 + 2 ^ 64 * (a1 + 2 ^ 64 * (a2 + 2 ^ 64 * a3))

theorem lane_H4 (a0 a1 a2 a3 : Nat) (h0 : a0 < 2 ^ 64) (h1 : a1 < 2 ^ 64) (h2 : a2 < 2 ^ 64) (h3 : a3 < 2 ^ 64) :
    lane (H4 a0 a1 a2 a3) 0 = a0 ∧ lane (H4 a0 a1 a2 a3) 1 = a1 ∧ lane (H4 a0 a1 a2 a3) 2 = a2 ∧
      lane (H4 a0 a1 a2 a3) 3 = a3 := by
  unfold lane H4
  have p1 : (2 : Nat) ^ (64 * 1) = 2 ^ 64 := rfl
  have p2 : (2 : Nat) ^ (64 * 2) = 2 ^ 64 * 2 ^ 64 := by rw [← Nat.pow_add]
  have p3 : (2 : Nat) ^ (64 * 3) = 2 ^ 64 * 2 ^ 64 * 2 ^ 64 := by rw [← Nat.pow_add, ← Nat.pow_add]
  have d : ∀ u v, u < 2 ^ 64 → (u + 2 ^ 64 * v) / 2 ^ 64 = v := fun u v hu => by
    rw [Nat.add_mul_div_left _ _ (Nat.two_pow_pos _), Nat.div_eq_of_lt hu, Nat.zero_add]
  have m : ∀ u v, u < 2 ^ 64 → (u + 2 ^ 64 * v) % 2 ^ 64 = u := fun u v hu => by
    rw [Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt hu]
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [Nat.mul_zero, Nat.pow_zero, Nat.div_one, m _ _ h0]
  · rw [p1, d _ _ h0, m _ _ h1]
  · rw [p2, ← Nat.div_div_eq_div_mul, d _ _ h0, d _ _ h1, m _ _ h2]
  · rw [p3, ← Nat.div_div_eq_div_mul, ← Nat.div_div_eq_div_mul, d _ _ h0, d _ _ h1, d _ _ h2, Nat.mod_eq_of_lt h3]

theorem H4_lanes (x : Nat) (hx : x < 2 ^ 256) : x = H4 (lane x 0) (lane x 1) (lane x 2) (lane x 3) := by
  unfold lane H4
  have p2 : (2 : Nat) ^ (64 * 2) = 2 ^ 64 * 2 ^ 64 := by rw [← Nat.pow_add]
  have p3 : (2 : Nat) ^ (64 * 3) = 2 ^ 64 * 2 ^ 64 * 2 ^ 64 := by rw [← Nat.pow_add, ← Nat.pow_add]
  rw [show 64 * 1 = 64 from rfl, p2, p3, Nat.mul_zero, Nat.pow_zero, Nat.div_one, ← Nat.div_div_eq_div_mul,
    ← Nat.div_div_eq_div_mul, ← Nat.div_div_eq_div_mul]
  have h3 : x / 2 ^ 64 / 2 ^ 64 / 2 ^ 64 < 2 ^ 64 := by
    rw [Nat.div_div_eq_div_mul, Nat.div_div_eq_div_mul, ← Nat.pow_add, ← Nat.pow_add,
      Nat.div_lt_iff_lt_mul (Nat.two_pow_pos _), ← Nat.pow_add]; exact hx
  rw [Nat.mod_eq_of_lt h3, Nat.mod_add_div, Nat.mod_add_div, Nat.mod_add_div]

theorem lt_H4 (a0 a1 a2 a3 : Nat) (h0 : a0 < 2 ^ 64) (h1 : a1 < 2 ^ 64) (h2 : a2 < 2 ^ 64) (h3 : a3 < 2 ^ 64) :
    H4 a0 a1 a2 a3 < 2 ^ 256 := by
  unfold H4
  have : a2 + 2 ^ 64 * a3 < 2 ^ 128 := by
    have : 2 ^ 64 * a3 ≤ 2 ^ 64 * (2 ^ 64 - 1) := Nat.mul_le_mul_left _ (by omega)
    omega
  have : a1 + 2 ^ 64 * (a2 + 2 ^ 64 * a3) < 2 ^ 192 := by
    have : 2 ^ 64 * (a2 + 2 ^ 64 * a3) ≤ 2 ^ 64 * (2 ^ 128 - 1) := Nat.mul_le_mul_left _ (by omega)
    omega
  have : 2 ^ 64 * (a1 + 2 ^ 64 * (a2 + 2 ^ 64 * a3)) ≤ 2 ^ 64 * (2 ^ 192 - 1) := Nat.mul_le_mul_left _ (by omega)
  omega

/-- One lane of a subtraction. -/
theorem sub_step (c g C G K : Nat) (hc : c < 2 ^ 64) (hg : g < 2 ^ 64) (hGK : G < K) :
    ((c + 2 ^ 64 * C) + 2 ^ 64 * K - (g + 2 ^ 64 * G)) % 2 ^ 64 = (c + 2 ^ 64 - g) % 2 ^ 64 ∧
    (g ≤ c → ((c + 2 ^ 64 * C) + 2 ^ 64 * K - (g + 2 ^ 64 * G)) / 2 ^ 64 = C + K - G) := by
  by_cases h : g ≤ c
  · have e : (c + 2 ^ 64 * C) + 2 ^ 64 * K - (g + 2 ^ 64 * G) = (c - g) + 2 ^ 64 * (C + K - G) := by
      rw [Nat.mul_sub, Nat.mul_add]
      have : 2 ^ 64 * G ≤ 2 ^ 64 * C + 2 ^ 64 * K := by rw [← Nat.mul_add]; exact Nat.mul_le_mul_left _ (by omega)
      omega
    rw [e, Nat.add_mul_mod_self_left, Nat.add_mul_div_left _ _ (Nat.two_pow_pos _), Nat.div_eq_of_lt (by omega),
      Nat.zero_add, Nat.mod_eq_of_lt (by omega)]
    refine ⟨?_, fun _ => rfl⟩
    rw [show c + 2 ^ 64 - g = (c - g) + 2 ^ 64 * 1 by omega, Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt (by omega)]
  · have e : (c + 2 ^ 64 * C) + 2 ^ 64 * K - (g + 2 ^ 64 * G) = (c + 2 ^ 64 - g) + 2 ^ 64 * (C + K - G - 1) := by
      rw [Nat.mul_sub, Nat.mul_sub, Nat.mul_add, Nat.mul_one]
      have : 2 ^ 64 * G + 2 ^ 64 ≤ 2 ^ 64 * C + 2 ^ 64 * K := by
        rw [← Nat.mul_add, ← Nat.mul_succ]; exact Nat.mul_le_mul_left _ (by omega)
      omega
    rw [e, Nat.add_mul_mod_self_left]
    exact ⟨rfl, fun h' => absurd h' h⟩

theorem wsub_eq (X Y : Nat) (hY : Y < 2 ^ 256) : wsub X Y = (X + 2 ^ 256 - Y) % 2 ^ 256 := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt hY]
  congr 1; omega

theorem lane_mod (D : Nat) (l : Nat) (hl : l ≤ 3) : lane (D % 2 ^ 256) l = lane D l := by
  unfold lane
  have e : (2 : Nat) ^ 256 = 2 ^ (64 * l) * 2 ^ (256 - 64 * l) := by rw [← Nat.pow_add]; congr 1; omega
  rw [e, Nat.mod_mul_right_div_self, Nat.mod_mod_of_dvd]
  exact Nat.pow_dvd_pow 2 (by omega)

/-- **SUB from a lane-repeated constant**: lane l of c·(1,1,1,1) − Y is c − y_l modulo 2^64 when no lower lane
    of Y exceeds c. -/
theorem sub4 (c y0 y1 y2 y3 : Nat) (hc : c < 2 ^ 64) (h0 : y0 < 2 ^ 64) (h1 : y1 < 2 ^ 64) (h2 : y2 < 2 ^ 64)
    (h3 : y3 < 2 ^ 64) :
    lane (wsub (H4 c c c c) (H4 y0 y1 y2 y3)) 0 = (c + 2 ^ 64 - y0) % 2 ^ 64 ∧
    (y0 ≤ c → lane (wsub (H4 c c c c) (H4 y0 y1 y2 y3)) 1 = (c + 2 ^ 64 - y1) % 2 ^ 64) ∧
    (y0 ≤ c → y1 ≤ c → lane (wsub (H4 c c c c) (H4 y0 y1 y2 y3)) 2 = (c + 2 ^ 64 - y2) % 2 ^ 64) ∧
    (y0 ≤ c → y1 ≤ c → y2 ≤ c → lane (wsub (H4 c c c c) (H4 y0 y1 y2 y3)) 3 = (c + 2 ^ 64 - y3) % 2 ^ 64) := by
  rw [wsub_eq _ _ (lt_H4 _ _ _ _ h0 h1 h2 h3)]
  have l3 : y3 < 2 ^ 64 := h3
  have l2 : y2 + 2 ^ 64 * y3 < 2 ^ 128 := by
    have : 2 ^ 64 * y3 ≤ 2 ^ 64 * (2 ^ 64 - 1) := Nat.mul_le_mul_left _ (by omega)
    omega
  have l1 : y1 + 2 ^ 64 * (y2 + 2 ^ 64 * y3) < 2 ^ 192 := by
    have : 2 ^ 64 * (y2 + 2 ^ 64 * y3) ≤ 2 ^ 64 * (2 ^ 128 - 1) := Nat.mul_le_mul_left _ (by omega)
    omega
  have P : ∀ n : Nat, (2 : Nat) ^ (64 + n) = 2 ^ 64 * 2 ^ n := fun n => Nat.pow_add _ _ _
  unfold H4
  rw [lane_mod _ 0 (by omega), lane_mod _ 1 (by omega), lane_mod _ 2 (by omega), lane_mod _ 3 (by omega)]
  unfold lane
  rw [show (2 : Nat) ^ 256 = 2 ^ 64 * 2 ^ 192 from P 192]
  obtain ⟨s1, s1'⟩ := sub_step c y0 (c + 2 ^ 64 * (c + 2 ^ 64 * c)) (y1 + 2 ^ 64 * (y2 + 2 ^ 64 * y3)) (2 ^ 192) hc h0 l1
  refine ⟨by rw [Nat.mul_zero, Nat.pow_zero, Nat.div_one]; exact s1, fun a0 => ?_, fun a0 a1 => ?_, fun a0 a1 a2 => ?_⟩
  · rw [show 64 * 1 = 64 from rfl, s1' a0]
    rw [show (2 : Nat) ^ 192 = 2 ^ 64 * 2 ^ 128 from P 128]
    exact (sub_step c y1 (c + 2 ^ 64 * c) (y2 + 2 ^ 64 * y3) (2 ^ 128) hc h1 l2).1
  · rw [show 64 * 2 = 64 + 64 from rfl, P 64, ← Nat.div_div_eq_div_mul, s1' a0]
    rw [show (2 : Nat) ^ 192 = 2 ^ 64 * 2 ^ 128 from P 128]
    rw [(sub_step c y1 (c + 2 ^ 64 * c) (y2 + 2 ^ 64 * y3) (2 ^ 128) hc h1 l2).2 a1]
    rw [show (2 : Nat) ^ 128 = 2 ^ 64 * 2 ^ 64 from P 64]
    exact (sub_step c y2 c y3 (2 ^ 64) hc h2 l3).1
  · rw [show 64 * 3 = 64 + (64 + 64) from rfl, P (64 + 64), P 64, ← Nat.div_div_eq_div_mul,
      ← Nat.div_div_eq_div_mul, s1' a0]
    rw [show (2 : Nat) ^ 192 = 2 ^ 64 * 2 ^ 128 from P 128]
    rw [(sub_step c y1 (c + 2 ^ 64 * c) (y2 + 2 ^ 64 * y3) (2 ^ 128) hc h1 l2).2 a1]
    rw [show (2 : Nat) ^ 128 = 2 ^ 64 * 2 ^ 64 from P 64]
    rw [(sub_step c y2 c y3 (2 ^ 64) hc h2 l3).2 a2]

end L23d
