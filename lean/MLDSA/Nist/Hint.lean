/- SPDX-License-Identifier: MIT -/
import MLDSA.Nist.Bits
import MLDSA.Hint
import MLDSA.HintRows

/-!
HintBitUnpack and UseHint of FIPS 204 against `hintsNoble` and `hintNoble`.
The standard checks each count, then the positions of that polynomial, then
the next count. The Noble model checks all counts first. Both give ⊥ on the
same inputs and the same polynomials otherwise.
-/
namespace MLDSA.FIPS204
open MLDSA.HintRows

set_option maxHeartbeats 4000000 in
/-- Algorithm 40 on a canonical residue. Both sides are case analyses on the
position of r in its interval of width 2·γ2. -/
theorem useHint_eq (p : Level) (h : Bool) (r : Nat) (hr : r < q) :
    UseHint p h (r : Int) = (hintNoble p r h : Int) := by
  rw [hintNoble_def]
  unfold q at hr
  have e1 : (r : Int) % 8380417 = r := by omega
  have e2 : r % 8380417 = r := by omega
  cases p <;> cases h <;>
    simp only [UseHint, Decompose, modpm, decomposeNoble, Level.gamma2, Level.m, q,
      Nat.reduceMul, Nat.reduceDiv, Nat.reduceSub, Int.cast_ofNat_Int, e1, e2, apply_ite Prod.fst,
      apply_ite Prod.snd, Bool.false_eq_true, false_and, if_false, true_and, if_true] <;>
    (repeat' split) <;> omega

private theorem getD_drop_head {α : Type} (l : List α) (n : Nat) (b d : α) (bs : List α)
    (h : l.drop n = b :: bs) : l.getD n d = b := by
  have e : (l.drop n)[0]? = some b := by rw [h]; rfl
  rw [List.getElem?_drop, Nat.add_zero] at e
  rw [List.getD_eq_getElem?_getD, e]
  rfl

private theorem drop_tail {α : Type} (l : List α) (n : Nat) (b : α) (bs : List α)
    (h : l.drop n = b :: bs) : l.drop (n + 1) = bs := by
  rw [← List.drop_drop, h]
  rfl

/-- Lines 7 to 14 are the strict-increase scan of the Noble decoder. -/
private theorem while_dense (y : Bytes) (First : Nat) :
    ∀ (n Index : Nat) (row : Nat → Bool) (lower : Nat),
      Index + n ≤ y.length → First ≤ Index →
      lower = (if Index > First then byteAt y (Index - 1) + 1 else 0) →
      hintWhile y First row Index n = dense lower row ((y.drop Index).take n) := by
  intro n
  induction n with
  | zero => intro Index row lower _ _ _; simp [hintWhile, dense]
  | succ n ih =>
    intro Index row lower hlen hfirst hlower
    have hi : Index < y.length := by omega
    have hcur : byteAt y Index = y[Index].toNat := by
      simp [byteAt, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hi]
    rw [List.drop_eq_getElem_cons hi, List.take_succ_cons, hintWhile, dense, hcur]
    dsimp only
    have hfun : (fun j => if j = y[Index].toNat then true else row j) =
        (fun j => if y[Index].toNat = j then true else row j) := by
      funext j
      simp [eq_comm]
    by_cases hgt : Index > First
    · rw [if_pos hgt] at hlower
      by_cases hbad : byteAt y (Index - 1) ≥ y[Index].toNat
      · rw [if_pos ⟨hgt, hbad⟩, if_neg (by omega)]
      · rw [if_neg (fun hh => hbad hh.2), if_pos (by omega), hfun]
        apply ih
        · omega
        · omega
        · rw [if_pos (by omega), Nat.add_sub_cancel, hcur]
    · rw [if_neg hgt] at hlower
      rw [if_neg (fun hh => hgt hh.1), if_pos (by omega), hfun]
      apply ih
      · omega
      · omega
      · rw [if_pos (by omega), Nat.add_sub_cancel, hcur]

/-- Final value of Index: the last count, or the initial value without counts. -/
private def lastIndex (Index : Nat) : Bytes → Nat
  | [] => Index
  | b :: bs => lastIndex b.toNat bs

private theorem lastIndex_eq (cs : Bytes) (d : UInt8) :
    lastIndex d.toNat cs = (cs.getLastD d).toNat := by
  induction cs generalizing d with
  | nil => rfl
  | cons b bs ih => rw [lastIndex, ih b, List.getLastD_cons]

/-- Lines 3 to 15 against the count test and the row slices of Noble. -/
private theorem for_slices (p : Level) (indices : Bytes) (y : Bytes)
    (hy : y.take p.omega = indices) (hlen : p.omega ≤ y.length) :
    ∀ (cs : Bytes) (i Index : Nat), y.drop (p.omega + i) = cs → Index ≤ p.omega →
      hintFor p y i cs.length Index =
        if nobleCounts p.omega Index cs then
          (slices (dense 0 (fun _ => false)) indices Index cs).map
            (fun rows => (rows, lastIndex Index cs))
        else none := by
  intro cs
  induction cs with
  | nil =>
    intro i Index _ hle
    simp [hintFor, nobleCounts, slices, lastIndex, hle]
  | cons b bs ih =>
    intro i Index hcs hle
    have hstop : byteAt y (p.omega + i) = b.toNat := by
      unfold byteAt
      rw [getD_drop_head y _ b 0 bs hcs]
    rw [List.length_cons, hintFor, hstop, nobleCounts, slices]
    by_cases hbad : b.toNat < Index ∨ b.toNat > p.omega
    · rw [if_pos hbad]
      have : decide (Index ≤ b.toNat ∧ b.toNat ≤ p.omega) = false := by
        apply decide_eq_false
        omega
      simp [this]
    · rw [if_neg hbad]
      have hin : Index ≤ b.toNat ∧ b.toNat ≤ p.omega := by omega
      have hslice : (y.drop Index).take (b.toNat - Index) =
          (indices.drop Index).take (b.toNat - Index) := by
        rw [← hy, List.drop_take, List.take_take]
        congr 1
        omega
      rw [while_dense y Index _ Index _ 0 (by omega) (Nat.le_refl _) (by simp), hslice,
        ih (i + 1) b.toNat (by rw [← Nat.add_assoc]; exact drop_tail y _ b bs hcs) hin.2]
      simp only [hin, and_self, decide_true, Bool.true_and, lastIndex]
      cases dense 0 (fun _ => false) ((indices.drop Index).take (b.toNat - Index)) with
      | none =>
        cases nobleCounts p.omega b.toNat bs <;> simp
      | some row =>
        cases nobleCounts p.omega b.toNat bs with
        | false => simp
        | true =>
          cases slices (dense 0 (fun _ => false)) indices b.toNat bs <;> simp

/-- Algorithm 21 on the hint field of a signature. -/
theorem hintBitUnpack_eq (p : Level) (indices counts : Bytes)
    (hi : indices.length = p.omega) (hc : counts.length = p.k) :
    HintBitUnpack p (indices ++ counts) = hintsNoble p indices counts := by
  have hy : (indices ++ counts).take p.omega = indices := by
    rw [← hi, List.take_left']
    rfl
  have hfor := for_slices p indices (indices ++ counts) hy (by simp; omega) counts 0 0
    (by rw [Nat.add_zero, ← hi, List.drop_left']; rfl) (Nat.zero_le _)
  have hw : lastIndex 0 counts = weight counts := lastIndex_eq counts 0
  unfold hintsNoble
  rw [if_pos ⟨hi, hc⟩]
  unfold HintBitUnpack
  rw [show p.k = counts.length from hc.symm, hfor, hy, hw]
  cases nobleCounts p.omega 0 counts with
  | false => simp
  | true =>
    cases slices (dense 0 (fun _ => false)) indices 0 counts with
    | none => simp
    | some rows => simp [padding]

end MLDSA.FIPS204
