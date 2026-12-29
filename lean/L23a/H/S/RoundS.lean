/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/S/RoundS.lean to the helper V20.
   L2b: the round templates of the sponge path. They are the templates of Round.lean with two changes:
   the return label below the seven state words is not a constant but four 64-bit atom blocks (lanes
   57 to 60 of the valuation), and memory [288, 544) is not unknown but 32 atom blocks of 64 bits (lanes
   25 to 56). A round check against these templates shows that the rounds keep the return label and
   the memory [288, 544) unchanged, whatever they hold: the sponge path keeps its loop offset and its
   spilled windows there. Lanes 0 to 24 are the lanes of the state, as in Round.lean. -/
import L23a.H.Round

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- A 64-bit block read big-endian: the run of lane L. -/
def chunkS (L : Nat) : Seg := (64, some (.lin (2 ^ (64 * L + 63)) false))

/-- The return label: lanes 57 to 60, the highest first. -/
def labelW : Word := (List.range 4).map fun i => chunkS (57 + i)

/-- Memory [288, 544): lanes 25 to 56. -/
def frameS : List Seg := (List.range 32).map fun c => chunkS (25 + c)

/-- Memory [0, 288) between rounds: unknown, except zero at [48, 64) and the sentinel 0x80 at 64. -/
def memLo : List Seg := [(384, none), (128, c0), (1, c1), (63, c0), (1728, none)]

def memS : List Seg := memLo ++ frameS

def lowStackS : List Word := labelW :: (cvals.reverse.map constW)

def inStateS (k : Nat) : SState := ⟨stateK atomF 0 (rotK k) ordIn ++ lowStackS, memS⟩
def outStackS (k : Nat) : List Word := stateK chiF (RCs.getD k 0) (rotK (k + 1)) (ordOut k) ++ lowStackS

def roundOKS (k : Nat) : Bool :=
  stepCheck C0 rawJds (roundPieces k) (roundStart k) (roundEnd k) (inStateS k) (outStackS k) memS

theorem roundOKS_run (k : Nat) (hk : roundOKS k = true) (ρ : Nat → Bool) (E : Env3) (hE : HCode E rawJds)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK ρ st mem (inStateS k)) :
    ∃ st' mem', StOK ρ st' mem' ⟨outStackS k, memS⟩ ∧
      Run E ⟨roundStart k, st, mem, rds⟩ buf ⟨roundEnd k, st', mem', rds⟩ buf :=
  stepCheck_ok ρ E C0 rawJds hE (C0_ok ρ E) _ _ _ _ _ _ hk st mem rds buf hs

end MLDSA.KS.Helper.V
