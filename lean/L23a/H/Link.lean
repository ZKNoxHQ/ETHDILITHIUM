/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/Link.lean to the helper V20.
   The formulas of the round templates against `kRound`: under the valuation of the lanes of a state,
   rotated by e, the formula `chiF l` evaluates to bit e of lane l of `kRound` without the round
   constant. -/
import L23a.H.Round
import MLDSA.KS.Helper.KSpec

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Host

/-- Atom 64 s + b is bit b of lane s. -/
def ρA (A : Nat → Nat) (a : Nat) : Bool := (A (a / 64)).testBit (a % 64)

theorem xorL_single {α} (f : α → Bool) (x0 : α) : ∀ (L : List α), L.Nodup → x0 ∈ L →
    (∀ x ∈ L, x ≠ x0 → f x = false) → xorL (L.map f) = f x0
  | [], _, h, _ => by simp at h
  | x :: L, hn, hm, hf => by
    rw [List.map_cons, xorL_cons]
    have hn' := List.nodup_cons.1 hn
    by_cases hx : x = x0
    · subst hx
      have : xorL (L.map f) = false := by
        rw [← xorL_map_false L]
        exact xorL_map_congr L f _ (fun y hy => hf y (List.mem_cons_of_mem _ hy) (fun e => hn'.1 (e ▸ hy)))
      rw [this, Bool.xor_false]
    · rw [hf x (by simp) hx, Bool.false_xor]
      exact xorL_single f x0 L hn'.2 (by simpa [Ne.symm hx] using hm) (fun y hy => hf y (List.mem_cons_of_mem _ hy))

theorem par_pow (σ : Nat → Bool) (a : Nat) (ha : a < 64 * NB) : par σ (2 ^ a) = σ a := by
  unfold par
  rw [xorL_single _ (a / 64) _ List.nodup_range (List.mem_range.2 (by unfold NB at ha ⊢; omega))]
  · unfold parB
    rw [xorL_single _ (a % 64) _ List.nodup_range (List.mem_range.2 (by omega))]
    · rw [Nat.testBit_two_pow, show 64 * (a / 64) + a % 64 = a by omega]; simp
    · intro i _ hi
      rw [Nat.testBit_two_pow]
      have : a ≠ 64 * (a / 64) + i := by omega
      simp [this]
  · intro b _ hb
    unfold parB
    rw [← xorL_map_false (List.range 64)]
    apply xorL_map_congr
    intro i hi
    rw [Nat.testBit_two_pow]
    have : a ≠ 64 * b + i := by simp at hi; omega
    simp [this]

theorem rotV_atom (A : Nat → Nat) (e s b : Nat) (hb : b < 64) :
    rotV e (ρA A) (64 * s + b) = (A s).testBit ((b + e) % 64) := by
  unfold rotV ρA
  have h1 : (64 * s + b) / 64 = s := by omega
  have h2 : (64 * s + b) % 64 = b := by omega
  rw [h1, h2]
  have h3 : (64 * s + (b + e) % 64) / 64 = s := by omega
  have h4 : (64 * s + (b + e) % 64) % 64 = (b + e) % 64 := by omega
  rw [h3, h4]

theorem par_atom (A : Nat → Nat) (e s b : Nat) (hb : b < 64) (hs : s < 64) :
    par (rotV e (ρA A)) (2 ^ (64 * s + b)) = (A s).testBit ((b + e) % 64) := by
  rw [par_pow _ _ (by unfold NB; omega), rotV_atom A e s b hb]

theorem par_col (A : Nat → Nat) (e x k : Nat) (hx : x < 5) (hk : k < 64) :
    par (rotV e (ρA A)) (colMask x k) = kcol A x ((k + e) % 64) := by
  unfold colMask kcol
  simp only [par_xor]
  rw [show 64 * x + k = 64 * x + k from rfl, par_atom A e x k hk (by omega), par_atom A e (x + 5) k hk (by omega),
    par_atom A e (x + 10) k hk (by omega), par_atom A e (x + 15) k hk (by omega), par_atom A e (x + 20) k hk (by omega)]

theorem piSrc_eq : piSrc = piT := by decide
theorem kRhoN_eq : kRhoN = rhoT := rfl
theorem piT_lt (j : Nat) : piT.getD j 0 < 25 := by
  by_cases hj : j < 25
  · revert j; decide
  · simp [piT, hj]
theorem rhoT_lt (i : Nat) : rhoT.getD i 0 < 64 := by
  by_cases hi : i < 25
  · revert i; decide
  · simp [rhoT, hi]

theorem par_bMask (A : Nat → Nat) (j e : Nat) (he : e < 64) :
    par (rotV e (ρA A)) (bMask j 0) = kB A j e := by
  unfold bMask kB
  simp only [piSrc_eq, kRhoN_eq]
  have hs := piT_lt j
  have hn := rhoT_lt (piT.getD j 0)
  generalize piT.getD j 0 = s at hs hn ⊢
  generalize rhoT.getD s 0 = n at hn ⊢
  simp only [par_xor]
  rw [par_atom A e s _ (Nat.mod_lt _ (by decide)) (by omega), par_col A e _ _ (by omega) (Nat.mod_lt _ (by decide)),
    par_col A e _ _ (by omega) (Nat.mod_lt _ (by decide))]
  by_cases h0 : n = 0
  · subst h0
    simp only [if_true]
    have e1 : ((0 + 64 - 0) % 64 + e) % 64 = e := by omega
    have e2 : ((0 + 64 - 0) % 64 + 63) % 64 + e = e + 64 - 1 := by omega
    rw [e1, e2, Bool.xor_assoc]
  · rw [if_neg h0]
    have e1 : ((0 + 64 - n) % 64 + e) % 64 = (e + 64 - n) % 64 := by omega
    have e2 : (((0 + 64 - n) % 64 + 63) % 64 + e) % 64 = ((e + 64 - n) % 64 + 64 - 1) % 64 := by omega
    rw [e1, e2, Bool.xor_assoc]

end MLDSA.KS.Helper.V
