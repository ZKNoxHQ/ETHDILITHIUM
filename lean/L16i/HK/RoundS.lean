/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/RoundS.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the round templates of the sponge path (L2b's `Helper/S/RoundS.lean`) for the inlined helper: the return
   label as atoms (lanes 57 to 60), memory [288, 544) as atoms (lanes 25 to 56), and the two words `botW` below
   the nine cached constants. -/
import L16i.HK.Round
import MLDSA.KS.Helper.S.RoundS

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

def lowStackS : List Word := labelW :: (cvals.reverse.map constW ++ botW)

def inStateS (k : Nat) : SState := ⟨stateK atomF 0 (rotK k) ordIn ++ lowStackS, memS⟩
def outStackS (k : Nat) : List Word := stateK chiF (RCs.getD k 0) (rotK (k + 1)) (ordOut k) ++ lowStackS

def roundOKS (k : Nat) : Bool :=
  stepCheck C0 rawJds (roundPieces k) (roundStart k) (roundEnd k) (inStateS k) (outStackS k) memS

theorem roundOKS_run (k : Nat) (hk : roundOKS k = true) (ρ : Nat → Bool) (E : Env3) (hE : HCode E rawJds)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK ρ st mem (inStateS k)) :
    ∃ st' mem', StOK ρ st' mem' ⟨outStackS k, memS⟩ ∧
      Run E ⟨roundStart k, st, mem, rds⟩ buf ⟨roundEnd k, st', mem', rds⟩ buf :=
  stepCheck_ok ρ E C0 rawJds hE (C0_ok ρ E) _ _ _ _ _ _ hk st mem rds buf hs

end MLDSA.KS.Helper.GS
