-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Emit

namespace MLDSA65
open Verity hiding pure bind
open Verity.EVM.Uint256

verity_contract Headers where
  storage

  function mismatch (actual : Uint256, expected : Uint256) : Uint256 := do
    return (bitXor actual expected)

  -- "flag" is canonicalized at the Solidity boundary. Shift last so
  -- only the low four bytes of the selector can reach the ABI result.
  function walletResult (flag : Uint256, selector : Uint256) : Uint256 := do
    return (shl 224 (bitXor 0xffffffff (mul flag (bitXor selector 0xffffffff))))

end MLDSA65

namespace EmitHeaders
open Compiler.Yul Emit MLDSA65.Headers

-- First visit indices [0,n), then [n,2*n). The tr header is independent.
theorem coverage (n i : Nat) (h : i < 2*n) :
    i < n ∨ (n ≤ i ∧ i - n < n ∧ n + (i-n) = i) := by omega

theorem stride (n i : Nat) (h : i < n) :
    n*1056 + i*1056 = (n+i)*1056 ∧ n+i < 2*n := by omega

#print axioms coverage
#print axioms stride

def tree (xs : List E) : E :=
  if h : xs.length ≤ 1 then xs.headD (.lit 0)
  else
    let m := xs.length / 2
    .call "or" [tree (xs.take m), tree (xs.drop m)]
termination_by xs.length
decreasing_by all_goals simp <;> omega

theorem resultWord (selector : BitVec 256) (flag : BitVec 256)
    (h : flag = 0 ∨ flag = 1) :
    (0xffffffff ^^^ (flag * (selector ^^^ 0xffffffff))) <<< 224 =
    (if flag = 0 then 0xffffffff else selector) <<< 224 := by
  rcases h with rfl | rfl <;> bv_decide

#print axioms resultWord

def reply (wallet : Bool) : Except String (List S) := do
  let flag := YulExpr.call "iszero" [.call "iszero" [.ident "accepted"]]
  let out ← if wallet then inlineWord walletResult_model [flag, .ident "selector"] else .ok flag
  return [.exprStmt (.call "mstore" [.lit 0,out]), .exprStmt (.call "return" [.lit 0,.lit 32])]

def headers (count : Nat) (checked : Bool := false) : Except String (List S) := do
  unless count > 0 && count % 2 == 0 do throw "expected two equal nonempty halves"
  let checks ← (List.range (count / 2)).mapM fun i =>
    inlineWord mismatch_model [.call "calldataload" [offset "p" (i*1056)], .lit 32]
  let tr ← inlineWord mismatch_model [.call "calldataload" [offset "p" (count*1056)], .lit 64]
  -- The public entry points share a reverting check. The pure key
  -- decoder still returns a boolean. They use exactly the same loads.
  let finish : List S := if checked then [
      .if_ (.ident "bad") [
        .exprStmt (.call "mstore" [.lit 0,.ident "errBadPubKeyBlob"]),
        .exprStmt (.call "revert" [.lit 28,.lit 4])]]
    else [.assign "ok" (.call "iszero" [.ident "bad"])]
  -- The pinned Yul AST has no dedicated 'break' constructor.
  return [
    .let_ "p" (.ident (if checked then "pk.offset" else "key.offset")),
    .let_ "last" (offset "p" (count/2*1056)),
    .let_ "bad" tr,
    .for_ [] (.lit 1) [.assign "p" (.ident "last")] [
      .assign "bad" (.call "or" [.ident "bad",tree checks]),
      .if_ (.call "eq" [.ident "p",.ident "last"]) [.exprStmt (.ident "break")]]] ++ finish

#eval show IO Unit from do
  for (level, count) in [(44,20), (65,36), (87,64)] do
    emit "generated" ("headers" ++ toString level) (← unwrap (headers count))

    emit "generated" ("requireKey" ++ toString level) (← unwrap (headers count true))
  emit "generated" "walletReply" (← unwrap (reply true))
  emit "generated" "fipsReply" (← unwrap (reply false))

end EmitHeaders
