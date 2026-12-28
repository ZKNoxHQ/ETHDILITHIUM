/- SPDX-License-Identifier: MIT
   L6c: the words of a polynomial that `derive` has written, as a property of memory.

   `Words mem d A`: for each full group of eight coefficients of A (w < |A| / 8), the word at d + 32w is
   `packN 32` of the group. Writing the next word keeps the earlier ones (`words_store`), and so does any
   change of memory above them (`words_frame`). -/
import L6c.Acc
import MLDSA.KS.Rec.Stage
import MLDSA.KS.Rec.Loop

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm

def Words (mem : Nat → Nat) (d : Nat) (A : List Nat) : Prop :=
  ∀ w, w < A.length / 8 → wordAt mem (d + 32 * w) = packN 32 (chunk A w)

theorem words_nil (mem : Nat → Nat) (d : Nat) : Words mem d [] := by
  intro w hw
  simp at hw

theorem chunk_append (A B : List Nat) (w : Nat) (hw : w < A.length / 8) : chunk (A ++ B) w = chunk A w := by
  unfold chunk
  rw [List.drop_append_of_le_length (by omega)]
  rw [List.take_append_of_le_length (by rw [List.length_drop]; omega)]

theorem chunk_length (A : List Nat) (w : Nat) (hw : w < A.length / 8) : (chunk A w).length = 8 := by
  unfold chunk
  rw [List.length_take, List.length_drop]
  omega

theorem packN_chunk_lt (A : List Nat) (w : Nat) : packN 32 (chunk A w) < 2^256 := by
  have h := packN_lt 32 (chunk A w)
  have hl : (chunk A w).length ≤ 8 := by unfold chunk; rw [List.length_take]; omega
  exact Nat.lt_of_lt_of_le h (Nat.pow_le_pow_right (by decide) (by omega))

theorem words_frame (mem mem' : Nat → Nat) (d : Nat) (A : List Nat) (h : Words mem d A)
    (hf : ∀ x, x < d + 32 * (A.length / 8) → mem' x = mem x) : Words mem' d A := by
  intro w hw
  rw [← h w hw]
  exact Rec.wordAt_congr _ _ _ (fun j hj => hf _ (by omega))

theorem words_append_same (mem : Nat → Nat) (d : Nat) (A B : List Nat) (h : Words mem d A)
    (hl : (A ++ B).length / 8 = A.length / 8) : Words mem d (A ++ B) := by
  intro w hw
  rw [hl] at hw
  rw [chunk_append A B w hw]
  exact h w hw

/-- The next word written. -/
theorem words_store (mem : Nat → Nat) (d : Nat) (A B : List Nat) (h : Words mem d A)
    (hl : (A ++ B).length / 8 = A.length / 8 + 1) :
    Words (mstore mem (d + 32 * (A.length / 8)) (packN 32 (chunk (A ++ B) (A.length / 8)))) d (A ++ B) := by
  intro w hw
  rw [hl] at hw
  by_cases hw' : w < A.length / 8
  · rw [chunk_append A B w hw', ← h w hw']
    exact Rec.wordAt_congr _ _ _ (fun j hj => Rec.mstore_out _ _ _ _ (by omega))
  · have : w = A.length / 8 := by omega
    subst this
    exact Rec.wordAt_mstore _ _ _ (packN_chunk_lt _ _)

/-! ### The pending coefficients -/

theorem pend_eq (A : List Nat) : A = (A.take (8 * (A.length / 8))) ++ pend A := by
  unfold pend
  rw [List.take_append_drop]

theorem pend_snoc_lt (A : List Nat) (f : Nat) (h : A.length % 8 < 7) : pend (A ++ [f]) = pend A ++ [f] := by
  unfold pend
  rw [List.length_append, List.length_singleton, show (A.length + 1) / 8 = A.length / 8 by omega,
    List.drop_append_of_le_length (by omega)]

theorem pend_snoc_full (A : List Nat) (f : Nat) (h : A.length % 8 = 7) : pend (A ++ [f]) = [] := by
  unfold pend
  rw [List.length_append, List.length_singleton]
  apply List.drop_of_length_le
  rw [List.length_append, List.length_singleton]
  omega

theorem chunk_snoc_full (A : List Nat) (f : Nat) (h : A.length % 8 = 7) :
    chunk (A ++ [f]) (A.length / 8) = pend A ++ [f] := by
  unfold chunk pend
  rw [List.drop_append_of_le_length (by omega)]
  apply List.take_of_length_le
  rw [List.length_append, List.length_drop, List.length_singleton]
  omega

theorem pend_lt (A : List Nat) (hA : ∀ x ∈ A, x < 2^23) : ∀ x ∈ pend A, x < 2^23 :=
  fun x hx => hA x (List.mem_of_mem_drop hx)

end L6c
