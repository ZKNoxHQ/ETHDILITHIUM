/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/T/RoundS8.lean to the helper V20.
   L2c: the round templates of the sponge path with memory [544, 552) zero (`memS8`). The FIRST chain
   (inputs of 832 and 1088 bytes) reads the word at 520 bare in block 4 and needs bytes [544, 552)
   zero; the round checks against these templates show that the rounds keep them zero. -/
import L23a.H.S.RoundS

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

def memS8 : List Seg := memS ++ [(64, c0)]

def inStateS8 (k : Nat) : SState := ⟨stateK atomF 0 (rotK k) ordIn ++ lowStackS, memS8⟩

def roundOKS8 (k : Nat) : Bool :=
  stepCheck C0 rawJds (roundPieces k) (roundStart k) (roundEnd k) (inStateS8 k) (outStackS k) memS8

theorem roundOKS8_run (k : Nat) (hk : roundOKS8 k = true) (ρ : Nat → Bool) (E : Env3) (hE : HCode E rawJds)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK ρ st mem (inStateS8 k)) :
    ∃ st' mem', StOK ρ st' mem' ⟨outStackS k, memS8⟩ ∧
      Run E ⟨roundStart k, st, mem, rds⟩ buf ⟨roundEnd k, st', mem', rds⟩ buf :=
  stepCheck_ok ρ E C0 rawJds hE (C0_ok ρ E) _ _ _ _ _ _ hk st mem rds buf hs

end MLDSA.KS.Helper.V
