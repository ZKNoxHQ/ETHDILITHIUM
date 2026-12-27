-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Response44
import Emit
import Std.Tactic.BVDecide

/-! Specialize the Verity word functions for 21 triples of four coefficients
    followed by four remaining coefficients. Use the same stack-expression
    compiler, lifted first transform, and output convention as ML-DSA-65.
    Build Emit.olean and Response44.olean, then run lean Emit44.lean. -/
namespace Emit44
open Compiler.Yul MLDSA44.Response44 Emit

def modWord := 2^256-1
def u := 2^18
def hi := (u-79)*(1+2^26+2^44)
def bias := (hi+u-2^44+2^62)*lanes
def normBits := (u+2^44+2^62)*lanes
def liftAt (index : Nat) : Nat :=
  let multiple := if index < 8 then 7 else if index < 24 then 2048 else 0
  ((multiple+1)*8380417 + 2^17)*lanes +
    (if 32 ≤ index && index < 34 then row4Offset else 0)

theorem duplicateTail44 (x : BitVec 72) :
    let w := x ++ (0 : BitVec 184)
    w ||| (w >>> 172) = x ++ (0 : BitVec 100) ++ x ++ (0 : BitVec 12) := by
  bv_decide

#print axioms duplicateTail44

def blockAt (i : Nat) : Except String S := do
  let tail := i == 21
  let read := fun j => YulExpr.call "calldataload" [.lit (27*i+j)]
  let w ← if tail then inlineWord gatherTail_model [.call "calldataload" [.lit 573]]
          else inlineWord gather_model [read 0,read 2]
  let g ← inlineWord (if tail then tail4_model else scatter_model) [.ident "w",.hex modWord]
  let b := bias + (if tail then 80*(2^26+2^44)*lanes else 0)
  let check ← inlineWord normFlags_model [.ident "fieldsZ",.hex b,.ident "bad"]
  let mut body := [YulStmt.let_ "w" w,.let_ "fieldsZ" g]
  for (shift,j) in ((if tail then [0] else [26,0,44] : List Nat).zipIdx) do
    let x := if shift == 0 then YulExpr.ident "fieldsZ" else .call "shr" [.lit shift,.ident "fieldsZ"]
    let index := 3*i+j
    let lifted := liftAt index
    let out ← if tail then pure (YulExpr.call "sub" [.hex lifted,x])
              else inlineWord unpackForward4_model [x, .hex lifted]
    body := body ++ [.exprStmt (.call "mstore" [.lit (32+32*index),out])]
  return .block (body ++ [.assign "bad" check])

def standalone (blocks : List S) : List S :=
  [.let_ "bad" (.lit 0)] ++ blocks ++
  [.if_ (.call "and" [.ident "bad",.hex normBits]) [
      .exprStmt (.call "mstore" [.lit 0,.lit 1]),
      .exprStmt (.call "return" [.lit 0,.lit 32])],
   .exprStmt (.call "return" [.lit 32,.lit 2048])]

-- The registers for the gather and norm checks are accessible under three
-- temporaries. Keep the product constants that require the longest PUSH
-- instructions near the top, within reach of the EVM's DUP16.
def registerPool (blocks : List S) : Except String Pool := do
  let some (.block [.let_ "w" w, .let_ "fieldsZ" g, _,_,_,_]) := blocks.head?
    | throw "no packed 44 window"
  let some swap := (constantsOf w).head? | throw "missing triple permutation"
  let coeff := (u-1)*lanes
  let products := ((constantsOf g).eraseDups.erase modWord).mergeSort
    (fun a b => decide (a.log2 ≥ b.log2))
  return [liftAt 0,coeff,modWord] ++ products.take 8 ++ [swap, (hi*lanes+bias)%2^256, bias]

-- Consume the last copy of each lift in SUB when its replacement
-- arrives, as in the 20-bit schedule but with gamma1 = 2^17.
private def storeWords44 (pool : Frame) (stores : List S) : Except String String := do
  let mut out := ""
  let mut frame := pool
  for st in stores do
    let .exprStmt (.call "mstore" [.lit p,v]) := st | throw "unexpected response store"
    let value ← if p == 256 || p == 768 then do
      let .call "sub" [.hex old,x] := v | throw "expected a lifted subtraction"
      unless frame.regs.head? == some old do throw "unexpected outgoing lift"
      let k := liftAt (p/32)
      pure ((← zExpr frame 2 x) ++ (← push k) ++ "9303")
    else zExpr frame 2 v
    if p == 256 then
      frame := {frame with regs := frame.regs.set 0 (liftAt 8)}
    -- Each response runs in a fresh frame. No earlier instruction
    -- accesses memory except the aligned stores verified by checkStores.
    -- The first store expands to 64 bytes. MSIZE then gives each
    -- subsequent destination and saves a PUSH immediate.
    let dst := if p == 32 then "6020" else "59"
    out := out ++ value ++ dst ++ "52"
  return out

def emitBlock (pool : Frame) (stmt : S) : Except String String := do
  let .block (.let_ "w" w :: .let_ "fieldsZ" g :: rest) := stmt
    | throw "unexpected packed 44 window"
  let mut out ← match w with
    | .call "xor" [mid,.call "mul" [.call "and" [.call "xor" [left,other],mask],k]] => do
      unless mid == other do throw "unexpected gather loads"
      pure ((← zExpr pool 1 mid) ++ "80" ++ (← zExpr pool 3 left) ++ "18" ++
        (← zExpr pool 3 mask) ++ "16" ++ (← zExpr pool 3 k) ++ "0218")
    | .call "or" [word,.call "shr" [distance,copy]] => do
      unless word == copy do throw "unexpected tail source"
      pure ((← zExpr pool 1 word) ++ "80" ++ (← zExpr pool 3 distance) ++ "1c17")
    | _ => throw "unexpected gather expression"
  -- Accumulate terms left to right, then consume the input word in the
  -- final product. DUP(modulus) SWAP1 SWAP2 leaves [sum,modulus,w].
  let .call "add" [first,others] := g | throw "empty scatter"
  out := out ++ (← zExpr pool 2 first)
  let last ← match others with
    | .call "add" [a,.call "add" [b,c]] => do
      out := out ++ (← zExpr pool 3 a) ++ "01" ++ (← zExpr pool 3 b) ++ "01"
      pure c
    | t => pure t
  match last with
  | .call "and" [.call "mulmod" [.call "and" [.ident "w",r],factor,m],keep] =>
    -- [w,sum,m] -> [sum,m,w] via SWAP1 SWAP2.
    out := out ++ (← zExpr pool 3 m) ++ "9091" ++ (← zExpr pool 4 r) ++ "16" ++
      (← zExpr pool 4 factor) ++ "09" ++ (← zExpr pool 3 keep) ++ "1601"
  | .call "and" [.call "mul" [.call "and" [.ident "w",r],factor],keep] =>
    out := out ++ "90" ++ (← zExpr pool 3 r) ++ "16" ++
      (← zExpr pool 3 factor) ++ "02" ++ (← zExpr pool 3 keep) ++ "1601"
  | _ => throw "unexpected last product"
  out := out ++ (← storeWords44 pool rest.dropLast)
  let some (.assign "bad" (.call "or" [.ident "bad", .call "xor"
      [.call "add" [.ident "fieldsZ",.hex b], .call "sub" [.hex h,.ident "fieldsZ"]]])) := rest.getLast?
    | throw "unexpected norm expression"
  return out ++ (← zConst pool 2 b) ++ "0180" ++ (← zConst pool 3 ((h+b) % 2^256)) ++ "0318" ++ (if pool.first then "" else "17")

def packedPrefix (blocks : List S) : Except String String := do
  unless blocks.length == 22 do throw "invalid window count"
  checkStores blocks
  let mut pool ← registerPool blocks
  let mut out := ""
  for n in pool.reverse do out := out ++ (← push n)
  for (stmt,i) in blocks.zipIdx do
    if i == 3 || i == 8 then
      let k := liftAt (3*i)
      pool := pool.set 0 k
    out := out ++ (← emitBlock ⟨pool, i == 0⟩ stmt)
  return out ++ (← push normBits) ++ "16"

def generate44 (dir : String) : IO Unit := do
  IO.FS.createDirAll dir
  let packed ← unwrap ((List.range 22).mapM blockAt)
  emit dir "packed44" (standalone packed)
  IO.FS.writeFile (dir ++ "/packed44.hex") ((← unwrap (packedPrefix packed)) ++ "\n")

#eval generate44 "generated"
end Emit44
