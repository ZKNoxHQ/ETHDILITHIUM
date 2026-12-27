/- SPDX-License-Identifier: MIT
   L2c: the labels of the FIRST chain (the 832- and 1088-byte inputs) and the shift of memory templates
   used by tools/GenFrames.lean. -/
import MLDSA.KS.Helper.T.Chain8
import MLDSA.KS.Helper.T.LegOps2

namespace MLDSA.KS.Helper

def BLOCK1 : Nat := 14266
def BLOCK2 : Nat := 14525
def BLOCK3 : Nat := 14794
def BLOCK4 : Nat := 15115
def BLOCK5 : Nat := 15405
def TAIL16 : Nat := 15673
def BLOCK8 : Nat := 15733
def BLOCK6 : Nat := 15929
def BLOCK7 : Nat := 16198

/-- A cell whose atoms are all calldata atoms from 1600 + sh on, moved down by sh; others unknown. -/
def shiftC (sh : Nat) : Cell → Cell
  | some (.lin m b) => if m % 2 ^ (1600 + sh) = 0 then some (.lin (m >>> sh) b) else none
  | _ => none

/-- Memory [288, 544) of a state, its calldata atoms moved down by sh. -/
def shiftFrame (sh : Nat) (ms : List Seg) : List Seg :=
  mergeS ((takeS 2048 (dropS 2304 ms)).map fun (n, c) => (n, shiftC sh c))

end MLDSA.KS.Helper
