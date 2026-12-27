-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import L8Bits
import Emit

/-! Compact FIPS 204 Algorithm 29 fallback for all three parameter sets.
    The host owns the 136-byte rate buffer, signs, and next permutation.
    Only a successful draw consumes a sign or advances the coefficient. -/
namespace MLDSA65
open Verity hiding pure bind
open Verity.EVM.Uint256

verity_contract Refill where
  storage

  function lane (base : Uint256, idx : Uint256) : Uint256 := do
    return (add base (shl 3 (bitXor idx 3)))

  function signPtr (signs : Uint256) : Uint256 := do
    return (bitAnd signs 8)

end MLDSA65

namespace EmitRefill
open Compiler.Yul Emit MLDSA65.Refill

def consume : Except String (List S) := do
  let ptr := fun idx => inlineWord lane_model [.ident "base",.ident idx]
  let dst ← ptr "i"
  let src ← ptr "j"
  let sign ← inlineWord signPtr_model [.ident "signs"]
  return [
    .let_ "base" (offset "poly" 32),
    .let_ "endRate" (offset "rate" 136),
    .exprStmt (.call "mstore" [.lit 0,.hex (2^192 + 8380416 * 2^128)]),
    .for_ [] (.call "lt" [.ident "pos", .ident "endRate"]) [.assign "pos" (offset "pos" 1)] [
      .let_ "j" (.call "byte" [.lit 0,.call "mload" [.ident "pos"]]),
      .if_ (.call "iszero" [.call "gt" [.ident "j",.ident "i"]]) [
        .let_ "pj" src,
        .exprStmt (.call "mcopy" [dst,.ident "pj",.lit 8]),
        .exprStmt (.call "mcopy" [.ident "pj",sign,.lit 8]),
        .assign "signs" (.call "shr" [.lit 1,.ident "signs"]),
        .assign "i" (offset "i" 1),
        .if_ (.call "eq" [.ident "i",.lit 256]) [.assign "pos" (.ident "endRate")]]]]

theorem indexOrder (x : BitVec 8) :
    x ^^^ 3 = (x &&& 252) + (3 - (x &&& 3)) := by revert x; decide

theorem signIndex (x : BitVec 64) :
    ((x <<< 3) &&& 8) = if x &&& 1 == 0 then 0 else 8 := by
  have e : (x <<< 3) &&& (8 : BitVec 64) = (x &&& 1) <<< 3 := by bit_ext
  have c : x &&& 1 = 0 ∨ x &&& 1 = 1 := by
    cases hb : x.getLsbD 0
    · left; apply BitVec.eq_of_getLsbD_eq; intro i hi
      simp only [BitVec.getLsbD_and, BitVec.getLsbD_one, BitVec.getLsbD_zero]
      by_cases h0 : i = 0
      · subst h0; rw [hb]; rfl
      · simp [h0]
    · right; apply BitVec.eq_of_getLsbD_eq; intro i hi
      simp only [BitVec.getLsbD_and, BitVec.getLsbD_one]
      by_cases h0 : i = 0
      · subst h0; rw [hb]; rfl
      · simp [h0]
  rw [e]
  rcases c with c | c <;> rw [c] <;> decide

#print axioms indexOrder
#print axioms signIndex

#eval show IO Unit from do
  emit "generated" "refill" (← unwrap consume)
end EmitRefill
