/- SPDX-License-Identifier: MIT
   The transform of the ML-DSA-44 inverse kernel: the 65 transform with its
   last two column words stored (fin44).

   trans44_run: from calldata holding the 64 row windows (CdIn), the
   transform leaves three words on the stack and all 64 words of the last
   layers in memory, word (c, j) at 24 + 256 j + 32 c (mem44_word). -/
import L5b.Kernel44
import MLDSA.KS.Inv.Kernel
import MLDSA.KS.Inv.Read

set_option autoImplicit false

namespace MLDSA.KS.L5b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-- Memory after the 44 transform. -/
def mem44 (y : Nat → Nat → Nat) (m0 : Nat → Nat) : Nat → Nat :=
  mstore (mstore (memCols y m0) 856 (colWord (uu y) 2 3)) 1368 (colWord (uu y) 2 5)

def stack44 (y : Nat → Nat → Nat) : List Nat := [0, W4 (uu y 1 0), W4 (uu y 1 4)]

theorem run_returned (cd : Nat → UInt8) (P : List Op) (o : List Nat) : run cd P (.returned o) = .returned o := by
  induction P with
  | nil => rfl
  | cons op P ih => exact ih

theorem trans44_run (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) (m0 : Nat → Nat) :
    run cd ((preOps ++ colPre) ++ fin44) (.running ⟨[], m0⟩) = .running ⟨stack44 y, mem44 y m0⟩ := by
  have h65 := cols_run cd y h m0
  rw [colOps_split, ← List.append_assoc, run_append] at h65
  rw [run_append]
  generalize run cd (preOps ++ colPre) (.running ⟨[], m0⟩) = s at h65 ⊢
  match s, h65 with
  | .failed, h => exact absurd (h.symm.trans (run_failed cd last5)) (by simp)
  | .returned o, h => exact absurd (h.symm.trans (run_returned cd last5 o)) (by simp)
  | .running ⟨st, mem⟩, h =>
    match st, h with
    | x :: y' :: r, h =>
      have e : run cd last5 (.running ⟨x :: y' :: r, mem⟩) = .running ⟨wadd y' x :: wsub x y' :: r, mem⟩ := rfl
      rw [e] at h
      simp only [Result.running.injEq, State.mk.injEq, List.cons.injEq] at h
      obtain ⟨⟨h1, h2, h3⟩, h4⟩ := h
      have e2 : run cd fin44 (.running ⟨x :: y' :: r, mem⟩) =
          .running ⟨r, mstore (mstore mem 856 (wadd y' x)) 1368 (wsub x y')⟩ := rfl
      rw [e2, h1, h2, h3, h4]; rfl
    | [x], h => exact absurd h (by simp [run, last5, step])
    | [], h => exact absurd h (by simp [run, last5, step])

theorem colWord_lt (u : Nat → Nat → Nat → Int) (c j : Nat) : colWord u c j < 2^256 := by
  unfold colWord W4; exact ipk_lt _ _ _ _

/-- Every word of the last layers is in memory after the 44 transform. -/
theorem mem44_word (y : Nat → Nat → Nat) (m0 : Nat → Nat) (c j : Nat) (hc : c < 8) (hj : j < 8) :
    wordAt (mem44 y m0) (slotAddr j c) = colWord (uu y) c j := by
  unfold mem44
  rw [wordAt_mstore_aligned _ _ _ _ (by unfold slotAddr; omega)]
  by_cases h5 : c = 2 ∧ j = 5
  · obtain ⟨rfl, rfl⟩ := h5
    rw [if_pos (by decide), Nat.mod_eq_of_lt (colWord_lt _ _ _)]
  · rw [if_neg (by unfold slotAddr; omega)]
    rw [wordAt_mstore_aligned _ _ _ _ (by unfold slotAddr; omega)]
    by_cases h3 : c = 2 ∧ j = 3
    · obtain ⟨rfl, rfl⟩ := h3
      rw [if_pos (by decide), Nat.mod_eq_of_lt (colWord_lt _ _ _)]
    · rw [if_neg (by unfold slotAddr; omega)]
      exact memCols_get y m0 c j hc hj (by omega)

end MLDSA.KS.L5b
