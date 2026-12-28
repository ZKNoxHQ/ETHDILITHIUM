/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/UDefs.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the checks of the generic absorb loop of the inlined helper (L2d's `Helper/U/Defs.lean`, relocated by
   +1135; the templates `memFull`, `memTail`, `ctxL` of L2d are reused as they are, the virtual tape being the
   same: the block is read at an absolute calldata offset, `32 + 136 k` behind the marker word).
   - `chkG0`: pc 1135 to 1389 (constants), then, after the dispatch (run by hand, U Hand), pc 1812 to 2161:
     block 0 at calldata offset 32 (`relG`, L2d's `relCtx` behind the marker), label 1858 (CONTINUE), word 288 = 168.
   - `chkFull`: pc 1890 (FULL) to 2161 from the template of a full block, label 1858.
   - `chkTail r`: pc 14098 (SHORT, after CALLDATASIZE SUB) to 2161 with the padding of r bytes, label 13877
     (OUTPUT); through the test `(CALLDATASIZE - 32) MOD 136 < 56` at 14317 (run by hand), then from 14327. -/
import L16i.HK.LegOps3
import L16i.HK.Chain2
import MLDSA.KS.Helper.U.Defs

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The stack between two permutations: the seven words of the lanes, the label L, the constants, the two
    words below the helper. -/
def stackK (L : Nat) : List Word := finW ++ constW L :: (cvals.reverse.map constW ++ botW)

def ctx0 : SCtx := relG 1600 136 none 0

/-- Leg 0: pc 1135 to 1389, then pc 1812 to 2161. -/
def chkG0 : Bool :=
  match pRunS ctx0 sJds legG0a 1135 ⟨botW, memZ⟩ with
  | some (pc, s) => pc == 1389 &&
    match pRunS ctx0 sJds legG0b 1812 s with
    | some (pc', s') => pc' == 2161 && r0Check (σB false 1600 136 false) 1858 s' &&
        leS 8192 s'.mem ((2304, none) :: constW 168)
    | none => false
  | none => false

/-- A full block: pc 1890 to 2161. -/
def chkFull : Bool :=
  match memFull with
  | some M =>
    known (ctrCells M) && wlen (ctrCells M) == 256 && decide (2304 ≤ wlen M) &&
    match pRunS C0 sJds legFull 1890 ⟨stackK 1858, M⟩ with
    | some (pc, s) => pc == 2161 && r0Check (σB true 1600 136 false) 1858 s &&
        leS 8192 s.mem ((2304, none) :: ctrCells M)
    | none => false
  | none => false

/-- The end of a tail leg at pc 14317: the test of the size mod 136 against 56, then 2161. -/
def tailEnd (r : Nat) (s : SState) : Bool :=
  match s.stack with
  | a :: b :: st => a.val? == some 136 && b.val? == some 56 &&
    if r < 56 then r0Check (σB true 1600 r true) OUTPUT ⟨st, s.mem⟩
    else match pRunS C0 sJds legTailB 14327 ⟨st, s.mem⟩ with
      | some (pc, s') => pc == 2161 && r0Check (σB true 1600 r true) OUTPUT s'
      | none => false
  | _ => false

/-- The last block, of r bytes: pc 14098 to 2161. -/
def chkTail (r : Nat) : Bool :=
  match memTail r with
  | some M =>
    match pRunS C0 sJds (legTail r) 14098 ⟨constW r :: stackK 1858, M⟩ with
    | some (pc, s) =>
      if pc = 2161 then r0Check (σB true 1600 r true) OUTPUT s
      else pc == 14317 && tailEnd r s
    | none => false
  | none => false

end MLDSA.KS.Helper.GS
