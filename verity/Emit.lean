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
def regs : List (String × Nat) :=
  [("m0",31*lanes <<< 51), ("m1",31*lanes <<< 35), ("m2",31*lanes <<< 19), ("m3",31*lanes <<< 3),
   ("pack",2^196 + 2^136 + 2^60 + 1), ("keep",30*flags), ("flags",flags)]

partial def useRegisters : E → E
  | .call op args => .call op (args.map useRegisters)
  | .hex k => match regs.find? (fun p => p.2 == k) with
    | some (n,_) => .ident n
    | none => .hex k
  | e => e

def matrixTail : Except String (List S) := do
  let mut code := regs.map fun (name,n) => YulStmt.let_ name (.hex n)
  code := code ++ [.let_ "bits" (.call "calldataload" [.lit 18480])]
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
      YulExpr.call "mload" [.lit (first + 32*j - (1+2*j))]
    let pos := 4*(3-i%4) + i/4
    let bits := YulExpr.ident "bits"
    let aligned := if pos == 3 then bits else if pos > 3 then
        YulExpr.call "shr" [.lit (pos-3),bits] else YulExpr.call "shl" [.lit (3-pos),bits]
    let loPair ← inlineWord MLDSA65.Phase65.phasePair_model (loads.take 2 ++ [.ident "m0",.ident "m1"])
    let hiPair ← inlineWord MLDSA65.Phase65.phasePair_model (loads.drop 2 ++ [.ident "m2",.ident "m3"])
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

def rowCase (n : Nat) : Except String S := do
  let mut code := [YulStmt.let_ "w" (.call "calldataload" [.ident "j"])]
  let xs := (List.range n).map fun i => YulExpr.ident s!"x{i}"
  for i in List.range n do
    code := code ++ [.let_ s!"x{i}" (← inlineWord oneHot_model [.ident "w",.lit (32-n+i)])]
  let mut order := [YulExpr.ident "curr"]
  if n >= 5 then
    let ones := (256^n - 1) / 255
    let x := YulExpr.ident "w"
    code := code ++ [.let_ "y" (.call "shr" [.lit 8,x])]
    order := order ++ [← inlineWord ordered_model [x,.ident "y",.hex ones,.hex (ones-1)]]
  else
    for (prev,next) in xs.zip xs.tail do
      order := order ++ [← inlineWord increasing_model [next,prev]]
  return .if_ (.call "eq" [.ident "n", .lit n]) (code ++ [
    .assign "curr" (← reduceTree "and" order), .assign "m" (← reduceTree "or" xs),
    .assign "valid" (.ident "curr"), .leave])

def dispatchRows : Except String (List S) := do
  let slowPath := [YulStmt.letMany ["okSlow","maskSlow"] (.call "fallbackRow" [.ident "j",.ident "n",.ident "curr"]),
                   .assign "curr" (.ident "okSlow"), .assign "m" (.ident "maskSlow")]
  -- Split by parity and leave on a match to avoid switch cleanup.
  let odd ← [5,7,9,3,11,1].mapM rowCase
  let even ← [6,4,8,10,2].mapM rowCase
  return [.if_ (.call "and" [.ident "n",.lit 1]) (odd ++ slowPath ++ [
    .assign "valid" (.ident "curr"), .leave])] ++ even ++ slowPath

def emit (dir name : String) (code : List S) : IO Unit := do
  IO.FS.writeFile (dir ++ "/" ++ name ++ ".yul") (String.intercalate "\n" (ppStmts 0 code) ++ "\n")

def unwrap {α} : Except String α → IO α
  | .ok x => pure x
  | .error msg => throw (IO.userError msg)

open MLDSA65.Sample65
/-! Stream sampling of 49 challenge coefficients into the sixth forward
    input. Byte removal always uses the rightmost rejected draw, which
    would still fail at every earlier threshold. -/
def sample (packed : Bool) : Except String (List S) := do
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
  let rev ← inlineWord reverseLanes_model [src]
  let lane ← inlineWord atLane_model [cb,.ident "j"]
  let finalLane ← inlineWord atLane_model [cb,.call "xor" [.ident "j",.lit 3]]
  let finalSign ← inlineWord lastSign_model [.ident "signsLast"]
  -- Unrolling both batches keeps the carry masks, byte indices and
  -- destination offsets constant. Read the sign word once, before
  -- filtering draws. No sign bits beyond the first 49 are consumed.
  let mut batches : List S := []
  for k in List.range 2 do
    let bits := (List.range 24).foldl
      (fun x j => x + ((48-24*k-j) <<< (248-8*j))) 0
    let signs ← inlineWord scatterSigns_model
      [.ident "signWord",.lit (3*k),.lit (3*k+1),.lit (3*k+2)]
    let mut draws : List S := []
    for i in List.range 24 do
      let d := 8 * ((207+24*k+i) ^^^ 3)
      draws := draws ++ [.block [
        .let_ "j" (.call "byte" [.lit i,src]), .let_ "pj" lane,
        .exprStmt (.call "mcopy" [offset "cb" d,.ident "pj",.lit 8]),
        .exprStmt (.call "mcopy" [.ident "pj",.call "byte" [.lit i,.ident "signs"],.lit 8])]]
    if packed then
      -- The helper reserves bytes 0..15 for signs. Add two to each
      -- physical index of draws 0..44, where j ≤ i ≤ 251 and j XOR 3
      -- is at most 251. No byte carries into a neighbour. For the last
      -- four draws the helper adds 16 after scaling, in a full word.
      let inc := (List.range (if k == 0 then 24 else 21)).foldl
        (fun x j => x + (2 <<< (248-8*j))) 0
      draws := [.exprStmt (.call "mstore" [offset "cb" (64*k), .call "add" [src,.hex inc]]),
                .exprStmt (.call "mstore" [offset "cb" (64*k+32),.ident "signs"])]
    let batch : List S := [
      .let_ "carry" (.hex bits),
      .let_ "samples" (.call "mload" [pos]),
      .for_ [.let_ "rejected" bad] (.ident "rejected") [] [
        -- Rejection affects only the first 24 bytes. The last eight
        -- bytes are unchanged, including any needed in the next batch.
        .exprStmt (.call "mstore" [pos,src]),
        .let_ "mask" sel, .assign "pos" (offset "pos" 1), .assign "samples" moved,
        .assign "rejected" bad],
      .let_ "signs" signs, .assign "samples" rev]
    batches := batches ++ [.block (batch ++ draws ++ [.assign "pos" (offset "pos" 24)])]
  if packed then
    return [
      .assign "cNtt" (.call "add" [.ident "slot",.lit 2016]),
      .let_ "p" ptr,
      .assign "ok" (.call "staticcall" [.call "gas" [],.ident "helper",offset "challenge" 32,.lit 48,p,.lit 136]),
      .assign "ok" (.call "and" [.ident "ok",.call "eq" [.call "returndatasize" [],.lit 136]]),
      .if_ (.ident "ok") ([
        .let_ "cb" (offset "cNtt" 32),
        .comment "Keep a zero guard at the end of the first SHAKE rate block.",
        .exprStmt (.call "calldatacopy" [offset "p" 136,.call "calldatasize" [],.lit 64]),
        .let_ "pos" (offset "p" 8),
        .let_ "signWord" (.call "mload" [p])] ++ batches ++ [
        .assign "refill" (.call "gt" [pos,offset "p" 135]),
        .let_ "signsLast" (.ident "signWord"),
        .exprStmt (.call "mstore8" [offset "cb" 88,.call "xor" [.call "byte" [.lit 0,.call "mload" [pos]],.lit 3]]),
        .exprStmt (.call "mstore8" [offset "cb" 120,finalSign])]),
      .exprStmt (.call "mstore" [c,.lit 64])]
  return [
    .assign "cNtt" (.call "add" [.ident "slot",.lit 2016]),
    .comment "Cache the coefficient base across STATICCALL so each indexed draw needs only one addition.",
    .exprStmt (.call "mstore" [.lit 0,offset "cNtt" 32]),
    .let_ "p" ptr,
    .assign "ok" (.call "staticcall" [.call "gas" [],.ident "helper",offset "challenge" 32,.lit 48,p,.lit 136]),
    .assign "ok" (.call "and" [.ident "ok",.call "eq" [.call "returndatasize" [],.lit 136]]),
    .if_ (.ident "ok") ([
      .let_ "cb" (.call "mload" [.lit 0]),
      .comment "Clear the 64-byte guard and 52 coefficient words together. Draws overwrite i = 207..255 in order.",
      .exprStmt (.call "calldatacopy" [offset "p" 136,.call "calldatasize" [],.lit 1728]),
      .exprStmt (.call "mstore" [.lit 0,.hex (2^192 + 8380416 * 2^128)]),
      .let_ "pos" (offset "p" 8),
      .let_ "signWord" (.call "mload" [p])] ++ batches ++ [
      .assign "refill" (.call "gt" [pos,offset "p" 135]),
      .let_ "signsLast" (.ident "signWord"), .block [
        .let_ "j" (.call "byte" [.lit 0,.call "mload" [pos]]), .let_ "pj" finalLane,
        .exprStmt (.call "mcopy" [offset "cb" 2016,.ident "pj",.lit 8]),
        .exprStmt (.call "mcopy" [.ident "pj",finalSign,.lit 8])]]),
    .exprStmt (.call "mstore" [c,.lit 64])]



/-! In fresh kernel memory the signs live at 0 and 8. The 256
    coefficients start at 16, initially zero. A copied lane can alias its
    own destination. Only the following sign copy may overwrite it. -/
def drawProgram : Except String (List S) := do
  let mut code := [YulStmt.exprStmt (.call "mstore" [.lit 0,.hex (2^192 + 8380416 * 2^128)])]
  for k in List.range 2 do
    let mut body := [
      YulStmt.let_ "samples" (.call "calldataload" [.lit (64*k)]),
      YulStmt.let_ "signs" (.call "calldataload" [.lit (64*k+32)])]
    for i in List.range (24+k) do
      let n := 24*k+i
      let j := YulExpr.call "byte" [.lit i,.ident "samples"]
      let lane ← inlineWord atLane_model [.lit (if n < 45 then 0 else 16), j]
      let dst := 16+8*((n+207) ^^^ 3)
      body := body ++ [.block [
        .let_ "pj" lane,
        .exprStmt (.call "mcopy" [.lit dst,.ident "pj",.lit 8]),
        .exprStmt (.call "mcopy" [.ident "pj",.call "byte" [.lit i,.ident "signs"],.lit 8])]]
    code := code ++ [.block body]
  return code

/-- Lower the two-copy pattern directly. Place the sign source beneath
    pj, leaving three operands for the last MCOPY without a SWAP. -/
def drawCode (code : List S) : Except String String := do
  let .exprStmt (.call "mstore" [.lit 0,.hex table]) :: batches := code
    | throw "missing sign table"
  let mut out := (← push table) ++ "5f526008"
  unless batches.length == 2 do throw "expected two batches"
  for (batch,k) in batches.zipIdx do
    let .block (.let_ "samples" (.call "calldataload" [.lit xs]) ::
                .let_ "signs" (.call "calldataload" [.lit bs]) :: draws) := batch
      | throw "missing draw headers"
    unless draws.length == 24+k do throw "unexpected draw count"
    if k != 0 then out := out ++ "5050"
    out := out ++ (← push xs) ++ "35" ++ (← push bs) ++ "35"
    for draw in draws do
      let .block [.let_ "pj" (.call "add" [.lit base, .call "shl" [.lit 3,
                       .call "byte" [.lit i,.ident "samples"]]]),
                  .exprStmt (.call "mcopy" [.lit dst,.ident "pj",.lit 8]),
                  .exprStmt (.call "mcopy" [.ident "pj",.call "byte" [.lit j,.ident "signs"],.lit 8])] := draw
        | throw "unexpected draw"
      -- [8,samples,signs] -> [...,8,sign,pj] -> [...,8,sign,pj,8,pj,dst]
      out := out ++ "8281" ++ (← push j) ++ "1a83" ++ (← push i) ++ "1a60031b"
      if base != 0 then out := out ++ (← push base) ++ "01"
      out := out ++ "8281" ++ (← push dst) ++ "5e5e"
  return out

/-! Rebuild the first 56 uniform programs from a single template.
    Every modified immediate is contained in its 32-byte store.
    Overlapping stores must agree on every shared byte. -/
def imageFor (headSize strideBytes : Nat) (keys splits outputs roots stores : List Nat) :
    Except String (List S) := do
  let mut body : List S := []
  for off in stores do
    let inside := fun p => decide (off ≤ p ∧ p < off+32)
    let weight := fun (ps : List Nat) => (ps.filter inside).foldl
      (fun w p => w + 2^(8*(off+30-p))) 0
    let stride := 16 * weight keys + 48 * weight splits + 32 * weight outputs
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
    .exprStmt (.call "mcopy" [.ident "dst",.ident "src",.lit headSize]),
    .assign "dst" (offset "dst" headSize),
    .let_ "templatePtr" (offset "src" headSize),
    .let_ "recordPtr" (offset "src" (headSize+strideBytes)),
    .for_ [.let_ "i" (.lit 0)] (.call "lt" [.ident "i",.lit 56])
      [.assign "i" (offset "i" 1),.assign "dst" (offset "dst" strideBytes),
       .assign "recordPtr" (offset "recordPtr" 18)] body,
    .exprStmt (.call "mcopy" [.ident "dst",.ident "recordPtr",
      .call "sub" [.call "mload" [.ident "image"],.lit (headSize+56*strideBytes)]])]


def image65 := imageFor 109 254
  [2, 15, 27, 39, 51, 63, 78, 91, 103, 115, 127, 139]
  [8, 21, 33, 45, 57, 69, 84, 97, 109, 121, 133, 145]
  [165, 196, 222, 251] [171, 187, 200, 216, 226, 242]
  [0, 32, 62, 94, 126, 158, 190, 222]

def image44 := imageFor 109 230
  [2, 15, 27, 39, 51, 66, 79, 91, 103, 115]
  [8, 21, 33, 45, 57, 72, 85, 97, 109, 121]
  [141, 172, 198, 227] [147, 163, 176, 192, 202, 218]
  [0, 32, 64, 96, 128, 160, 192, 198]

def image87 := imageFor 111 300
  [2, 15, 27, 39, 51, 63, 75, 87, 102, 115, 127, 139, 151, 163, 175, 187]
  [8, 21, 33, 45, 57, 69, 81, 93, 108, 121, 133, 145, 157, 169, 181, 193]
  [213, 243, 269, 297] [219, 235, 247, 263, 273, 289]
  [0, 31, 63, 95, 127, 159, 191, 223, 255, 268]

/-! Packed front end for the level-65 forward transform. A 644-byte
    call consists of four discarded bytes followed by a response row.
    The extra bytes let every overlapping load start at a nonnegative
    constant. Expand each 30-byte window directly into its final words.
    The 2048-byte entry point for the challenge remains available. -/
def row4Offset : Nat := 0xc70639716326060cf3b00b13df378eca4cda4e10220992abf1094a6e00000000

-- Bias the full 256-bit word before multiplication by the first
-- twiddle, instead of adding the phase bias to eight products.
theorem row4Bias : (row4Offset * 0x92e0bb0900ca2087) % (2^256) = (2^33)*lanes := by
  decide

def packedWindow20 (lo i : Nat) : Except String S := do
  let tail := i == 21
  let read := fun j => YulExpr.call "calldataload" [.lit (30*i+j)]
  let w ← if tail then inlineWord swapPairs_model [read 2, read 4]
           else inlineWord gatherDelta_model [read 0,read 2]
  let group ← if tail then inlineWord tail4_model [.ident "w",.hex (2^256-1)]
              else inlineWord scatter_model [.ident "w"]
  let u := 2^20
  -- Strict norm |gamma1 - f| < gamma1 - beta requires
  -- beta+1 <= f <= 2^20 - (beta+1). The tail has only one active field.
  unless lo == 197 || lo == 121 do throw "unsupported 20-bit norm bound"
  let hi := (u-lo)*(1+u+u^2)
  let bias := (hi-u-u^2+u^3+(if tail then (lo+1)*(u+u^2) else 0))*lanes
  let check ← inlineWord normFlags20_model [.ident "fieldsZ",.hex bias,.hex (hi*lanes),.ident "bad"]
  let mut body := [YulStmt.let_ "w" w,.let_ "fieldsZ" group]
  for (shift,j) in ((if tail then [0] else [40,20,0] : List Nat).zipIdx) do
    let x := if shift == 0 then YulExpr.ident "fieldsZ" else .call "shr" [.lit shift,.ident "fieldsZ"]
    let index := 3*i+j
    let multiple := if index < 8 then 7 else if index < 24 then 2048 else 0
    let lifted := ((multiple+1)*8380417 + 2^19)*lanes +
      (if 32 ≤ index && index < 40 then row4Offset else 0)
    -- tail4 has already masked all four fields in its two partial
    -- products. Reapplying the 20-bit coefficient mask is redundant.
    let out ← if tail then pure (YulExpr.call "sub" [.hex lifted,x])
              else inlineWord unpackForward4_model [x, .hex lifted]
    body := body ++ [.exprStmt (.call "mstore" [.lit (32*index),out])]
  return .block (body ++ [.assign "bad" check])

def packedWindow := packedWindow20 197

def normMask := (2^20+2^40+2^60)*lanes

/-- Standalone Yul oracle. The linked EVM version falls through to the
    NTT instead of returning the successful 2048-byte working buffer. -/
def packedYul (blocks : List S) : List S :=
  [.let_ "bad" (.lit 0)] ++ blocks ++
  [.if_ (.call "and" [.ident "bad",.hex normMask]) [
      .exprStmt (.call "mstore" [.lit 0,.lit 1]),
      .exprStmt (.call "return" [.lit 0,.lit 32])],
   .exprStmt (.call "return" [.lit 0,.lit 2048])]

-- Emit only the pure subset present in the compiled expression tree.
-- Constant work registers are below the accumulator. An inaccessible
-- constant falls back to PUSH, which costs the same as DUP.
abbrev Pool := List Nat
def zConst (pool : Pool) (depth n : Nat) : Except String String := do
  let i := pool.idxOf n
  if i < pool.length && i+depth < 16 then return byteHex (0x80 + i+depth)
  push n

partial def zExpr (pool : Pool) (depth : Nat) : E → Except String String
  | .lit n | .hex n => zConst pool depth n
  | .ident "w" | .ident "fieldsZ" => do
    unless 2 ≤ depth && depth ≤ 17 do throw "unreachable packed argument"
    return byteHex (0x80 + depth-2)
  | .call "calldataload" [.lit p] => do return (← push p) ++ "35"
  | .call "mulmod" [x,y,m] => do
    return (← zExpr pool depth m) ++ (← zExpr pool (depth+1) x) ++
      (← zExpr pool (depth+2) y) ++ "09"
  | .call op [a,b] => do
    let some o := [("add","01"),("mul","02"),("sub","03"),("and","16"),
                    ("or","17"),("xor","18"),("shr","1c")].lookup op
      | throw ("unsupported packed op: " ++ op)
    let (x,y) := if op == "shr" || op == "sub" || op == "add" then (b,a) else (a,b)
    return (← zExpr pool depth x) ++ (← zExpr pool (depth+1) y) ++ o
  | _ => throw "invalid packed word expression"

partial def constantsOf : E → List Nat
  | .hex n => [n]
  | .call _ xs => xs.flatMap constantsOf
  | _ => []

def packedPool (blocks : List S) : Except String Pool := do
  let some (.block [.let_ "w" w, .let_ "fieldsZ" g, .exprStmt (.call "mstore" [_,o]),
        _,_,.assign "bad" f]) := blocks.head? | throw "no full packed window"
  -- The deepest DUP slot is reachable at depth two. Reserve it for
  -- the modulus of the first cyclic product.
  let .call "add" [.call "and" [.call "mulmod" [_,_,.hex first],_],_] := g
    | throw "unexpected first scatter product"
  let some mask := (constantsOf o).getLast? | throw "missing coefficient mask"
  let base := (8*8380417+2^19)*lanes
  let .call "or" [_,.call "xor" [.call "add" [_,.hex b],.call "sub" [.hex hi,_]]] := f
    | throw "unexpected first norm expression"
  let pool := (([b,(hi+b) % 2^256] ++ constantsOf w ++ constantsOf g).eraseDups.erase first).erase mask
  let regs := (pool.mergeSort (fun a b => decide (a.log2 ≥ b.log2))).take 11
  -- The multiplication constant has four live temporaries above it.
  -- Keep the norm constants, used with two or three, deeper instead.
  return [mask,base] ++ regs.drop 2 ++ regs.take 2 ++ [first]

def packedBlock (pool : Pool) (stmt : S) : Except String String := do
  let .block (.let_ "w" w :: .let_ "fieldsZ" g :: rest) := stmt
    | throw "unexpected packed window"
  -- Keep mid below the delta, consuming it in the final XOR.
  let mut out ← match w with
    | .call "xor" [mid,.call "mul" [.call "and" [.call "xor" [left,other],mask],k]] => do
      unless mid == other do throw "unexpected second gather load"
      pure ((← zExpr pool 1 mid) ++ "80" ++ (← zExpr pool 3 left) ++ "18" ++
        (← zExpr pool 3 mask) ++ "16" ++ (← zExpr pool 3 k) ++ "0218")
    | .call "add" [_,_] => zExpr pool 1 w
    | _ => throw "unexpected gather expression"
  -- ADD and OR are commutative. Swap the last product with the dead
  -- input word only when a final truncated MUL can consume it directly.
  match g with
  | .call "add" [a,.call "add" [.call "and" [.call "mul" [.call "and" [.ident "w",r],k],keep],
                                  .call "add" [c,d]]] =>
    out := out ++ (← zExpr pool 2 a) ++ (← zExpr pool 3 c) ++ "01" ++
      (← zExpr pool 3 d) ++ "0190" ++ (← zExpr pool 3 r) ++ "16" ++
      (← zExpr pool 3 k) ++ "02" ++ (← zExpr pool 3 keep) ++ "1601"
  | .call "or" [_,_] =>
    out := out ++ (← zExpr pool 2 g) ++ "9050"
  | _ => throw "unexpected scatter expression"
  for st in rest.dropLast do
    let .exprStmt (.call "mstore" [.lit p,v]) := st | throw "unexpected response store"
    out := out ++ (← zExpr pool 2 v) ++ (← push p) ++ "52"
  let some (.assign "bad" (.call "or" [.ident "bad", .call "xor"
      [.call "add" [.ident "fieldsZ",.hex b], .call "sub" [.hex hi,.ident "fieldsZ"]]])) := rest.getLast?
    | throw "unexpected norm expression"
  -- Compute t = fields+b first. Reuse it for (hi+b)-t = hi-fields
  -- modulo 2^256. This removes one SWAP from every window.
  return out ++ (← zConst pool 2 b) ++ "0180" ++ (← zConst pool 3 ((hi+b) % 2^256)) ++ "031817"

def packedCode (blocks : List S) : Except String String := do
  unless blocks.length == 22 do throw "incorrect packed input length"
  let mut pool ← packedPool blocks
  let mut out := ""
  for n in pool.reverse do out := out ++ (← push n)
  out := out ++ "5f"
  for (stmt,i) in blocks.zipIdx do
    -- At window boundaries replace only the lifted subtraction constant
    -- below [mask, bad]. Window 2 has one immediate for the mixed case.
    if i == 3 || i == 8 then
      let k := ((if i == 3 then 2049 else 1)*8380417+2^19)*lanes
      out := out ++ "9150" ++ (← push k) ++ "91"
      pool := pool.set 1 k
    out := out ++ (← packedBlock pool stmt)
  return out ++ (← push normMask) ++ "16"

#print axioms row4Bias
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
  emit dir "sample" (← unwrap (sample false))
  emit dir "draws" (← unwrap (sample true))
  let draw ← unwrap drawProgram
  emit dir "draw" draw
  IO.FS.writeFile (dir ++ "/draw.hex") ((← unwrap (drawCode draw)) ++ "\n")
  emit dir "image" (← unwrap image65)
  emit dir "image44" (← unwrap image44)
  emit dir "image87" (← unwrap image87)
  let packed ← unwrap ((List.range 22).mapM packedWindow)
  emit dir "packed" (packedYul packed)
  IO.FS.writeFile (dir ++ "/packed.hex") ((← unwrap (packedCode packed)) ++ "\n")

  let packed87 ← unwrap ((List.range 22).mapM (packedWindow20 121))
  emit dir "packed87" (packedYul packed87)
  IO.FS.writeFile (dir ++ "/packed87.hex") ((← unwrap (packedCode packed87)) ++ "\n")
