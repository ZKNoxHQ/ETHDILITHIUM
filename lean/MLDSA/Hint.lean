/- SPDX-License-Identifier: MIT -/
import MLDSA.Params

/-!
Scalar UseHint equivalence for all three parameter sets.

The reference follows `@noble/post-quantum@0.5.4/src/ml-dsa.ts` (decompose,
UseHint) with the Euclidean remainder from `src/_crystals.ts`. Inputs to
UseHint are canonical field elements, so JS integer arithmetic here is exact.
The second route follows the biased Q0.64 cell extraction, low-bit XOR,
wrap correction and parity drop of `pythonref/ntt_mont/gen_matrix65.py`.
The range of the incoming phase error is a premise of the general theorem.
This module works on one lane and does not model interleaving or memory.
-/

namespace MLDSA

/-- Center the low residue with the positive midpoint tie used by Noble.
The exceptional wrap decrements the low residue even at r = q−1. -/
def decomposeNoble (p : Level) (r : Nat) : Nat × Int :=
  let rp : Int := (r % q : Nat)
  let d : Int := 2 * p.gamma2
  let low := rp % d
  let r0 := if low > p.gamma2 then low - d else low
  if rp - r0 = (q : Int) - 1 then (0, r0 - 1)
  else (((rp - r0) / d).toNat, r0)

/-- The parameter table gives exactly the integer quotient used in Noble. -/
theorem hint_modulus (p : Level) : p.m = (q - 1) / (2 * p.gamma2) := by
  cases p <;> decide

private def adjust (m high : Nat) (positive h : Bool) : Nat :=
  if h then
    if positive then (high + 1) % m
    else (((high : Int) - 1) % m).toNat
  else high

def hintNoble (p : Level) (r : Nat) (h : Bool) : Nat :=
  let d := decomposeNoble p r
  adjust p.m d.1 (decide (d.2 > 0)) h

/-- Integer phase with bias 2^64 − 2^33, reduced to one unsigned 64-bit lane.
The 44 kernel first discards the low 32 bits and multiplies by 88.
On 65 and 87 the high five bits give the cell directly. -/
def phaseCell (p : Level) (r : Nat) (err : Int) : Nat :=
  let lane := (((r : Int) * 18446744073709551616 / q + err +
    18446744065119617024) % 18446744073709551616).toNat
  if p.m = 44 then (lane / 4294967296 * 88) / 4294967296
  else lane / 576460752303423488

/-- After XOR and increment the wrap value is 88 (44) or 32 (65/87).
For 44 bit 7 of v+40 produces a mask of 88 exactly at that wrap. -/
def correctCell (m cell : Nat) (h : Bool) : Nat :=
  let v := (cell ^^^ h.toNat) + 1
  if m = 44 then
    (v ^^^ ((((v + 40) &&& 128) * 11) >>> 4)) >>> 1
  else (v >>> 1) &&& 15

def hintPhaseWithError (p : Level) (r : Nat) (h : Bool) (err : Int) : Nat :=
  correctCell p.m (phaseCell p r err) h

def hintPhase (p : Level) (r : Nat) (h : Bool) : Nat :=
  hintPhaseWithError p r h 0

/-- Cell just before the shifted half-interval, cyclically. -/
private def indexCell (p : Level) (r : Nat) : Nat :=
  if r = 0 then 2 * p.m - 1 else (r - 1) / p.gamma2

private def prevCell (m high : Nat) (positive : Bool) : Nat :=
  (2 * high + positive.toNat + (2 * m - 1)) % (2 * m)

set_option maxHeartbeats 2000000 in
private theorem correctCell_eq (p : Level) (high : Nat) (hh : high < p.m)
    (positive h : Bool) :
    correctCell p.m (prevCell p.m high positive) h = adjust p.m high positive h := by
  have check : ∀ i : Fin p.m, ∀ b h : Bool,
      correctCell p.m (prevCell p.m i.val b) h = adjust p.m i.val b h := by
    cases p <;> decide
  exact check ⟨high, hh⟩ positive h

private theorem decide_bit (P : Prop) [Decidable P] :
    (decide P).toNat = if P then 1 else 0 := by
  by_cases hp : P <;> simp [hp]

private theorem noble_index (p : Level) (r : Nat) (hr : r < q) :
    (decomposeNoble p r).1 < p.m ∧
    indexCell p r = prevCell p.m (decomposeNoble p r).1
      (decide ((decomposeNoble p r).2 > 0)) := by
  unfold decomposeNoble
  rw [Nat.mod_eq_of_lt hr]
  cases p <;> simp only [q, Level.m, Level.gamma2, indexCell, prevCell] at *
  all_goals
    repeat' split
  all_goals
    simp [decide_bit]
    repeat' split
  all_goals omega

-- Nonzero residues wrap exactly once after adding the Q0.64 bias.
-- The strict upper bound on the cell index supplies the separation from
-- the last boundary even after truncating 32 bits for ML-DSA-44.
private theorem phase_index (p : Level) (r : Nat) (err : Int) (hr : r < q)
    (lo : -1073741824 ≤ err) (hi : err ≤ 1073741825) :
    phaseCell p r err = indexCell p r := by
  have hround : 0 < r →
      ((r : Int) * 18446744073709551616 / 8380417 + err +
      18446744065119617024) / 18446744073709551616 = 1 := by
    unfold q at hr
    omega
  have hb : (r - 1) / p.gamma2 < 2 * p.m := by
    cases p <;> simp [q, Level.gamma2, Level.m] at * <;> omega
  cases p <;> simp [q, phaseCell, indexCell, Level.m, Level.gamma2] at *
  all_goals split <;> omega

/-- All canonical residues, both hints and every signed phase error in the
specified interval, including one extra unit of incoming carry. -/
theorem hint_eq_with_error (p : Level) (r : Nat) (h : Bool) (err : Int)
    (hr : r < q) (lo : -1073741824 ≤ err) (hi : err ≤ 1073741825) :
    hintPhaseWithError p r h err = hintNoble p r h := by
  obtain ⟨hh, he⟩ := noble_index p r hr
  unfold hintPhaseWithError hintNoble
  rw [phase_index p r err hr lo hi, he]
  exact correctCell_eq p _ hh _ h

theorem hint_eq (p : Level) (r : Nat) (h : Bool) (hr : r < q) :
    hintPhase p r h = hintNoble p r h :=
  hint_eq_with_error p r h 0 hr (by decide) (by decide)

theorem hintNoble_bound (p : Level) (r : Nat) (h : Bool) (hr : r < q) :
    hintNoble p r h < p.m := by
  have hh := (noble_index p r hr).1
  unfold hintNoble adjust
  cases p <;> simp only [Level.m] at *
  all_goals
    repeat' split
  all_goals omega

/-- All corrected values fit the exact output width of W1Coder. -/
theorem hintPhase_fits (p : Level) (r : Nat) (h : Bool) (err : Int)
    (hr : r < q) (lo : -1073741824 ≤ err) (hi : err ≤ 1073741825) :
    hintPhaseWithError p r h err < 2 ^ p.wBits := by
  rw [hint_eq_with_error p r h err hr lo hi]
  exact Nat.lt_of_lt_of_le (hintNoble_bound p r h hr) p.widths.2.2.2.1

/-- `hintNoble` with its adjustment written out, for the FIPS 204 refinement. -/
theorem hintNoble_def (p : Level) (r : Nat) (h : Bool) :
    hintNoble p r h =
      if h = true then
        if (decomposeNoble p r).2 > 0 then ((decomposeNoble p r).1 + 1) % p.m
        else ((((decomposeNoble p r).1 : Int) - 1) % p.m).toNat
      else (decomposeNoble p r).1 := by
  unfold hintNoble adjust
  cases h <;> simp

end MLDSA
