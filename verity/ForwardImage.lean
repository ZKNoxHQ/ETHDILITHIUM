-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Emit
import Std.Tactic.BVDecide

/-! Constructor-only expansion for the common forward NTT. Four sparse
    PUSH27 words per regular block are serialized as four 14-byte records.
    Each record has byte layout A C 00 00 B D with 23-bit limbs. The
    copies 13 bytes apart overlap in one discarded byte. The high
    zero bit of D stops any carry before the next retained limb. -/
namespace MLDSA65
open Verity hiding pure bind
open Verity.EVM.Uint256

verity_contract ForwardImage where
  storage

  function spread (word : Uint256, trailer : Uint256) : Uint256 := do
    let x := shr 144 word
    let y := mul x 0x1000000000000000000000000010000000000
    return (bitOr (bitAnd y 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff0000000000) trailer)

end MLDSA65

namespace EmitForward
open Compiler.Yul MLDSA65.ForwardImage Emit

-- Local bit-vector specification of the generated word operation. The
-- low 144 bits of the load can contain the next record or literal.
theorem spread_lanes (a b c d : BitVec 23) (tail : BitVec 144) (trailer : BitVec 40) :
    let word := 0#1 ++ a ++ 0#1 ++ c ++ 0#16 ++ 0#1 ++ b ++ 0#1 ++ d ++ tail
    let x := word >>> 144
    let y := x * 0x1000000000000000000000000010000000000
    ((y &&& 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff0000000000) |||
      trailer.setWidth 256) =
      0#1 ++ a ++ 0#41 ++ b ++ 0#41 ++ c ++ 0#41 ++ d ++ trailer := by
  bv_decide

-- With g records left, each input begins at gap+1, gap+15, gap+29
-- or gap+43 relative to dst. The last field is loaded before the store
-- to dst+104. Earlier records cannot overwrite the next record.
theorem remaining_space (g : Nat) (hg : 1 ≤ g) :
    let gap := g * 79 + 2
    64 ≤ gap + 15 ∧ 100 ≤ gap + 29 ∧ 104 ≤ gap + 43 ∧
    138 ≤ gap + 57 ∧ gap + 57 - 138 = (g-1)*79 := by
  omega

#print axioms spread_lanes
#print axioms remaining_space

def forward : Except String (List S) := do
  let mut body : List S := [
    .let_ "n" (.call "shr" [.lit 240,.call "mload" [.ident "src"]]),
    .assign "src" (offset "src" 2),
    .exprStmt (.call "mcopy" [.ident "dst",.ident "src",.ident "n"]),
    .assign "dst" (.call "add" [.ident "dst",.ident "n"]),
    .assign "src" (.call "add" [.ident "src",.ident "n"]),
    .let_ "link" (.call "or" [.call "shl" [.lit 224,.hex 0x5200817a],
      .call "shl" [.lit 240,.call "byte" [.lit 0,.call "mload" [.ident "src"]]]])]
  for ((out,delta),i) in ([(0,32),(36,24),(72,8),(106,0)] : List (Nat × Nat)).zipIdx do
    let input := YulExpr.call "mload" [offset "src" (1+14*i)]
    -- The final record begins 81 bytes ahead of dst. Read its fourth
    -- field before the connector at +104 overwrites bytes +124..135.
    if i == 3 then
      body := body ++ [.let_ "last" input, .exprStmt (.call "mstore"
        [offset "dst" 104,.call "shl" [.lit 240,.hex 0x527a]])]
    else if i > 0 then
      body := body ++ [.exprStmt (.call "mstore" [offset "dst" (out-4),.ident "link"])]
    let value ← inlineWord spread_model [if i == 3 then .ident "last" else input, offset "base" delta]
    body := body ++ [.exprStmt (.call "mstore" [offset "dst" out,value])]
  return [
    .let_ "src" (offset "seed" 32),
    .let_ "dst" (offset "image" 32),
    .for_ [.let_ "base" (.hex 0x0206610bd0)] (.call "gt" [.ident "base",.hex 0x0206610150])
      [.assign "base" (.call "sub" [.ident "base",.lit 48])]
      (body ++ [.assign "src" (offset "src" 57),.assign "dst" (offset "dst" 138)]),
    .exprStmt (.call "mcopy" [.ident "dst",.ident "src",
      .call "sub" [.call "add" [offset "image" 32,.call "mload" [.ident "image"]],.ident "dst"]])]

#eval show IO Unit from do
  emit "generated" "forward" (← unwrap forward)

end EmitForward
