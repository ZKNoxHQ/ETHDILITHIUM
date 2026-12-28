/- SPDX-License-Identifier: MIT
   The deployed DFX ML-DSA-65 kernel feeds the last three layers without
   the 80q lift of MLDSA.Phase: the first operand is signed like the
   others, except for the all-positive output 0. This file redoes the carry
   and error analysis of MLDSA.Phase for these inputs. The carry intervals
   are computed by interval iteration (tools/ks_inv_gen.py); Lean checks them.
   The proofs of digits0_eq and its helpers are those of MLDSA.Phase. -/
import MLDSA.Phase

namespace MLDSA.Phase
open MLDSA

def Inputs0 (o : Out) (x : Four) : Prop :=
  let b : Int := if o = .o0 then 32 else 0
  let d := width o * q
  b * q - d ≤ x.1 ∧ x.1 ≤ b * q + d ∧
  -d ≤ x.2.1 ∧ x.2.1 ≤ d ∧ -d ≤ x.2.2.1 ∧ x.2.2.1 ≤ d ∧
  -d ≤ x.2.2.2 ∧ x.2.2.2 ≤ d

def interval0 : Out → Int × Int
  | .o0 => (0, 534251584)
  | .o1 => (-82097577, 82097576)
  | .o2 => (-108474977, 108474976)
  | .o3 => (-138265209, 138265208)
  | .o4 => (-1494081, 1494080)
  | .o5 => (-138265209, 138265208)
  | .o6 => (-108474977, 108474976)
  | .o7 => (-82097577, 82097576)

def Carry0 (o : Out) (k : Int) : Prop := (interval0 o).1 ≤ k ∧ k ≤ (interval0 o).2

theorem carry0_zero (o : Out) : Carry0 o 0 := by
  cases o <;> simp [Carry0, interval0]

set_option maxHeartbeats 3000000 in
theorem step0 (o : Out) (x : Four) (k : Int) (hx : Inputs0 o x) (hk : Carry0 o k) :
    Carry0 o (raw o x k / B) ∧
    -(1073741824 * (q : Int)) ≤ q * raw o x k - B * dot (weights o) x ∧
    q * raw o x k - B * dot (weights o) x ≤ 1073741824 * (q : Int) := by
  cases o <;>
    simp [q, B, raw, dot, weights, coeffs, Inputs0, width, Carry0, interval0] at * <;>
    omega

theorem error0_bound (o : Out) (x : Four) (k : Int) (hx : Inputs0 o x) (hk : Carry0 o k) :
    let e := error (dot (weights o) x) (raw o x k)
    (-1073741824 ≤ e ∧ e ≤ 1073741824) := by
  obtain ⟨_, lo, hi⟩ := step0 o x k hx hk
  simp only [error, residue, B, q] at *
  omega

theorem fromRaw0_eq (p : Level) (s u : Int) (bit h : Bool) :
    fromRaw p u bit h =
      hintPhaseWithError p (residue s) h (effectiveError s u bit) := by
  have he : (residue s : Int) * B / q + effectiveError s u bit + 18446744065119617024 =
      u + bit.toNat + 18446744065119617024 + B * (-(s / q)) := by
    unfold effectiveError error B
    omega
  unfold fromRaw fromDigit hintPhaseWithError phaseCell
  unfold B at *
  rw [he, Int.add_mul_emod_self_left]

theorem useHint0_eq (p : Level) (o : Out) (x : Four) (k : Int) (bit h : Bool)
    (hx : Inputs0 o x) (hk : Carry0 o k) :
    fromRaw p (raw o x k) bit h = hintNoble p (residue (dot (weights o) x)) h := by
  rw [fromRaw0_eq]
  have he := error0_bound o x k hx hk
  have e2 : -1073741824 ≤ effectiveError (dot (weights o) x) (raw o x k) bit ∧
      effectiveError (dot (weights o) x) (raw o x k) bit ≤ 1073741825 := by
    unfold effectiveError
    cases bit <;> simp [Bool.toNat] <;> omega
  exact hint_eq_with_error p _ h _ (by unfold residue q; omega) e2.1 e2.2

theorem biased0_cons (o : Out) (x : Four) (xs : List Four) :
    biased o (x :: xs) = dot (coeffs o) x + 18446744065119617024 + B * biased o xs := by
  simp only [biased, List.length_cons, pack, bias, dot, Int.mul_add]
  cases o <;> simp [coeffs, B] <;> omega

theorem next0 (u t : Int) (bit : Bool) :
    ∃ b : Bool, (u + bit.toNat + 18446744065119617024 + B * t) / B =
      t + u / B + b.toNat := by
  by_cases h : u % B + bit.toNat + 18446744065119617024 < B
  · exact ⟨false, by cases bit <;> simp [B, Bool.toNat] at * <;> omega⟩
  · exact ⟨true, by cases bit <;> simp [B, Bool.toNat] at * <;> omega⟩

theorem digits0_eq (p : Level) (o : Out) (xs : List Four)
    (k : Int) (bit h : Bool) (i : Nat) (hi : i < xs.length)
    (hx : ∀ x ∈ xs, Inputs0 o x) (hk : Carry0 o k) :
    fromDigit p (digit (biased o xs + k + bit.toNat) i) h =
    hintNoble p (residue (dot (weights o) xs[i])) h := by
  induction xs generalizing k bit i with
  | nil => simp at hi
  | cons x xs ih =>
    have hx0 := hx x (by simp)
    have he : biased o (x :: xs) + k + bit.toNat =
        raw o x k + bit.toNat + 18446744065119617024 + B * biased o xs := by
      rw [biased0_cons]
      unfold raw
      omega
    rw [he]
    cases i with
    | zero =>
      rw [digit, Int.add_mul_emod_self_left]
      exact useHint0_eq p o x k bit h hx0 hk
    | succ i =>
      obtain ⟨b, hb⟩ := next0 (raw o x k) (biased o xs) bit
      rw [digit, hb]
      exact ih _ b i (by simpa using hi) (fun y hy => hx y (by simp [hy]))
        (step0 o x k hx0 hk).1

theorem digit0_mod (u : Int) (i : Nat) (hi : i < 4) :
    digit (u % (2^256)) i = digit u i := by
  have hc : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 := by omega
  rcases hc with rfl | rfl | rfl | rfl <;> simp [digit, B] <;> omega

theorem inputs0_of_bounded (o : Out) (v : Octet) (hv : Bounded v) : Inputs0 o (operands o v 0) := by
  have h0 := hv 0
  have h1 := hv 1
  have h2 := hv 2
  have h3 := hv 3
  have h4 := hv 4
  have h5 := hv 5
  have h6 := hv 6
  have h7 := hv 7
  cases o <;> simp [Inputs0, operands, width, q] at * <;> omega

/-- Four parallel octets entering the last three layers without lift. -/
theorem octet0_eq (p : Level) (o : Out) (vs : List Octet) (h : Bool)
    (i : Nat) (hi : i < vs.length) (hl : vs.length = 4) (hv : ∀ v ∈ vs, Bounded v) :
    fromDigit p (digit ((factored o (pack (vs.map (fun v => operands o v 0))) + bias 4) % (2^256)) i) h =
    hintNoble p (residue (dot (inverse o) (operands o vs[i] 0))) h := by
  rw [factored_eq, digit0_mod _ i (by omega)]
  have hx : ∀ x ∈ vs.map (fun v => operands o v 0), Inputs0 o x := by
    intro x hx
    obtain ⟨v, hmem, rfl⟩ := List.mem_map.mp hx
    exact inputs0_of_bounded o v (hv v hmem)
  have e := digits0_eq p o (vs.map (fun v => operands o v 0)) 0 false h i (by simpa using hi) hx (carry0_zero o)
  have hl' : (vs.map (fun v => operands o v 0)).length = 4 := by simpa using hl
  simp only [biased, hl', Int.add_zero, Bool.toNat_false] at e
  rw [show ((0 : Nat) : Int) = 0 from rfl, Int.add_zero] at e
  rw [e, List.getElem_map]
  unfold residue
  rw [exact_eq]

end MLDSA.Phase
