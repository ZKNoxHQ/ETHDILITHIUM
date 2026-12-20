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

def headers (count : Nat) : Except String (List S) := do
  unless count > 0 && count % 2 == 0 do throw "expected two equal nonempty halves"
  let checks ← (List.range (count / 2)).mapM fun i =>
    inlineWord mismatch_model [.call "calldataload" [offset "p" (i*1056)], .lit 32]
  let tr ← inlineWord mismatch_model [.call "calldataload" [offset "p" (count*1056)], .lit 64]
  -- The pinned Yul AST has no dedicated 'break' constructor.
  return [
    .let_ "p" (.ident "key.offset"),
    .let_ "last" (offset "p" (count/2*1056)),
    .let_ "bad" tr,
    .for_ [] (.lit 1) [.assign "p" (.ident "last")] [
      .assign "bad" (.call "or" [.ident "bad",tree checks]),
      .if_ (.call "eq" [.ident "p",.ident "last"]) [.exprStmt (.ident "break")]],
    .assign "ok" (.call "iszero" [.ident "bad"])]

#eval show IO Unit from do
  for (level, count) in [(44,20), (65,36), (87,64)] do
    emit "generated" ("headers" ++ toString level) (← unwrap (headers count))

end EmitHeaders
