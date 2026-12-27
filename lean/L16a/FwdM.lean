/- SPDX-License-Identifier: MIT -/
import L16a.FwdW
import L16a.Junction

set_option autoImplicit false

/-!
# The forward kernel computes `forward`: `fwdE_spec`

Two passes of `zdft8` with the twists rho^v (negated outside NEG) and the twiddles Y^(k b) (negated in NEG):
E_(n0 + 8 n1) = Σ_b Z^(b n1) Y^(n0 b) Σ_a Z^(a n0) (-P_v rho^v), v = 8 a + b — the S forward transform of -x.
-/

namespace L16a

open Fin.IntCast Fin.NatCast

theorem svalZ_liftZ (j : Nat) (σ : Nat → Int) (k : Nat) : svalZ (liftZ j σ) k = svalZ σ k := by
  unfold liftZ; split
  · unfold svalZ; simp only [Int.add_zero]
  · rfl

theorem svalZ_red (τ : Nat → Int) (k : Nat) : svalZ (fun u => (red τ u : Int)) k = svalZ τ k := by
  rw [svalZ_nat, sval_red]

theorem sval_sneg' (a : Elt) (k : Nat) : ((sval (sneg a) k : Nat) : F) = -((sval a k : Nat) : F) := sval_sneg a k

theorem sgn_twist : ∀ a, a < 8 → sgn a * (if isNeg a then (1 : F) else -1) = -1 := by decide
theorem sgn_twid : ∀ b, b < 8 → sgn b * (if isNeg b then (-1 : F) else 1) = 1 := by decide

theorem sval_twist (v k : Nat) (hk : k < 4) :
    ((sval (twistEl v) k : Nat) : F) = (if isNeg (v / 8) then (1 : F) else -1) * zF ^ ((2 * k + 1) * v) := by
  unfold twistEl; split
  · rw [sval_rho _ _ hk]; grind
  · rw [sval_sneg, sval_rho _ _ hk]; grind

theorem sval_twid (n0 b k : Nat) (hk : k < 4) :
    ((sval (twidEl n0 b) k : Nat) : F) = (if isNeg b then (-1 : F) else 1) * zF ^ ((2 * k + 1) * (8 * n0 * b)) := by
  unfold twidEl; split
  · rw [sval_sneg, sval_rho _ _ hk]; grind
  · rw [sval_rho _ _ hk]; grind

/-- The value of pass 1, class b, output n0. -/
theorem sval_pass1 (f : Nat → Nat) (b n0 k : Nat) (hb : b < 8) (hn0 : n0 < 8) (hk : k < 4) :
    svalZ (zdft8Z false (σ1 f b) n0) k = sumF 8 (fun a =>
      -(zF ^ ((2 * k + 1) * 64 * (a * n0 % 8)) * zF ^ ((2 * k + 1) * (8 * a + b)) *
        ((sval (fun u => f (8 * a + b + 64 * u)) k : Nat) : F))) := by
  rw [svalZ_zdft8 false _ n0 k (by unfold outIdx; simpa using hn0) hk]
  apply sumF_congr; intro a ha
  unfold σ1
  rw [svalZ_liftZ, svalZ_smulZ _ _ _ hk, svalZ_nat, svalZ_nat, sval_twist _ _ hk,
    show (8 * a + b) / 8 = a by omega, show outIdx false n0 = n0 from rfl, EPS_F, ← pow_mulF]
  have s := sgn_twist a ha
  generalize (if isNeg a then (1 : F) else -1) = c at s ⊢
  generalize zF ^ ((2 * k + 1) * 64 * (a * n0 % 8)) = z1
  generalize zF ^ ((2 * k + 1) * (8 * a + b)) = z2
  generalize ((sval (fun u => f (8 * a + b + 64 * u)) k : Nat) : F) = S
  generalize sgn a = g at s ⊢
  grind

/-- The value of pass 2, index n0, output n1. -/
theorem sval_pass2 (f : Nat → Nat) (n0 n1 k : Nat) (hn1 : n1 < 8) (hk : k < 4) :
    svalZ (zdft8Z false (σ2 f n0) n1) k = sumF 8 (fun b =>
      zF ^ ((2 * k + 1) * 64 * (b * n1 % 8)) * zF ^ ((2 * k + 1) * (8 * n0 * b)) *
        svalZ (zdft8Z false (σ1 f b) n0) k) := by
  rw [svalZ_zdft8 false _ n1 k (by unfold outIdx; simpa using hn1) hk]
  apply sumF_congr; intro b hb
  unfold σ2
  rw [svalZ_liftZ, svalZ_smulZ _ _ _ hk, svalZ_red, svalZ_nat, sval_twid _ _ _ hk,
    show outIdx false n1 = n1 from rfl, EPS_F, ← pow_mulF]
  have s := sgn_twid b hb
  generalize (if isNeg b then (-1 : F) else 1) = c at s ⊢
  generalize zF ^ ((2 * k + 1) * 64 * (b * n1 % 8)) = z1
  generalize zF ^ ((2 * k + 1) * (8 * n0 * b)) = z2
  generalize svalZ (zdft8Z false (σ1 f b) n0) k = S
  generalize sgn b = g at s ⊢
  grind

theorem negcast (x : Nat) : ((((q - x % q) % q : Nat)) : F) = -(x : F) := by
  have h : x % q < q := Nat.mod_lt _ (by decide)
  have e : ((q - x % q : Nat) : F) + ((x % q : Nat) : F) = ((q : Nat) : F) := by
    rw [← natCast_addF, Nat.sub_add_cancel (Nat.le_of_lt h)]
  rw [cast_mod] at e; rw [cast_mod]
  have hq : ((q : Nat) : F) = 0 := by decide
  rw [hq] at e; grind

theorem sval_forward_words (p : Nat → Nat) (n k : Nat) (hk : k < 4) :
    ((sval (forward p n) k : Nat) : F) =
      sumF 64 (fun v => ((sval (words p v) k : Nat) : F) * zF ^ ((2 * k + 1) * ((8 * n + 1) * v))) := by
  unfold forward; rw [sval_ssum]
  apply sumF_congr; intro v _
  rw [sval_smul _ _ k hk, sval_rho _ _ hk]

theorem sval_words_neg (f : Nat → Nat) (v k : Nat) :
    ((sval (words (fun j => (q - f j % q) % q) v) k : Nat) : F) = -((sval (fun u => f (v + 64 * u)) k : Nat) : F) := by
  rw [sval_F, sval_F]; unfold words; simp only [negcast]; grind

theorem fwd_expo (n0 n1 a b k : Nat) :
    ((2 * k + 1) * 64 * (b * n1 % 8) + (2 * k + 1) * (8 * n0 * b) + ((2 * k + 1) * 64 * (a * n0 % 8) +
      (2 * k + 1) * (8 * a + b))) % 512 = (2 * k + 1) * ((8 * (n0 + 8 * n1) + 1) * (b + 8 * a)) % 512 := by
  rw [show (2 * k + 1) * 64 * (b * n1 % 8) + (2 * k + 1) * (8 * n0 * b) + ((2 * k + 1) * 64 * (a * n0 % 8) +
      (2 * k + 1) * (8 * a + b)) = (2 * k + 1) * (64 * (b * n1 % 8) + 8 * (n0 * b) + 64 * (a * n0 % 8) + 8 * a + b)
      by grind,
    Nat.mul_mod, show (8 * (n0 + 8 * n1) + 1) * (b + 8 * a) =
      8 * (n0 * b) + 64 * (n0 * a) + 64 * (n1 * b) + 512 * (n1 * a) + b + 8 * a by grind]
  conv => rhs; rw [Nat.mul_mod]
  congr 2
  rw [show b * n1 = n1 * b from Nat.mul_comm _ _, show a * n0 = n0 * a from Nat.mul_comm _ _]
  omega

/-- **The forward kernel computes the S forward transform** (of minus the input): for fields f j ≤ q + 2^17
loaded by `xword`, word E_n is B times the word of `forward (-f) n`. -/
theorem fwdE_spec (f : Nat → Nat) (hf : ∀ j, j < 256 → f j ≤ A_IN) (n : Nat) (hn : n < 64) :
    fwdE (xword f) n = B * word (forward (fun j => (q - f j % q) % q) n) := by
  rw [fwdE_red f hf n hn]
  have hl : ∀ u, u < 4 → red (zdft8Z false (σ2 f (n % 8)) (n / 8)) u = forward (fun j => (q - f j % q) % q) n u := by
    refine ext_sval _ _ (fun u _ => red_lt _ u) (fun u _ => ssum_lt _ _ u) (fun k hk => ?_)
    rw [sval_red, sval_pass2 f _ _ k (by omega) hk, sval_forward_words _ n k hk,
      show (64 : Nat) = 8 * 8 from rfl, sumF_blocksN, sumF_comm]
    apply sumF_congr; intro b hb
    rw [sval_pass1 f b _ k hb (Nat.mod_lt _ (by decide)) hk, ← sumF_mul]
    apply sumF_congr; intro a ha
    rw [sval_words_neg, show 8 * a + b = b + 8 * a by omega]
    have e : zF ^ ((2 * k + 1) * 64 * (b * (n / 8) % 8)) * zF ^ ((2 * k + 1) * (8 * (n % 8) * b)) *
        (zF ^ ((2 * k + 1) * 64 * (a * (n % 8) % 8)) * zF ^ ((2 * k + 1) * (b + 8 * a))) =
        zF ^ ((2 * k + 1) * ((8 * n + 1) * (b + 8 * a))) := by
      rw [← pow_addF, ← pow_addF, ← pow_addF]
      apply zpow_mod
      have := fwd_expo (n % 8) (n / 8) a b k
      rw [show 8 * a + b = b + 8 * a by omega] at this
      rw [this, show n % 8 + 8 * (n / 8) = n by omega]
    rw [← e]; grind
  unfold word; rw [hl 0 (by omega), hl 1 (by omega), hl 2 (by omega), hl 3 (by omega)]

end L16a
