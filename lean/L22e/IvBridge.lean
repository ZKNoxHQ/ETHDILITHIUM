/- SPDX-License-Identifier: MIT
   L22e: the Nat lanes of the first loop (`zN0` .. `zN7`, IvBlk) are the values of the linear expressions
   (`zoctE`, IvForm) on the same inputs, and they are bounded as MLDSA.Phase's column inputs require (≤ 8q). -/
import L22e.IvBlk
import L22e.IvForm
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS MLDSA.KS.Inv

theorem cz (r a : Nat) (A : Int) (h : (a : Int) = A) :
    ((r * a % 8380417 : Nat) : Int) = ((Inv.res r 0 A 0 : Nat) : Int) := by
  rw [res_cast, ← h, Int.natCast_emod, Int.natCast_mul]; omega

section
variable (R : Nat → Nat) (x : Nat → Nat) (X : Nat → Int)
  (hx : ∀ i, i < 8 → x i < 8380417) (hX : ∀ i, i < 8 → X i = (x i : Int))

include hx hX

theorem e1 : (zv1 R x : Int) = Inv.res (R 0) 0 (16760834 + X 0 - X 1) 0 :=
  cz _ _ _ (by have := hx 1 (by decide); rw [hX 0 (by decide), hX 1 (by decide)]; omega)
theorem e3 : (zv3 R x : Int) = Inv.res (R 1) 0 (16760834 + X 2 - X 3) 0 :=
  cz _ _ _ (by have := hx 3 (by decide); rw [hX 2 (by decide), hX 3 (by decide)]; omega)
theorem e6 : (zv6 R x : Int) = Inv.res (R 2) 0 (16760834 + X 4 - X 5) 0 :=
  cz _ _ _ (by have := hx 5 (by decide); rw [hX 4 (by decide), hX 5 (by decide)]; omega)
theorem e9 : (zv9 R x : Int) = Inv.res (R 3) 0 (16760834 + X 6 - X 7) 0 :=
  cz _ _ _ (by have := hx 7 (by decide); rw [hX 6 (by decide), hX 7 (by decide)]; omega)
theorem e4 : (zv4 R x : Int) = Inv.res (R 5) 0 (X 0 + X 1 - (X 2 + X 3) + 33521668) 0 :=
  cz _ _ _ (by
    have := hx 2 (by decide); have := hx 3 (by decide)
    rw [hX 0 (by decide), hX 1 (by decide), hX 2 (by decide), hX 3 (by decide)]; omega)
theorem e10 : (zv10 R x : Int) = Inv.res (R 6) 0 (33521668 + (X 4 + X 5 - (X 6 + X 7))) 0 :=
  cz _ _ _ (by
    have := hx 6 (by decide); have := hx 7 (by decide)
    rw [hX 4 (by decide), hX 5 (by decide), hX 6 (by decide), hX 7 (by decide)]; omega)
theorem e5 : (zv5 R x : Int) = Inv.res (R 5) 0 (33521668 + (Inv.res (R 0) 0 (16760834 + X 0 - X 1) 0 -
    Inv.res (R 1) 0 (16760834 + X 2 - X 3) 0)) 0 :=
  cz _ _ _ (by
    rw [← e1 R x X hx hX, ← e3 R x X hx hX]
    have : zv3 R x < 8380417 := Nat.mod_lt _ (by decide)
    omega)
theorem e11 : (zv11 R x : Int) = Inv.res (R 6) 0 (33521668 + (Inv.res (R 2) 0 (16760834 + X 4 - X 5) 0 -
    Inv.res (R 3) 0 (16760834 + X 6 - X 7) 0)) 0 :=
  cz _ _ _ (by
    rw [← e6 R x X hx hX, ← e9 R x X hx hX]
    have : zv9 R x < 8380417 := Nat.mod_lt _ (by decide)
    omega)

end

/-- The lanes of the first loop are the values of its linear expressions. -/
theorem zN_eval (R : Nat → Nat) (ix : Nat → Nat) (x : Nat → Nat) (Y : Nat → Int)
    (hx : ∀ i, i < 8 → x i < 8380417) (hY : ∀ i, i < 8 → Y (ix i) = (x i : Int)) :
    (zN0 R x : Int) = (zoctE R ix 0).eval Y ∧ (zN1 R x : Int) = (zoctE R ix 1).eval Y ∧
    (zN2 R x : Int) = (zoctE R ix 2).eval Y ∧ (zN3 R x : Int) = (zoctE R ix 3).eval Y ∧
    (zN4 R x : Int) = (zoctE R ix 4).eval Y ∧ (zN5 R x : Int) = (zoctE R ix 5).eval Y ∧
    (zN6 R x : Int) = (zoctE R ix 6).eval Y ∧ (zN7 R x : Int) = (zoctE R ix 7).eval Y := by
  have hX : ∀ i, i < 8 → (fun i => Y (ix i)) i = (x i : Int) := hY
  have E1 := e1 R x _ hx hX; have E3 := e3 R x _ hx hX; have E6 := e6 R x _ hx hX; have E9 := e9 R x _ hx hX
  have E4 := e4 R x _ hx hX; have E10 := e10 R x _ hx hX; have E5 := e5 R x _ hx hX
  have E11 := e11 R x _ hx hX
  have y0 := hY 0 (by decide); have y1 := hY 1 (by decide); have y2 := hY 2 (by decide)
  have y3 := hY 3 (by decide); have y4 := hY 4 (by decide); have y5 := hY 5 (by decide)
  have y6 := hY 6 (by decide); have y7 := hY 7 (by decide)
  have z1 : zv1 R x < 8380417 := Nat.mod_lt _ (by decide)
  have z3 : zv3 R x < 8380417 := Nat.mod_lt _ (by decide)
  have z4 : zv4 R x < 8380417 := Nat.mod_lt _ (by decide)
  have z5 : zv5 R x < 8380417 := Nat.mod_lt _ (by decide)
  have z6 : zv6 R x < 8380417 := Nat.mod_lt _ (by decide)
  have z9 : zv9 R x < 8380417 := Nat.mod_lt _ (by decide)
  have z10 : zv10 R x < 8380417 := Nat.mod_lt _ (by decide)
  have z11 : zv11 R x < 8380417 := Nat.mod_lt _ (by decide)
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · show _ = (Y (ix 0) + Y (ix 1) + (Y (ix 2) + Y (ix 3))) + (Y (ix 4) + Y (ix 5) + (Y (ix 6) + Y (ix 7)))
    unfold zN0; rw [y0, y1, y2, y3, y4, y5, y6, y7]; push_cast; rfl
  · show _ = ((Inv.res (R 0) 0 (16760834 + Y (ix 0) - Y (ix 1)) 0 : Int) + Inv.res (R 1) 0 (16760834 + Y (ix 2) - Y (ix 3)) 0) +
      ((Inv.res (R 2) 0 (16760834 + Y (ix 4) - Y (ix 5)) 0 : Int) + Inv.res (R 3) 0 (16760834 + Y (ix 6) - Y (ix 7)) 0)
    unfold zN1; push_cast; rw [E1, E3, E6, E9]
  · show _ = (Inv.res (R 5) 0 (Y (ix 0) + Y (ix 1) - (Y (ix 2) + Y (ix 3)) + 33521668) 0 : Int) +
      Inv.res (R 6) 0 (33521668 + (Y (ix 4) + Y (ix 5) - (Y (ix 6) + Y (ix 7)))) 0
    unfold zN2; push_cast; rw [E4, E10]
  · show _ = (Inv.res (R 5) 0 (33521668 + (Inv.res (R 0) 0 (16760834 + Y (ix 0) - Y (ix 1)) 0 -
        Inv.res (R 1) 0 (16760834 + Y (ix 2) - Y (ix 3)) 0)) 0 : Int) +
      Inv.res (R 6) 0 (33521668 + (Inv.res (R 2) 0 (16760834 + Y (ix 4) - Y (ix 5)) 0 -
        Inv.res (R 3) 0 (16760834 + Y (ix 6) - Y (ix 7)) 0)) 0
    unfold zN3; push_cast; rw [E5, E11]
  · show _ = (Inv.res (R 4) 0 (67043336 + (Y (ix 0) + Y (ix 1) + (Y (ix 2) + Y (ix 3)) -
        (Y (ix 4) + Y (ix 5) + (Y (ix 6) + Y (ix 7))))) 0 : Int)
    exact cz _ _ _ (by
      rw [y0, y1, y2, y3, y4, y5, y6, y7]
      have := hx 4 (by decide); have := hx 5 (by decide); have := hx 6 (by decide); have := hx 7 (by decide)
      omega)
  · show _ = (Inv.res (R 4) 0 ((Inv.res (R 0) 0 (16760834 + Y (ix 0) - Y (ix 1)) 0 + Inv.res (R 1) 0 (16760834 + Y (ix 2) - Y (ix 3)) 0 -
        ((Inv.res (R 2) 0 (16760834 + Y (ix 4) - Y (ix 5)) 0 : Int) + Inv.res (R 3) 0 (16760834 + Y (ix 6) - Y (ix 7)) 0)) + 67043336) 0 : Int)
    exact cz _ _ _ (by rw [← E1, ← E3, ← E6, ← E9]; omega)
  · show _ = (Inv.res (R 4) 0 ((Inv.res (R 5) 0 (Y (ix 0) + Y (ix 1) - (Y (ix 2) + Y (ix 3)) + 33521668) 0 -
        (Inv.res (R 6) 0 (33521668 + (Y (ix 4) + Y (ix 5) - (Y (ix 6) + Y (ix 7)))) 0 : Int)) + 67043336) 0 : Int)
    exact cz _ _ _ (by rw [← E4, ← E10]; omega)
  · show _ = (Inv.res (R 4) 0 (67043336 + ((Inv.res (R 5) 0 (33521668 + (Inv.res (R 0) 0 (16760834 + Y (ix 0) - Y (ix 1)) 0 -
        Inv.res (R 1) 0 (16760834 + Y (ix 2) - Y (ix 3)) 0)) 0 : Int) -
        Inv.res (R 6) 0 (33521668 + (Inv.res (R 2) 0 (16760834 + Y (ix 4) - Y (ix 5)) 0 -
        Inv.res (R 3) 0 (16760834 + Y (ix 6) - Y (ix 7)) 0)) 0)) 0 : Int)
    exact cz _ _ _ (by rw [← E5, ← E11]; omega)

/-- Bounds of the lanes after the first loop (inputs of MLDSA.Phase's columns). -/
theorem zN_le (R : Nat → Nat) (x : Nat → Nat) (hx : ∀ i, i < 8 → x i < 8380417) :
    zN0 R x ≤ 8 * 8380417 ∧ zN1 R x ≤ 8 * 8380417 ∧ zN2 R x ≤ 8 * 8380417 ∧ zN3 R x ≤ 8 * 8380417 ∧
    zN4 R x ≤ 8 * 8380417 ∧ zN5 R x ≤ 8 * 8380417 ∧ zN6 R x ≤ 8 * 8380417 ∧ zN7 R x ≤ 8 * 8380417 := by
  have m (a : Nat) : a % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  have := hx 0 (by decide); have := hx 1 (by decide); have := hx 2 (by decide); have := hx 3 (by decide)
  have := hx 4 (by decide); have := hx 5 (by decide); have := hx 6 (by decide); have := hx 7 (by decide)
  unfold zN0 zN1 zN2 zN3 zN4 zN5 zN6 zN7 zv1 zv3 zv6 zv9 zv4 zv10 zv5 zv11
  refine ⟨by omega, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;>
  first
  | (have := m (R 0 * (16760834 + x 0 - x 1)); have := m (R 1 * (16760834 + x 2 - x 3))
     have := m (R 2 * (16760834 + x 4 - x 5)); have := m (R 3 * (16760834 + x 6 - x 7)); omega)
  | (have := m (R 5 * (x 0 + x 1 + 33521668 - (x 2 + x 3))); have := m (R 6 * (33521668 + (x 4 + x 5) - (x 6 + x 7)))
     omega)
  | (apply Nat.le_of_lt; exact Nat.lt_of_lt_of_le (m _) (by decide))
  | (have := m (R 5 * (33521668 + R 0 * (16760834 + x 0 - x 1) % 8380417 - R 1 * (16760834 + x 2 - x 3) % 8380417))
     have := m (R 6 * (33521668 + R 2 * (16760834 + x 4 - x 5) % 8380417 - R 3 * (16760834 + x 6 - x 7) % 8380417))
     omega)

end L22e
