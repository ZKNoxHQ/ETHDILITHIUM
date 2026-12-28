/- SPDX-License-Identifier: MIT -/
import L16a.Forward

set_option autoImplicit false

/-!
# NTT ∘ NTT⁻¹ = id (FIPS 204 Algorithms 41 and 42)

Layer by layer on Anthropic's transcription (`Standards.Fips204.forward`/`backward`): the forward layer of
length `len` undoes the inverse layer of the same length up to a factor 2, because
zeta(128/len + b) · zeta(256/len − 1 − b) = −1. With the final factor 256⁻¹ of Algorithm 42, NTT(NTT⁻¹ f) = f.
Transferred to nist-lean's arrays with L7's `ntt_eq` / `nttInv_eq`: `nttOf (nttInvOf v) = v`.
-/

namespace L16a

theorem entry_map (g : Vector (Standards.Fips204.Z Standards.Fips204.q) 256) (c : Standards.Fips204.Z Standards.Fips204.q)
    (x : Nat) (hx : x < 256) :
    Standards.Fips204.entry (g.map (c * ·)) x = c * Standards.Fips204.entry g x := by
  rw [Standards.Fips204.entry_eq _ _ hx, Standards.Fips204.entry_eq _ _ hx, Vector.getElem_map]

theorem entry_layer (len : Nat) (lo hi : Nat → Standards.Fips204.Z Standards.Fips204.q → Standards.Fips204.Z Standards.Fips204.q → Standards.Fips204.Z Standards.Fips204.q)
    (f : Vector (Standards.Fips204.Z Standards.Fips204.q) 256) (x : Nat) (hx : x < 256) :
    Standards.Fips204.entry (Standards.Fips204.layer len lo hi f) x =
      if x % (2 * len) < len then lo (x / (2 * len)) (Standards.Fips204.entry f x) (Standards.Fips204.entry f (x + len))
      else hi (x / (2 * len)) (Standards.Fips204.entry f (x - len)) (Standards.Fips204.entry f x) := by
  rw [Standards.Fips204.entry_eq _ _ hx, Standards.Fips204.layer, Vector.getElem_ofFn]

abbrev ZQ := Standards.Fips204.Z Standards.Fips204.q

theorem layer_cancel_core (len : Nat) (c : ZQ) (g : Vector ZQ 256)
    (A1 : ∀ x, x < 256 → x % (2 * len) < len →
      x + len < 256 ∧ ¬ (x + len) % (2 * len) < len ∧ (x + len) / (2 * len) = x / (2 * len))
    (A2 : ∀ x, x < 256 → ¬ x % (2 * len) < len →
      len ≤ x ∧ (x - len) % (2 * len) < len ∧ (x - len) / (2 * len) = x / (2 * len))
    (Z : ∀ x, x < 256 → Standards.Fips204.zeta (128 / len + x / (2 * len)) *
      Standards.Fips204.zeta (256 / len - (x / (2 * len) + 1)) = -1) :
    Standards.Fips204.forward ((Standards.Fips204.backward g len).map (c * ·)) len = g.map ((2 * c) * ·) := by
  apply Vector.ext; intro x hx
  rw [← Standards.Fips204.entry_eq _ _ hx, ← Standards.Fips204.entry_eq _ _ hx, entry_map _ _ _ hx,
    Standards.Fips204.forward, entry_layer _ _ _ _ _ hx]
  have z := Z x hx
  split
  · next hlo =>
    obtain ⟨hx2, m1, d1⟩ := A1 x hx hlo
    rw [entry_map _ _ _ hx, entry_map _ _ _ hx2, Standards.Fips204.backward, entry_layer _ _ _ _ _ hx,
      entry_layer _ _ _ _ _ hx2, if_pos hlo, if_neg m1, d1, Nat.add_sub_cancel]
    grind
  · next hhi =>
    obtain ⟨hx2, m1, d1⟩ := A2 x hx hhi
    rw [entry_map _ _ _ (by omega), entry_map _ _ _ hx, Standards.Fips204.backward, entry_layer _ _ _ _ _ (by omega),
      entry_layer _ _ _ _ _ hx, if_pos m1, if_neg hhi, Nat.sub_add_cancel hx2]
    grind

/-- **A forward layer undoes the inverse layer of the same length, up to 2.** -/
theorem layer_cancel (len : Nat) (hl : L7.Lens len) (c : ZQ) (g : Vector ZQ 256) :
    Standards.Fips204.forward ((Standards.Fips204.backward g len).map (c * ·)) len = g.map ((2 * c) * ·) := by
  unfold L7.Lens at hl
  rcases hl with h | h | h | h | h | h | h | h <;> subst h <;>
    exact layer_cancel_core _ c g (fun x hx h => by omega) (fun x hx h => by omega) (by decide +kernel)

theorem map_one (g : Vector ZQ 256) (c : ZQ) (hc : c = 1) : g.map (c * ·) = g := by
  apply Vector.ext; intro x hx; rw [Vector.getElem_map, hc]; grind

set_option maxRecDepth 100000 in
/-- **NTT ∘ NTT⁻¹ = id** (Anthropic's transcription of FIPS 204). -/
theorem NTT_NTTinv (f : Standards.Fips204.Tq) : Standards.Fips204.NTT (Standards.Fips204.NTTinv f) = f := by
  rw [Standards.Fips204.NTT_eq, Standards.Fips204.NTTinv_eq]
  simp only [List.foldl_cons, List.foldl_nil]
  rw [layer_cancel 128 (by unfold L7.Lens; omega), layer_cancel 64 (by unfold L7.Lens; omega),
    layer_cancel 32 (by unfold L7.Lens; omega), layer_cancel 16 (by unfold L7.Lens; omega),
    layer_cancel 8 (by unfold L7.Lens; omega), layer_cancel 4 (by unfold L7.Lens; omega),
    layer_cancel 2 (by unfold L7.Lens; omega), layer_cancel 1 (by unfold L7.Lens; omega)]
  exact map_one _ _ (by decide +kernel)

/-- The vector of residues of `v`. -/
def vecOf (v : Nat → Nat) : Standards.Fips204.Tq := Vector.ofFn fun i => (⟨v i.val % 8380417, Nat.mod_lt _ (by decide)⟩ : ZQ)

theorem rel_vecOf (v : Nat → Nat) (hv : ∀ i, i < 256 → v i < q) :
    L7.Rel (MLDSA.FIPS204.poly fun i => (v i : Int)) (vecOf v) := by
  refine ⟨L7.poly_size _, fun x hx => ?_⟩
  rw [L7.getD_poly _ x hx, vecOf, Vector.getElem_ofFn]
  show (v x : Int) = ((v x % 8380417 : Nat) : Int)
  have h := hv x hx; unfold q at h; rw [Nat.mod_eq_of_lt h]

/-- nist-lean's NTT⁻¹ entries are the values of Anthropic's. -/
theorem nttInvOf_val (v : Nat → Nat) (hv : ∀ i, i < 256 → v i < q) (j : Nat) (hj : j < 256) :
    nttInvOf v j = ((Standards.Fips204.NTTinv (vecOf v))[j]).val := by
  have h := (L7.nttInv_eq _ _ (rel_vecOf v hv)).2 j hj
  unfold nttInvOf; rw [h, Int.toNat_natCast]

theorem nttInvOf_lt (v : Nat → Nat) (hv : ∀ i, i < 256 → v i < q) (j : Nat) (hj : j < 256) : nttInvOf v j < q := by
  rw [nttInvOf_val v hv j hj]; exact Fin.isLt _

/-- **nist-lean's NTT inverts its NTT⁻¹**: for v with entries below q, NTT(NTT⁻¹ v) = v. -/
theorem nttOf_nttInvOf (v : Nat → Nat) (hv : ∀ i, i < 256 → v i < q) (i : Nat) (hi : i < 256) :
    nttOf (nttInvOf v) i = v i := by
  have hR := L7.ntt_eq (MLDSA.FIPS204.poly fun j => (nttInvOf v j : Int)) (Standards.Fips204.NTTinv (vecOf v))
    (fun x hx => by
      unfold MLDSA.FIPS204.coeff
      rw [L7.getD_poly _ x hx, nttInvOf_val v hv x hx]
      have : ((Standards.Fips204.NTTinv (vecOf v))[x]).val < 8380417 := Fin.isLt _
      have hm : (MLDSA.q : Int) = 8380417 := rfl
      rw [hm]
      omega)
  rw [NTT_NTTinv] at hR
  unfold nttOf; rw [hR.2 i hi, vecOf, Vector.getElem_ofFn]
  show ((v i % 8380417 : Nat) : Int).toNat = v i
  have h := hv i hi; unfold q at h; rw [Int.toNat_natCast, Nat.mod_eq_of_lt h]

end L16a
