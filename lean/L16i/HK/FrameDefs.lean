/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/FrameDefs.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the labels of the FIRST chain of the inlined helper (build(32) moved by +1135), for the 832- and 1088-byte
   inputs (L2c's `Helper/T/FrameDefs.lean`). -/
import L16i.HK.Chain8
import L16i.HK.LegOps2
import MLDSA.KS.Helper.T.FrameDefs

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS

def BLOCK1 : Nat := 15407
def BLOCK2 : Nat := 15668
def BLOCK3 : Nat := 15937
def BLOCK4 : Nat := 16258
def BLOCK5 : Nat := 16548
def TAIL16 : Nat := 16816
def BLOCK8 : Nat := 16876
def BLOCK6 : Nat := 17072
def BLOCK7 : Nat := 17341

end MLDSA.KS.Helper.GS
