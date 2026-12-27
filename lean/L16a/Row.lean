/- SPDX-License-Identifier: MIT -/
import L16a.Extract

set_option autoImplicit false

/-!
# One row of the verifier in the S layout, end to end (forward kernel → key contract → inverse kernel)

`s_row`: for the five inputs (four response polynomials and the challenge, fields at most q + 2^17, loaded by
`xword`) and the NTT-domain key entries Â_ij (any values; constants `slabConst (fromNtt Â_ij n) n`), the inverse
kernel's extraction of row i, lane t of word v, is the half-step index of coefficient v + 64 t of nist-lean's
NTT⁻¹ of Σ_j NTT(-f_j) ∘ Â_ij. Non-vacuity witnesses at the end.
-/

namespace L16a

/-- -f mod q. -/
def negPoly (f : Nat → Nat) : Nat → Nat := fun j => (q - f j % q) % q

theorem slabIn_congr (E E' : Nat → Nat → Nat) (C : Nat → Nat → Nat → Nat) (h : ∀ j n, n < 64 → E j n = E' j n)
    (n0 i k : Nat) (hn0 : n0 < 8) (hk : k < 8) : slabIn E C n0 i k = slabIn E' C n0 i k := by
  unfold slabIn
  simp only []
  rw [h 0 _ (by omega), h 1 _ (by omega), h 2 _ (by omega), h 3 _ (by omega), h 4 _ (by omega)]

theorem slabOut_congr (E E' : Nat → Nat → Nat) (C : Nat → Nat → Nat → Nat) (h : ∀ j n, n < 64 → E j n = E' j n)
    (i idx : Nat) : slabOut E C i idx = slabOut E' C i idx := by
  unfold slabOut
  rw [zdft8_congr true (slabIn E C (idx % 8) i) (slabIn E' C (idx % 8) i)
    (fun k hk => slabIn_congr E E' C h _ i k (Nat.mod_lt _ (by decide)) hk)]

theorem invN_congr (D D' : Nat → Nat) (h : ∀ idx, idx < 64 → D idx = D' idx) (v : Nat) : invN D v = invN D' v := by
  unfold invN; rw [invY_congr D D' h v]

/-- **One row of the S layout is FIPS 204's**. -/
theorem s_row (f : Nat → Nat → Nat) (hf : ∀ j x, x < 256 → f j x ≤ A_IN) (Ahat : Nat → Nat → Nat → Nat)
    (i v t : Nat) (hv : v < 64) (ht : t < 4) :
    extractLane (invN (fun idx => slabOut (fun j n => fwdE (xword (f j)) n)
      (fun n i j => slabConst (fromNtt (Ahat i j) n) n) i idx) v) t =
    halfStep (nttInvOf (fun x => sumN 5 (fun j => nttOf (negPoly (f j)) x * Ahat i j x) % q) (v + 64 * t)) := by
  have he : ∀ j n u, u < 4 → forward (negPoly (f j)) n u < q := fun j n u _ => ssum_lt _ _ u
  have hE : ∀ j n, n < 64 → fwdE (xword (f j)) n = B * word (forward (negPoly (f j)) n) :=
    fun j n hn => fwdE_spec (f j) (hf j) n hn
  have h1 : ∀ idx, idx < 64 → slabOut (fun j n => fwdE (xword (f j)) n)
      (fun n i j => slabConst (fromNtt (Ahat i j) n) n) i idx =
      B * word (junction (fun n => ssum 5 (fun j => smul (forward (negPoly (f j)) n) (fromNtt (Ahat i j) n))) idx) := by
    intro idx hidx
    rw [slabOut_congr _ (fun j n => B * word (forward (negPoly (f j)) n)) _ hE i idx]
    exact slabOut_spec (fun j n => forward (negPoly (f j)) n) (fun n i j => fromNtt (Ahat i j) n) he i idx hidx
  rw [invN_congr _ _ h1 v, extract_spec (fun idx => junction (fun n => ssum 5 (fun j => smul (forward (negPoly (f j)) n)
    (fromNtt (Ahat i j) n))) idx) (fun idx t _ => ssum_lt _ _ t) v t hv ht]
  apply congrArg halfStep
  rw [← row_invWord (fun j => nttOf (negPoly (f j))) (fun j => Ahat i j) v t hv ht,
    invWord_junction _ v t hv ht, invWord_junction _ v t hv ht]
  apply inverse_congr _ _ _ _ (by omega)
  intro n hn u hu
  unfold ssum
  rw [sumN_congr _ _ _ (fun j _ => smul_congr _ _ _ (fun w hw => forward_eq_fromNtt _ n hn w hw) u hu)]

/-! ## Non-vacuity witnesses (every hypothesis of the main theorems is satisfiable) -/

theorem fwdE_spec_nonvacuous : (∀ j, j < 256 → (fun _ => 0 : Nat → Nat) j ≤ A_IN) ∧
    fwdE (xword fun _ => 0) 0 = B * word (forward (fun j => (q - (fun _ => 0 : Nat → Nat) j % q) % q) 0) :=
  ⟨fun _ _ => Nat.zero_le _, fwdE_spec _ (fun _ _ => Nat.zero_le _) 0 (by decide)⟩

theorem slabOut_spec_nonvacuous : ∀ j n u, u < 4 → (fun _ _ _ => 0 : Nat → Nat → Elt) j n u < q :=
  fun _ _ _ _ => show 0 < q by decide

theorem invY_spec_nonvacuous : ∀ idx t, t < 4 → (fun _ _ => 0 : Nat → Elt) idx t < q := fun _ _ _ => show 0 < q by decide

theorem s_row_nonvacuous : ∀ j x, x < 256 → (fun _ _ => 0 : Nat → Nat → Nat) j x ≤ A_IN := fun _ _ _ => Nat.zero_le _

theorem good_nonvacuous : Good (kA 0) (0 * ONES) (fun _ => 0) := good_constK 0 (by decide)

theorem zdft8ok_nonvacuous : Zdft8OK (fwdA1 0) ∧ Window (zdft8A false (fwdA1 0) 0) :=
  ⟨(transB_ok false _ (fwd1_ok 0 (by decide))).1, (transB_ok false _ (fwd1_ok 0 (by decide))).2 0 (by decide)⟩

theorem rotOK_nonvacuous : RotOK (addA (fwdA1 0 2) (fwdA1 0 6)) := (transB_ok false _ (fwd1_ok 0 (by decide))).1.1

end L16a
