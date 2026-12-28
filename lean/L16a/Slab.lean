/- SPDX-License-Identifier: MIT -/
import L16a.FwdM

set_option autoImplicit false

/-!
# The key contract (`slab.py`): `slabOut_spec`

Row i at point n is R_n = Σ_j E_(j,n) K_(n,i,j) (five products, the multipliers of any key: lanes of b below q,
`ANY`); the inverse transform in Z over n1 of the sums of class n0 gives the junction words
D_(n0,u) = Σ_n1 R_(n0 + 8 n1) Z^(-n1 u).
-/

namespace L16a

open Fin.IntCast Fin.NatCast

/-- Wider intervals keep a deferred sum good. -/
theorem good_widen (A A' : Abs) (W : Nat) (σ : Nat → Int) (hG : Good A W σ)
    (h : ∀ t, t < 4 → A'.lo t ≤ A.lo t ∧ A.hi t ≤ A'.hi t ∧ A'.dlo t ≤ A.dlo t ∧ A.dhi t ≤ A'.dhi t ∧
      A'.llo t ≤ A.llo t ∧ A.lhi t ≤ A'.lhi t)
    (hi : A'.ilo ≤ A.ilo ∧ A.ihi ≤ A'.ihi) (hr : A'.rot = true → A.rot = true) : Good A' W σ := by
  obtain ⟨X, s, F, d, r⟩ := hG
  have hB : (0 : Int) ≤ (B : Int) := Int.natCast_nonneg _
  have hN : (0 : Int) ≤ (NP : Int) := Int.natCast_nonneg _
  refine ⟨X, s, F, d, r.hW, ?_, ?_, fun h' => r.hrot (hr h'), r.hsF, r.hlane, r.hFσ, ?_, ?_, ?_⟩
  · exact Int.le_trans (Int.mul_le_mul_of_nonneg_right hi.1 hN) r.hilo
  · exact Int.le_trans r.hihi (Int.mul_le_mul_of_nonneg_right hi.2 hN)
  · intro t ht; have := r.hF t ht; have := h t ht; omega
  · intro t ht; have := r.hd t ht; have := h t ht; omega
  · intro t ht; have a := r.hs t ht; have b := h t ht
    exact ⟨Int.le_trans (Int.mul_le_mul_of_nonneg_right b.2.2.2.2.1 hB) a.1,
      Int.le_trans a.2 (Int.mul_le_mul_of_nonneg_right b.2.2.2.2.2 hB)⟩

/-- `slab.ANY`: the fractions of an unknown key element. -/
def anyBl : Nat → Int := fun _ => (q : Int) - 1

theorem good_any (X : Nat) (W : Nat) (σ : Nat → Int) (bl : Nat → Int) (hb : ∀ j, j < 4 → 0 ≤ bl j ∧ bl j ≤ (q : Int) - 1)
    (hG : Good (prodA 0 X bl) W σ) : Good (prodA 0 X anyBl) W σ := by
  refine good_widen _ _ W σ hG (fun t ht => ?_) ⟨Int.le_refl _, Int.le_refl _⟩ (fun h => h)
  have hx : ∀ i, i < 4 → 0 ≤ (X : Int) ∧ (X : Int) ≤ (X : Int) := fun _ _ => ⟨Int.natCast_nonneg _, Int.le_refl _⟩
  have h0 : ∀ i, i < 4 → (0 : Int) ≤ 0 ∧ (0 : Int) ≤ 0 := fun _ _ => ⟨Int.le_refl _, Int.le_refl _⟩
  have hb' : ∀ j, j < 4 → 0 ≤ bl j ∧ bl j ≤ anyBl j := fun j hj => hb j hj
  have a1 := posP_mono _ _ _ _ hx hb' t
  have a2 := negP_mono _ _ _ _ hx hb' t
  have a3 := posP_nonneg (fun _ => (0 : Int)) bl (fun _ _ => Int.le_refl _) (fun j hj => (hb j hj).1) t
  have a4 := negP_mono (fun _ => (0 : Int)) (fun _ => (0 : Int)) bl anyBl h0 hb' t
  have a6 := negP_nonneg (fun _ => (0 : Int)) bl (fun _ _ => Int.le_refl _) (fun j hj => (hb j hj).1) t
  have a5 := posP_mono (fun _ => (0 : Int)) (fun _ => (0 : Int)) bl anyBl h0 hb' t
  have z1 : posP (fun _ => (0 : Int)) anyBl t = 0 := by
    match t with
    | 0 => simp [posP] | 1 => simp [posP] | 2 => simp [posP] | _ + 3 => simp [posP]
  have z2 : negP (fun _ => (0 : Int)) anyBl t = 0 := by
    match t with
    | 0 => simp [negP] | 1 => simp [negP] | 2 => simp [negP] | _ + 3 => simp [negP]
  simp only [prodA]
  refine ⟨?_, ?_, Int.le_refl _, Int.le_refl _, Int.le_refl _, Int.le_refl _⟩ <;> omega

/-- The intervals of the sum of five products of class k (lifted for k ≤ 1). -/
def slabA (k : Nat) : Abs :=
  let P := prodA 0 (q - 1) anyBl
  liftA k SK SLIFT (addA (addA (addA (addA P P) P) P) P)

theorem slab_ok : transB true slabA = true := by decide +kernel

/-- The element of the key entry at point n, negated for n / 8 in NEG. -/
def slabEl (el : Elt) (n : Nat) : Elt := if isNeg (n / 8) then sneg el else el

theorem mulmod_slab (r el : Elt) (n : Nat) :
    mulmod (B * word r) (slabConst el n) = mulmod (word r) (plantWord (slabEl el n)) := by
  unfold mulmod slabConst slabEl; rw [Nat.mul_comm B]
  exact mulmod_unit _ _ _ _ binv_inv

/-- The S-value of the sum of row i at point n0 + 8 k. -/
def σS (e : Nat → Nat → Elt) (el : Nat → Nat → Nat → Elt) (n0 i k : Nat) : Nat → Int :=
  let m : Nat → Nat → Int := fun j => smulZ (fun u => (e j (n0 + 8 * k) u : Int))
    (fun u => (slabEl (el (n0 + 8 * k) i j) (n0 + 8 * k) u : Int))
  liftZ k (fun t => m 0 t + m 1 t + m 2 t + m 3 t + m 4 t)

theorem good_slabP (r el : Elt) (hr : ∀ u, u < 4 → r u < q) (n : Nat) :
    Good (prodA 0 (q - 1) anyBl) (mulmod (B * word r) (slabConst el n))
      (smulZ (fun u => (r u : Int)) (fun u => (slabEl el n u : Int))) := by
  rw [mulmod_slab]
  exact good_any (q - 1) _ _ _ (fun j _ => ⟨Int.natCast_nonneg _, by have := plantB_lt (slabEl el n j); omega⟩)
    (good_prod r 0 (q - 1) (fun u hu => ⟨Nat.zero_le _, by have := hr u hu; omega⟩) (by decide) (slabEl el n))

theorem slab_in (e : Nat → Nat → Elt) (el : Nat → Nat → Nat → Elt) (he : ∀ j n u, u < 4 → e j n u < q)
    (n0 i k : Nat) :
    Good (slabA k) (slabIn (fun j n => B * word (e j n)) (fun n i j => slabConst (el n i j) n) n0 i k)
      (σS e el n0 i k) := by
  unfold slabIn slabA σS
  have P := fun j => good_slabP (e j (n0 + 8 * k)) (el (n0 + 8 * k) i j) (fun u hu => he j _ u hu) (n0 + 8 * k)
  exact good_lifted _ _ _ k SK SLIFT (by decide) (by decide)
    (good_add _ _ _ _ _ _ (good_add _ _ _ _ _ _ (good_add _ _ _ _ _ _ (good_add _ _ _ _ _ _ (P 0) (P 1)) (P 2)) (P 3)) (P 4))

theorem slabOut_red (e : Nat → Nat → Elt) (el : Nat → Nat → Nat → Elt) (he : ∀ j n u, u < 4 → e j n u < q)
    (i idx : Nat) (hidx : idx < 64) :
    slabOut (fun j n => B * word (e j n)) (fun n i j => slabConst (el n i j) n) i idx =
      B * word (red (zdft8Z true (fun k => σS e el (idx % 8) i k) (idx / 8))) := by
  obtain ⟨ok, win⟩ := transB_ok true _ slab_ok
  exact good_phase _ _ _ (good_zdft8 true slabA _ _ (fun k _ => slab_in e el he (idx % 8) i k) ok _) (win _ (by omega))

theorem svalZ_sum5 (a b c d f : Nat → Int) (k : Nat) :
    svalZ (fun t => a t + b t + c t + d t + f t) k = svalZ a k + svalZ b k + svalZ c k + svalZ d k + svalZ f k := by
  unfold svalZ; simp only [intCast_addF]; grind

theorem sval_slabEl (el : Elt) (n k : Nat) :
    ((sval (slabEl el n) k : Nat) : F) = (if isNeg (n / 8) then (-1 : F) else 1) * ((sval el k : Nat) : F) := by
  unfold slabEl; split
  · rw [sval_sneg]; grind
  · grind

theorem slab_expo (kk u : Nat) (hu : u < 8) :
    64 * (kk * ((8 - u) % 8) % 8) % 512 = ng (64 * kk * u) % 512 := by
  unfold ng
  have e : 64 * kk * u = 64 * (kk * u) := Nat.mul_assoc _ _ _
  rw [e]
  by_cases h : u = 0
  · subst h; simp only [Nat.mul_zero]; omega
  · have h2 : kk * ((8 - u) % 8) = 8 * kk - kk * u := by
      rw [show (8 - u) % 8 = 8 - u by omega, Nat.mul_sub, Nat.mul_comm kk 8]
    have h3 : kk * u ≤ 8 * kk := by rw [Nat.mul_comm 8]; exact Nat.mul_le_mul_left _ (by omega)
    rw [h2]; omega

/-- **The key contract returns the junction words** of the row sums R_n = Σ_j E_(j,n) K_(n,i,j): for forward
words E (lanes below q) and the 1280 constants of any key, word idx = n0 + 8 u of row i is B times
D_(n0,u) = Σ_n1 R_(n0 + 8 n1) Z^(-n1 u). -/
theorem slabOut_spec (e : Nat → Nat → Elt) (el : Nat → Nat → Nat → Elt) (he : ∀ j n u, u < 4 → e j n u < q)
    (i idx : Nat) (hidx : idx < 64) :
    slabOut (fun j n => B * word (e j n)) (fun n i j => slabConst (el n i j) n) i idx =
      B * word (junction (fun n => ssum 5 (fun j => smul (e j n) (el n i j))) idx) := by
  rw [slabOut_red e el he i idx hidx]
  have hl : ∀ u, u < 4 → red (zdft8Z true (fun k => σS e el (idx % 8) i k) (idx / 8)) u =
      junction (fun n => ssum 5 (fun j => smul (e j n) (el n i j))) idx u := by
    refine ext_sval _ _ (fun u _ => red_lt _ u) (fun u _ => ssum_lt _ _ u) (fun k hk => ?_)
    have hi : idx = idx % 8 + 8 * (idx / 8) := (Nat.mod_add_div idx 8).symm
    rw [sval_red, svalZ_zdft8 true _ _ k (by unfold outIdx; simp only [if_true]; omega) hk]
    conv => rhs; rw [hi]
    rw [sval_junction _ (idx % 8) (idx / 8) k (Nat.mod_lt _ (by decide)) hk]
    apply sumF_congr; intro kk hkk
    unfold σS
    rw [svalZ_liftZ, svalZ_sum5, svalZ_smulZ _ _ _ hk, svalZ_smulZ _ _ _ hk, svalZ_smulZ _ _ _ hk,
      svalZ_smulZ _ _ _ hk, svalZ_smulZ _ _ _ hk, svalZ_nat, svalZ_nat, svalZ_nat, svalZ_nat, svalZ_nat,
      svalZ_nat, svalZ_nat, svalZ_nat, svalZ_nat, svalZ_nat, sval_slabEl, sval_slabEl, sval_slabEl, sval_slabEl,
      sval_slabEl, show (idx % 8 + 8 * kk) / 8 = kk by omega, sval_ssum]
    simp only [sumF, sval_smul _ _ k hk]
    have s := sgn_twid kk hkk
    have ez : ((EPS k : Nat) : F) ^ (kk * outIdx true (idx / 8) % 8) = zF ^ ((2 * k + 1) * ng (64 * kk * (idx / 8))) := by
      rw [EPS_F, ← pow_mulF]; apply zpow_mod
      unfold outIdx; simp only [if_true]
      rw [Nat.mul_assoc, Nat.mul_mod, slab_expo kk (idx / 8) (by omega), ← Nat.mul_mod]
    rw [ez]
    generalize (if isNeg kk then (-1 : F) else 1) = c at s ⊢
    generalize sgn kk = g at s ⊢
    grind
  unfold word; rw [hl 0 (by omega), hl 1 (by omega), hl 2 (by omega), hl 3 (by omega)]

end L16a
