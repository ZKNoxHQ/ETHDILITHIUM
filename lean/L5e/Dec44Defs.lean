/- SPDX-License-Identifier: MIT
   The words of the response decoder of the forward kernel of DFQ44X2 (ML-DSA-44).

   A decoder block loads two overlapping calldata words (the 27 bytes of
   twelve 18-bit fields of the packed response, and the two bytes before
   them), swaps their bytes (`Dec.xOf`), routes the twelve fields to three
   per 64-bit lane with masks, MULMOD by 2^256 - 1 (rotations) and one
   MUL (`y44`): lane l holds field 12b + 4 + l at bit 0, 12b + l at bit 26
   and 12b + 8 + l at bit 44. It stores K minus the fields of each slot as
   three words (`st44A`, `st44B`, `st44C`) and adds the flags of the range
   check (`chk44`, an XOR where the 65 decoder has an AND). The last block
   handles the last four fields (`yLast44`, `chkL44`). -/
import MLDSA.KS.Dec.Defs

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Dec (xOf)

/-- The four constants pushed inside a block. -/
def M17 : Nat := 0x100000000000400000000000000001000
def M18 : Nat := 0xfff3ffc0000fc00000000000ffffc03ffff
def M19 : Nat := 0xfc000000000000000003fffffff00000000000
def M22 : Nat := 0xffffff00000000000000003ffc0000000000ffffc000

/-- The routed word of a block: wa is the calldata word two bytes after w0. -/
def y44 (c3 c4 c5 c6 c7 c8 c9 c10 c11 c12 wa w0 : Nat) : Nat :=
  wadd (wand c11 (wmul c7 (wand M22 (xOf c3 wa w0))))
    (wadd (wand c4 (wmulmod c10 (wand M19 (xOf c3 wa w0)) c12))
      (wadd (wand c6 (wmulmod c8 (wand c5 (xOf c3 wa w0)) c12))
        (wand M18 (wmulmod M17 (wand c9 (xOf c3 wa w0)) c12))))

def st44A (K lm y : Nat) : Nat := wsub K (wand lm (wshr 26 y))
def st44B (K lm y : Nat) : Nat := wsub K (wand lm y)
def st44C (K lm y : Nat) : Nat := wsub K (wand lm (wshr 44 y))

/-- Flags of a block: S = A + y, D = B - S; a field out of range makes D and S differ at the
    tested bit of its window. -/
def chk44 (A B y : Nat) : Nat := wxor (wsub B (wadd A y)) (wadd A y)

/-- Constants of the last block. -/
def LA : Nat := 450546028478023295055050355845920566259999729714200840153882540133683560448
def LB : Nat := 6582018230817343093511962883366747304984805074907324835585589248
def LC : Nat := 1393456292541243012415990840987950231322623
def LD : Nat := 1600660942523603594778126302917954936106392322975463157788672
def LE : Nat := 1569275434212045600291678277649696347032288146526321246212
def LF : Nat := 1645498280219470655562014530987141625936418866984847906328018944
def AL44 : Nat := 57896155047024186043842482377793013296743629345648840488914450443311811919793
def BL44 : Nat := 86835563943635401119099531668408757118462418254598291211370783220876972916578

/-- The word of the last block: four fields, one per lane at bit 0. -/
def yLast44 (c12 w : Nat) : Nat :=
  wadd (wand LF (wmul LE (wand LD (wor (wshr 172 w) w))))
    (wand LC (wmulmod LB (wand LA (wor (wshr 172 w) w)) c12))

def chkL44 (y : Nat) : Nat := wxor (wsub BL44 (wadd AL44 y)) (wadd AL44 y)

end MLDSA.KS.L5e
