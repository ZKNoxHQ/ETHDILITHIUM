/- SPDX-License-Identifier: MIT -/
import L16a.Inverse

set_option autoImplicit false

/-!
# The inverse in two halves: junction (key contract) then `invWord` (inverse kernel)

`invWord (junction e) v u = inverse e (v + 64 u)`: with n = n0 + 8 n1 and v = a + 8 b,
rho^-((8n+1)v) = Z^(-n1 a) · rho^(-(8 n0 + 1) a) · Z^(-n0 b) · Y^(-b) (Z = rho^64, Y = rho^8).
-/

namespace L16a

open Fin.IntCast Fin.NatCast

/-- The exponent of rho^-X modulo 512. -/
def ng (X : Nat) : Nat := ((-(X : Int)) % 512).toNat

theorem sval_rhoNeg (X k : Nat) (hk : k < 4) :
    ((sval (rhoI (-(X : Int))) k : Nat) : F) = zF ^ ((2 * k + 1) * ng X) := sval_rho _ k hk

theorem sumF_blocksN (b m : Nat) (f : Nat → F) :
    sumF (b * m) f = sumF m (fun u => sumF b (fun v => f (v + b * u))) := by
  induction m with
  | zero => rfl
  | succ m ih =>
    rw [Nat.mul_succ, sumF_concat, ih, sumF_succ m]
    congr 1; exact sumF_congr _ _ _ (fun t _ => by rw [Nat.add_comm])

theorem sumF_mul_right (n : Nat) (c : F) (f : Nat → F) : sumF n f * c = sumF n (fun t => f t * c) := by
  rw [show sumF n f * c = c * sumF n f by grind, ← sumF_mul]
  exact sumF_congr _ _ _ (fun t _ => by grind)

theorem expo2 (n0 n1 v : Nat) :
    (ng (64 * n1 * (v % 8)) + ng ((8 * n0 + 1) * (v % 8)) + ng (64 * n0 * (v / 8)) + ng (8 * (v / 8))) % 512 =
      ng ((8 * (n0 + 8 * n1) + 1) * v) % 512 := by
  have hv := Nat.mod_add_div v 8
  generalize v % 8 = a at hv ⊢
  generalize v / 8 = b at hv ⊢
  subst hv
  have h1 : 64 * n1 * a = 64 * (n1 * a) := Nat.mul_assoc _ _ _
  have h2 : (8 * n0 + 1) * a = 8 * (n0 * a) + a := by grind
  have h3 : 64 * n0 * b = 64 * (n0 * b) := Nat.mul_assoc _ _ _
  have h4 : (8 * (n0 + 8 * n1) + 1) * (a + 8 * b) =
      8 * (n0 * a) + 64 * (n0 * b) + 64 * (n1 * a) + 512 * (n1 * b) + a + 8 * b := by grind
  unfold ng; rw [h1, h2, h3, h4]
  omega

theorem sval_junction (e : Nat → Elt) (n0 a k : Nat) (hn0 : n0 < 8) (hk : k < 4) :
    ((sval (junction e (n0 + 8 * a)) k : Nat) : F) =
      sumF 8 (fun n1 => ((sval (e (n0 + 8 * n1)) k : Nat) : F) * zF ^ ((2 * k + 1) * ng (64 * n1 * a))) := by
  unfold junction
  rw [sval_ssum]
  apply sumF_congr; intro n1 _
  rw [sval_smul _ _ k hk, show (n0 + 8 * a) % 8 = n0 by omega, show (n0 + 8 * a) / 8 = a by omega, sval_rhoNeg _ k hk]

/-- **The inverse kernel after the key contract's junction is the inverse of S**: word v of `invWord` of the
junction words is the element of `inverse` holding coefficients v, v + 64, v + 128, v + 192. -/
theorem invWord_junction (e : Nat → Elt) (v u : Nat) (hv : v < 64) (hu : u < 4) :
    invWord (junction e) v u = inverse e (v + 64 * u) := by
  rw [inverse_eq, show (v + 64 * u) % 64 = v by omega, show (v + 64 * u) / 64 = u by omega]
  refine ext_sval (invWord (junction e) v) (sscale (G e v) inv64) (fun u _ => smul_lt _ _ u)
    (fun u _ => sscale_lt _ _ u) (fun k hk => ?_) u hu
  have L : ((sval (invWord (junction e) v) k : Nat) : F) =
      sumF 8 (fun n0 => sumF 8 (fun n1 => ((sval (e (n0 + 8 * n1)) k : Nat) : F) *
        zF ^ ((2 * k + 1) * ng (64 * n1 * (v % 8))) * (zF ^ ((2 * k + 1) * ng ((8 * n0 + 1) * (v % 8))) * (inv64 : F)) *
        zF ^ ((2 * k + 1) * ng (64 * n0 * (v / 8))) * zF ^ ((2 * k + 1) * ng (8 * (v / 8))))) := by
    unfold invWord invPre
    rw [sval_smul _ _ k hk, sval_ssum, sval_rhoNeg _ k hk, sumF_mul_right]
    apply sumF_congr; intro n0 hn0
    rw [sval_smul _ _ k hk, sval_smul _ _ k hk, sval_rhoNeg _ k hk, Nat.add_comm n0, invTw, sval_sscale,
      sval_rhoNeg _ k hk, show 8 * (v % 8) + n0 = n0 + 8 * (v % 8) by omega, sval_junction e n0 _ k hn0 hk,
      sumF_mul_right, sumF_mul_right, sumF_mul_right]
  have R : ((sval (sscale (G e v) inv64) k : Nat) : F) =
      sumF 8 (fun n0 => sumF 8 (fun n1 => ((sval (e (n0 + 8 * n1)) k : Nat) : F) *
        zF ^ ((2 * k + 1) * ng ((8 * (n0 + 8 * n1) + 1) * v)) * (inv64 : F))) := by
    unfold G
    rw [sval_sscale, sval_ssum, show (64 : Nat) = 8 * 8 from rfl, sumF_blocksN, sumF_comm, sumF_mul_right]
    apply sumF_congr; intro n0 _
    rw [sumF_mul_right]
    apply sumF_congr; intro n1 _
    rw [sval_smul _ _ k hk, sval_rhoNeg _ k hk]
  rw [L, R]
  apply sumF_congr; intro n0 _
  apply sumF_congr; intro n1 _
  have hz : zF ^ ((2 * k + 1) * ng (64 * n1 * (v % 8))) * zF ^ ((2 * k + 1) * ng ((8 * n0 + 1) * (v % 8))) *
      zF ^ ((2 * k + 1) * ng (64 * n0 * (v / 8))) * zF ^ ((2 * k + 1) * ng (8 * (v / 8))) =
      zF ^ ((2 * k + 1) * ng ((8 * (n0 + 8 * n1) + 1) * v)) := by
    rw [← pow_addF, ← pow_addF, ← pow_addF, ← Nat.mul_add, ← Nat.mul_add, ← Nat.mul_add]
    apply zpow_mod
    rw [Nat.mul_mod, expo2, ← Nat.mul_mod]
  rw [← hz]; grind

end L16a
