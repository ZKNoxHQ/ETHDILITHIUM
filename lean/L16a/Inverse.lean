/- SPDX-License-Identifier: MIT -/
import L16a.NttInv

set_option autoImplicit false

/-!
# The inverse of S: `inverse ∘ forward = id`, and `inverse (fromNtt v) = NTT⁻¹ v`

The value of G_v = Σ_n E_n rho^(-(8n+1)v) at EPS k is Σ_j p_j x^(j - v) Σ_n Y^(n (j - v)) with
x = psi^(2k+1), Y = x^8 of order 64: only j ≡ v (mod 64) survive, which gives 64 · P_v(EPS k).
-/

namespace L16a

open Fin.IntCast Fin.NatCast

/-- The sum of the inverse before the factor 1/64 (`smath.inverse`). -/
def G (e : Nat → Elt) (v : Nat) : Elt := ssum 64 fun n => smul (e n) (rhoI (-(((8 * n + 1) * v : Nat) : Int)))

theorem inverse_eq (e : Nat → Elt) (j : Nat) : inverse e j = sscale (G e (j % 64)) inv64 (j / 64) := rfl

theorem zpow_mod (a b : Nat) (h : a % 512 = b % 512) : zF ^ a = zF ^ b := by
  rw [← pow_mod512 _ zF_512 a, h, pow_mod512 _ zF_512]

theorem sval_rhoI (e : Int) (k : Nat) (hk : k < 4) :
    ((sval (rhoI e) k : Nat) : F) = zF ^ ((2 * k + 1) * (e % 512).toNat) := sval_rho _ k hk

theorem natCast_sumN (n : Nat) (f : Nat → Nat) : ((sumN n f : Nat) : F) = sumF n (fun i => (f i : F)) := by
  induction n with
  | zero => rfl
  | succ n ih => rw [sumN, natCast_addF, ih, sumF_succ]

theorem sumF_delta (n v : Nat) (f : Nat → F) (hv : v < n) : sumF n (fun t => if t = v then f t else 0) = f v := by
  induction n with
  | zero => omega
  | succ n ih =>
    rw [sumF_succ]
    by_cases h : v = n
    · subst h
      rw [if_pos rfl, sumF_congr _ _ (fun _ => 0) (fun t ht => if_neg (by omega)), sumF_zero_fun]; grind
    · rw [ih (by omega), if_neg (fun e => h e.symm)]; grind

theorem orthN : ∀ k, k < 4 → ∀ d, d < 64 →
    sumN 64 (fun n => 1753 ^ ((2 * k + 1) * (8 * n * d) % 512)) % 8380417 = if d = 0 then 64 else 0 := by
  decide +kernel

/-- **Orthogonality**: Σ_n Y^(n d) = 64 [d = 0] for the points of order 64. -/
theorem orth (k d : Nat) (hk : k < 4) (hd : d < 64) :
    sumF 64 (fun n => zF ^ ((2 * k + 1) * (8 * n * d))) = if d = 0 then 64 else 0 := by
  have h := congrArg (fun m : Nat => (m : F)) (orthN k hk d hd)
  rw [natCast_modF, natCast_sumN] at h
  have e : ∀ n, ((1753 ^ ((2 * k + 1) * (8 * n * d) % 512) : Nat) : F) = zF ^ ((2 * k + 1) * (8 * n * d)) := by
    intro n; rw [natCast_powF]; exact pow_mod512 _ zF_512 _
  rw [sumF_congr _ _ _ (fun n _ => e n)] at h
  rw [h]; split <;> rfl

/-- The exponents of a term of G_v agree modulo 512. -/
theorem expo (n j v : Nat) (hv : v < 64) :
    ((8 * n + 1) * j + ((-(((8 * n + 1) * v : Nat) : Int)) % 512).toNat) % 512 =
      (8 * n * ((j % 64 + 64 - v) % 64) + (j + 512 - v)) % 512 := by
  have hj : (8 * n + 1) * j = 8 * (n * (j % 64)) + 512 * (n * (j / 64)) + j := by
    have := Nat.mod_add_div j 64
    conv => lhs; rw [← this]
    grind
  have hvv : (8 * n + 1) * v = 8 * (n * v) + v := by grind
  have hd : n * ((j % 64 + 64 - v) % 64) + n * v = n * (j % 64) + (if v ≤ j % 64 then 0 else 64 * n) := by
    split
    · rw [show (j % 64 + 64 - v) % 64 = j % 64 - v by omega, ← Nat.mul_add, Nat.sub_add_cancel (by omega)]; omega
    · rw [show (j % 64 + 64 - v) % 64 = j % 64 + 64 - v by omega, ← Nat.mul_add, Nat.sub_add_cancel (by omega)]
      rw [Nat.mul_add]; omega
  rw [hj, show ((((8 * n + 1) * v : Nat)) : Int) = 8 * ((n * v : Nat) : Int) + (v : Int) by rw [hvv]; omega]
  rw [show 8 * n * ((j % 64 + 64 - v) % 64) = 8 * (n * ((j % 64 + 64 - v) % 64)) by rw [Nat.mul_assoc]]
  split at hd <;> omega

theorem sval_G_term (p : Nat → Nat) (n v k : Nat) (hv : v < 64) (hk : k < 4) :
    ((sval (smul (forward p n) (rhoI (-(((8 * n + 1) * v : Nat) : Int)))) k : Nat) : F) =
      sumF 256 (fun j => (p j : F) * zF ^ ((2 * k + 1) * (j + 512 - v)) *
        zF ^ ((2 * k + 1) * (8 * n * ((j % 64 + 64 - v) % 64)))) := by
  rw [sval_smul _ _ k hk, sval_forward_sum p n k hk, sval_rhoI _ k hk,
    show ∀ (s c : F), s * c = c * s from fun s c => by grind, ← sumF_mul]
  apply sumF_congr; intro j _
  generalize hm : ((-(((8 * n + 1) * v : Nat) : Int)) % 512).toNat = m
  have ex := expo n j v hv
  rw [hm] at ex
  have h : zF ^ ((2 * k + 1) * m) * zF ^ ((2 * k + 1) * (8 * n + 1) * j) =
      zF ^ ((2 * k + 1) * (j + 512 - v)) * zF ^ ((2 * k + 1) * (8 * n * ((j % 64 + 64 - v) % 64))) := by
    rw [← pow_addF, ← pow_addF]
    apply zpow_mod
    generalize j + 512 - v = w at ex ⊢
    generalize (j % 64 + 64 - v) % 64 = d at ex ⊢
    rw [show (2 * k + 1) * m + (2 * k + 1) * (8 * n + 1) * j = (2 * k + 1) * ((8 * n + 1) * j + m) by grind,
      show (2 * k + 1) * w + (2 * k + 1) * (8 * n * d) = (2 * k + 1) * (8 * n * d + w) by grind,
      Nat.mul_mod, ex, ← Nat.mul_mod]
  grind

/-- **The value of G_v at EPS k is 64 P_v(EPS k)**. -/
theorem sval_G_forward (p : Nat → Nat) (v k : Nat) (hv : v < 64) (hk : k < 4) :
    ((sval (G (forward p) v) k : Nat) : F) = 64 * ((sval (words p v) k : Nat) : F) := by
  unfold G
  rw [sval_ssum, sumF_congr _ _ _ (fun n _ => sval_G_term p n v k hv hk), sumF_comm]
  rw [sumF_congr _ _ _ (fun j _ => sumF_mul 64 ((p j : F) * zF ^ ((2 * k + 1) * (j + 512 - v)))
    (fun n => zF ^ ((2 * k + 1) * (8 * n * ((j % 64 + 64 - v) % 64)))))]
  rw [sumF_congr _ _ _ (fun j _ => by rw [orth k _ hk (Nat.mod_lt _ (by decide))])]
  rw [show (256 : Nat) = 64 * 4 from rfl, sumF_blocks, sval_words, ← sumF_mul]
  apply sumF_congr; intro u hu
  rw [sumF_congr _ _ (fun t => if t = v then (p (t + 64 * u) : F) * zF ^ ((2 * k + 1) * (t + 64 * u + 512 - v)) * 64
      else 0) (fun t ht => by
        by_cases h : t = v
        · rw [if_pos h, if_pos (by omega)]
        · rw [if_neg h, if_neg (by omega)]; grind),
    sumF_delta _ _ _ hv]
  rw [Nat.add_comm v (64 * u)]
  have : zF ^ ((2 * k + 1) * (64 * u + v + 512 - v)) = zF ^ ((2 * k + 1) * 64 * u) := by
    apply zpow_mod
    rw [show 64 * u + v + 512 - v = 64 * u + 512 by omega,
      show (2 * k + 1) * (64 * u + 512) = (2 * k + 1) * 64 * u + 512 * (2 * k + 1) by grind, Nat.add_mul_mod_self_left]
  rw [this]; grind

theorem sscale_lt (a : Elt) (w u : Nat) : sscale a w u < q := Nat.mod_lt _ (by decide)

/-- **`inverse` inverts `forward`** on reduced polynomials. -/
theorem inverse_forward (p : Nat → Nat) (hp : ∀ j, j < 256 → p j < q) (j : Nat) (hj : j < 256) :
    inverse (forward p) j = p j := by
  rw [inverse_eq]
  have hv : j % 64 < 64 := Nat.mod_lt _ (by decide)
  have h := ext_sval (sscale (G (forward p) (j % 64)) inv64) (words p (j % 64)) (fun u _ => sscale_lt _ _ u)
    (fun u hu => hp _ (by omega)) (fun k hk => by
      rw [sval_sscale, sval_G_forward p _ k hv hk]
      have : ((inv64 : Nat) : F) * 64 = 1 := by decide
      grind) (j / 64) (by omega)
  rw [h]; unfold words; rw [Nat.mod_add_div]

theorem smul_congr (a a' b : Elt) (h : ∀ i, i < 4 → a i = a' i) (u : Nat) (hu : u < 4) : smul a b u = smul a' b u := by
  unfold smul
  obtain ⟨e0, e1, e2, e3⟩ := smulI_eq a b
  obtain ⟨f0, f1, f2, f3⟩ := smulI_eq a' b
  rw [h 0 (by omega), h 1 (by omega), h 2 (by omega), h 3 (by omega)] at e0 e1 e2 e3
  have : u = 0 ∨ u = 1 ∨ u = 2 ∨ u = 3 := by omega
  rcases this with rfl | rfl | rfl | rfl
  · rw [e0, f0]
  · rw [e1, f1]
  · rw [e2, f2]
  · rw [e3, f3]

theorem sumN_congr (n : Nat) (f g : Nat → Nat) (h : ∀ i, i < n → f i = g i) : sumN n f = sumN n g := by
  induction n with
  | zero => rfl
  | succ n ih => rw [sumN, sumN, ih (fun i hi => h i (by omega)), h n (by omega)]

theorem inverse_congr (e e' : Nat → Elt) (h : ∀ n, n < 64 → ∀ u, u < 4 → e n u = e' n u) (j : Nat) (hj : j < 256) :
    inverse e j = inverse e' j := by
  unfold inverse ssum
  rw [sumN_congr _ _ _ (fun n hn => smul_congr _ _ _ (h n hn) _ (by omega))]

theorem fromNtt_congr (a b : Nat → Nat) (n : Nat) (hn : n < 64) (h : ∀ i, i < 256 → a i = b i) (u : Nat) :
    fromNtt a n u = fromNtt b n u := by
  unfold fromNtt fromValues
  dsimp only
  rw [h _ (point_lt n hn 0 (by decide)), h _ (point_lt n hn 1 (by decide)), h _ (point_lt n hn 2 (by decide)),
    h _ (point_lt n hn 3 (by decide))]

/-- **The inverse of S is FIPS 204's NTT⁻¹**: for v with entries below q, coefficient j of `inverse` of the
64 elements `fromNtt v` is coefficient j of nist-lean's `NTTinv v`. -/
theorem inverse_fromNtt (v : Nat → Nat) (hv : ∀ i, i < 256 → v i < q) (j : Nat) (hj : j < 256) :
    inverse (fromNtt v) j = nttInvOf v j := by
  rw [inverse_congr (fromNtt v) (forward (nttInvOf v)) (fun n hn u hu => by
    rw [forward_eq_fromNtt _ n hn u hu]
    exact fromNtt_congr _ _ n hn (fun i hi => (nttOf_nttInvOf v hv i hi).symm) u) j hj]
  exact inverse_forward _ (fun j hj => nttInvOf_lt v hv j hj) j hj

end L16a
