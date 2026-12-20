-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Emit

/-! FIPS 204 SampleInBall. Compile Verity word operations for the
    Solidity host, then lower the MCOPY statements of the two draw
    batches to straight-line EVM code in the fused forward kernel.

    Build Emit.olean from Emit.lean before running this file with lean.
    The emitted files are written to generated/ in the working directory. -/
namespace MLDSA65
open Verity hiding pure bind
open Verity.EVM.Uint256

verity_contract Draw4487 where
  storage

  -- Each source sign is projected onto bit 3 of its address byte.
  -- When j=31, its input bit is bit 7 and its target is bit 3.
  -- Delay the final right shift until after multiplying the last byte.
  function spread32 (word : Uint256, i : Uint256, j : Uint256, k : Uint256, l : Uint256) : Uint256 := do
    let a := mul (byte i word) 0x804020100804020100000000000000000000000000000000000000000000000
    let b := mul (byte j word) 0x80402010080402010000000000000000000000000000000
    let c := mul (byte k word) 0x8040201008040201000000000000000
    let d := shr 4 (mul (byte l word) 0x8040201008040201)
    return (bitAnd (bitOr (bitOr a b) (bitOr c d)) 0x0808080808080808080808080808080808080808080808080808080808080808)

  function spread16 (word : Uint256, i : Uint256, j : Uint256) : Uint256 := do
    let a := mul (byte i word) 0x804020100804020100000000000000000000000000000000000000000000000
    let b := mul (byte j word) 0x80402010080402010000000000000000000000000000000
    return (bitAnd (bitOr a b) 0x0808080808080808080808080808080800000000000000000000000000000000)

  function physical (stream : Uint256, inc : Uint256) : Uint256 := do
    return (add (bitXor stream 0x0303030303030303030303030303030303030303030303030303030303030303) inc)
end MLDSA65

namespace EmitDraw
open Compiler.Yul Emit MLDSA65.Sample65 MLDSA65.Draw4487

structure Level where
  number : Nat
  weight : Nat
  input : Nat
  width : Nat

def Level.count (cfg : Level) (k : Nat) : Nat :=
  if k == 0 then cfg.width else cfg.weight - cfg.width

def sample (cfg : Level) : Except String (List S) := do
  let src := YulExpr.ident "samples"
  let p := YulExpr.ident "p"
  let pos := YulExpr.ident "pos"
  let filterDraws ← drawFilter
  let mut batches : List S := []
  for k in List.range 2 do
    let n := cfg.count k
    let start := k*cfg.width
    unless start % 8 == 0 && n ≤ 32 && n > 0 do throw "invalid draw batch"
    let bounds := drawBounds cfg.weight start n
    let byteStart := start/8
    let signArgs := YulExpr.ident "signWord" :: (List.range ((n+7)/8)).map (fun j => .lit (byteStart+j))
    let signs ← inlineWord (if n ≤ 16 then spread16_model else
      if n ≤ 24 then scatterSigns_model else spread32_model) signArgs
    -- For i ≤ 251, (j XOR 3)+4 ≤ 255. No carry reaches a neighbour.
    -- The four remaining draws add 32 after scaling the physical index.
    let inc := (List.range (min n (cfg.weight-4-start))).foldl
      (fun x j => x + (4 <<< (248-8*j))) 0
    let physical ← inlineWord physical_model [src,.hex inc]
    let advance : List S := if k == 0 then [.assign "pos" (offset "pos" n)] else []
    batches := batches ++ [.block ([
      .letMany ["samples","next"] (.call "filterDraws" [pos,.hex bounds]),
      .assign "pos" (.ident "next"),
      .exprStmt (.call "mstore" [offset "cb" (64*k),physical]),
      .exprStmt (.call "mstore" [offset "cb" (64*k+32),signs])] ++ advance)]
  return [
    -- Keep the 64-byte guard available until the refill decision.
    -- The fallback alone needs a dynamic-array length at slot + 2016.
    .let_ "p" (offset "slot" 1848),
    .assign "ok" (.call "staticcall" [.call "gas" [],.ident "helper",offset "challenge" 32,.lit cfg.input,p,.lit 136]),
    .assign "ok" (.call "and" [.ident "ok",.call "eq" [.call "returndatasize" [],.lit 136]]),
    filterDraws, .if_ (.ident "ok") ([
      .let_ "cb" (offset "slot" 2048),
      .comment "Even 128 rejected candidates cannot advance a 32-byte load past this guard.",
      .exprStmt (.call "calldatacopy" [offset "p" 136,.call "calldatasize" [],.lit 64]),
      .let_ "pos" (offset "p" 8),
      .let_ "signWord" (.call "mload" [p])] ++ batches ++ [
      -- pos is the filtered second window start. The last draw must precede p + 136.
      .assign "refill" (.call "gt" [pos,offset "p" (136 - cfg.count 1)])])]

def drawProgram (cfg : Level) : Except String (List S) := do
  let mut code := [YulStmt.exprStmt (.call "mstore" [.lit 0,.hex (2^192 + 8380416 * 2^128)])]
  for k in List.range 2 do
    let mut body := [
      YulStmt.let_ "samples" (.call "calldataload" [.lit (64*k)]),
      YulStmt.let_ "signs" (.call "calldataload" [.lit (64*k+32)])]
    for i in List.range (cfg.count k) do
      let n := cfg.width*k+i
      let j := YulExpr.call "byte" [.lit i,.ident "samples"]
      let lane ← inlineWord atLane_model [.lit (if n < cfg.weight-4 then 0 else 32), j]
      let dst := 32+8*((n+256-cfg.weight) ^^^ 3)
      body := body ++ [.block [
        .let_ "pj" lane,
        .exprStmt (.call "mcopy" [.lit dst,.ident "pj",.lit 8]),
        .exprStmt (.call "mcopy" [.ident "pj",.call "byte" [.lit i,.ident "signs"],.lit 8])]]
    code := code ++ [.block body]
  return code

def drawCode (cfg : Level) := drawCodeFor (cfg.count 0) (cfg.count 1)

/-- Shifting a lane index by three is a byte offset for an eight-byte MCOPY. -/
theorem laneScale (x : BitVec 256) : x * 8#256 = x <<< 3 := by
  exact BitVec.mul_twoPow_eq_shiftLeft x 3

/-- Two batches of at most 32 draws use one 64-byte guard if at most
    128 candidates are rejected. Zero guard bytes are always accepted. -/
theorem guardEnd (rejected first : Nat) (hr : rejected ≤ 128) (hw : first ≤ 32) :
    8 + rejected + first + 32 ≤ 136 + 64 := by omega

/-! Generalize SamplePrefix.slide from the original width of 24.
    The position of the rejected draw is an explicit hypothesis. -/
abbrev Bytes := Nat → UInt8

def storeWindow (m w : Bytes) (p i : Nat) : UInt8 :=
  if p ≤ i ∧ i < p + 32 then w (i-p) else m i

def dropAt (m w : Bytes) (p r i : Nat) : UInt8 :=
  if i < r then w i else storeWindow m w p (p+1+i)

/-- Initially the entire window comes from memory. Each rejection preserves
    the trailing bytes outside the batch at the new pointer and all unread bytes in memory.
    Reading one byte later implements a shift with one fresh trailing byte. -/
theorem slide (m w : Bytes) (p r width : Nat) (hr : r < width)
    (tail : ∀ i, width ≤ i → i < 32 → w i = m (p+i)) :
    (∀ i, i < 32 → dropAt m w p r i =
      (if i < r then w i else if i < 31 then w (i+1) else m (p+32))) ∧
    (∀ i, p+width ≤ i → storeWindow m w p i = m i) ∧
    (∀ i, width ≤ i → i < 32 → dropAt m w p r i = m (p+1+i)) := by
  have unread : ∀ i, p+width ≤ i → storeWindow m w p i = m i := by
    intro i hi
    unfold storeWindow
    split
    · rw [tail (i-p) (by omega) (by omega)]
      congr 1
      omega
    · rfl
  refine ⟨?_, unread, ?_⟩
  · intro i hi
    unfold dropAt storeWindow
    split
    · rfl
    · split
      · rw [ite_eq_left (show i < 31 by omega)]
        congr 1
        omega
      · rw [ite_eq_right (show ¬i < 31 by omega)]
        congr 1
        omega
  · intro i hi _
    unfold dropAt
    rw [ite_eq_right (show ¬i < r by omega)]
    exact unread _ (by omega)

#print axioms laneScale
#print axioms guardEnd
#print axioms slide

def generate (dir : String) : IO Unit := do
  IO.FS.createDirAll dir
  for cfg in ([⟨44,39,32,24⟩, ⟨87,60,64,32⟩] : List Level) do
    let suffix := toString cfg.number
    emit dir ("draws" ++ suffix) (← unwrap (sample cfg))
    let code ← unwrap (drawProgram cfg)
    emit dir ("draw" ++ suffix) code
    IO.FS.writeFile (dir ++ "/draw" ++ suffix ++ ".hex") ((← unwrap (drawCode cfg code)) ++ "\n")

#eval generate "generated"
end EmitDraw
