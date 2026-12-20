-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Emit

/-! Pair ML-DSA-65 and ML-DSA-87 rows of 16 coefficients at offsets 0 and 32. The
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
def factor := 2^196 + 2^124 + 2^72 + 1

/-- The swapped lanes place all 16 nibbles in the same leading bytes
    as the V18 multiplier applied to the unpermuted lanes. -/
theorem packPermutation (a b c d : BitVec 64) :
    let mask := BitVec.ofNat 256 (30 * flags)
    let prev := BitVec.ofNat 256 (2^196 + 2^136 + 2^60 + 1)
    (((d ++ b ++ c ++ a) &&& mask) * BitVec.ofNat 256 factor) >>> 192 =
      (((d ++ c ++ b ++ a) &&& mask) * prev) >>> 192 := by
  have h : BitVec.ofNat 256 (30 * flags) =
      0x00f000f000f000f000f000f000f000f000f000f000f000f000f000f000f000f0#256 := by decide
  rw [h]
  unfold factor
  bv_decide

private def exchange (x : BitVec 256) (m : BitVec 256) (d : Nat) :=
  x ^^^ (((x ^^^ (x >>> d)) &&& m) * (((1 : BitVec 256) <<< d) + 1))

/-- The first two new exchanges reverse the two high address bits
    and the two low ones. The middle four bits are unchanged. -/
theorem hintPermutation (x : BitVec 256) :
    let old := exchange (exchange x 0xcccccccccccccccccccccccccccccccc 126)
      0xaaaaaaaaaaaaaaaa0000000000000000aaaaaaaaaaaaaaaa 63
    let fresh := exchange (exchange x 0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa 127)
      0xcccccccccccccccc0000000000000000cccccccccccccccc 62
    let lo := exchange old 0x2222222222222222222222222222222222222222222222222222222222222222 1
    fresh = lo.extractLsb' 192 64 ++ lo.extractLsb' 64 64 ++
      lo.extractLsb' 128 64 ++ lo.extractLsb' 0 64 := by
  unfold exchange
  bv_decide

#print axioms packPermutation
#print axioms hintPermutation

-- Double with two reads and ADD to fit the final literal at EIP-170.
theorem twice (x : BitVec 256) : x + x = x <<< 1 := by bv_decide
#print axioms twice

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
  let pos := 4*(1-i%2) + 2*((i/2)%2) + i/4
  let bits := YulExpr.ident "bits"
  let aligned := if pos == 3 then bits else if pos == 2 then
      YulExpr.call "add" [bits, bits] else if pos > 3 then
      YulExpr.call "shr" [.lit (pos-3),bits] else YulExpr.call "shl" [.lit (3-pos),bits]
  return .call "add" [.call "xor" [cells, .call "and" [aligned,.ident "h"]],.ident "h"]

def pack (x : E) : E := .call "mul" [.call "and" [x,.ident "keep"],.ident "pack"]

def build (hintOffset : Nat) : Except String (List S × String) := do
  let table := masks ++ [("pack",factor),("keep",30*flags),("h",257*flags)]
  let mut ast := table.map fun (name,n) => YulStmt.let_ name (.hex n)
  let consume := hintOffset == 6 * 3080
  let names := if consume then "bits" :: "h" :: (masks.map Prod.fst).reverse
    else "bits" :: (table.map Prod.fst).reverse
  let mut code ← push (31 * lanes <<< 59)
  for j in [1:8] do
    unless (31 * lanes <<< 59) >>> (8*j) == (masks[j]!).2 do throw "bad mask"
    code := code ++ (← if hintOffset == 6 * 3080 || j >= 2 then push (masks[j]!).2 else pure "8060081c")
  -- The shorter inverse leaves enough room for a direct hint literal.
  -- Reuse the Yul value instead of dividing and multiplying on each row.
  unless consume do
    code := code ++ (← push factor) ++ (← push (30*flags))
  code := code ++ (← push (257*flags))
  ast := ast ++ [.let_ "bits" (.call "calldataload" [.lit hintOffset])]
  code := code ++ (← push hintOffset) ++ "35"
  -- The inverse consumes the lane order 0,2,1,3. Transpose the
  -- address bits of the hints accordingly. The low two bits of
  -- the aligned word are reversed too, as accounted for in pos.
  let mut transpose : List S := []
  for (a,b,inv) in [(128,1,false),(64,2,false),(32,8,true),(16,4,true)] do
    let dist := if inv then a+b else a-b
    let mask := (List.range 256).foldl (fun acc i =>
      if i &&& a == 0 && ((i &&& b != 0) != inv) then acc + 2^i else acc) 0
    unless mask &&& (mask <<< dist) == 0 && mask <<< dist < 2^256 do
      throw "overlapping transpose"
    let x ← inlineWord MLDSA65.Phase65.exchange_model
      [.ident "bits", .lit dist, .hex mask, .hex (2^dist+1)]
    transpose := transpose ++ [.assign "bits" x]
  for s in transpose do
    let .assign "bits" (.call "xor" [.ident "bits",rhs]) := s | throw "bad exchange"
    code := code ++ (← stackExpr names 0 rhs) ++ "18"
  ast := ast ++ transpose
  -- For 65, defer these two literals until the permutation is complete.
  -- The last store can consume both registers directly.
  if consume then
    code := code ++ (← push factor) ++ (← push (30*flags))
  let names := if consume then "keep" :: "pack" :: names else names
  for block in [0:4] do
    -- Evaluate the second pair first. Both words then sit in the
    -- order consumed by the trailing stores, with no SWAP.
    for p in [1,0] do
      let i := 2*block + p
      let first ← corrected i
      ast := ast ++ [.let_ ("pair" ++ toString i) first]
      code := code ++ (← stackExpr names (1-p) first)
    for k in [0:4] do
      let name := "pair" ++ toString (2*block+k%2)
      let dst := 32*block+8*k
      let value := if k < 2 then YulExpr.call "shr" [.lit 8,.ident name] else .ident name
      ast := ast ++ [.exprStmt (.call "mstore" [.lit dst,pack value])]
      if k < 2 then
        code := code ++ byteHex (0x80+k) ++ "60081c"
      let depth := if k < 2 then 3 else 4-k
      if consume && block == 3 && k == 3 then
        code := code ++ "1602"
      else
        code := code ++ (← stackExpr names depth (.ident "keep")) ++ "16" ++
          (← stackExpr names depth (.ident "pack")) ++ "02"
      code := code ++ (← push dst) ++ "52"
  return (ast ++ [.exprStmt (.call "return" [.lit 0,.lit 128])],code ++ "60805ff3")

def generate : IO Unit := do
  for (name,slots) in [("phase",6),("phase87",8)] do
    let (body,code) ← unwrap (build (slots * 3080))
    emit "generated" name body
    IO.FS.writeFile ("generated/" ++ name ++ ".hex") (code ++ "\n")

#eval generate
end Phase87
