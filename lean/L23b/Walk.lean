/- SPDX-License-Identifier: MIT
   L23b: the EVM's JUMPDEST analysis (`isJD`) at d reads the code below d + 1 only. -/
import MLDSA.KS.Deploy.Model
set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L23b
open MLDSA.KS.Deploy (opLen walk isJD)

theorem walk_congr (c c' : Nat → Nat) (t : Nat) (h : ∀ p, p < t → c p = c' p) :
    ∀ f pc, walk c f pc t = walk c' f pc t := by
  intro f
  induction f with
  | zero => intro pc; rfl
  | succ f ih =>
    intro pc
    simp only [walk]
    by_cases h1 : pc = t
    · rw [if_pos h1, if_pos h1]
    · rw [if_neg h1, if_neg h1]
      by_cases h2 : t < pc
      · rw [if_pos h2, if_pos h2]
      · rw [if_neg h2, if_neg h2, h pc (by omega), ih]

theorem isJD_congr (c c' : Nat → Nat) (d : Nat) (h : ∀ p, p ≤ d → c p = c' p) : isJD c d = isJD c' d := by
  unfold isJD
  rw [walk_congr c c' d (fun p hp => h p (by omega)), h d (Nat.le_refl d)]

end L23b
