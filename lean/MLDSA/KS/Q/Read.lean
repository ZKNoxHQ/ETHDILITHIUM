/- SPDX-License-Identifier: MIT
   Reading bytes back from a list of overlapping stores: `read_idx` gives
   the bytes [o, o + k) of a block of stores at constant offsets from the
   one store that covers them last, by a check on the offsets alone. -/
import MLDSA.KS.Mem

namespace MLDSA.KS.Evm

/-- Store i covers [o, o + k) and no later store of the block touches it. -/
def covers (offs : List Nat) (i o k : Nat) : Bool :=
  match offs[i]? with
  | some a => decide (a ≤ o) && decide (o + k ≤ a + 32) &&
      (offs.drop (i + 1)).all fun b => decide (b + 32 ≤ o) || decide (o + k ≤ b)
  | none => false

theorem read_idx (m : Nat → Nat) (base : Nat) (L : List (Nat × Nat)) (pre post : List (Nat × Nat))
    (i o k : Nat) (hc : covers (L.map (·.1)) i o k = true)
    (hpost : ∀ p ∈ post, p.1 + 32 ≤ base + o ∨ base + o + k ≤ p.1) :
    wordN k (mstoreAll m (pre ++ L.map (fun p => (base + p.1, p.2)) ++ post)) (base + o) =
      (L.getD i (0, 0)).2 / 256 ^ ((L.getD i (0, 0)).1 + 32 - o - k) % 256 ^ k := by
  unfold covers at hc
  rw [List.getElem?_map] at hc
  cases hp : L[i]? with
  | none => rw [hp] at hc; simp at hc
  | some p =>
    rw [hp] at hc
    have hc' : (decide (p.1 ≤ o) && decide (o + k ≤ p.1 + 32) &&
        ((L.map (·.1)).drop (i + 1)).all fun b => decide (b + 32 ≤ o) || decide (o + k ≤ b)) = true := hc
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hc'
    obtain ⟨⟨h1, h2⟩, h3⟩ := hc'
    obtain ⟨hi, hpi⟩ := List.getElem?_eq_some_iff.mp hp
    have hL : L = L.take i ++ p :: L.drop (i + 1) := by
      rw [← hpi, ← List.drop_eq_getElem_cons hi, List.take_append_drop]
    have hg : L.getD i (0, 0) = p := by
      rw [List.getD_eq_getElem?_getD, hp]; rfl
    rw [hg]
    have e : pre ++ L.map (fun p => (base + p.1, p.2)) ++ post =
        (pre ++ (L.take i).map (fun p => (base + p.1, p.2))) ++ (base + p.1, p.2) ::
          ((L.drop (i + 1)).map (fun p => (base + p.1, p.2)) ++ post) := by
      conv => lhs; rw [hL]
      simp only [List.map_append, List.map_cons, List.append_assoc, List.cons_append]
    rw [e, read_last _ _ _ _ _ _ _ (by omega) (by omega)]
    · rw [show base + p.1 + 32 - (base + o) - k = p.1 + 32 - o - k by omega]
    · intro x hx
      rcases List.mem_append.mp hx with hx | hx
      · obtain ⟨y, hy, rfl⟩ := List.mem_map.mp hx
        have hy' : y.1 ∈ (L.map (·.1)).drop (i + 1) := by
          rw [← List.map_drop]; exact List.mem_map_of_mem hy
        have := List.all_eq_true.mp h3 y.1 hy'
        simp only [Bool.or_eq_true, decide_eq_true_eq] at this
        show base + y.1 + 32 ≤ base + o ∨ base + o + k ≤ base + y.1
        omega
      · exact hpost x hx

end MLDSA.KS.Evm
