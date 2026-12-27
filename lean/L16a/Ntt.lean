/- SPDX-License-Identifier: MIT -/
import L16a.Field
import L7.Ntt

set_option autoImplicit false

/-!
# nist-lean's NTT is evaluation at the odd powers of psi

`ntt_eval`: entry i of `MLDSA.FIPS204.NTT w` is the residue of
sum over j of w_j psi^((2 brv8(i) + 1) j). Layer by layer (L7's `nttWhile_spec`): after the layers down to
`len`, entry x holds the residue of P mod (X^len - psi^(ex len (x / len))) at coefficient x % len.
-/

namespace L16a

open Fin.IntCast Fin.NatCast

def zF : F := 1753

/-- Exponent of the modulus of block b of size len: X^len - psi^(ex len b). -/
def ex (len b : Nat) : Nat := (2 * brv8 (b * len) + 1) * len

/-- The invariant after the layers down to `len`. -/
def NInv (w : Array Int) (len : Nat) (A : Array Int) : Prop :=
  A.size = 256 ∧ ∀ x, x < 256 → ((A.getD x 0 : Int) : F) =
    sumF (256 / len) (fun t => ((MLDSA.FIPS204.coeff w (x % len + t * len) : Int) : F) * zF ^ (ex len (x / len) * t))

theorem zF_256 : zF ^ 256 = -1 := by decide

/-- The tables: exponents of the twiddles and of the moduli. -/
theorem ex_facts : ∀ len, L7.Lens len → ∀ b, b < 128 / len →
    ex (2 * len) b = 2 * ex len (2 * b) ∧ ex len (2 * b + 1) = ex len (2 * b) + 256 ∧
    MLDSA.FIPS204.zetas (128 / len + b) = 1753 ^ ex len (2 * b) % 8380417 := by
  intro len hl b hb
  unfold L7.Lens at hl
  rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> revert b <;> decide

theorem zetas_F (len : Nat) (hl : L7.Lens len) (b : Nat) (hb : b < 128 / len) :
    (((MLDSA.FIPS204.zetas (128 / len + b) : Nat) : Int) : F) = zF ^ ex len (2 * b) := by
  rw [(ex_facts len hl b hb).2.2, intCast_natCast, natCast_modF, natCast_powF]; rfl

theorem flo_F (z a b : Int) : ((L7.flo z a b : Int) : F) = (a : F) + (z : F) * (b : F) := by
  unfold L7.flo; simp only [MLDSA.q]
  have e : ((8380417 : Nat) : Int) = 8380417 := rfl
  rw [e, intCast_emod, intCast_addF, intCast_emod, intCast_mulF]

theorem fhi_F (z a b : Int) : ((L7.fhi z a b : Int) : F) = (a : F) - (z : F) * (b : F) := by
  unfold L7.fhi; simp only [MLDSA.q]
  have e : ((8380417 : Nat) : Int) = 8380417 := rfl
  rw [e, intCast_emod, intCast_subF, intCast_emod, intCast_mulF]

/-- The algebra of one butterfly on the sums. -/
theorem split_lo (N : Nat) (g : Nat → F) (c : F) :
    sumF (2 * N) (fun t => g t * c ^ t) =
      sumF N (fun t => g (2 * t) * (c ^ 2) ^ t) + c * sumF N (fun t => g (2 * t + 1) * (c ^ 2) ^ t) := by
  rw [sumF_split, ← sumF_mul]
  congr 1
  · apply sumF_congr; intro t _; rw [pow_mulF]
  · apply sumF_congr; intro t _
    rw [pow_addF, pow_mulF, Lean.Grind.Semiring.pow_one]; grind

theorem split_hi (N : Nat) (g : Nat → F) (c : F) :
    sumF (2 * N) (fun t => g t * (c * zF ^ 256) ^ t) =
      sumF N (fun t => g (2 * t) * (c ^ 2) ^ t) - c * sumF N (fun t => g (2 * t + 1) * (c ^ 2) ^ t) := by
  rw [split_lo]
  have e : (c * zF ^ 256) ^ 2 = c ^ 2 := by rw [zF_256]; grind
  rw [e, zF_256]; grind

theorem lo_alg (N E r len : Nat) (f : Nat → F) :
    sumF N (fun t => f (r + t * (2 * len)) * zF ^ ((2 * E) * t)) +
      zF ^ E * sumF N (fun t => f (r + len + t * (2 * len)) * zF ^ ((2 * E) * t)) =
    sumF (2 * N) (fun t => f (r + t * len) * zF ^ (E * t)) := by
  rw [sumF_congr (2 * N) _ (fun t => f (r + t * len) * (zF ^ E) ^ t) (fun t _ => by rw [pow_mulF]), split_lo]
  congr 1
  · apply sumF_congr; intro t _
    rw [show r + 2 * t * len = r + t * (2 * len) by rw [Nat.mul_comm 2 t, Nat.mul_assoc],
      ← pow_mulF, ← pow_mulF, show 2 * E * t = E * (2 * t) by rw [Nat.mul_comm 2 E, Nat.mul_assoc]]
  · congr 1; apply sumF_congr; intro t _
    rw [show r + (2 * t + 1) * len = r + len + t * (2 * len) by
        rw [Nat.add_mul, Nat.one_mul, Nat.mul_comm 2 t, Nat.mul_assoc]; omega,
      ← pow_mulF, ← pow_mulF, show 2 * E * t = E * (2 * t) by rw [Nat.mul_comm 2 E, Nat.mul_assoc]]

theorem hi_alg (N E r len : Nat) (f : Nat → F) :
    sumF N (fun t => f (r + t * (2 * len)) * zF ^ ((2 * E) * t)) -
      zF ^ E * sumF N (fun t => f (r + len + t * (2 * len)) * zF ^ ((2 * E) * t)) =
    sumF (2 * N) (fun t => f (r + t * len) * zF ^ ((E + 256) * t)) := by
  rw [sumF_congr (2 * N) _ (fun t => f (r + t * len) * (zF ^ E * zF ^ 256) ^ t)
    (fun t _ => by rw [pow_mulF, pow_addF]), split_hi]
  congr 1
  · apply sumF_congr; intro t _
    rw [show r + 2 * t * len = r + t * (2 * len) by rw [Nat.mul_comm 2 t, Nat.mul_assoc],
      ← pow_mulF, ← pow_mulF, show 2 * E * t = E * (2 * t) by rw [Nat.mul_comm 2 E, Nat.mul_assoc]]
  · congr 1; apply sumF_congr; intro t _
    rw [show r + (2 * t + 1) * len = r + len + t * (2 * len) by
        rw [Nat.add_mul, Nat.one_mul, Nat.mul_comm 2 t, Nat.mul_assoc]; omega,
      ← pow_mulF, ← pow_mulF, show 2 * E * t = E * (2 * t) by rw [Nat.mul_comm 2 E, Nat.mul_assoc]]

theorem dm_lo (x len : Nat) (h : 0 < len) (hlo : x % (2 * len) < len) :
    x % len = x % (2 * len) ∧ x / len = 2 * (x / (2 * len)) ∧
      (x + len) % (2 * len) = x % (2 * len) + len ∧ (x + len) / (2 * len) = x / (2 * len) := by
  have hx := (Nat.mod_add_div x (2 * len)).symm
  generalize x % (2 * len) = r at hx hlo ⊢
  generalize x / (2 * len) = b at hx ⊢
  subst hx
  have h2 : 0 < 2 * len := by omega
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [show 2 * len * b = len * (2 * b) by rw [Nat.mul_comm 2 len, Nat.mul_assoc],
      Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt hlo]
  · rw [show 2 * len * b = len * (2 * b) by rw [Nat.mul_comm 2 len, Nat.mul_assoc],
      Nat.add_mul_div_left _ _ h, Nat.div_eq_of_lt hlo, Nat.zero_add]
  · rw [show r + 2 * len * b + len = (r + len) + 2 * len * b by omega, Nat.add_mul_mod_self_left,
      Nat.mod_eq_of_lt (by omega)]
  · rw [show r + 2 * len * b + len = (r + len) + 2 * len * b by omega, Nat.add_mul_div_left _ _ h2,
      Nat.div_eq_of_lt (by omega), Nat.zero_add]

theorem dm_hi (x len : Nat) (h : 0 < len) (hhi : ¬ x % (2 * len) < len) :
    len ≤ x ∧ x % len = (x - len) % (2 * len) ∧ x / len = 2 * ((x - len) / (2 * len)) + 1 ∧
      (x - len) % (2 * len) + len = x % (2 * len) ∧ (x - len) / (2 * len) = x / (2 * len) := by
  have hx := (Nat.mod_add_div x (2 * len)).symm
  have hlt := Nat.mod_lt x (show 2 * len > 0 by omega)
  generalize x % (2 * len) = r at hx hhi hlt ⊢
  generalize x / (2 * len) = b at hx ⊢
  subst hx
  have h2 : 0 < 2 * len := by omega
  have e : r + 2 * len * b - len = (r - len) + 2 * len * b := by omega
  have e2 : r + 2 * len * b = (r - len) + len * (2 * b + 1) := by
    have : len * (2 * b + 1) = 2 * len * b + len := by
      rw [Nat.mul_add, Nat.mul_one, ← Nat.mul_assoc, Nat.mul_comm len 2]
    omega
  have m1 : (r - len + 2 * len * b) % (2 * len) = r - len := by
    rw [Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt (by omega)]
  have d1 : (r - len + 2 * len * b) / (2 * len) = b := by
    rw [Nat.add_mul_div_left _ _ h2, Nat.div_eq_of_lt (by omega), Nat.zero_add]
  have m2 : (r + 2 * len * b) % len = r - len := by
    rw [e2, Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt (by omega)]
  have d2 : (r + 2 * len * b) / len = 2 * b + 1 := by
    rw [e2, Nat.add_mul_div_left _ _ h, Nat.div_eq_of_lt (by omega), Nat.zero_add]
  rw [e]
  exact ⟨by omega, by rw [m2, m1], by rw [d2, d1], by rw [m1]; omega, d1⟩

theorem step (w : Array Int) (len : Nat) (hl : L7.Lens len) (A : Array Int) (h : NInv w (2 * len) A) :
    (MLDSA.FIPS204.nttWhile len (128 / len) 0 (128 / len - 1, A)).1 = 256 / len - 1 ∧
      NInv w len (MLDSA.FIPS204.nttWhile len (128 / len) 0 (128 / len - 1, A)).2 := by
  have hpos := L7.lens_pos hl
  have ⟨d1, d2, d3, d4⟩ := L7.lens_div len hl
  obtain ⟨h1, h2, h3⟩ := L7.nttWhile_spec len hl (128 / len) 0 (128 / len - 1) A h.1 (by omega)
  refine ⟨by rw [h1]; omega, h2, fun x hx => ?_⟩
  have hN : 256 / len = 2 * (256 / (2 * len)) := by
    unfold L7.Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> rfl
  rw [h3, if_pos (by omega), Nat.sub_zero]
  have hk : 128 / len - 1 + 1 + x / (2 * len) = 128 / len + x / (2 * len) := by omega
  rw [hk]
  have hb : x / (2 * len) < 128 / len := by
    unfold L7.Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> omega
  obtain ⟨e1, e2, _⟩ := ex_facts len hl _ hb
  split
  · next hlo =>
    have hxl : x + len < 256 := by
      unfold L7.Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> omega
    rw [flo_F, h.2 x hx, h.2 (x + len) hxl, zetas_F len hl _ hb, hN]
    obtain ⟨q1, q2, q3, q4⟩ := dm_lo x len hpos hlo
    rw [q1, q2, q3, q4, e1]
    generalize x % (2 * len) = r
    generalize ex len (2 * (x / (2 * len))) = E
    exact lo_alg _ _ _ _ (fun i => ((MLDSA.FIPS204.coeff w i : Int) : F))
  · next hhi =>
    obtain ⟨q0, q1, q2, q3, q4⟩ := dm_hi x len hpos hhi
    rw [fhi_F, h.2 x hx, h.2 (x - len) (by omega), zetas_F len hl _ hb, hN]
    rw [q1, q2, ← q3, ← q4]
    have hb' : (x - len) / (2 * len) < 128 / len := by rw [q4]; exact hb
    obtain ⟨e1', e2', _⟩ := ex_facts len hl _ hb'
    rw [e1', e2']
    generalize (x - len) % (2 * len) = r
    generalize ex len (2 * ((x - len) / (2 * len))) = E
    exact hi_alg _ _ _ _ (fun i => ((MLDSA.FIPS204.coeff w i : Int) : F))

end L16a

namespace L16a
open Fin.IntCast Fin.NatCast

theorem step_range (len : Nat) (hl : L7.Lens len) (A : Array Int) (hA : A.size = 256) (x : Nat) (hx : x < 256) :
    0 ≤ (MLDSA.FIPS204.nttWhile len (128 / len) 0 (128 / len - 1, A)).2.getD x 0 ∧
      (MLDSA.FIPS204.nttWhile len (128 / len) 0 (128 / len - 1, A)).2.getD x 0 < 8380417 := by
  have ⟨d1, _, _, _⟩ := L7.lens_div len hl
  obtain ⟨_, _, h3⟩ := L7.nttWhile_spec len hl (128 / len) 0 (128 / len - 1) A hA (by omega)
  rw [h3, if_pos (by omega)]
  split
  · unfold L7.flo; simp only [MLDSA.q]
    exact ⟨Int.emod_nonneg _ (by decide), Int.emod_lt_of_pos _ (by decide)⟩
  · unfold L7.fhi; simp only [MLDSA.q]
    exact ⟨Int.emod_nonneg _ (by decide), Int.emod_lt_of_pos _ (by decide)⟩

theorem step' (w : Array Int) (len : Nat) (hl : L7.Lens len) (st : Nat × Array Int) (hm : st.1 = 128 / len - 1)
    (h : NInv w (2 * len) st.2) :
    (MLDSA.FIPS204.nttWhile len (128 / len) 0 st).1 = 256 / len - 1 ∧
      NInv w len (MLDSA.FIPS204.nttWhile len (128 / len) 0 st).2 ∧
      ∀ x, x < 256 → 0 ≤ (MLDSA.FIPS204.nttWhile len (128 / len) 0 st).2.getD x 0 ∧
        (MLDSA.FIPS204.nttWhile len (128 / len) 0 st).2.getD x 0 < 8380417 := by
  obtain ⟨m, A⟩ := st
  simp only at hm h
  subst hm
  exact ⟨(step w len hl A h).1, (step w len hl A h).2, fun x hx => step_range len hl A h.1 x hx⟩

theorem ninv_start (w : Array Int) :
    NInv w 256 (MLDSA.FIPS204.poly fun j => MLDSA.FIPS204.coeff w j % (MLDSA.q : Int)) := by
  refine ⟨MLDSA.FIPS204.poly_size _, fun x hx => ?_⟩
  rw [L7.getD_poly _ x hx]
  show _ = sumF 0 _ + _
  rw [sumF_zero, Nat.mod_eq_of_lt hx]
  simp only []
  rw [Nat.zero_mul, Nat.add_zero, Nat.mul_zero, Lean.Grind.Semiring.pow_zero]
  simp only [MLDSA.q]
  have e : ((8380417 : Nat) : Int) = 8380417 := rfl
  rw [e, intCast_emod]; grind

/-- The invariant at the end of Algorithm 41, with the range of the entries. -/
theorem ntt_ninv (w : Array Int) : NInv w 1 (MLDSA.FIPS204.NTT w) ∧
    ∀ x, x < 256 → 0 ≤ (MLDSA.FIPS204.NTT w).getD x 0 ∧ (MLDSA.FIPS204.NTT w).getD x 0 < 8380417 := by
  unfold MLDSA.FIPS204.NTT
  simp only [List.foldl_cons, List.foldl_nil]
  have L : ∀ len, len = 1 ∨ len = 2 ∨ len = 4 ∨ len = 8 ∨ len = 16 ∨ len = 32 ∨ len = 64 ∨ len = 128 → L7.Lens len :=
    fun _ h => h
  have a1 := step' w 128 (L _ (by omega)) (0, MLDSA.FIPS204.poly fun j => MLDSA.FIPS204.coeff w j % (MLDSA.q : Int))
    rfl (ninv_start w)
  have a2 := step' w 64 (L _ (by omega)) _ a1.1 a1.2.1
  have a3 := step' w 32 (L _ (by omega)) _ a2.1 a2.2.1
  have a4 := step' w 16 (L _ (by omega)) _ a3.1 a3.2.1
  have a5 := step' w 8 (L _ (by omega)) _ a4.1 a4.2.1
  have a6 := step' w 4 (L _ (by omega)) _ a5.1 a5.2.1
  have a7 := step' w 2 (L _ (by omega)) _ a6.1 a6.2.1
  have a8 := step' w 1 (L _ (by omega)) _ a7.1 a7.2.1
  exact a8.2

/-- **nist-lean's NTT is evaluation**: entry i is the value of the polynomial at psi^(2 brv8(i) + 1). -/
theorem ntt_eval (w : Array Int) (i : Nat) (hi : i < 256) :
    (((MLDSA.FIPS204.NTT w).getD i 0 : Int) : F) =
      sumF 256 (fun j => ((MLDSA.FIPS204.coeff w j : Int) : F) * zF ^ ((2 * brv8 i + 1) * j)) := by
  rw [(ntt_ninv w).1.2 i hi]
  apply sumF_congr; intro t _
  simp only [Nat.mod_one, Nat.mul_one, Nat.div_one, Nat.zero_add, ex]

end L16a
