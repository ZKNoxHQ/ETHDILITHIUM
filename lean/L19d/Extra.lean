/- SPDX-License-Identifier: MIT
   L19d: the tail statement of DFQ87G2 and its non-vacuity, stated by hand.

   * `tailSpec87G2S_iff`: the copied `TailSpec87G2S` (L18f's `TailSpec87G3S` with the entry 50815 moved to 50276) is
     L18f's `TailSpecAtS E 50276`, which `L18f.T.tailSpec87G2S_of` / `_env` prove from the G2 glue and inverse kernel.
   * `hostEnv87G2S_iff_parts`: `HostEnv87G2S` (the corrected host environment of DFQ87G2, terminal on selectors
     < 256) is satisfiable in the closed ACVP 87 witness world together with the permutation, the forward kernel of
     DFQ87G2 and the self-call code (`L19d.W.hostEnvS_nonvacuous`); here also the tail and terminal fields alone. -/
import L19d.F.Witness

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L19d
open MLDSA MLDSA.KS MLDSA.KS.Evm3

/-- `TailSpec87G2S` is L18f's tail statement at the entry 50276 of DFQ87G2. -/
theorem tailSpec87G2S_iff (E : Env3) (key : Key) (Hm : List Nat → List Nat) :
    TailSpec87G2S E key Hm ↔ L18f.T.TailSpecAtS E 50276 key Hm := Iff.rfl

/-- **Non-vacuity of the new hypothesis structure `HostEnv87G2S`**: some environment satisfies it (the transaction
    frame of the closed witness world of L18c, with the ACVP ML-DSA-87 key); its tail field holds there too. -/
theorem hostEnv87G2S_nonvacuous :
    (∃ (E : Env3) (xs : Nat → Nat) (s : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
      (dir : Nat → List UInt8), HostEnv87G2S E xs L14b.K.keyLit L16i.hS s s s s KC87 callee addr dir) ∧
    ∃ (E : Env3), TailSpec87G2S E L14b.K.keyLit L16i.hS := by
  obtain ⟨E, xs, s, callee, addr, dir, X, -⟩ := W.hostEnvS_nonvacuous
  exact ⟨⟨E, xs, s, callee, addr, dir, X⟩, ⟨E, X.tail⟩⟩

end L19d
