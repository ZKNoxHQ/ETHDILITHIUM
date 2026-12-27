/- SPDX-License-Identifier: MIT -/
import L16a.FwdA
import L16a.ZSem

set_option autoImplicit false

/-!
# The forward kernel on words: every phase is exact, `fwdE` is B times the word of an S-value
-/

namespace L16a

def liftZ (j : Nat) (σ : Nat → Int) : Nat → Int := if j ≤ 1 then fun t => σ t + 0 else σ

theorem good_lifted (A : Abs) (W : Nat) (σ : Nat → Int) (j K c : Nat) (hK : K < B) (hc : c < 2 ^ 20)
    (hG : Good A W σ) : Good (liftA j K c A) (lifted j K (c * NP) W) (liftZ j σ) := by
  match j with
  | 0 =>
    have e1 : liftA 0 K c A = addA A (kA K) := by unfold liftA; rw [if_pos rfl]
    have e2 : lifted 0 K (c * NP) W = add256 W (K * ONES) := by unfold lifted; rw [if_pos rfl]
    have e3 : liftZ 0 σ = fun t => σ t + (fun _ => (0 : Int)) t := by unfold liftZ; rw [if_pos (by decide)]
    rw [e1, e2, e3]
    exact good_add A (kA K) W (K * ONES) σ (fun _ => 0) hG (good_constK K hK)
  | 1 =>
    have e1 : liftA 1 K c A = addA A (npA c) := by unfold liftA; rw [if_neg (by decide), if_pos rfl]
    have e2 : lifted 1 K (c * NP) W = add256 W (c * NP) := by unfold lifted; rw [if_neg (by decide), if_pos rfl]
    have e3 : liftZ 1 σ = fun t => σ t + (fun _ => (0 : Int)) t := by unfold liftZ; rw [if_pos (by decide)]
    rw [e1, e2, e3]
    exact good_add A (npA c) W (c * NP) σ (fun _ => 0) hG (good_constNP c hc)
  | j + 2 =>
    have e1 : liftA (j + 2) K c A = A := by unfold liftA; rw [if_neg (by omega), if_neg (by omega)]
    have e2 : lifted (j + 2) K (c * NP) W = W := by unfold lifted; rw [if_neg (by omega), if_neg (by omega)]
    have e3 : liftZ (j + 2) σ = σ := by unfold liftZ; rw [if_neg (by omega)]
    rw [e1, e2, e3]; exact hG

theorem shift_inv : ∀ c, c < 8 → (2 ^ SHIFT c * inv2pow (SHIFT c)) % NP = 1 := by decide +kernel
theorem binv_inv : (B * BINV) % NP = 1 := by decide +kernel

theorem xword_eq (f : Nat → Nat) (v : Nat) : xword f v = word (fun u => f (v + 64 * u)) * 2 ^ SHIFT (v % 8) := by
  unfold xword word
  rw [Nat.pow_add, Nat.pow_add, Nat.pow_add, show (2 : Nat) ^ 56 = B from rfl, show (2 : Nat) ^ 112 = B ^ 2 from rfl,
    show (2 : Nat) ^ 168 = B ^ 3 from rfl]
  simp only [Nat.mul_zero, Nat.add_zero, Nat.mul_one]
  generalize 2 ^ SHIFT (v % 8) = m; generalize B = b; grind

theorem mulmod_unit (w P m I : Nat) (h : (m * I) % NP = 1) : (w * m) * (P * I % NP) % NP = w * P % NP := by
  rw [Nat.mul_mod_mod, show (w * m) * (P * I) = (w * P) * (m * I) by grind, Nat.mul_mod, h, Nat.mul_one, Nat.mod_mod]

theorem mulmod_twist (f : Nat → Nat) (v : Nat) :
    mulmod (xword f v) (fwdTwist v) = mulmod (word (fun u => f (v + 64 * u))) (plantWord (twistEl v)) := by
  unfold mulmod fwdTwist; rw [xword_eq]
  exact mulmod_unit _ _ _ _ (shift_inv _ (Nat.mod_lt _ (by decide)))

theorem mulmod_twid (r : Elt) (k b : Nat) :
    mulmod (B * word r) (fwdTwiddle k b) = mulmod (word r) (plantWord (twidEl k b)) := by
  unfold mulmod fwdTwiddle; rw [Nat.mul_comm B]
  exact mulmod_unit _ _ _ _ binv_inv

/-- The S-value of input a of class b in pass 1: the lanes of word v = 8a + b times the twist. -/
def σ1 (f : Nat → Nat) (b a : Nat) : Nat → Int :=
  liftZ a (smulZ (fun u => (f (8 * a + b + 64 * u) : Int)) (fun j => (twistEl (8 * a + b) j : Int)))

theorem fwd_in1 (f : Nat → Nat) (hf : ∀ j, j < 256 → f j ≤ A_IN) (b a : Nat) (hb : b < 8) (ha : a < 8) :
    Good (fwdA1 b a) (fwdIn1 (xword f) b a) (σ1 f b a) := by
  unfold fwdIn1 fwdA1 σ1
  rw [mulmod_twist]
  exact good_lifted _ _ _ a K1 LIFT1 (by decide) (by decide)
    (good_prod _ 0 A_IN (fun u hu => ⟨Nat.zero_le _, hf _ (by omega)⟩) (by decide) _)

theorem fwd_g (f : Nat → Nat) (hf : ∀ j, j < 256 → f j ≤ A_IN) (b k : Nat) (hb : b < 8) (hk : k < 8) :
    phaseU (zdft8 false (fwdIn1 (xword f) b) k) = B * word (red (zdft8Z false (σ1 f b) k)) := by
  obtain ⟨ok, win⟩ := transB_ok false _ (fwd1_ok b hb)
  exact good_phase _ _ _ (good_zdft8 false _ _ _ (fun a ha => fwd_in1 f hf b a hb ha) ok k) (win k hk)

/-- The S-value of input b of index k in pass 2. -/
def σ2 (f : Nat → Nat) (k b : Nat) : Nat → Int :=
  liftZ b (smulZ (fun u => (red (zdft8Z false (σ1 f b) k) u : Int)) (fun j => (twidEl k b j : Int)))

theorem fwd_in2 (f : Nat → Nat) (hf : ∀ j, j < 256 → f j ≤ A_IN) (k b : Nat) (hk : k < 8) (hb : b < 8) :
    Good (fwdA2 k b) (fwdT2 (xword f) k b) (σ2 f k b) := by
  unfold fwdT2 fwdA2 σ2
  rw [fwd_g f hf b k hb hk, mulmod_twid]
  exact good_lifted _ _ _ b K2 LIFT1 (by decide) (by decide)
    (good_prod _ 0 (q - 1) (fun u _ => ⟨Nat.zero_le _, by have := red_lt (zdft8Z false (σ1 f b) k) u; omega⟩)
      (by decide) _)

/-- **The forward kernel's output words**: E_n = B · word of the residues of the S-value of pass 2. -/
theorem fwdE_red (f : Nat → Nat) (hf : ∀ j, j < 256 → f j ≤ A_IN) (n : Nat) (hn : n < 64) :
    fwdE (xword f) n = B * word (red (zdft8Z false (σ2 f (n % 8)) (n / 8))) := by
  obtain ⟨ok, win⟩ := transB_ok false _ (fwd2_ok (n % 8) (Nat.mod_lt _ (by decide)))
  exact good_phase _ _ _ (good_zdft8 false _ _ _ (fun b hb => fwd_in2 f hf (n % 8) b (Nat.mod_lt _ (by decide)) hb) ok _)
    (win _ (by omega))

end L16a
