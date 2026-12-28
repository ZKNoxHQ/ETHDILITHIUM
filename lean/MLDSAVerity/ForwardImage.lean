-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Emit
import L8Bits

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

  function spread (word : Uint256, trailer : Uint256, factor : Uint256, selection : Uint256) : Uint256 := do
    let x := shr 144 word
    let y := mul x factor
    return (bitOr (bitAnd y selection) trailer)

end MLDSA65

namespace EmitForward
set_option maxHeartbeats 40000000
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
  intro word x y
  have hy : y = (x <<< 144) + (x <<< 40) := by
    simp only [y]
    rw [show (0x1000000000000000000000000010000000000 : BitVec 256) =
      BitVec.ofNat 256 (2^144 + 2^40) from rfl, L8.mul_ofNat_add, L8.mul_ofNat_pow, L8.mul_ofNat_pow]
  have split : ∀ z : BitVec 256,
      (z &&& (0xffffff0000000000ffffff0000000000ffffff0000000000ffffff0000000000 : BitVec 256)) =
        ((z.setWidth 144).setWidth 256 ||| ((z >>> 168) <<< 168)) &&&
          0xffffff0000000000ffffff0000000000ffffff0000000000ffffff0000000000 := by
    intro z; bit_ext
  have f1 : y.setWidth 144 = (x <<< 40).setWidth 144 := by
    rw [hy, BitVec.setWidth_add _ _ (by decide)]
    have : (x <<< 144).setWidth 144 = 0#144 := by bit_ext
    rw [this, BitVec.zero_add]
  have f2 : y >>> 168 = (x <<< 144) >>> 168 := by
    have hA : (x <<< 40) >>> 167 = 0#256 := by simp only [x, word]; bit_ext
    have hB : ((x <<< 144) >>> 167).setWidth 1 = 0#1 := by simp only [x, word]; bit_ext
    have tA := congrArg BitVec.toNat hA
    have tB := congrArg BitVec.toNat hB
    rw [hy]
    generalize x <<< 40 = A at *
    generalize x <<< 144 = B at *
    apply BitVec.eq_of_toNat_eq
    have := A.isLt; have := B.isLt
    simp only [BitVec.toNat_ushiftRight, BitVec.toNat_add, BitVec.toNat_setWidth, BitVec.toNat_ofNat,
      Nat.shiftRight_eq_div_pow] at tA tB ⊢
    omega
  rw [split, f1, f2]
  simp only [x, word]
  bit_ext

-- Copy the 58 contiguous tables once to temporary scratch. Each
-- remaining literal record then expands by 138 - 6 = 132 bytes.
-- The two-byte length is consumed before copying a literal, and
-- the four-byte link is read before writing the 138-byte block.
theorem remaining_space (g : Nat) (hg : 1 ≤ g) :
    let gap := g * 132 + 2
    138 ≤ gap + 4 ∧ gap + 4 - 138 = (g-1)*132 := by
  omega

#print axioms spread_lanes
#print axioms remaining_space

/-- Restore four forward stages from 54-byte records. The address
    fields share their high byte, except the final carry into the next
    lane. The five PUSH8 constants appear twice in each stage. -/
def stages : List S := Id.run do
  let mut body : List S := [
    .let_ "row" (.call "add" [.ident "src",.call "shr" [.lit 240,
      .call "mload" [.call "sub" [.ident "fields",.lit 2]]]])]
  for pos in [6,43,69,106,196,233,259,296] do
    body := body ++ [.exprStmt (.call "mstore8"
      [offset "row" pos,offset "lane" (if pos == 296 then 1 else 0)])]
  for (out,k) in [(47,0),(112,8),(123,16),(154,24),(165,32),(237,0),(302,32),(313,24),
                   (371,16),(382,8),(143,40),(149,42),(185,44),(191,46),(360,48),(366,50)] do
    body := body ++ [.exprStmt (.call "mcopy"
      [offset "row" out,offset "fields" k,.lit (if k < 40 then 8 else 2)])]
  return [
    .let_ "src" (offset "seed" 3504),
    .let_ "fields" (offset "seed" 3282),
    .for_ [.let_ "lane" (.lit 6)] (.call "gt" [.ident "lane",.lit 2])
      [.assign "lane" (.call "sub" [.ident "lane",.lit 1]),.assign "fields" (offset "fields" 54)] body]

def forward : Except String (List S) := do
  let mut body : List S := [
    .let_ "n" (.call "shr" [.lit 240,.call "mload" [.ident "src"]]),
    .assign "src" (offset "src" 2),
    .exprStmt (.call "mcopy" [.ident "dst",.ident "src",.ident "n"]),
    .assign "dst" (.call "add" [.ident "dst",.ident "n"]),
    .assign "src" (.call "add" [.ident "src",.ident "n"]),
    -- Each following PUSH27 store overwrites the low 28 bytes of
    -- this word. The literal tail supplies the final load's padding.
    .let_ "link" (.call "mload" [.ident "src"])]
  for ((out,delta),i) in ([(0,32),(36,24),(72,8),(106,0)] : List (Nat × Nat)).zipIdx do
    let input := YulExpr.call "mload" [offset "table" (14*i)]
    if i == 1 || i == 2 then
      body := body ++ [.exprStmt (.call "mstore" [offset "dst" (out-4),.ident "link"])]
    if i == 2 then
      -- Place the two-byte opcode pair at the end of an unaligned
      -- store. The following PUSH27 word covers the thirty zero bytes.
      body := body ++ [.exprStmt (.call "mstore" [offset "dst" 74,.hex 0x527a])]
    let value ← inlineWord spread_model [input, offset "base" delta,.ident "factor",.ident "selection"]
    body := body ++ [.exprStmt (.call "mstore" [offset "dst" out,value])]
  return [
    -- Keep both constants in the 64-byte assembly scratch area.
    -- The expansion buffers are disjoint from scratch. Reading them
    -- once after the table copy avoids duplicating the wide literals.
    .exprStmt (.call "mstore" [.lit 0,.hex 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff0000000000]),
    .exprStmt (.call "mstore" [.lit 32,.hex 0x1000000000000000000000000010000000000]),
    .let_ "table" (offset "packed" 32),
    .exprStmt (.call "mcopy" [.ident "table",offset "seed" 32,.lit 3248])] ++ stages ++ [
    -- Two u16 range pairs describe runs of 18-byte draw sequences.
    -- Each step increments both indices. Destinations advance by -8
    -- inside a word or +56 at its boundary. Restore the 14 bytes
    -- overwritten by the last unaligned MSTORE in each run.
    .for_ [.let_ "descriptor" (offset "seed" 3496)]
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
    .let_ "selection" (.call "mload" [.lit 0]),
    .let_ "factor" (.call "mload" [.lit 32]),
    .let_ "dst" (offset "image" 32),
    .for_ [.let_ "base" (.hex 0x0206610bd0)] (.call "gt" [.ident "base",.hex 0x02066100f0])
      [.assign "base" (.call "sub" [.ident "base",.lit 48])]
      (body ++ [.assign "table" (offset "table" 56),
                .assign "src" (offset "src" 4),.assign "dst" (offset "dst" 138)])]

#eval show IO Unit from do
  emit "generated" "forward" (← unwrap forward)

end EmitForward
