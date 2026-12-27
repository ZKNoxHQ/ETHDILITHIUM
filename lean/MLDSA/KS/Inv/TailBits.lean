/- SPDX-License-Identifier: MIT
   The hint and w1 stage of the inverse kernel, by abstract execution.

   Inputs: the 64 words of the last layers (62 in memory, two on the stack),
   the hint mask read at 2072, anything else in memory. Each output bit of
   the 128 returned bytes is a formula over at most six input bits: the five
   cell bits 59..63 of one lane and one hint bit. `tailOK` checks every
   output bit against `correctCell 16` by truth table. -/
import MLDSA.KS.Bits
import MLDSA.KS.Inv.Kernel
import MLDSA.Hint

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits

/-- Input words: 8c + j for the word of column c, index j; 64 the mask;
    65 and 66 the two dead stack words. Unknown memory bytes are variables
    from 2^20 on. -/
def varW (w : Nat) : AW := (List.range 256).map fun i => .var (256 * w + i)

def unknownByte (x : Nat) : List BE := (List.range 8).map fun t => .var (2^20 + 8 * x + t)

/-- Columns of the words kept on the stack: (c, j) = (2, 3) and (2, 5). -/
def inMem (c j : Nat) : Bool := !(c == 2 && (j == 3 || j == 5))

/-- Abstract memory at the start of the tail. -/
def mem0A (x : Nat) : List BE :=
  if 24 ≤ x ∧ x < 2072 then
    let j := (x - 24) / 256
    let c := (x - 24) % 256 / 32
    let b := (x - 24) % 32
    if inMem c j then (List.range 8).map fun t => .var (256 * (8 * c + j) + 8 * (31 - b) + t)
    else unknownByte x
  else unknownByte x

def stack0A : List AW := [varW (8*2 + 3), varW (8*2 + 5), ofNatW 0, varW 65, varW 66]

def cdA0 (n : Nat) : Option AW := if n = 2072 then some (varW 64) else none

/-! Phase 1: the hint mask permutation (four delta swaps). -/

def tailPre : List Op := tailOps.take 46
def tailPost : List Op := tailOps.drop 46

def preA : AR := arun cdA0 tailPre (.run ⟨stack0A, mem0A⟩)

/-- XOR of mask bits: the set of bits as a 256-bit mask, for a formula
    built from XOR, literal false and the mask variables only. -/
def xorMask : BE → Option Nat
  | .lit false => some 0
  | .var n => if 16384 ≤ n ∧ n < 16640 then some (2 ^ (n - 16384)) else none
  | .xor a b => match xorMask a, xorMask b with
    | some x, some y => some (x ^^^ y)
    | _, _ => none
  | _ => none

/-- Permutation: bit i of the permuted mask is bit piTab[i] of the mask. -/
def piTab : List Nat := [60, 188, 124, 252, 44, 172, 108, 236, 28, 156, 92, 220, 12, 140, 76, 204, 56, 184, 120, 248, 40, 168, 104, 232, 24, 152, 88, 216, 8, 136, 72, 200, 52, 180, 116, 244, 36, 164, 100, 228, 20, 148, 84, 212, 4, 132, 68, 196, 48, 176, 112, 240, 32, 160, 96, 224, 16, 144, 80, 208, 0, 128, 64, 192, 62, 190, 126, 254, 46, 174, 110, 238, 30, 158, 94, 222, 14, 142, 78, 206, 58, 186, 122, 250, 42, 170, 106, 234, 26, 154, 90, 218, 10, 138, 74, 202, 54, 182, 118, 246, 38, 166, 102, 230, 22, 150, 86, 214, 6, 134, 70, 198, 50, 178, 114, 242, 34, 162, 98, 226, 18, 146, 82, 210, 2, 130, 66, 194, 61, 189, 125, 253, 45, 173, 109, 237, 29, 157, 93, 221, 13, 141, 77, 205, 57, 185, 121, 249, 41, 169, 105, 233, 25, 153, 89, 217, 9, 137, 73, 201, 53, 181, 117, 245, 37, 165, 101, 229, 21, 149, 85, 213, 5, 133, 69, 197, 49, 177, 113, 241, 33, 161, 97, 225, 17, 145, 81, 209, 1, 129, 65, 193, 63, 191, 127, 255, 47, 175, 111, 239, 31, 159, 95, 223, 15, 143, 79, 207, 59, 187, 123, 251, 43, 171, 107, 235, 27, 155, 91, 219, 11, 139, 75, 203, 55, 183, 119, 247, 39, 167, 103, 231, 23, 151, 87, 215, 7, 135, 71, 199, 51, 179, 115, 243, 35, 163, 99, 227, 19, 147, 83, 211, 3, 131, 67, 195]

def piOf (i : Nat) : Nat := piTab.getD i 0

/-- The other stack words carry no variable of block 67. -/
def noP (w : AW) : Bool := w.all fun e => e.vars.all fun n => n < 256 * 67 || 256 * 68 ≤ n

def preOK : Bool :=
  match preA with
  | .run s =>
    (s.stack.length == 10) && (s.stack.tail.all noP) &&
    (((s.stack.headD []).length == 256) &&
    (List.range 256).all fun i => xorMask ((s.stack.headD []).getD i ff) == some (2 ^ piOf i))
  | _ => false

/-! Phase 2: cells, hint, increment, packing, with the permuted mask as word 67. -/

def postInit : AR :=
  match preA with
  | .run s => .run ⟨varW 67 :: s.stack.tail, s.mem⟩
  | r => r

def postA : AR := arun cdA0 tailPost postInit

/-- Coefficient k is lane l of word (c, j), k = 32j + 4c + rho l, rho = [0, 2, 1, 3].
    Its cell is bits 59..63 of the lane. -/
def rho (r : Nat) : Nat := [0, 2, 1, 3].getD r 0

def cellVar (k u : Nat) : Nat :=
  256 * (8 * (k % 32 / 4) + k / 32) + 64 * rho (k % 4) + 59 + u

/-- Position of the hint of coefficient k in the permuted mask (the inverse of piTab). -/
def psiTab : List Nat := [60, 188, 124, 252, 44, 172, 108, 236, 28, 156, 92, 220, 12, 140, 76, 204, 56, 184, 120, 248, 40, 168, 104, 232, 24, 152, 88, 216, 8, 136, 72, 200, 52, 180, 116, 244, 36, 164, 100, 228, 20, 148, 84, 212, 4, 132, 68, 196, 48, 176, 112, 240, 32, 160, 96, 224, 16, 144, 80, 208, 0, 128, 64, 192, 62, 190, 126, 254, 46, 174, 110, 238, 30, 158, 94, 222, 14, 142, 78, 206, 58, 186, 122, 250, 42, 170, 106, 234, 26, 154, 90, 218, 10, 138, 74, 202, 54, 182, 118, 246, 38, 166, 102, 230, 22, 150, 86, 214, 6, 134, 70, 198, 50, 178, 114, 242, 34, 162, 98, 226, 18, 146, 82, 210, 2, 130, 66, 194, 61, 189, 125, 253, 45, 173, 109, 237, 29, 157, 93, 221, 13, 141, 77, 205, 57, 185, 121, 249, 41, 169, 105, 233, 25, 153, 89, 217, 9, 137, 73, 201, 53, 181, 117, 245, 37, 165, 101, 229, 21, 149, 85, 213, 5, 133, 69, 197, 49, 177, 113, 241, 33, 161, 97, 225, 17, 145, 81, 209, 1, 129, 65, 193, 63, 191, 127, 255, 47, 175, 111, 239, 31, 159, 95, 223, 15, 143, 79, 207, 59, 187, 123, 251, 43, 171, 107, 235, 27, 155, 91, 219, 11, 139, 75, 203, 55, 183, 119, 247, 39, 167, 103, 231, 23, 151, 87, 215, 7, 135, 71, 199, 51, 179, 115, 243, 35, 163, 99, 227, 19, 147, 83, 211, 3, 131, 67, 195]

def psiOf (k : Nat) : Nat := psiTab.getD k 0

def vars6 (k : Nat) : List Nat :=
  [cellVar k 0, cellVar k 1, cellVar k 2, cellVar k 3, cellVar k 4, 256 * 67 + psiOf k]

/-- Truth table of a formula over six variables, as a 64-bit number:
    bit a is its value when variable i of vs is bit i of a. -/
def pat6 (i : Nat) : Nat :=
  [0xAAAAAAAAAAAAAAAA, 0xCCCCCCCCCCCCCCCC, 0xF0F0F0F0F0F0F0F0, 0xFF00FF00FF00FF00,
   0xFFFF0000FFFF0000, 0xFFFFFFFF00000000].getD i 0

/-- Position of n in vs. -/
def pos : List Nat → Nat → Option Nat
  | [], _ => none
  | v :: vs, n => if v = n then some 0 else (pos vs n).map (· + 1)

def evalTT (vs : List Nat) : BE → Option Nat
  | .lit b => some (if b then 2^64 - 1 else 0)
  | .var n => (pos vs n).map pat6
  | .xor a b => match evalTT vs a, evalTT vs b with
    | some x, some y => some (x ^^^ y)
    | _, _ => none
  | .and a b => match evalTT vs a, evalTT vs b with
    | some x, some y => some (x &&& y)
    | _, _ => none
  | .or a b => match evalTT vs a, evalTT vs b with
    | some x, some y => some (x ||| y)
    | _, _ => none

/-- Expected truth table of bit tt of a w1 nibble (checked by expTT_bit). -/
def expTT (tt : Nat) : Nat := [11068046443366737510, 13021231109843220600, 13781225143491657600, 13834846951197081600].getD tt 0

def bytesOK (b0 n : Nat) : Bool :=
  match postA with
  | .ret out => (out.length == 128) && (List.range n).all fun d =>
      ((out.getD (b0 + d) []).length == 8) && (List.range 8).all fun t =>
        evalTT (vars6 (2 * (b0 + d) + t / 4)) ((out.getD (b0 + d) []).getD t ff) == some (expTT (t % 4))
  | _ => false

def postOK : Bool :=
  match postA with
  | .ret out =>
    (out.length == 128) && (List.range 128).all fun b =>
      ((out.getD b []).length == 8) && (List.range 8).all fun t =>
        evalTT (vars6 (2 * b + t / 4)) ((out.getD b []).getD t ff) == some (expTT (t % 4))
  | _ => false

end MLDSA.KS.Inv
