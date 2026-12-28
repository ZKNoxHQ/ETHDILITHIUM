/- SPDX-License-Identifier: MIT
   The words of the response decoder of the forward kernel.

   A decoder block loads two overlapping calldata words (30 bytes of the
   packed response and the two bytes before them), routes the twelve 20-bit
   fields to three per 64-bit lane (`yOf`), stores K minus the fields of
   each slot as three words (`stA`, `stB`, `stC`) and adds the flags of the
   range check (`chk`). The last block handles the last four fields
   (`yLast`, `chkL`). -/
import MLDSA.KS.Evm3

namespace MLDSA.KS.Dec
open MLDSA.KS MLDSA.KS.Evm

/-- The three constants pushed inside a block. -/
def M1 : Nat := 0x10000000000000000000000100000000000000000000000
def M11 : Nat := 0xfff00000ff00000fff0f00
def M21 : Nat := 0xfff00fff00000000ffff000000fffff0ffffff0000

/-- The word of a block after its byte swap: wa is the calldata word two bytes after w0. -/
def xOf (c6 wa w0 : Nat) : Nat := wxor (wmul 0x10001 (wand c6 (wxor w0 wa))) wa

/-- The routed word: twelve fields, three per lane at bits 0, 20 and 44. -/
def yOf (c1 c4 c5 c6 c7 c8 c9 c10 c11 c12 c13 wa w0 : Nat) : Nat :=
  wadd (wand c13 (wmul c12 (wand c1 (xOf c6 wa w0))))
    (wadd (wand M21 (wmulmod c7 (wand c8 (xOf c6 wa w0)) c11))
      (wadd (wand c10 (wmul c5 (wand M11 (xOf c6 wa w0)))) (wand c4 (wmulmod M1 (wand c9 (xOf c6 wa w0)) c11))))

def stA (K lm y : Nat) : Nat := wsub K (wand lm (wshr 20 y))
def stB (K lm y : Nat) : Nat := wsub K (wand lm y)
def stC (K lm y : Nat) : Nat := wsub K (wand lm (wshr 44 y))

/-- Flags of a block: a field out of range sets the top bit of its window in both words. -/
def chk (A B y : Nat) : Nat := wand (wsub B (wadd A y)) (wadd A y)

/-- Constants of the last block. -/
def MA : Nat := 0xff00ff000000ff000000000000000000000000000000ff000000ff0000000000
def MB : Nat := 0x1000000000000001000000000000000000000010001000000000010000000
def MC : Nat := 0xffff000000000000000f00000000000fffff
def MD : Nat := 0xff000000000000000000000000000000ffff0000ff00ff00
def ME : Nat := 0x10000000100000000001000000000000000000000010001000
def MF : Nat := 0xfffff00000000000f000000000000000ffff00000000000000000
def AL : Nat := 0xffffffffffffff3affffffffffffff3affffffffffffff3affffffffffffff3b
def BL : Nat := 0xffe7600000000000ffe7600000000000ffe7600000000000ffe76

/-- The word of the last block: four fields, one per lane. -/
def yLast (c11 w : Nat) : Nat :=
  wor (wand MF (wmul ME (wand MD (wor (wshr 168 w) w)))) (wand MC (wmulmod MB (wand MA (wor (wshr 168 w) w)) c11))

def chkL (y : Nat) : Nat := wand (wsub BL (wadd AL y)) (wadd AL y)

end MLDSA.KS.Dec
