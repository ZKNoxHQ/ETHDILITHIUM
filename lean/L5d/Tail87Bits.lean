/- SPDX-License-Identifier: MIT
   UseHint and the w1 packing of the ML-DSA-87 kernel (tail87), by abstract
   execution on bits (MLDSA.KS.Bits), as MLDSA.KS.Inv.TailBits does for 65.

   Inputs: the 64 column words, all in memory at their slots after the 87
   transform (variables 256 (8c + j) + i); the hint mask read at 2072
   (block 64); the 25 stack words left by the transform: constants, and three
   dead words (blocks 70, 71, 72); unknown memory bytes (from 2^20 on).
   Phase 1 (tailPre87, 53 instructions) permutes the mask; phase 2 starts
   from the permuted mask as block 67. Each output bit must be the truth
   table expTT over the five cell bits of its coefficient and its hint bit,
   the same variables as for 65 (vars6). -/
import L5d.Inv87Data
import L5d.SymData
import MLDSA.KS.Inv.TailBits

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits MLDSA.KS.Inv

/-- Abstract stack words of the symbolic values left by the transform: constants stay,
    node i gets the next fresh block from b on. -/
def svWs : List SV → Nat → List AW
  | [], _ => []
  | .c v :: l, b => ofNatW v :: svWs l b
  | .n _ :: l, b => varW b :: svWs l (b + 1)
  | .d _ :: l, b => varW b :: svWs l (b + 1)

/-- Abstract memory at the start of the tail: every byte of [24, 2072) is a byte of a column word. -/
def mem0A87 (x : Nat) : List BE :=
  if 24 ≤ x ∧ x < 2072 then
    let j := (x - 24) / 256
    let c := (x - 24) % 256 / 32
    let b := (x - 24) % 32
    (List.range 8).map fun t => .var (256 * (8 * c + j) + 8 * (31 - b) + t)
  else unknownByte x

def stack0A87 : List AW := svWs fin87.stk 70

def tailPre87 : List Op := tail87.take 53
def tailPost87 : List Op := tail87.drop 53

def preA87 : AR := arun cdA0 tailPre87 (.run ⟨stack0A87, mem0A87⟩)

def preOK87 : Bool :=
  match preA87 with
  | .run s =>
    (s.stack.length == 35) &&
    (((s.stack.headD []).length == 256) &&
    (List.range 256).all fun i => xorMask ((s.stack.headD []).getD i ff) == some (2 ^ piOf i))
  | _ => false

def preStk87 : List AW := match preA87 with | .run s => s.stack | _ => []

def postInit87 : AR :=
  match preA87 with
  | .run s => .run ⟨varW 67 :: s.stack.tail, s.mem⟩
  | r => r

def postA87 : AR := arun cdA0 tailPost87 postInit87

def bytesOK87 (b0 n : Nat) : Bool :=
  match postA87 with
  | .ret out => (out.length == 128) && (List.range n).all fun d =>
      ((out.getD (b0 + d) []).length == 8) && (List.range 8).all fun t =>
        evalTT (vars6 (2 * (b0 + d) + t / 4)) ((out.getD (b0 + d) []).getD t ff) == some (expTT (t % 4))
  | _ => false

end MLDSA.KS.L5d
