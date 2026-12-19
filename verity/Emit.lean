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

-- In the final store the hint bitset no longer needs a copy. Consume it
-- first, leaving flags, keep and pack under the result in evaluation order.
-- The four operands will have no later uses. The only reordered operation
-- is a commutative XOR on pure words.
def finalWord (names : List String) (word : E) : Except String String := do
  let "bits" :: "flags" :: "keep" :: "pack" :: _ := names
    | throw "unexpected final register layout"
  let .call "mul" [.call "and" [.call "add" [.call "xor"
      [cells, .call "and" [.ident "bits", .ident "flags"]], .ident "flags"],
      .ident "keep"], .ident "pack"] := word
    | throw "unexpected final packing expression"
  -- DUP2 AND, evaluate cells with the selected hints above the constants,
  -- XOR ADD AND MUL. The removed bitset is inaccessible to cells.
  return "8116" ++ (← stackExpr names.tail 1 cells) ++ "18011602"

def stackCode (code : List S) : Except String String := do
  let mut names : List String := []
  let mut out := ""
  for (stmt,i) in code.dropLast.zipIdx do
    match stmt with
    | .let_ name v =>
      if names.contains name then throw "duplicate register"
      out := out ++ (← stackExpr names 0 v)
      names := name :: names
    | .assign name (.call "xor" [.ident lhs, rhs]) =>
      unless name == lhs && names.head? == some name do throw "expected accumulator at TOS"
      out := out ++ (← stackExpr names 0 rhs) ++ "18"
    | .exprStmt (.call "mstore" [.lit dst,v]) =>
      let value ← if i + 2 == code.length then finalWord names v else stackExpr names 0 v
      out := out ++ value ++ (← push dst) ++ "52"
    | _ => throw "invalid matrix statement"
  unless code.getLast? == some (.exprStmt (.call "return" [.lit 0, .lit 128])) do
    throw "invalid matrix output"
  return out ++ "60805ff3"

/-! Each common length has a fixed tree of ORs. For other lengths,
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
  let slowEnd := YulExpr.call "add" [.ident "j", .ident "n"]
  let slowPath := [YulStmt.letMany ["okSlow","maskSlow"] (.call "slow" [.ident "j",slowEnd,.ident "curr"]),
                   .assign "curr" (.ident "okSlow"), .assign "m" (.ident "maskSlow")]
  -- Split by parity so both tables try their common widths first.
  let even := YulStmt.switch (.ident "n") (← [6,4,8,10,2,12].mapM rowCase) (some slowPath)
  let odd := YulStmt.switch (.ident "n") (← [5,7,9,3,11,1,13].mapM rowCase) (some slowPath)
  return [.switch (.call "and" [.ident "n",.lit 1]) [(0,[even])] (some [odd])]

def emit (dir name : String) (code : List S) : IO Unit := do
  IO.FS.writeFile (dir ++ "/" ++ name ++ ".yul") (String.intercalate "\n" (ppStmts 0 code) ++ "\n")

def unwrap {α} : Except String α → IO α
  | .ok x => pure x
  | .error msg => throw (IO.userError msg)

open MLDSA65.Sample65
/-! Stream sampling of 49 challenge coefficients into the sixth forward
    input. Byte removal always uses the rightmost rejected draw, which
    would still fail at every earlier threshold. -/
def sample : Except String (List S) := do
  let src := YulExpr.ident "samples"
  let p := YulExpr.ident "p"
  let cb := YulExpr.ident "cb"
  let c := YulExpr.ident "cNtt"
  let carry := YulExpr.ident "carry"
  let pos := YulExpr.ident "pos"
  let ptr ← inlineWord scratch_model [c]
  let bad ← inlineWord rejected_model [src,carry]
  let sel ← inlineWord suffix_model [.ident "rejected"]
  let moved ← inlineWord dropDraw_model [src,.ident "mask",.call "mload" [pos]]
  let signs ← inlineWord scatterSigns_model [.ident "signWord"]
  let step ← inlineWord advance_model [carry]
  let rev ← inlineWord reverseLanes_model [src]
  let lane ← inlineWord atLane_model [cb,.ident "j"]
  let finalLane ← inlineWord atLane_model [cb,.call "xor" [.ident "j",.lit 3]]
  let finalSign ← inlineWord lastSign_model [.ident "signsLast"]
  let mut draws : List S := []
  for i in List.range 24 do
    let d := 8 * ((207+i) ^^^ 3) - 1632
    draws := draws ++ [.block [
      .let_ "j" (.call "byte" [.lit i,src]), .let_ "pj" lane,
      .exprStmt (.call "mcopy" [.call "add" [.ident "dst",.lit d],.ident "pj",.lit 8]),
      .exprStmt (.call "mcopy" [.ident "pj",.call "byte" [.lit i,.ident "signs"],.lit 8])]]
  let batch : List S := [
    .let_ "signWord" (.call "mload" [.ident "signPtr"]),
    .assign "signPtr" (offset "signPtr" 3),
    .let_ "samples" (.call "mload" [pos]),
    .for_ [] (.lit 1) [] [
      .let_ "rejected" bad, .if_ (.call "iszero" [.ident "rejected"]) [.exprStmt (.ident "break")],
      .let_ "mask" sel, .assign "pos" (offset "pos" 1), .assign "samples" moved],
    .let_ "signs" signs, .assign "carry" step, .assign "samples" rev]
  return [
    .assign "cNtt" (.call "add" [.ident "z",.hex 0x58a0]),
    .exprStmt (.call "mstore" [c,.lit 64]),
    .comment "i = 207..255 is overwritten in order. With j = i the old coefficient is immediately replaced.",
    .exprStmt (.call "calldatacopy" [offset "cNtt" 32,.call "calldatasize" [],.lit 1664]),
    .let_ "p" ptr,
    .assign "ok" (.call "staticcall" [.call "gas" [],.ident "helper",offset "challenge" 32,.lit 48,p,.lit 136]),
    .assign "ok" (.call "and" [.ident "ok",.call "eq" [.call "returndatasize" [],.lit 136]]),
    .if_ (.ident "ok") [
      .let_ "cb" (offset "cNtt" 32),
      .exprStmt (.call "mstore" [.lit 0,.hex (2^192 + 8380416 * 2^128)]),
      .comment "Zero guard terminates both batches even if the 128 available stream bytes are rejected.",
      .exprStmt (.call "calldatacopy" [offset "p" 136,.call "calldatasize" [],.lit 64]),
      .let_ "pos" (offset "p" 8),
      .let_ "carry" (.hex 0x302f2e2d2c2b2a292827262524232221201f1e1d1c1b1a190000000000000000),
      .let_ "signPtr" p, .let_ "dst" (offset "cb" 1632),
      .for_ [] (.call "lt" [.ident "dst",offset "cb" 2016]) [.assign "dst" (offset "dst" 192)]
        (batch ++ draws ++ [.assign "pos" (offset "pos" 24)]),
      .assign "refill" (.call "gt" [pos,offset "p" 135]),
      .let_ "signsLast" (.call "mload" [p]), .block [
        .let_ "j" (.call "byte" [.lit 0,.call "mload" [pos]]), .let_ "pj" finalLane,
        .exprStmt (.call "mcopy" [offset "cb" 2016,.ident "pj",.lit 8]),
        .exprStmt (.call "mcopy" [.ident "pj",finalSign,.lit 8])]]]


/-! Each two-byte immediate is fully contained in a store. Offsets 32
    and 62 overlap in two invariant bytes. The last three stores insert
    inverse roots from the 18-byte records following the template. -/
def imageConstructor : Except String (List S) := do
  let keys := [2,15,27,39,51,63,78,91,103,115,127,139]
  let splits := [8,21,33,45,57,69,84,97,109,121,133,145]
  let outputs := [165,196,222,251]
  let roots := [171,187,200,216,226,242]
  let stores := [0,32,62,94,126,158,190,222]
  let mut body : List S := []
  for off in stores do
    let inside := fun p => decide (off ≤ p ∧ p < off+32)
    let weight := fun (ps : List Nat) => (ps.filter inside).foldl
      (fun w p => w + 2^(8*(off+30-p))) 0
    let stride := 16 * weight keys + 64 * weight splits + 32 * weight outputs
    let alternate := 32 * weight keys
    let base := YulExpr.call "mload" [offset "templatePtr" off]
    let mut word ← inlineWord MLDSA65.Image65.relocate_model
      [base, .ident "i", .hex stride, .hex alternate]
    for (p,j) in roots.zipIdx do
      if inside p then
        unless p+3 ≤ off+32 do throw "root straddles a store"
        let dist := p - off
        -- Load the root already aligned in its three-byte destination.
        let ptr := if 3*j < dist then YulExpr.call "sub" [.ident "recordPtr", .lit (dist-3*j)]
                   else offset "recordPtr" (3*j-dist)
        word ← inlineWord MLDSA65.Image65.insertRoot_model
          [word,.call "mload" [ptr],.hex (0xffffff <<< (8*(29-dist)))]
    body := body ++ [.exprStmt (.call "mstore" [offset "dst" off,word])]
  return [
    .let_ "dst" (offset "image" 32),
    .let_ "src" (offset "seed" 32),
    .exprStmt (.call "mcopy" [.ident "dst",.ident "src",.lit 109]),
    .assign "dst" (offset "dst" 109),
    .let_ "templatePtr" (offset "src" 109),
    .let_ "recordPtr" (offset "src" 363),
    .for_ [.let_ "i" (.lit 0)] (.call "lt" [.ident "i",.lit 56])
      [.assign "i" (offset "i" 1),.assign "dst" (offset "dst" 254),
       .assign "recordPtr" (offset "recordPtr" 18)] body,
    .exprStmt (.call "mcopy" [.ident "dst",.ident "recordPtr",
      .call "sub" [.call "mload" [.ident "image"],.lit 14333]])]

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
  let widths ← unwrap (inlineWord MLDSA65.Response65.widths_model [.ident "counts"])
  let diff ← unwrap (inlineWord MLDSA65.Response65.countsInvalid_model [.ident "counts", .ident "d"])
  emit dir "counts" [.let_ "d" widths, .let_ "badCounts" diff]
  emit dir "sample" (← unwrap sample)
  emit dir "image" (← unwrap imageConstructor)
