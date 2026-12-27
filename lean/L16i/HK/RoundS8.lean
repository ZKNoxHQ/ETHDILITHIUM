/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/RoundS8.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the round templates of the sponge path with memory [544, 552) zero (L2c's `Helper/T/RoundS8.lean`), for the
   inlined helper. -/
import L16i.HK.RoundS
import MLDSA.KS.Helper.T.RoundS8

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

def inStateS8 (k : Nat) : SState := ⟨stateK atomF 0 (rotK k) ordIn ++ lowStackS, memS8⟩

def roundOKS8 (k : Nat) : Bool :=
  stepCheck C0 rawJds (roundPieces k) (roundStart k) (roundEnd k) (inStateS8 k) (outStackS k) memS8

theorem roundOKS8_run (k : Nat) (hk : roundOKS8 k = true) (ρ : Nat → Bool) (E : Env3) (hE : HCode E rawJds)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK ρ st mem (inStateS8 k)) :
    ∃ st' mem', StOK ρ st' mem' ⟨outStackS k, memS8⟩ ∧
      Run E ⟨roundStart k, st, mem, rds⟩ buf ⟨roundEnd k, st', mem', rds⟩ buf :=
  stepCheck_ok ρ E C0 rawJds hE (C0_ok ρ E) _ _ _ _ _ _ hk st mem rds buf hs

end MLDSA.KS.Helper.GS
