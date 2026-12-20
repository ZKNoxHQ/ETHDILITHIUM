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

end EmitFrames
