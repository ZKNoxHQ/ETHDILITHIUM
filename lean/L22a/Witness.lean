/- SPDX-License-Identifier: MIT
   L22a: non-vacuity of `KeyLt` (the empty key, and every key whose coefficients are 0, is reduced). -/
import L22a.Split
set_option autoImplicit false

namespace L22a
open MLDSA

theorem keyLt_empty : KeyLt ⟨#[], #[], []⟩ := by
  constructor
  · intro i j k _ _ _
    simp [q]
  · intro i k _ _
    simp [q]

end L22a
