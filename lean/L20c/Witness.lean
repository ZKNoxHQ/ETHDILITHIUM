/- SPDX-License-Identifier: MIT
   L20c: non-vacuity of the new Props and structures (internal invariants of the accept path) and of the final
   statement. The final witness is `verifierCtx65_closed` (L20c/Final.lean, L12g's world `worldS img170 v`). -/
import L20c.Final

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q L12g

theorem out_nonvacuous : Out 1 2 0 := Or.inl (by decide)

theorem outR_nonvacuous : OutR 1 2 3 4 := Or.inl (by decide)

theorem bz_nonvacuous : Bz 1 2 (fun _ => 0) := fun _ _ => Nat.zero_lt_succ _

theorem agO_nonvacuous : AgO 1 2 (fun _ => 0) (fun _ => 0) := agO_refl 1 2 _

theorem bytesOn_nonvacuous : BytesOn (fun _ => True) (fun _ => 0) := fun _ _ => Nat.zero_lt_succ _

theorem rowsAt_nonvacuous : RowsAt 0 [] (fun _ => []) [] (fun _ => 0) :=
  ⟨fun _ _ => rfl, fun _ _ _ _ => rfl, fun _ _ => rfl⟩

theorem invP_nonvacuous : InvP (fun _ => 0) [] 0 0 (fun _ => 0) := invP0 _ _ _

/-- The world model under which `verifierCtx65` holds is inhabited (L12g's witness world). -/
theorem verifierModel65S_inhabited (v : Nat) : VerifierModel65S (worldS L12f.img170 v) v 1 0 2 3 L12f.img170 :=
  verifierModel65S_nonvacuous L12f.img170 v

end L20c
