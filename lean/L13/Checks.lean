/- SPDX-License-Identifier: MIT
   L13: the symbolic checks of the helper's 800-byte path with the calldata size left open.

   L2's checks `entry_ok` and `exit_ok` run the path with the context `Craw`/`C1`, whose calldata size is
   800. Here the same pieces are run with `cdsize := none`, minus the pieces that read CALLDATASIZE:
   - `entryA` (the first two pieces of `entryPieces`): pc 0 to 254, before the dispatch on the size;
   - `entryC` (the pieces after the dispatch): pc 347 to 1026;
   - `exitN` (`exitPieces` without its last two instructions `CALLDATASIZE; PUSH0`): pc 12397 to 12739.
   The dispatch 254 → 347 and the end 12739 → RETURN are run by hand in `L13/Huge.lean`. -/
import MLDSA.KS.Helper.U.Hand

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L13
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Helper

/-- `Craw` without the calldata size. -/
def CrawN : SCtx := ⟨Craw.cdW, none⟩

/-- `C1` without the calldata size. -/
def C1N : SCtx := ⟨fun _ => none, none⟩

def entryA : List Piece := entryPieces.take 2
def entryC : List Piece := entryPieces.drop 16

/-- `exitPieces` without the final `CALLDATASIZE; PUSH0`. -/
def exitN : List Piece :=
  match exitPieces with
  | [a, b, c, .seg P] => [a, b, c, .seg (P.take (P.length - 2))]
  | ps => ps

def entryNOK : Bool :=
  match pRun CrawN rawJds entryA 0 ⟨[], mem0⟩ with
  | some (pc, s) => pc == 254 && stepCheck CrawN rawJds entryC 347 1026 s (inState 0).stack memRaw
  | none => false

def exitNOK : Bool :=
  match pRun C1N rawJds exitN 12397 finState with
  | some (pc, _) => pc == 12739
  | none => false

theorem entryN_ok : entryNOK = true := by decide +kernel
theorem exitN_ok : exitNOK = true := by decide +kernel

/-- The last two instructions before RETURN at 12741. -/
def c12739 : List Op := [.other 54, .push 0 0]

theorem k12739 : codeOK 12739 ((assemble c12739).map UInt8.toNat) = true ∧ seg3OK c12739 = true ∧
    (assemble c12739).length = 2 ∧ codeOK 12741 [0xf3] = true := by decide +kernel

end L13
