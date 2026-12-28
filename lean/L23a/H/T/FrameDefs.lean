/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/T/FrameDefs.lean to the helper V20.
   L2c: the labels of the FIRST chain (the 832- and 1088-byte inputs) and the shift of memory templates
   used by tools/GenFrames.lean. -/
import L23a.H.T.Chain8
import L23a.H.T.LegOps2

set_option autoImplicit false

namespace MLDSA.KS.Helper.V

def BLOCK1 : Nat := 14227
def BLOCK2 : Nat := 14479
def BLOCK3 : Nat := 14748
def BLOCK4 : Nat := 15067
def BLOCK5 : Nat := 15354
def TAIL16 : Nat := 16520
def BLOCK8 : Nat := 16469
def BLOCK6 : Nat := 15881
def BLOCK7 : Nat := 16150

/-- A cell whose atoms are all calldata atoms from 1600 + sh on, moved down by sh; others unknown. -/
def shiftC (sh : Nat) : Cell → Cell
  | some (.lin m b) => if m % 2 ^ (1600 + sh) = 0 then some (.lin (m >>> sh) b) else none
  | _ => none

/-- Memory [288, 544) of a state, its calldata atoms moved down by sh. -/
def shiftFrame (sh : Nat) (ms : List Seg) : List Seg :=
  mergeS ((takeS 2048 (dropS 2304 ms)).map fun (n, c) => (n, shiftC sh c))

end MLDSA.KS.Helper.V
