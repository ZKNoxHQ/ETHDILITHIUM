/- SPDX-License-Identifier: MIT
   L22e: the four stores of one iteration of `_matvecRowDotMem` (L21d/PMv.lean, `mvBody_m20/m21/m40/m41`) are the
   output words `outLanes` of their packed positions, from the key words (`kw8`), the lane split of z and c and the
   in-word table words. -/
import L22e.MvLane
import L21d.PMv
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS MLDSA.KS.Inv MLDSA.KS.Evm L21d L19f
open MLDSA.KS.Evm3 (Env3)

/-- Raw lane of a packed position: four products, the offset, minus the challenge product (column 4). -/
def xr (F Z : Nat → Nat → Nat) (r i : Nat) : Nat :=
  q * 2 ^ 23 + (Z 3 r * F 3 i + (Z 2 r * F 2 i + (Z 1 r * F 1 i + Z 0 r * F 0 i))) - Z 4 r * F 4 i

/-- The cross lane (bits 64..127) of an accumulator: only its bound matters. -/
def xc (F Z : Nat → Nat → Nat) (r i r2 i2 : Nat) : Nat :=
  2 ^ 48 + ((Z 3 r * F 3 i2 + Z 3 r2 * F 3 i) + ((Z 2 r * F 2 i2 + Z 2 r2 * F 2 i) +
    ((Z 1 r * F 1 i2 + Z 1 r2 * F 1 i) + (Z 0 r * F 0 i2 + Z 0 r2 * F 0 i)))) -
    (Z 4 r * F 4 i2 + Z 4 r2 * F 4 i)

/-- The even accumulator on lane functions. -/
theorem accEF (F Z : Nat → Nat → Nat) (r i r2 i2 : Nat) (hF : ∀ j, j < 5 → F j i < q) (hF2 : ∀ j, j < 5 → F j i2 < q)
    (hZ : ∀ j, j < 5 → Z j r < q) (hZ2 : ∀ j, j < 5 → Z j r2 < q) :
    wadd DOFF (wsub (wadd (wmul (Z 3 r + 2 ^ 64 * Z 3 r2) (F 3 i + 2 ^ 64 * F 3 i2))
      (wadd (wmul (Z 2 r + 2 ^ 64 * Z 2 r2) (F 2 i + 2 ^ 64 * F 2 i2))
      (wadd (wmul (Z 1 r + 2 ^ 64 * Z 1 r2) (F 1 i + 2 ^ 64 * F 1 i2)) (wmul (Z 0 r + 2 ^ 64 * Z 0 r2) (F 0 i + 2 ^ 64 * F 0 i2)))))
      (wmul (Z 4 r + 2 ^ 64 * Z 4 r2) (F 4 i + 2 ^ 64 * F 4 i2))) =
    T3 (xr F Z r i) (xc F Z r i r2 i2) (xr F Z r2 i2) :=
  accE _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ (hZ 0 (by decide)) (hZ2 0 (by decide)) (hF 0 (by decide))
    (hF2 0 (by decide)) (hZ 1 (by decide)) (hZ2 1 (by decide)) (hF 1 (by decide)) (hF2 1 (by decide))
    (hZ 2 (by decide)) (hZ2 2 (by decide)) (hF 2 (by decide)) (hF2 2 (by decide))
    (hZ 3 (by decide)) (hZ2 3 (by decide)) (hF 3 (by decide)) (hF2 3 (by decide))
    (hZ 4 (by decide)) (hZ2 4 (by decide)) (hF 4 (by decide)) (hF2 4 (by decide))

/-- The odd accumulator on lane functions. -/
theorem accOF (F Z : Nat → Nat → Nat) (r i r2 i2 : Nat) (hF : ∀ j, j < 5 → F j i < q) (hF2 : ∀ j, j < 5 → F j i2 < q)
    (hZ : ∀ j, j < 5 → Z j r < q) (hZ2 : ∀ j, j < 5 → Z j r2 < q) :
    wadd (2 ^ 32 * DOFF) (wsub (wadd (wmul (Z 3 r + 2 ^ 64 * Z 3 r2) (2 ^ 32 * (F 3 i + 2 ^ 64 * F 3 i2)))
      (wadd (wmul (Z 2 r + 2 ^ 64 * Z 2 r2) (2 ^ 32 * (F 2 i + 2 ^ 64 * F 2 i2)))
      (wadd (wmul (Z 1 r + 2 ^ 64 * Z 1 r2) (2 ^ 32 * (F 1 i + 2 ^ 64 * F 1 i2)))
        (wmul (Z 0 r + 2 ^ 64 * Z 0 r2) (2 ^ 32 * (F 0 i + 2 ^ 64 * F 0 i2))))))
      (wmul (Z 4 r + 2 ^ 64 * Z 4 r2) (2 ^ 32 * (F 4 i + 2 ^ 64 * F 4 i2)))) =
    2 ^ 32 * T3 (xr F Z r i) (xc F Z r i r2 i2) (xr F Z r2 i2) :=
  accO _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ (hZ 0 (by decide)) (hZ2 0 (by decide)) (hF 0 (by decide))
    (hF2 0 (by decide)) (hZ 1 (by decide)) (hZ2 1 (by decide)) (hF 1 (by decide)) (hF2 1 (by decide))
    (hZ 2 (by decide)) (hZ2 2 (by decide)) (hF 2 (by decide)) (hF2 2 (by decide))
    (hZ 3 (by decide)) (hZ2 3 (by decide)) (hF 3 (by decide)) (hF2 3 (by decide))
    (hZ 4 (by decide)) (hZ2 4 (by decide)) (hF 4 (by decide)) (hF2 4 (by decide))

/-- Table field t0 (bits s..s+31) and t1 (bits 128+s..) of a table word. -/
def tf0 (P s : Nat) : Nat := P / 2 ^ s % 2 ^ 32
def tf1 (P s : Nat) : Nat := P / 2 ^ s / 2 ^ 128 % 2 ^ 32

theorem tm0 (P : Nat) : wand P 0xffffffff000000000000000000000000ffffffff = TP (tf0 P 0) (tf1 P 0) := by
  unfold tf0 tf1; rewrite [Nat.pow_zero, Nat.div_one]; exact tmask0 P

theorem tmS (P s : Nat) (hs : s < 256) :
    wand 0xffffffff000000000000000000000000ffffffff (wshr s P) = TP (tf0 P s) (tf1 P s) := tmaskS P s hs

theorem tf0_lt (P s : Nat) : tf0 P s < 2 ^ 32 := Nat.mod_lt _ (by decide)
theorem tf1_lt (P s : Nat) : tf1 P s < 2 ^ 32 := Nat.mod_lt _ (by decide)

theorem xr_lt (F Z : Nat → Nat → Nat) (r i : Nat) (hF : ∀ j, j < 5 → F j i < q) (hZ : ∀ j, j < 5 → Z j r < q) :
    xr F Z r i < 351225891356677 := by
  unfold xr
  have := pq _ _ (hZ 0 (by decide)) (hF 0 (by decide)); have := pq _ _ (hZ 1 (by decide)) (hF 1 (by decide))
  have := pq _ _ (hZ 2 (by decide)) (hF 2 (by decide)); have := pq _ _ (hZ 3 (by decide)) (hF 3 (by decide))
  unfold q; omega

theorem xr_ge (F Z : Nat → Nat → Nat) (r i : Nat) (hF : F 4 i < q) (hZ : Z 4 r < q) :
    Z 4 r * F 4 i ≤ q * 2 ^ 23 := by
  have := pq _ _ hZ hF; unfold q; omega

theorem xc_lt (F Z : Nat → Nat → Nat) (r i r2 i2 : Nat) (hF0 : ∀ j, j < 5 → F j i < q)
    (hF2 : ∀ j, j < 5 → F j i2 < q) (hZ0 : ∀ j, j < 5 → Z j r < q) (hZ2 : ∀ j, j < 5 → Z j r2 < q) :
    xc F Z r i r2 i2 < 2 ^ 51 := by
  unfold xc
  have := pq _ _ (hZ0 0 (by decide)) (hF2 0 (by decide)); have := pq _ _ (hZ0 1 (by decide)) (hF2 1 (by decide))
  have := pq _ _ (hZ0 2 (by decide)) (hF2 2 (by decide)); have := pq _ _ (hZ0 3 (by decide)) (hF2 3 (by decide))
  have := pq _ _ (hZ2 0 (by decide)) (hF0 0 (by decide)); have := pq _ _ (hZ2 1 (by decide)) (hF0 1 (by decide))
  have := pq _ _ (hZ2 2 (by decide)) (hF0 2 (by decide)); have := pq _ _ (hZ2 3 (by decide)) (hF0 3 (by decide))
  omega

theorem mod_q_lt (x : Nat) : x % q < 2 ^ 64 := Nat.lt_trans (Nat.mod_lt _ (by unfold q; decide)) (by unfold q; decide)

end L22e
