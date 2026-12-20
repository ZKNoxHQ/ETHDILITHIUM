-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Emit
import Std.Tactic.BVDecide

/-! Specialize the paired matrix constructor for both additional parameter sets.
    Each pair shares the base word and even relocation. -/
namespace Images4487
open Compiler.Yul Emit

/-- Each paired insertion uses the 19-byte subword of one MLOAD.
    The two roots survive the mask. All intervening and adjacent bits
    can be arbitrary. The last unused 13 bytes give the available shift. -/
theorem pairedInsert (base : BitVec 256) (a b : BitVec 24)
    (other : BitVec 104) (left : BitVec 104) (right : BitVec 256)
    (bytes : BitVec 4) (hb : bytes ≤ 13) :
    let offset := (bytes.zeroExtend 8) <<< 3
    let mask := 0xffffff00000000000000000000000000ffffff#256 <<< offset
    let load := ((left ++ a ++ other ++ b) <<< offset) |||
                (right &&& ((1#256 <<< offset) - 1#256))
    (base ||| (load &&& mask)) = (base ||| ((0#104 ++ a ++ 0#104 ++ b) <<< offset)) := by
  dsimp only
  bv_decide

#print axioms pairedInsert

def imageFor (headSize strideBytes stop : Nat) (keys splits outputs roots stores : List Nat) :
    Except String (List S) := do
  let mut body : List S := []
  for off in stores do
    -- Overlapping stores may cover the first byte of the next immediate.
    -- Relocate only the fields fully contained in this word.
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
      pair := pair ++ [.exprStmt (.call "mstore" [offset "dst" (off+strideBytes*k),word])]
    body := body ++ [.block pair]
  return [
    .let_ "dst" (offset "image" 32),
    .let_ "src" (offset "seed" 32)] ++ columnAddresses (stop == 0) ++ [
    .exprStmt (.call "mcopy" [.ident "dst",.ident "src",.lit headSize]),
    .assign "dst" (offset "dst" headSize),
    .let_ "templatePtr" (offset "src" headSize),
    .let_ "recordPtr" (offset "src" (headSize+strideBytes)),
    .for_ [.let_ "i" (.lit 0)] (.call "lt" [.ident "i",.lit 62])
      [.assign "i" (offset "i" 2),.assign "dst" (offset "dst" (2*strideBytes)),
       .assign "recordPtr" (offset "recordPtr" 37)] body] ++ inverseTail stop ++
    (if stop == 0 then
      -- The 87 suffix packs two groups together. It is already
      -- compressed with the other literals in the creation image.
      [.exprStmt (.call "mcopy" [.ident "dst",.ident "recordPtr",
        .call "sub" [.call "add" [offset "image" 32,.call "mload" [.ident "image"]],.ident "dst"]])]
     else phaseTail true)


def image44 := imageFor 111 228 1
  [2, 15, 27, 39, 51, 66, 79, 91, 103, 115]
  [8, 21, 33, 45, 57, 72, 85, 97, 109, 121]
  [141, 171, 197, 225] [147, 163, 175, 191, 201, 217]
  [0, 32, 64, 96, 128, 146, 174, 196]

def image87 := imageFor 111 299 0
  [2, 15, 27, 39, 51, 63, 75, 87, 101, 114, 126, 138, 150, 162, 174, 186]
  [8, 21, 33, 45, 57, 69, 81, 93, 107, 120, 132, 144, 156, 168, 180, 192]
  [209, 235, 268, 296] [213, 229, 244, 260, 272, 288]
  [0, 31, 63, 95, 126, 158, 190, 213, 244, 267]


def generateImages (dir : String) : IO Unit := do
  IO.FS.createDirAll dir
  emit dir "image44" (← unwrap image44)
  emit dir "image87" (← unwrap image87)

#eval generateImages "generated"
end Images4487
