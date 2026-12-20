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
-- Precompute the complement of the old carry word once per batch.
-- All 32 byte positions, including any unused suffix, are covered.
def drawBounds (weight start n : Nat) : Nat :=
  let carry := (List.range n).foldl
    (fun x j => x + ((weight-1-start-j) <<< (248-8*j))) 0
  2^256 - 1 - carry

theorem thresholdDiff (carry window : BitVec 256) :
    (~~~carry) - window = ~~~(carry + window) := by
  rw [BitVec.not_eq_neg_add, BitVec.not_eq_neg_add, BitVec.neg_add]
  simp only [BitVec.sub_eq_add_neg, BitVec.add_assoc]
  rw [BitVec.add_comm (-1#256) (-window)]

#print axioms thresholdDiff

-- The unused low bytes have zero carry. They cannot raise a flag
-- even when all 32 byte positions share the same high-bit mask.
theorem inactiveSuffix (carry window : BitVec 256) {n : Nat}
    (hn : n ≤ 256) (h : carry.setWidth n = 0#n) :
    (window &&& ((~~~carry) - window)).setWidth n = 0 := by
  rw [thresholdDiff, BitVec.setWidth_and, BitVec.setWidth_not hn,
      BitVec.setWidth_add _ _ hn, h, BitVec.zero_add, BitVec.and_not_self]
#print axioms inactiveSuffix

def drawFilter : Except String S := do
  let bad ← inlineWord rejected_model [.ident "window",.ident "bounds"]
  let sel ← inlineWord suffix_model [.ident "rejected"]
  let moved ← inlineWord dropDraw_model [.ident "window",.ident "mask",.call "mload" [.ident "cursor"]]
  -- Two attempts per loop share a back edge. Each attempt exits
  -- immediately on a clean window, including the first one.
  let attempt : S := .block [
      .let_ "rejected" bad, .if_ (.call "iszero" [.ident "rejected"]) [.leave],
      .exprStmt (.call "mstore" [.ident "cursor",.ident "window"]),
      -- This operand order avoids a SWAP in the via-IR rejection loop.
      .let_ "mask" sel, .assign "cursor" (.call "add" [.lit 1,.ident "cursor"]), .assign "window" moved]
  -- Returning the window first saves a SWAP at each call site.
  return YulStmt.funcDef "filterDraws" ["start","bounds"] ["window","cursor"] [
    .assign "cursor" (.ident "start"), .assign "window" (.call "mload" [.ident "start"]),
    .for_ [] (.lit 1) [] [attempt, attempt]]

/-! Stream sampling of 49 challenge coefficients into the sixth forward
    input. Byte removal always uses the rightmost rejected draw, which
    would still fail at every earlier threshold. -/
def sample (packed : Bool) : Except String (List S) := do
  let src := YulExpr.ident "samples"
  let p := YulExpr.ident "p"
  let cb := YulExpr.ident "cb"
  let c := YulExpr.ident "cNtt"
  let pos := YulExpr.ident "pos"
  let ptr ← inlineWord scratch_model [c]
  let filterDraws ← drawFilter
  let lane ← inlineWord atLane_model [cb,.ident "j"]
  let finalLane ← inlineWord atLane_model [cb,.call "xor" [.ident "j",.lit 3]]
  let finalSign ← inlineWord lastSign_model [.ident "signsLast"]
  -- Unrolling both batches keeps the rejection bounds, byte indices and
  -- destination offsets constant. Read the sign word once, before
  -- filtering draws. No sign bits beyond the first 49 are consumed.
  let mut batches : List S := []
  for k in List.range 2 do
    let bounds := drawBounds 49 (24*k) 24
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
      -- The helper reserves bytes 0..31 for signs. Add four to each
      -- physical index of draws 0..44, where j ≤ i ≤ 251 and j XOR 3
      -- is at most 251. No byte carries into a neighbour. For the last
      -- four draws the helper adds 32 after scaling, in a full word.
      let inc := (List.range (if k == 0 then 24 else 21)).foldl
        (fun x j => x + (4 <<< (248-8*j))) 0
      -- The 49th draw accepts any byte. Include byte 24 and its sign
      -- in the second pair of stores, without a separate pair of MSTORE8s.
      let signBytes ← if k == 1 then inlineWord withFinalSign_model [.ident "signs",.ident "signWord"]
                      else pure (YulExpr.ident "signs")
      draws := [.exprStmt (.call "mstore" [offset "cb" (64*k), .call "add" [src,.hex inc]]),
                .exprStmt (.call "mstore" [offset "cb" (64*k+32),signBytes])]
    let finalBatch := packed && k == 1
    let rev ← inlineWord (if finalBatch then reverseFinalLanes_model else reverseLanes_model) [src]
    let batch : List S := [
      .letMany ["samples","next"] (.call "filterDraws" [pos,.hex bounds]), .assign "pos" (.ident "next"),
      .let_ "signs" signs, .assign "samples" rev]
    let advance : List S := if finalBatch then [] else [.assign "pos" (offset "pos" 24)]
    batches := batches ++ [.block (batch ++ draws ++ advance)]
  if packed then
    return [
      -- The record needs no dynamic-array header. Only the refill path
      -- materializes the length word in the final 32 bytes of the guard.
      .let_ "p" (offset "slot" 1848),
      .assign "ok" (.call "staticcall" [.call "gas" [],.ident "helper",offset "challenge" 32,.lit 48,p,.lit 136]),
      .assign "ok" (.call "and" [.ident "ok",.call "eq" [.call "returndatasize" [],.lit 136]]),
      filterDraws, .if_ (.ident "ok") ([
        .let_ "cb" (offset "slot" 2048),
        .comment "Keep a zero guard at the end of the first SHAKE rate block.",
        .exprStmt (.call "calldatacopy" [offset "p" 136,.call "calldatasize" [],.lit 64]),
        .let_ "pos" (offset "p" 8),
        .let_ "signWord" (.call "mload" [p])] ++ batches ++ [
        -- pos still points at draw 25, so draw 49 is in range iff pos + 24 ≤ p + 135.
        .assign "refill" (.call "gt" [pos,offset "p" 111])])]
  return [
    .assign "cNtt" (.call "add" [.ident "slot",.lit 2016]),
    .comment "Cache the coefficient base across STATICCALL so each indexed draw needs only one addition.",
    .exprStmt (.call "mstore" [.lit 0,offset "cNtt" 32]),
    .let_ "p" ptr,
    .assign "ok" (.call "staticcall" [.call "gas" [],.ident "helper",offset "challenge" 32,.lit 48,p,.lit 136]),
    .assign "ok" (.call "and" [.ident "ok",.call "eq" [.call "returndatasize" [],.lit 136]]),
    filterDraws, .if_ (.ident "ok") ([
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
    coefficients start at 32, initially zero. A copied lane can alias its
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
      let lane ← inlineWord atLane_model [.lit (if n < 45 then 0 else 32), j]
      let dst := 32+8*((n+207) ^^^ 3)
      body := body ++ [.block [
        .let_ "pj" lane,
        .exprStmt (.call "mcopy" [.lit dst,.ident "pj",.lit 8]),
        .exprStmt (.call "mcopy" [.ident "pj",.call "byte" [.lit i,.ident "signs"],.lit 8])]]
    code := code ++ [.block body]
  return code

/-- The suffix of the unaligned MLOAD has the eight index bits
    above three bits from the next index. The mask discards the carry
    and every preceding byte, including arbitrary scratch contents. -/
theorem drawSlice (prev : BitVec 256) (x : BitVec 8) (carry : BitVec 3) :
    (((prev <<< 11) ||| (x.zeroExtend 256 <<< 3) ||| carry.zeroExtend 256) &&&
      0x7f8#256) = x.zeroExtend 256 <<< 3 := by
  bv_decide

/-- At offset 2079 the first draw is in the top two bytes after SHR 5.
The preceding 30 bytes in the unaligned MLOAD can have any contents. -/
theorem firstShortSlice (above : BitVec 256) (x : BitVec 8) (rest : BitVec 248) :
    (((above <<< 16) ||| (((x ++ rest) >>> 5) >>> 240)) &&& 0x7f8#256) =
      x.zeroExtend 256 <<< 3 := by
  bv_decide

/-- Until draw 252 the final coefficient lane has not been used.
Writing the high byte of the shifted sample word at 2079 is safe. -/
theorem drawScratch :
    (List.range 252).all (fun j => decide (32 + 8 * (Nat.xor j 3) + 8 ≤ 2079)) = true := by
  decide +kernel

#print axioms firstShortSlice
#print axioms drawScratch

/-- For a short batch, MSTORE(2079, SHR(5, samples)) keeps all eight
    bits of byte zero and discards five unused low bits. A full batch
    instead uses MSTORE(2080, SHL(3, samples)) and shifts byte zero
    separately. Both layouts use MLOAD(2049 + i) for later draws. -/
def drawCodeFor (first second : Nat) (code : List S) : Except String String := do
  let .exprStmt (.call "mstore" [.lit 0,.hex table]) :: batches := code
    | throw "missing sign table"
  unless (table >>> 136) <<< 136 == table do throw "unexpected sign table"
  -- Each short batch has at least one unused trailing byte. Shift right
  -- five and start one byte earlier to preserve the first offset too.
  -- Byte 2079 belongs to coefficient 252. Neither batch can have
  -- initialized that coefficient before the final four draws.
  let full := first == 32
  unless second < 32 do throw "expected a short final batch"
  let mut out := (← push (table >>> 136)) ++ "60881b5f526107f8" ++
    (if full then "60036008" else "60086005")
  unless batches.length == 2 do throw "expected two batches"
  for (batch,k) in batches.zipIdx do
    let .block (.let_ "samples" (.call "calldataload" [.lit xs]) ::
                .let_ "signs" (.call "calldataload" [.lit bs]) :: draws) := batch
      | throw "missing draw headers"
    unless draws.length == (if k == 0 then first else second) && draws.length ≤ 32 do
      throw "unexpected draw count"
    -- Retain the sample word only for a full first batch. All shorter
    -- batches read byte zero with the same mask as the later bytes.
    let width := if k == 0 then "82" else "83"
    let mask := if full then (if k == 0 then "87" else "88")
                else (if k == 0 then "86" else "87")
    let store := if full then (if k == 0 then "80831b61082052" else "60051c61081f52")
                 else (if k == 0 then "811c61081f52" else "821c61081f52")
    out := out ++ (← push xs) ++ "35" ++ store ++ (← push bs) ++ "35"
    for draw in draws do
      let .block [.let_ "pj" (.call "add" [.lit base, .call "shl" [.lit 3,
                       .call "byte" [.lit i,.ident "samples"]]]),
                  .exprStmt (.call "mcopy" [.lit dst,.ident "pj",.lit 8]),
                  .exprStmt (.call "mcopy" [.ident "pj",.call "byte" [.lit j,.ident "signs"],.lit 8])] := draw
        | throw "unexpected draw"
      unless i == j && i < draws.length && dst + 8 ≤ 2080 do throw "invalid draw window"
      let signIndex ← if full && j == 3 then pure (if k == 0 then "85" else "86")
                      else if !full && j == 5 then pure (if k == 0 then "83" else "84")
                      else if j == 8 then pure "81" else push j
      out := out ++ width ++ "81" ++ signIndex ++ "1a"
      if full && k == 0 && i == 0 then
        out := out ++ "835f1a861b"
      else
        out := out ++ (← push (2049+i)) ++ "51" ++ mask ++ "16"
      if base != 0 then out := out ++ (← push base) ++ "01"
      out := out ++ "8281" ++ (← push dst) ++ "5e5e"
  return out

def drawCode := drawCodeFor 24 25

/-! Each record copies a literal followed by an earlier slice of the output.
    pack_creation pads the stream to an even number of records. The host
    checks the exact length and Keccak digest before accepting the image. -/
def inflate : List S :=
  let step : S := .block [
    .let_ "frame" (.call "mload" [.ident "src"]),
    .let_ "literal" (.call "shr" [.lit 240,.ident "frame"]),
    .let_ "pos" (.call "and" [.call "shr" [.lit 224,.ident "frame"], .hex 65535]),
    .let_ "n" (.call "byte" [.lit 4,.ident "frame"]),
    .assign "src" (offset "src" 5),
    .exprStmt (.call "mcopy" [.ident "dst",.ident "src",.ident "literal"]),
    .assign "src" (.call "add" [.ident "src",.ident "literal"]),
    .assign "dst" (.call "add" [.ident "dst",.ident "literal"]),
    .exprStmt (.call "mcopy" [.ident "dst",.call "add" [.ident "start",.ident "pos"],.ident "n"]),
    .assign "dst" (.call "add" [.ident "dst",.ident "n"])]
  [.let_ "start" (offset "image" 32),
   .let_ "dst" (.ident "start"),
   .let_ "src" (offset "packed" 32),
   .let_ "end" (.call "add" [.ident "src",.call "mload" [.ident "packed"]]),
   .for_ [] (.call "lt" [.ident "src",.ident "end"]) [] [step, step],
   .assign "ok" (.call "and" [.call "eq" [.ident "src",.ident "end"],
     .call "eq" [.call "sub" [.ident "dst",.ident "start"],.call "mload" [.ident "image"]]])]

/-- Reinsert the two 24-bit roots of a PUSH19 using the same mask
    and displacement rule for all parameter sets. -/
def insertImageRoots (roots stores : List Nat) (off k : Nat) (value : YulExpr) :
    Except String YulExpr := do
  let mut word := value
  -- A later store replaces any covered suffix. Each surviving
  -- PUSH19 contains two roots, 16 bytes apart, in this store.
  for (p,j) in roots.zipIdx do
    if j % 2 == 0 && decide (off ≤ p ∧ p+3 ≤ off+32) && !(stores.any fun t => decide (off < t ∧ t ≤ p)) then
      unless p+19 ≤ off+32 && roots[j+1]? == some (p+16) do throw "root straddles a store"
      let dist := p - off
      let r := 3*k+j/2
      -- A 37-byte record interleaves five pairs in 0..30.
      -- Pair 5 occupies bytes 31..36, loaded separately.
      let addRoots := fun (input step mask : Nat) (w : YulExpr) => do
        let ptr := if input < step then YulExpr.call "sub" [.ident "recordPtr",.lit (step-input)]
                   else offset "recordPtr" (input-step)
        inlineWord MLDSA65.Image65.insertRoot_model
          [w,.call "mload" [ptr],.hex (mask <<< (8*(29-step)))]
      if r < 5 then
        word ← addRoots (3*r+16) (dist+16) 0xffffff00000000000000000000000000ffffff word
      else
        word ← addRoots 31 dist 0xffffff word
        word ← addRoots 34 (dist+16) 0xffffff word
  return word

/-- EVM SWAP, with the top of stack first. -/
private def inverseSwap {α : Type} (n : Nat) (xs : List α) : List α :=
  match xs, xs[n]? with
  | x :: _, some y => (xs.set 0 y).set n x
  | _, _ => xs

/-- SWAP3, SWAP5 pair columns 3 and 7. After storing their
    difference and sum, SWAP2 pairs 1 and 5 above the intact sums. -/
theorem inversePairs {α : Type} (s0 s1 s2 s3 c1 c3 c5 c7 : α) (tail : List α) :
    let paired := inverseSwap 5 (inverseSwap 3 (c5 :: c7 :: s3 :: s2 :: c1 :: c3 :: s1 :: s0 :: tail))
    paired.take 2 = [c3,c7] ∧
    inverseSwap 2 (paired.drop 2) = c1 :: c5 :: s3 :: s2 :: s1 :: s0 :: tail := by
  exact ⟨rfl, rfl⟩

#print axioms inversePairs

/-- The allocated expansion headroom includes 230 bytes per remaining
    inverse block. Its 104-byte record is at least one full block ahead:
    the template and all 31 paired records precede the inverse stream. -/
theorem inverseSpace (g extra : Nat) (hg : 1 ≤ g) :
    let gap := g * 230 + 31 * 37 + extra
    334 ≤ gap ∧ gap + 104 - 334 = (g - 1) * 230 + 31 * 37 + extra := by
  omega

/-- The level-87 bulk inverse leaves all four sums below the products.
    SWAP3 pairs both odd columns. No exchange follows the first pair. -/
theorem inversePairs87 {α : Type} (s0 s1 s2 s3 c1 c3 c5 c7 : α) (tail : List α) :
    let paired := inverseSwap 3 (c5 :: c7 :: c1 :: c3 :: s3 :: s2 :: s1 :: s0 :: tail)
    paired.take 2 = [c3,c7] ∧
    paired.drop 2 = c1 :: c5 :: s3 :: s2 :: s1 :: s0 :: tail := by
  exact ⟨rfl, rfl⟩

#print axioms inversePairs87

/-- The shorter level-87 schedule needs 224 bytes per block. -/
theorem inverseSpace87 (g extra : Nat) (hg : 1 ≤ g) :
    let gap := g * 224 + 31 * 37 + extra
    328 ≤ gap ∧ gap + 104 - 328 = (g - 1) * 224 + 31 * 37 + extra := by
  omega

/-- The second word of a 43-byte packing row overwrites 21 bytes in
    the following row. The last literal tail has 43 bytes and is copied
    after the loop. The 59-byte variant has no such overrun. -/
theorem phaseTailSpace (g : Nat) (hg : 1 ≤ g) :
    32 + 32 ≤ g * 43 + 43 ∧ 27 + 32 ≤ g * 59 := by
  omega

/-- The final address byte in every column is shared. Three starting
    positions per column let the instruction strings vary in length.
    The directory follows all literal bytes and is consumed before
    the packing rows are copied down. -/
def columnAddresses (is87 : Bool) : List S := Id.run do
  let groups : List (List Nat) := if is87 then
    [[2,6,10,15,19,28],[0,7],[69,61,22,17,7,2]]
    else [[2,6,10],[0,4,13,57,72,132,148],[30,25,7,2]]
  let mut body : List S := []
  for (fields,i) in groups.zipIdx do
    let mut part := [YulStmt.let_ "ptr" (.call "add" [.ident "src",
      .call "shr" [.lit 240,.call "mload" [offset "directory" (2*i)]]])]
    for k in fields do
      let addr := if i == 2 then YulExpr.call "sub" [.ident "ptr",.lit k] else offset "ptr" k
      part := part ++ [.exprStmt (.call "mstore8" [addr,.ident "low"])]
    body := body ++ [.block part]
  return [
    .let_ "directory" (.call "sub" [.call "add" [.ident "src",.call "mload" [.ident "seed"]],.lit 48]),
    .for_ [.let_ "low" (.lit 24)] (.call "lt" [.ident "low",.lit 256])
      [.assign "low" (offset "low" 32),.assign "directory" (offset "directory" 6)] body]

/-- Derive the regular packing rows from the final literal template.
    The mutable address fields are in the first word. The 43-byte
    schedule also varies one shift immediate and its SHR/SHL opcode. -/
def phaseTail (is44 : Bool) : List S := Id.run do
  let width := if is44 then 59 else 43
  let count := if is44 then 26 else 12
  let rest := if is44 then 60 else 43
  let delta := if is44 then 6*2^240 - 2^208 + 64*2^144 + 64*2^56
    else 8*2^240 + 128*(2^208 + 2^160 + 2^104 + 2^56)
  let fixed := YulExpr.call "mload" [.call "sub" [.ident "rows",.lit (if is44 then 32 else 11)]]
  let mut pre : List S := [
    .let_ "limit" (.call "sub" [.call "add" [offset "image" 32,.call "mload" [.ident "image"]],.lit rest]),
    .let_ "rows" (.call "sub" [.ident "limit",.lit (width*count)]),
    .exprStmt (.call "mcopy" [.ident "dst",.ident "recordPtr",.call "sub" [.ident "rows",.ident "dst"]]),
    .assign "recordPtr" (.call "add" [.ident "recordPtr",.call "sub" [.ident "rows",.ident "dst"]]),
    .let_ "word" (.call "mload" [.call "sub" [.ident "rows",.lit width]])]
  let mut body : List S := [
    .assign "word" (.call "add" [.ident "word",.hex delta]),
    .exprStmt (.call "mstore" [.ident "rows",.ident "word"])]
  if is44 then
    pre := pre ++ [.let_ "fixedPart" fixed]
    body := body ++ [.exprStmt (.call "mstore" [offset "rows" 27,.ident "fixedPart"])]
  else
    pre := pre ++ [
      .let_ "fixedPart" (.call "shr" [.lit 16,.call "shl" [.lit 16,fixed]]),
      .let_ "shifts" (.call "shl" [.lit 64,.hex 0x031b0a1c061c021c021b0b1c071c031c011b0c1c081c041c])]
    let pair := YulExpr.call "shl" [.lit 240,.call "shr" [.lit 240,.ident "shifts"]]
    body := body ++ [
      .exprStmt (.call "mstore" [offset "rows" 32,.call "or" [pair,.ident "fixedPart"]]),
      .assign "shifts" (.call "shl" [.lit 16,.ident "shifts"])]
  return pre ++ [
    .for_ [] (.call "lt" [.ident "rows",.ident "limit"]) [.assign "rows" (offset "rows" width)] body,
    .exprStmt (.call "mcopy" [.ident "limit",.ident "recordPtr",.lit rest])]

/-- The first stored block (328 bytes on 87, 334 elsewhere) is the relocation template.
    Replace sixteen high address bytes and thirteen PUSH8 operands
    from one 104-byte record per additional block. The two live
    blocks on 44 and 65 use the original separate reductions. -/
def inverseTail (stop : Nat) : List S := Id.run do
  let width := if stop == 0 then 328 else 334
  let addresses := if stop == 0 then
    [11,17,21,27,31,41,111,121,204,209,225,230,271,303,313,325]
    else [11,17,23,33,103,109,115,125,209,214,231,236,277,309,319,331]
  let roots := if stop == 0 then
    [2,52,63,81,92,132,143,161,172,243,254,275,286]
    else [2,44,55,73,84,136,147,165,176,249,260,281,292]
  let mut body : List S := [.exprStmt (.call "mcopy"
    [.ident "dst",.call "sub" [.ident "dst",.lit width],.lit width])]
  for atByte in addresses do
    body := body ++ [.exprStmt (.call "mstore8" [offset "dst" atByte,.ident "lane"])]
  for (out,src) in roots.zipIdx do
    body := body ++ [.exprStmt (.call "mcopy" [offset "dst" out,offset "recordPtr" (8*src),.lit 8])]
  return [
    .let_ "prefix" (.call "shr" [.lit 240,.call "mload" [.ident "recordPtr"]]),
    .assign "recordPtr" (offset "recordPtr" 2),
    .exprStmt (.call "mcopy" [.ident "dst",.ident "recordPtr",.ident "prefix"]),
    .assign "dst" (.call "add" [.ident "dst",.ident "prefix"]),
    .assign "recordPtr" (.call "add" [.ident "recordPtr",.ident "prefix"]),
    .for_ [.let_ "lane" (.lit 6)] (.call "gt" [.ident "lane",.lit stop])
      [.assign "lane" (.call "sub" [.ident "lane",.lit 1]),
       .assign "dst" (offset "dst" width),.assign "recordPtr" (offset "recordPtr" 104)] body]

/-! Each two-byte immediate is fully contained in a store. Offsets 32
    and 62 overlap in two invariant bytes. The last three stores insert
    inverse roots from the paired 37-byte records following the template. -/
def imageConstructor : Except String (List S) := do
  let keys := [2,15,27,39,51,63,78,91,103,115,127,139]
  let splits := [8,21,33,45,57,69,84,97,109,121,133,145]
  let outputs := [165,195,221,249]
  let roots := [171,187,199,215,225,241]
  let stores := [0,32,62,94,126,158,190,220]
  let mut body : List S := []
  for off in stores do
    -- Offset 63 belongs to the store at 62. The store at 32 writes
    -- its first byte too, which is overwritten by the following store.
    let inside := fun p => decide (off ≤ p ∧ p+2 ≤ off+32)
    let weight := fun (ps : List Nat) => (ps.filter inside).foldl
      (fun w p => w + 2^(8*(off+30-p))) 0
    let stride := 16 * weight keys + 48 * weight splits + 32 * weight outputs
    let alternate := 32 * weight keys
    let base := YulExpr.call "mload" [offset "templatePtr" off]
    -- Two adjacent groups share the even relocation. For odd i+1
    -- the extra displacement is exactly alternate minus stride.
    let even ← inlineWord MLDSA65.Image65.relocate_model
      [base, .ident "i", .hex stride, .lit 0]
    let odd := if alternate ≥ stride then
        YulExpr.call "add" [.ident "w", .hex (alternate-stride)]
      else YulExpr.call "sub" [.ident "w", .hex (stride-alternate)]
    let mut pair := [YulStmt.let_ "w" even]
    for k in [0,1] do
      let word ← insertImageRoots roots stores off k (if k == 0 then .ident "w" else odd)
      pair := pair ++ [.exprStmt (.call "mstore" [offset "dst" (off+252*k),word])]
    body := body ++ [.block pair]
  return [
    .let_ "dst" (offset "image" 32),
    .let_ "src" (offset "seed" 32)] ++ columnAddresses false ++ [
    .exprStmt (.call "mcopy" [.ident "dst",.ident "src",.lit 111]),
    .assign "dst" (offset "dst" 111),
    .let_ "templatePtr" (offset "src" 111),
    .let_ "recordPtr" (offset "src" 363),
    .for_ [.let_ "i" (.lit 0)] (.call "lt" [.ident "i",.lit 62])
      [.assign "i" (offset "i" 2),.assign "dst" (offset "dst" 504),
       .assign "recordPtr" (offset "recordPtr" 37)] body] ++ inverseTail 1 ++ phaseTail false


/-! Packed front end for the level-65 and level-87 forward transforms. A 644-byte
    call consists of four discarded bytes followed by a response row.
    The extra bytes let every overlapping load start at a nonnegative
    constant. Expand each 30-byte window directly into its final words.
    Start at byte 32, just like the unrolled draws. This reserves both
    8-byte sign literals until the draws are complete. -/
def row4Offset : Nat := 0xc70639716326060cf3b00b13df378eca4cda4e10220992abf1094a6e00000000

-- Bias the full 256-bit word before multiplication by the first
-- twiddle, instead of adding the phase bias to eight products.
theorem row4Bias : (row4Offset * 0x92e0bb0900ca2087) % (2^256) = (2^33)*lanes := by
  decide

-- Both challenge paths arrive with the same 64 words at byte 32.
-- Use the response lifts without the per-coefficient gamma subtraction.
-- MLOAD leaves the live bias below the word. At the end of each run
-- ADD consumes the bias directly, so no bias survives into the NTT.
def challengeLift : Except String (List S × String) := do
  -- Both lane biases share a single literal. Preserve q in all
  -- four lanes while consuming 7q, then shift it left by eleven.
  let mut code ← push (8380417*lanes)
  let mut body := []
  for (start,stop,bias) in [(0,8,7*8380417*lanes), (8,24,2048*8380417*lanes),
                            (32,34,row4Offset)] do
    if start == 0 then code := code ++ "80600702"
    else if start == 8 then code := code ++ "600b1b"
    else code := code ++ (← push bias)
    for i in [start:stop] do
      let p := 32*(i+1)
      let addr ← push p
      let dup := if i+1 == stop then "" else "81"
      code := code ++ addr ++ "51" ++ dup ++ "01" ++ addr ++ "52"
      body := body ++ [YulStmt.exprStmt (.call "mstore"
        [.lit p, .call "add" [.call "mload" [.lit p], .hex bias]])]
  return (body,code)

def packedWindow20 (lower i : Nat) : Except String S := do
  let tail := i == 21
  let read := fun j => YulExpr.call "calldataload" [.lit (30*i+j)]
  let w ← if tail then inlineWord pairTail_model [.call "calldataload" [.lit 612], .call "calldataload" [.lit 614]]
           else inlineWord gatherDelta_model [read 0,read 2]
  let group ← if tail then inlineWord tailPacked_model [.ident "w",.hex (2^244-1)]
              else inlineWord scatterWindow_model [.ident "w"]
  let positions := (if tail then 1 else 1 + 2^20 + 2^44)*lanes
  let hi := (2^20-lower)*positions
  let bias := 2^256-lower*positions
  let check ← inlineWord rangeFlags_model [.ident "fieldsZ",.hex bias,.hex hi,.ident "bad"]
  let mut body := [YulStmt.let_ "w" w,.let_ "fieldsZ" group]
  for (shift,j) in ((if tail then [0] else [20,0,44] : List Nat).zipIdx) do
    let index := 3*i+j
    let x := if shift == 0 then YulExpr.ident "fieldsZ" else .call "shr" [.lit shift,.ident "fieldsZ"]
    let multiple := if index < 8 then 7 else if index < 24 then 2048 else 0
    let lifted := ((multiple+1)*8380417 + 2^19)*lanes +
      (if 32 ≤ index && index < 34 then row4Offset else 0)
    -- tail4 has already masked all four fields in its two partial
    -- products. Reapplying the 20-bit coefficient mask is redundant.
    let out ← if tail then pure (YulExpr.call "sub" [.hex lifted,x])
              else inlineWord unpackForward4_model [x,.hex lifted]
    body := body ++ [.exprStmt (.call "mstore" [.lit (32+32*index),out])]
  return .block (body ++ [.assign "bad" check])

def normMask := (2^19+2^39+2^63)*lanes

/-- Standalone Yul oracle. The linked EVM version falls through to the
    NTT instead of returning the successful 2048-byte working buffer. -/
def packedYul (blocks : List S) : List S :=
  [.let_ "bad" (.lit 0)] ++ blocks ++
  [.if_ (.call "and" [.ident "bad",.hex normMask]) [
      .exprStmt (.call "mstore" [.lit 0,.lit 1]),
      .exprStmt (.call "return" [.lit 0,.lit 32])],
   .exprStmt (.call "return" [.lit 32,.lit 2048])]

-- Emit only the pure subset present in the compiled expression tree.
-- Constant work registers are below the accumulator. An inaccessible
-- constant falls back to PUSH, which costs the same as DUP.
abbrev Pool := List Nat
-- The first block has no preceding bad flag. Its registers are
-- one slot nearer the top, and its own flag starts the accumulator.
structure Frame where
  regs : Pool
  first : Bool

def zConst (pool : Frame) (depth n : Nat) : Except String String := do
  let i := pool.regs.idxOf n
  let index := i + depth - (if pool.first then 1 else 0)
  if i < pool.regs.length && index < 16 then return byteHex (0x80 + index)
  push n

partial def zExpr (pool : Frame) (depth : Nat) : E → Except String String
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
  let some mask := (constantsOf o).getLast? | throw "missing coefficient mask"
  let base := (8*8380417+2^19)*lanes
  let .call "or" [_,.call "and" [.call "add" [_,.hex b],.call "sub" [.hex hi,_]]] := f
    | throw "unexpected first norm expression"
  let pool := ((constantsOf w ++ constantsOf g).eraseDups.erase b).erase mask
  let regs := (pool.mergeSort (fun a b => decide (a.log2 ≥ b.log2))).take 10
  -- Both cyclic products use the same modulus. Keep it within reach
  -- at depth three. The first norm constant alone can live at depth two.
  return [base,mask] ++ regs ++ [(hi+b) % 2^256,b]

def checkStores (blocks : List S) : Except String Unit := do
  let mut next := 32
  for block in blocks do
    let .block (_ :: _ :: rest) := block | throw "missing packed stores"
    for store in rest.dropLast do
      let .exprStmt (.call "mstore" [.lit p,_]) := store | throw "expected packed store"
      unless p == next do throw "misaligned packed store"
      next := next + 32
  unless next == 2080 do throw "invalid decoder output size"

-- Consume the last copy of a lift as the minuend. The stack before
-- the exchange has [old, bad, fieldsZ, field, next]. SWAP4 leaves
-- [next, bad, fieldsZ, field, old], so SUB also removes the old lift.
def storeWords (pool : Frame) (stores : List S) : Except String String := do
  let mut out := ""
  let mut frame := pool
  for st in stores do
    let .exprStmt (.call "mstore" [.lit p,v]) := st | throw "unexpected response store"
    let value ← if p == 256 || p == 768 then do
      let .call "sub" [.hex old,x] := v | throw "expected a lifted subtraction"
      unless frame.regs.head? == some old do throw "unexpected outgoing lift"
      let k := ((if p == 256 then 2049 else 1)*8380417+2^19)*lanes
      let expr ← zExpr frame 2 x
      pure (expr ++ (← push k) ++ "9303")
    else zExpr frame 2 v
    if p == 256 then
      frame := {frame with regs := frame.regs.set 0 ((2049*8380417+2^19)*lanes)}
    -- Each response runs in a fresh frame. No earlier instruction
    -- accesses memory except the aligned stores verified by checkStores.
    -- The first store expands to 64 bytes. MSIZE then gives each
    -- subsequent destination and saves a PUSH immediate.
    let dst := if p == 32 then "6020" else "59"
    out := out ++ value ++ dst ++ "52"
  return out

def packedBlock (pool : Frame) (stmt : S) : Except String String := do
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
    -- Push the second modulus below the first masked product.
    -- [w,m,a] -> [a,m,w] lets the second product consume w in place.
    let .call "or" [a,.call "and" [.call "mulmod" [.call "and" [.ident "w",r],k,m],keep]] := g
      | throw "unexpected packed tail"
    let .call "and" [.call "mulmod" [x,y,m'],s] := a
      | throw "unexpected first tail product"
    unless m == m' do throw "different tail moduli"
    out := out ++ (← zExpr pool 2 m) ++ "80" ++ (← zExpr pool 4 x) ++
      (← zExpr pool 5 y) ++ "09" ++ (← zExpr pool 4 s) ++ "1691" ++
      (← zExpr pool 4 r) ++ "16" ++ (← zExpr pool 4 k) ++ "09" ++ (← zExpr pool 3 keep) ++ "1617"
  | _ => throw "unexpected scatter expression"
  out := out ++ (← storeWords pool rest.dropLast)
  let some (.assign "bad" (.call "or" [.ident "bad", .call "and"
      [.call "add" [.ident "fieldsZ",.hex b], .call "sub" [.hex hi,.ident "fieldsZ"]]])) := rest.getLast?
    | throw "unexpected norm expression"
  -- Compute t = fields+b first. Reuse it for (hi+b)-t = hi-fields
  -- modulo 2^256. This removes one SWAP from every window.
  return out ++ (← zConst pool 2 b) ++ "0180" ++ (← zConst pool 3 ((hi+b) % 2^256)) ++ "0316" ++ (if pool.first then "" else "17")

def packedCode (blocks : List S) : Except String String := do
  unless blocks.length == 22 do throw "incorrect packed input length"
  checkStores blocks
  let mut pool ← packedPool blocks
  let mut out := ""
  for n in pool.reverse do out := out ++ (← push n)
  for (stmt,i) in blocks.zipIdx do
    -- The prior block installed the new lift while consuming the old one.
    if i == 3 || i == 8 then
      let k := ((if i == 3 then 2049 else 1)*8380417+2^19)*lanes
      pool := pool.set 0 k
    out := out ++ (← packedBlock ⟨pool, i == 0⟩ stmt)
  return out ++ (← push normMask) ++ "16"

#print axioms row4Bias
end Emit

open Emit
def main (args : List String) : IO Unit := do
  let [dir] := args | throw (IO.userError "expected output directory")
  IO.FS.createDirAll dir
  let (liftYul,liftCode) ← unwrap challengeLift
  emit dir "challengeLift" liftYul
  IO.FS.writeFile (dir ++ "/challengeLift.hex") (liftCode ++ "\n")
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
  emit dir "inflate" inflate
  emit dir "image" (← unwrap imageConstructor)
  for (name,lower) in [("packed",197),("packed87",121)] do
    let packed ← unwrap ((List.range 22).mapM (packedWindow20 lower))
    emit dir name (packedYul packed)
    IO.FS.writeFile (dir ++ "/" ++ name ++ ".hex") ((← unwrap (packedCode packed)) ++ "\n")
