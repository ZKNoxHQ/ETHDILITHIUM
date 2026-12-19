-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Response65

/-! Inline Verity word functions into the existing Solidity host. This linker
    accepts only pure straight-line expressions. The host owns the ABI. -/

namespace Emit
open Compiler.CompilationModel Compiler.Yul MLDSA65.Response65
abbrev E := YulExpr
abbrev S := YulStmt
abbrev Env := List (String × E)

partial def subst (env : Env) : E → Except String E
  | .ident s => match env.lookup s with | some v => .ok v | none => .error ("unbound word: " ++ s)
  | .call op args => do
    unless ["add","sub","mul","mulmod","div","or","and","not","xor","shr","shl",
            "byte","gt","lt","eq","iszero","mod"].contains op do
      throw ("unexpected call: " ++ op)
    return .call op (← args.mapM (subst env))
  | .lit n => return if n < 1000 then .lit n else .hex n
  | .hex n => return .hex n
  | .str _ => throw "string in word function"

def inlineWord (fn : FunctionSpec) (args : List E) : Except String E := do
  let params := fn.params.map (·.name)
  unless args.length == params.length do throw ("wrong argument count: " ++ fn.name)
  let code ← compileStmtList [] (isInternal := true) (internalRetNames := ["outWord"])
    (inScopeNames := params) (stmts := fn.body)
  let mut env := params.zip args
  for s in code do
    match s with
    | .let_ name value => env := (name, ← subst env value) :: env
    | .assign "outWord" value => return ← subst env value
    | _ => throw ("unexpected control flow: " ++ fn.name)
  throw ("missing return: " ++ fn.name)

def offset (base : String) (delta : Nat) : E :=
  if delta == 0 then .ident base else .call "add" [.ident base, .lit delta]

def loadAt (d : Nat) : E := .call "calldataload" [offset "src" d]

def window (i : Nat) (tail : Bool) : Except String S := do
  let d := 30*i
  let l := if d == 0 then YulExpr.call "calldataload" [.call "sub" [.ident "src", .lit 2]] else loadAt (d-2)
  let w ← if tail then inlineWord swapPairs_model [loadAt 0, loadAt 2]
           else inlineWord gather_model [l, loadAt d, loadAt (d+2)]
  let grouped ← if tail then inlineWord tail4_model [.ident "w", .ident "modulus"]
                 else inlineWord scatter_model [.ident "w"]
  let bias := if tail then 0x20000100000fff3b20000100000fff3b20000100000fff3b20000100000fff3b
              else 0x1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b
  let flags ← inlineWord normFlags_model [.ident "fieldsZ", .hex bias, .ident "bad"]
  let mut body := [YulStmt.let_ "w" w, .let_ "fieldsZ" grouped, .assign "bad" flags]
  for (shift,j) in ((if tail then [0] else [40,20,0] : List Nat).zipIdx) do
    let x := if shift == 0 then YulExpr.ident "fieldsZ" else YulExpr.call "shr" [.lit shift, .ident "fieldsZ"]
    let out ← inlineWord unpack4_model [x]
    body := body ++ [.exprStmt (.call "mstore" [offset "dst" (96*i+32*j), out])]
  return .block body

/-! Verity already lowered the arithmetic to its Yul AST. The 24 KiB
    matrix runtime has no room for an ABI dispatcher or another contract.
    This small backend admits only the straight-line subset used here.
    Every expression leaves one word. Depth counts temporary stack words
    above the named constants and the permutation accumulator. -/

def lanes : Nat := (2^256-1) / (2^64-1)
def flags : Nat := 8 * ((2^256-1) / (2^16-1))
def bias : Nat := (2^64-2^33)*lanes
def regs : List (String × Nat) :=
  [("b8",bias >>> 8), ("b24",bias >>> 24), ("hi",31*lanes <<< 51), ("lo",31*lanes <<< 35),
   ("pack",2^196 + 2^136 + 2^60 + 1), ("keep",30*flags), ("flags",flags)]

partial def useRegisters : E → E
  | .call op args => .call op (args.map useRegisters)
  | .hex k => match regs.find? (fun p => p.2 == k) with
    | some (n,_) => .ident n
    | none => .hex k
  | e => e

def matrixTail : Except String (List S) := do
  let mut code := regs.map fun (name,n) => YulStmt.let_ name (.hex n)
  code := code ++ [.let_ "bits" (.call "calldataload" [.lit 24576])]
  -- A bit is addressed by [group(4), word(2), lane(2)]. Swap pairs of
  -- address bits to obtain [lane, ~word, ~groupLow, groupHigh].
  for (a,b,inv) in [(128,2,false),(64,1,false),(32,8,true),(16,4,true)] do
    let dist := if inv then a+b else a-b
    let mask := (List.range 256).foldl (fun acc i =>
      if i &&& a == 0 && ((i &&& b != 0) != inv) then acc + 2^i else acc) 0
    unless mask &&& (mask <<< dist) == 0 && mask <<< dist < 2^256 do
      throw "overlapping transpose"
    let x ← inlineWord MLDSA65.Phase65.exchange_model
      [.ident "bits", .lit dist, .hex mask, .hex (2^dist+1)]
    code := code ++ [.assign "bits" x]
  for i in List.range 16 do
    let first := 24 + 128*i
    let loads := [0,1,2,3].map fun j =>
      YulExpr.call "mload" [.lit (first + 32*j - (1+2*(j%2)))]
    let pos := 4*(3-i%4) + i/4
    let bits := YulExpr.ident "bits"
    let aligned := if pos == 3 then bits else if pos > 3 then
        YulExpr.call "shr" [.lit (pos-3),bits] else YulExpr.call "shl" [.lit (3-pos),bits]
    let loPair ← inlineWord MLDSA65.Phase65.phasePair_model (loads.take 2)
    let hiPair ← inlineWord MLDSA65.Phase65.phasePair_model (loads.drop 2)
    let word ← inlineWord MLDSA65.Phase65.encode16_model [loPair,hiPair,aligned]
    let word := useRegisters word
    code := code ++ [.exprStmt (.call "mstore" [.lit (8*i), word])]
  return code ++ [.exprStmt (.call "return" [.lit 0,.lit 128])]

def byteHex (n : Nat) : String := (Compiler.Hex.natToHex n 2 |>.drop 2).toString

def push (n : Nat) : Except String String := do
  if n == 0 then return "5f"
  let size := n.log2 / 8 + 1
  if size > 32 then throw "oversized PUSH"
  return byteHex (0x5f+size) ++ (Compiler.Hex.natToHex n (2*size) |>.drop 2).toString

partial def stackExpr (names : List String) (depth : Nat) : E → Except String String
  | .lit n | .hex n => push n
  | .ident s => do
    let idx := names.idxOf s
    if idx >= names.length || idx + depth >= 16 then throw ("unreachable register: " ++ s)
    return byteHex (0x80 + idx + depth)
  | .call "mload" [a] => do return (← stackExpr names depth a) ++ "51"
  | .call "calldataload" [a] => do return (← stackExpr names depth a) ++ "35"
  | .call op [a,b] => do
    let some opcode := [("add","01"),("mul","02"),("and","16"),("xor","18"),("shl","1b"),("shr","1c")].lookup op
      | throw ("unsupported word op: " ++ op)
    let (x,y) := if op == "shr" || op == "shl" then (b,a) else (a,b)
    return (← stackExpr names depth x) ++ (← stackExpr names (depth+1) y) ++ opcode
  | _ => throw "invalid matrix expression"

def stackCode (code : List S) : Except String String := do
  let mut names : List String := []
  let mut out := ""
  for stmt in code.dropLast do
    match stmt with
    | .let_ name v =>
      if names.contains name then throw "duplicate register"
      out := out ++ (← stackExpr names 0 v)
      names := name :: names
    | .assign name (.call "xor" [.ident lhs, rhs]) =>
      unless name == lhs && names.head? == some name do throw "expected accumulator at TOS"
      out := out ++ (← stackExpr names 0 rhs) ++ "18"
    | .exprStmt (.call "mstore" [.lit dst,v]) =>
      out := out ++ (← stackExpr names 0 v) ++ (← push dst) ++ "52"
    | _ => throw "invalid matrix statement"
  unless code.getLast? == some (.exprStmt (.call "return" [.lit 0, .lit 128])) do
    throw "invalid matrix output"
  return out ++ "60805ff3"

/-! Each common length has a fixed tree of ORs. For long or empty rows,
    the generic four-at-a-time host routine remains the fallback. -/
partial def reduceTree (op : String) (xs : List E) : Except String E := do
  match xs with
  | [] => throw "empty tree"
  | [x] => return x
  | _ =>
    let k := xs.length / 2
    let l ← reduceTree op (xs.take k)
    let r ← reduceTree op (xs.drop k)
    if op == "or" then inlineWord combine_model [l,r] else return .call "and" [l,r]

def rowCase (n : Nat) : Except String (Nat × List S) := do
  let mut code := [YulStmt.let_ "w" (.call "calldataload" [.ident "j"])]
  let xs := (List.range n).map fun i => YulExpr.ident s!"x{i}"
  for i in List.range n do
    code := code ++ [.let_ s!"x{i}" (← inlineWord oneHot_model [.ident "w",.lit i])]
  let mut order := [YulExpr.ident "curr"]
  if n >= 5 then
    let ones := (256^n - 1) / 255
    let x := YulExpr.ident "x"
    code := code ++ [.let_ "x" (.call "shr" [.lit (256-8*n),.ident "w"]),
                     .let_ "y" (.call "shr" [.lit 8,x])]
    order := order ++ [← inlineWord ordered_model [x,.ident "y",.hex ones,.hex (ones-1)]]
  else
    for (prev,next) in xs.zip xs.tail do
      order := order ++ [← inlineWord increasing_model [next,prev]]
  return (n, code ++ [.assign "curr" (← reduceTree "and" order), .assign "m" (← reduceTree "or" xs)])

def dispatchRows : Except String (List S) := do
  let slowPath := [YulStmt.letMany ["okSlow","maskSlow"] (.call "slow" [.ident "j",.ident "end",.ident "curr"]),
                   .assign "curr" (.ident "okSlow"), .assign "m" (.ident "maskSlow")]
  let small := YulStmt.switch (.ident "n") (← [6,5,4,3,2,1].mapM rowCase) (some slowPath)
  let large := YulStmt.switch (.ident "n") (← [7,8,9,10,11,12,13].mapM rowCase) (some slowPath)
  return [.let_ "m" (.lit 0), .let_ "n" (.call "sub" [.ident "end",.ident "j"]),
          .switch (.call "lt" [.ident "n",.lit 7]) [(1,[small])] (some [large])]

def emit (dir name : String) (code : List S) : IO Unit := do
  IO.FS.writeFile (dir ++ "/" ++ name ++ ".yul") (String.intercalate "\n" (ppStmts 0 code) ++ "\n")

def unwrap {α} : Except String α → IO α
  | .ok x => pure x
  | .error msg => throw (IO.userError msg)
end Emit

open Emit
def main (args : List String) : IO Unit := do
  let [dir] := args | throw (IO.userError "expected output directory")
  IO.FS.createDirAll dir
  emit dir "windows" (← unwrap ((List.range 7).mapM (fun i => window i false)))
  emit dir "tail" [← unwrap (window 0 true)]
  let phase ← unwrap matrixTail
  emit dir "phase" phase
  IO.FS.writeFile (dir ++ "/phase.hex") ((← unwrap (stackCode phase)) ++ "\n")
  emit dir "rows" (← unwrap dispatchRows)
  let diff ← unwrap (inlineWord MLDSA65.Response65.countsInvalid_model [.ident "counts"])
  emit dir "counts" [.let_ "badCounts" diff]
