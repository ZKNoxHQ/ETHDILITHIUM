/- SPDX-License-Identifier: MIT
   The byte 0x3b (EXTCODESIZE) in the code of DFQ87G3H. -/
import H4.V87G3Rv
set_option autoImplicit false

namespace MLDSA.KS.H4.V87G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4.Sim MLDSA.KS.Q

set_option maxRecDepth 100000

/-- The places of the byte 0x3b in the code of DFQ87G3H are in the list of the certificate. -/
theorem no3b {F : Nat → Nat} {E : Env3} (h : I1.Ok F E) (hend : ∀ p, 59801 ≤ p → E.toEnv.code p ≠ 0x3b) (p : Nat)
    (hp : E.toEnv.code p = 0x3b) : stopT Rv.G.stops p ≠ none := by
  have hlt : p < 59801 := Nat.lt_of_not_le fun h => hend p h hp
  have all : (List.range 59801).all (fun p => (I1.has p (p + 1) && !Nat.beq (natCode I1.N I1.n p) 0x3b) || (stopT Rv.G.stops p).isSome || I1.im.any (fun e => Nat.beq e.1 p)) = true := by
    decide +kernel
  have := List.all_eq_true.mp all p (List.mem_range.mpr hlt)
  rw [Bool.or_eq_true, Bool.or_eq_true, Bool.and_eq_true] at this
  rcases this with (⟨h1, h2⟩ | h1) | h1
  · rw [← h.code p h1, hp] at h2
    cases h2
  · intro e; rw [e] at h1; cases h1
  · obtain ⟨e, he, h1⟩ := List.any_eq_true.mp h1
    have h1 := Nat.eq_of_beq_eq_true h1
    have := (h.imm e he).1
    rw [h1, hp] at this
    cases this

end MLDSA.KS.H4.V87G3
