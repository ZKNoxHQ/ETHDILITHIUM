-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Emit

/-! Pair ML-DSA-87 rows of 16 coefficients at offsets 0 and 32. The
    existing hint transpose puts their flags eight bits apart. A single
    word can therefore correct 32 coefficients, one per byte. -/
namespace Phase87
open Emit Compiler.Yul MLDSA65.Phase65

-- A wrap from a cell at 31 adds one to the next byte. Bits 2..0
-- are empty before this addition, so no carry enters the next cell.
theorem byteStep (raw hints : BitVec 8) (carry : BitVec 1) :
    let cell := (raw &&& 248) ^^^ (hints &&& 8)
    let sum := cell.setWidth 9 + 8 + carry.setWidth 9
    sum.extractLsb' 4 4 = ((cell + 8).extractLsb' 4 4) ∧
    sum.extractLsb' 8 1 = ((cell.setWidth 9 + 8).extractLsb' 8 1) := by
  bv_decide

-- Check a pair of adjacent bytes, including the carry from the previous byte.
-- Its alternating high nibbles match two individually corrected words.
theorem separate (cells hints : BitVec 16) (carry : BitVec 1) :
    let f : BitVec 16 := 0x0008
    let m : BitVec 16 := 0x00f0
    let w := ((cells &&& 0xf8f8) ^^^ (hints &&& (f ||| (f <<< 8))))
    let sum := w + (f ||| (f <<< 8)) + carry.setWidth 16
    sum &&& m = ((w &&& (m ||| f)) + f) &&& m ∧
    (sum >>> 8) &&& m = (((w >>> 8) &&& (m ||| f)) + f) &&& m := by
  bv_decide

#print axioms byteStep
#print axioms separate

def masks := (List.range 8).map fun i => ("m" ++ toString i, 31 * lanes <<< (59 - 8*i))
def factor := 2^196 + 2^136 + 2^60 + 1

def corrected (i : Nat) : Except String E := do
  let mut pairs := []
  for j in [0,2,4,6] do
    let start := 24 + 512*(i/2) + 128*(i%2) + 255*(j/4) + 30*(j%4)
    let n := 2*(j%4) + j/4
    let p ← inlineWord phasePair_model [
      .call "mload" [.lit start], .call "mload" [.lit (start+30)],
      .ident ("m" ++ toString n), .ident ("m" ++ toString (n+2))]
    pairs := pairs ++ [p]
  let [a,b,c,d] := pairs | throw "bad grouping"
  let cells := YulExpr.call "add" [.call "add" [a,b], .call "add" [c,d]]
  let pos := 4*(1-i%2) + i/2
  let bits := YulExpr.ident "bits"
  let aligned := if pos == 3 then bits else if pos > 3 then
      YulExpr.call "shr" [.lit (pos-3),bits] else YulExpr.call "shl" [.lit (3-pos),bits]
  return .call "add" [.call "xor" [cells, .call "and" [aligned,.ident "h"]],.ident "h"]

def pack (x : E) : E := .call "mul" [.call "and" [x,.ident "keep"],.ident "pack"]

def build : Except String (List S × String) := do
  let table := masks ++ [("pack",factor),("keep",30*flags),("h",257*flags)]
  let mut ast := table.map fun (name,n) => YulStmt.let_ name (.hex n)
  let names := "bits" :: (table.map Prod.fst).reverse
  let mut code ← push (31 * lanes <<< 59)
  for j in [1:8] do
    unless (31 * lanes <<< 59) >>> (8*j) == (masks[j]!).2 do throw "bad mask"
    code := code ++ "8060081c"
  -- The shorter inverse leaves enough room for a direct hint literal.
  -- Reuse the Yul value instead of dividing and multiplying on each row.
  code := code ++ (← push factor) ++ (← push (30*flags)) ++ (← push (257*flags))
  ast := ast ++ [.let_ "bits" (.call "calldataload" [.lit 24640])]
  code := code ++ (← push 24640) ++ "35"
  let transpose := ((← matrixTail).drop 8).take 4
  for s in transpose do
    let .assign "bits" (.call "xor" [.ident "bits",rhs]) := s | throw "bad exchange"
    code := code ++ (← stackExpr names 0 rhs) ++ "18"
  ast := ast ++ transpose
  for i in [0:8] do
    let first ← corrected i
    let name := "pair" ++ toString i
    let dst := 32*(i/2)+8*(i%2)
    ast := ast ++ [.let_ name first, .exprStmt (.call "mstore"
      [.lit dst,pack (.call "shr" [.lit 8,.ident name])])]
    -- Keep each corrected word until the two leading stores complete.
    code := code ++ (← stackExpr names (i%2) first) ++ "8060081c" ++
      (← stackExpr names (i%2+2) (.ident "keep")) ++ "16" ++
      (← stackExpr names (i%2+2) (.ident "pack")) ++ "02" ++ (← push dst) ++ "52"
    if i%2 == 1 then
      code := code ++ "90"
      for j in [0,1] do
        let target := dst + 8*(1+j)
        ast := ast ++ [.exprStmt (.call "mstore"
          [.lit target,pack (.ident ("pair" ++ toString (i-1+j)))])]
        code := code ++ (← stackExpr names (2-j) (.ident "keep")) ++ "16" ++
          (← stackExpr names (2-j) (.ident "pack")) ++ "02" ++ (← push target) ++ "52"
  return (ast ++ [.exprStmt (.call "return" [.lit 0,.lit 128])],code ++ "60805ff3")

def generate : IO Unit := do
  let (body,code) ← unwrap build
  emit "generated" "phase87" body
  IO.FS.writeFile "generated/phase87.hex" (code ++ "\n")

#eval generate
end Phase87
