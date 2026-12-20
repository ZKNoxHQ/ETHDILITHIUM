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

-- Copy the 56 contiguous tables once to temporary scratch. Each
-- remaining literal record then expands by 138 - 3 = 135 bytes.
-- The two-byte length is consumed before copying a literal, and
-- the one-byte link is read before writing the 138-byte block.
theorem remaining_space (g : Nat) (hg : 1 ≤ g) :
    let gap := g * 135 + 2
    138 ≤ gap + 1 ∧ gap + 1 - 138 = (g-1)*135 := by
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
    let input := YulExpr.call "mload" [offset "table" (14*i)]
    if i == 3 then
      body := body ++ [.exprStmt (.call "mstore"
        [offset "dst" 104,.call "shl" [.lit 240,.hex 0x527a]])]
    else if i > 0 then
      body := body ++ [.exprStmt (.call "mstore" [offset "dst" (out-4),.ident "link"])]
    let value ← inlineWord spread_model [input, offset "base" delta]
    body := body ++ [.exprStmt (.call "mstore" [offset "dst" out,value])]
  return [
    .let_ "table" (offset "packed" 32),
    .exprStmt (.call "mcopy" [.ident "table",offset "seed" 32,.lit 3136]),
    -- Two u16 range pairs describe runs of 18-byte draw sequences.
    -- Each step increments both indices. Destinations advance by -8
    -- inside a word or +56 at its boundary. Restore the 14 bytes
    -- overwritten by the last unaligned MSTORE in each run.
    .let_ "src" (offset "seed" 3176),
    .for_ [.let_ "descriptor" (offset "seed" 3168)]
      (.call "lt" [.ident "descriptor",.ident "src"])
      [.assign "descriptor" (offset "descriptor" 4)] [
        .let_ "cursor" (.call "add" [.ident "src",.call "shr" [.lit 240,.call "mload" [.ident "descriptor"]]]),
        .let_ "limit" (.call "add" [.ident "src",.call "shr" [.lit 240,.call "mload" [offset "descriptor" 2]]]),
        .let_ "saved" (.call "mload" [.ident "limit"]),
        .let_ "w" (.call "mload" [.ident "cursor"]),
        .for_ [.assign "cursor" (offset "cursor" 18)] (.call "lt" [.ident "cursor",.ident "limit"])
          [.assign "cursor" (offset "cursor" 18)] [
            .let_ "wrap" (.call "shl" [.lit 134,.call "iszero" [.call "and" [.ident "w",.hex (31 * 2^128)]]]),
            .assign "w" (.call "add" [.call "add" [.ident "w",.hex (2^224 + 2^192 - 8*2^128)],.ident "wrap"]),
            .exprStmt (.call "mstore" [.ident "cursor",.ident "w"])],
        .exprStmt (.call "mstore" [.ident "limit",.ident "saved"])],
    .let_ "dst" (offset "image" 32),
    .for_ [.let_ "base" (.hex 0x0206610bd0)] (.call "gt" [.ident "base",.hex 0x0206610150])
      [.assign "base" (.call "sub" [.ident "base",.lit 48])]
      (body ++ [.assign "table" (offset "table" 56),
                .assign "src" (offset "src" 1),.assign "dst" (offset "dst" 138)])]

#eval show IO Unit from do
  emit "generated" "forward" (← unwrap forward)

end EmitForward
