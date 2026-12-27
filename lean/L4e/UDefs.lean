/- SPDX-License-Identifier: MIT
   L4e: the checks of the generic absorb loop of the inlined helper (L2d's `Helper/U/Defs.lean`, relocated by
   +1130; the templates `memFull`, `memTail`, `ctxL` of L2d are reused as they are, the virtual tape being the
   same: the block is read at an absolute calldata offset, `32 + 136 k` behind the marker word).
   - `chkG0`: pc 1130 to 1384 (constants), then, after the dispatch (run by hand, U Hand), pc 1807 to 2156:
     block 0 at calldata offset 32 (`relG`, L2d's `relCtx` behind the marker), label 1853 (CONTINUE), word 288 = 168.
   - `chkFull`: pc 1885 (FULL) to 2156 from the template of a full block, label 1853.
   - `chkTail r`: pc 14093 (SHORT, after CALLDATASIZE SUB) to 2156 with the padding of r bytes, label 13872
     (OUTPUT); through the test `(CALLDATASIZE - 32) MOD 136 < 56` at 14312 (run by hand), then from 14322. -/
import L4e.LegOps3
import L4e.Chain2
import MLDSA.KS.Helper.U.Defs

set_option autoImplicit false

namespace MLDSA.KS.Helper.G
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The stack between two permutations: the seven words of the lanes, the label L, the constants, the two
    words below the helper. -/
def stackK (L : Nat) : List Word := finW ++ constW L :: (cvals.reverse.map constW ++ botW)

def ctx0 : SCtx := relG 1600 136 none 0

/-- Leg 0: pc 1130 to 1384, then pc 1807 to 2156. -/
def chkG0 : Bool :=
  match pRunS ctx0 sJds legG0a 1130 ⟨botW, memZ⟩ with
  | some (pc, s) => pc == 1384 &&
    match pRunS ctx0 sJds legG0b 1807 s with
    | some (pc', s') => pc' == 2156 && r0Check (σB false 1600 136 false) 1853 s' &&
        leS 8192 s'.mem ((2304, none) :: constW 168)
    | none => false
  | none => false

/-- A full block: pc 1885 to 2156. -/
def chkFull : Bool :=
  match memFull with
  | some M =>
    known (ctrCells M) && wlen (ctrCells M) == 256 && decide (2304 ≤ wlen M) &&
    match pRunS C0 sJds legFull 1885 ⟨stackK 1853, M⟩ with
    | some (pc, s) => pc == 2156 && r0Check (σB true 1600 136 false) 1853 s &&
        leS 8192 s.mem ((2304, none) :: ctrCells M)
    | none => false
  | none => false

/-- The end of a tail leg at pc 14312: the test of the size mod 136 against 56, then 2156. -/
def tailEnd (r : Nat) (s : SState) : Bool :=
  match s.stack with
  | a :: b :: st => a.val? == some 136 && b.val? == some 56 &&
    if r < 56 then r0Check (σB true 1600 r true) OUTPUT ⟨st, s.mem⟩
    else match pRunS C0 sJds legTailB 14322 ⟨st, s.mem⟩ with
      | some (pc, s') => pc == 2156 && r0Check (σB true 1600 r true) OUTPUT s'
      | none => false
  | _ => false

/-- The last block, of r bytes: pc 14093 to 2156. -/
def chkTail (r : Nat) : Bool :=
  match memTail r with
  | some M =>
    match pRunS C0 sJds (legTail r) 14093 ⟨constW r :: stackK 1853, M⟩ with
    | some (pc, s) =>
      if pc = 2156 then r0Check (σB true 1600 r true) OUTPUT s
      else pc == 14312 && tailEnd r s
    | none => false
  | none => false

end MLDSA.KS.Helper.G
