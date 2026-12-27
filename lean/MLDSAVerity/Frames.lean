-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Emit

/-! Stage all response polynomials in a single copy. A call may overwrite
    its own input, but no output may reach the next unread input. -/
namespace MLDSA65
open Verity hiding pure bind
open Verity.EVM.Uint256

verity_contract Frames where
  storage

  function validOutput (success : Uint256, lengthMatch : Uint256) : Uint256 := do
    return (bitAnd success lengthMatch)

  function returnedBytes (success : Uint256, actual : Uint256) : Uint256 := do
    return (mul success actual)

end MLDSA65

namespace EmitFrames
open Compiler.Yul Emit MLDSA65.Frames

-- Embed the last frame at the start of its own output. All other frames
-- start at or beyond the ends of the preceding, already produced outputs.
def start (rows step : Nat) := (rows - 1) * (3080 - step)

theorem noClobber (rows step pad j : Nat) (hj : j < rows) (hs : step + pad ≤ 3080) :
    j * 3080 ≤ start rows step + j * step ∧
    start rows step + j * step + step + pad ≤ rows * 3080 := by
  have n : rows - 1 + 1 = rows := by omega
  have b := Nat.mul_le_mul_right (3080 - step) (show j ≤ rows - 1 by omega)
  have c := Nat.mul_le_mul_right step (show j ≤ rows - 1 by omega)
  have eq (m : Nat) : m * (3080 - step) + m * step = m * 3080 := by
    rw [← Nat.mul_add, Nat.sub_add_cancel (by omega)]
  have d := eq (rows - 1)
  have e := eq j
  unfold start
  omega

theorem finalFrame (rows step pad : Nat) (hr : 0 < rows) :
    (rows - 1) * step + (pad + step) = pad + rows * step := by
  have e := Nat.succ_mul (rows - 1) step
  rw [show (rows - 1).succ = rows by omega] at e
  omega

#print axioms noClobber
#print axioms finalFrame

def frames (rows step pad : Nat) : Except String (List S) := do
  unless rows > 0 && step + pad ≤ 3080 do throw "invalid response layout"
  let base := start rows step
  let mut body := [YulStmt.exprStmt (.call "calldatacopy" [offset "first" base,
    .ident "src", .lit (rows * step + pad)])]
  let valid ← inlineWord validOutput_model [.ident "success", .call "eq" [.call "returndatasize" [],.lit 3080]]
  for j in List.range rows do
    body := body ++ [.block [
      .let_ "p" (offset "first" (j*3080)),
      .let_ "success" (.call "staticcall" [.call "gas" [], .ident "kernel",
        offset "first" (base + j*step), .lit (step + pad), .ident "p", .lit 3080]),
      .if_ (.call "iszero" [valid]) [
        .exprStmt (.call "verifyMarker" [.ident "success",.ident "p"]), .leave]]]
  return [.funcDef "decode" ["first","src","kernel"] ["valid"] (body ++ [.assign "valid" (.lit 1)])]

#eval show IO Unit from do
  for (level, rows, step, pad) in [(44,4,576,6), (65,5,640,4), (87,7,640,4)] do
    emit "generated" ("frames" ++ toString level) (← unwrap (frames rows step pad))

-- The live response outputs are [0, rows * 3080). The whole encoded
-- challenge and response is staged above them in the challenge slot and
-- the yet unused key row. The hint masks end exactly at offset zero.
theorem stageBounds (rows step c cap j : Nat) (hj : j < rows)
    (hcap : rows * 3080 + 32 + c + rows * step ≤ cap) :
    (j+1)*3080 ≤ rows * 3080 ∧
    rows * 3080 + 32 + c + j*step + step ≤ cap := by
  have b := Nat.mul_le_mul_right step (show j+1 ≤ rows by omega)
  rw [Nat.succ_mul] at b
  omega

#print axioms stageBounds

-- Only the exceptional branch needs the first return word. STATICCALL
-- already provided the success flag. Read scratch only after checking
-- the length. A reverting kernel can never signal a normal rejection.
def marker : Except String S := do
  return .funcDef "verifyMarker" ["status"] [] [
    .if_ (.call "eq" [.ident "status",.lit 32]) [
      .exprStmt (.call "returndatacopy" [.lit 0,.lit 0,.lit 32]),
      .if_ (.call "eq" [.call "mload" [.lit 0],.lit 1]) [.leave]],
    .exprStmt (.call "mstore" [.lit 0,.hex 0x914d75c0]),
    .exprStmt (.call "revert" [.lit 28,.lit 4])]

-- EVM STATICCALL returns exactly zero or one. All full frame sizes
-- are positive. A revert with a perfectly sized payload must fail.
theorem lengthErrorZero (success actual expected : BitVec 256)
    (hs : success = 0 ∨ success = 1) (he : expected ≠ 0) :
    (success * actual ^^^ expected) = 0 ↔ success = 1 ∧ actual = expected := by
  rcases hs with rfl | rfl <;> simp
  exact he

#print axioms lengthErrorZero

theorem markerSize (success actual : BitVec 256) (hs : success = 0 ∨ success = 1) :
    success * actual = 32 ↔ success = 1 ∧ actual = 32 := by
  rcases hs with rfl | rfl <;> simp

#print axioms markerSize

def checkedFrame (dst input : E) (size out : Nat) : Except String S := do
  let status ← inlineWord returnedBytes_model [.ident "success",.call "returndatasize" []]
  return .block [
    .let_ "p" dst,
    .let_ "success" (.call "staticcall" [.call "gas" [], .ident "kernel",
      input, .lit size, .ident "p", .lit out]),
    .let_ "status" status,
    .if_ (.call "xor" [.ident "status",.lit out]) [
      .exprStmt (.call "verifyMarker" [.ident "status"]), .leave]]

-- At the public verification entry, 128 bytes of Solidity memory,
-- a 32-byte length and 98 transcript bytes place the preimage at 258.
-- Use constants only when the actual pointers match this layout.
def arena87 : Nat := 128 + 32 + 98
def first87 : Nat := arena87 + 1088

theorem standardArena87 (p : Nat) (h : p = arena87) :
    p = 258 ∧ p + 1088 = 1346 ∧ p + 832 = 1090 ∧ first87 = 1346 := by
  subst p
  decide

#print axioms standardArena87

def stagedResponses (rows step pad c cap : Nat) (atFirst : Option Nat) : Except String (List S) := do
  let base := rows * 3080
  let len := c + rows * step
  let address := fun (i : Nat) =>
    match atFirst with
    | none => offset "first" i
    | some start => YulExpr.lit (start + i)
  let mut body := [YulStmt.exprStmt (.call "calldatacopy" [address (base + 32),.ident "src",.lit len])]
  for j in List.range rows do
    body := body ++ [← checkedFrame (address (j*3080))
      (address (base + 32 + c - pad + j*step)) (step+pad) 3080]
  return body ++ [
    .exprStmt (.call "mstore" [.lit 64, address cap]),
    .exprStmt (.call "mstore" [address base, .lit c]),
    .assign "ptr" (address base)]

def signature (rows step pad k c hint cap : Nat) : Except String (List S) := do
  let base := rows * 3080
  let len := c + rows * step
  unless rows > 0 && pad ≤ c && 32 ≤ hint && base + 32 + len ≤ cap &&
      base + 4096 ≤ cap && base + 3080 + (rows+1)*1056 ≤ cap do
    throw "invalid challenge staging area"
  -- The caller already needs the mask address for the matrix rows.
  -- Reuse it instead of recomputing first - 32*k in the decoder.
  let masks := YulExpr.ident "maskPtr"
  let body := [
    YulStmt.exprStmt (.call "calldatacopy" [masks,offset "src" (len-32),.lit hint]),
    ← checkedFrame masks (.ident "p") hint (k*32)]
  let general ← stagedResponses rows step pad c cap none
  let responses ← if rows == 7 && k == 8 then do
    let fixed ← stagedResponses rows step pad c cap (some first87)
    pure [YulStmt.switch (.ident "first") [(first87, fixed)] (some general)]
  else pure general
  return [← marker, .funcDef "decode" ["first","maskPtr","src","kernel"] ["ptr"] (body ++ responses)]

#eval show IO Unit from do
  for (level, rows, step, pad, k, c, hint, cap) in
      [(44,4,576,6,4,32,116,20704), (65,5,640,4,6,48,93,24832), (87,7,640,4,8,64,115,33088)] do
    emit "generated" ("signature" ++ toString level) (← unwrap (signature rows step pad k c hint cap))

end EmitFrames
