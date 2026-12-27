/- SPDX-License-Identifier: MIT -/
import L16a.Slab

set_option autoImplicit false

/-!
# The inverse kernel (`inv.transforms`): `invY_spec`

From the junction words D (lanes below q): twiddle rho^-((8 n0 + 1) u) / 64 at the load (negated for n0 in NEG),
inverse transform in Z over n0: y_(u + 8 k) = B · word (invPre d (u + 8 k)).
-/

namespace L16a

open Fin.IntCast Fin.NatCast

/-- The twiddle element of junction word 8 u + n0. -/
def invTwEl (u n0 : Nat) : Elt :=
  sscale (rhoI (-(((8 * n0 + 1) * u : Nat) : Int))) (if isNeg n0 then q - inv64 else inv64)

def invA (u n0 : Nat) : Abs := liftA n0 K3 LIFT1 (prodA 0 (q - 1) (blOf (invTwEl u n0)))

theorem inv_ok : ∀ u, u < 8 → transB true (invA u) = true := by decide +kernel

theorem mulmod_inv (r : Elt) (u n0 : Nat) :
    mulmod (B * word r) (invTwid u n0) = mulmod (word r) (plantWord (invTwEl u n0)) := by
  unfold mulmod invTwid invTwEl; rw [Nat.mul_comm B]
  exact mulmod_unit _ _ _ _ binv_inv

def σI (d : Nat → Elt) (u n0 : Nat) : Nat → Int :=
  liftZ n0 (smulZ (fun t => (d (8 * u + n0) t : Int)) (fun t => (invTwEl u n0 t : Int)))

theorem inv_in (d : Nat → Elt) (hd : ∀ idx t, t < 4 → d idx t < q) (u n0 : Nat) :
    Good (invA u n0) (invIn (fun idx => B * word (d idx)) u n0) (σI d u n0) := by
  unfold invIn invA σI
  rw [mulmod_inv]
  exact good_lifted _ _ _ n0 K3 LIFT1 (by decide) (by decide)
    (good_prod _ 0 (q - 1) (fun t ht => ⟨Nat.zero_le _, by have := hd (8 * u + n0) t ht; omega⟩) (by decide) _)

theorem invY_red (d : Nat → Elt) (hd : ∀ idx t, t < 4 → d idx t < q) (v : Nat) (hv : v < 64) :
    invY (fun idx => B * word (d idx)) v = B * word (red (zdft8Z true (σI d (v % 8)) (v / 8))) := by
  obtain ⟨ok, win⟩ := transB_ok true _ (inv_ok (v % 8) (Nat.mod_lt _ (by decide)))
  exact good_phase _ _ _ (good_zdft8 true _ _ _ (fun n0 _ => inv_in d hd (v % 8) n0) ok _) (win _ (by omega))

theorem sval_invTwEl (u n0 k : Nat) (hk : k < 4) :
    ((sval (invTwEl u n0) k : Nat) : F) =
      (if isNeg n0 then (-1 : F) else 1) * (zF ^ ((2 * k + 1) * ng ((8 * n0 + 1) * u)) * (inv64 : F)) := by
  unfold invTwEl; rw [sval_sscale, sval_rhoNeg _ _ hk]
  split
  · have : (((q - inv64 : Nat)) : F) = -(inv64 : F) := by decide
    rw [this]; grind
  · grind

/-- **The inverse kernel's phased words**: y_v = B · word (invPre d v). -/
theorem invY_spec (d : Nat → Elt) (hd : ∀ idx t, t < 4 → d idx t < q) (v : Nat) (hv : v < 64) :
    invY (fun idx => B * word (d idx)) v = B * word (invPre d v) := by
  rw [invY_red d hd v hv]
  have hl : ∀ t, t < 4 → red (zdft8Z true (σI d (v % 8)) (v / 8)) t = invPre d v t := by
    refine ext_sval _ _ (fun t _ => red_lt _ t) (fun t _ => ssum_lt _ _ t) (fun k hk => ?_)
    rw [sval_red, svalZ_zdft8 true _ _ k (by unfold outIdx; simp only [if_true]; omega) hk]
    unfold invPre; rw [sval_ssum]
    apply sumF_congr; intro n0 hn0
    unfold σI
    rw [svalZ_liftZ, svalZ_smulZ _ _ _ hk, svalZ_nat, svalZ_nat, sval_invTwEl _ _ _ hk, sval_smul _ _ _ hk,
      sval_smul _ _ _ hk, sval_rhoNeg _ _ hk, invTw, sval_sscale, sval_rhoNeg _ _ hk,
      show 8 * (v % 8) + n0 = n0 + 8 * (v % 8) by omega]
    have s := sgn_twid n0 hn0
    have ez : ((EPS k : Nat) : F) ^ (n0 * outIdx true (v / 8) % 8) = zF ^ ((2 * k + 1) * ng (64 * n0 * (v / 8))) := by
      rw [EPS_F, ← pow_mulF]; apply zpow_mod
      unfold outIdx; simp only [if_true]
      rw [Nat.mul_assoc, Nat.mul_mod, slab_expo n0 (v / 8) (by omega), ← Nat.mul_mod]
    rw [ez]
    generalize (if isNeg n0 then (-1 : F) else 1) = c at s ⊢
    generalize sgn n0 = g at s ⊢
    grind
  unfold word; rw [hl 0 (by omega), hl 1 (by omega), hl 2 (by omega), hl 3 (by omega)]

end L16a
