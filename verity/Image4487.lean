-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Emit

/-! Specialize the paired matrix constructor for both additional parameter sets.
    Each pair shares the base word and even relocation. -/
namespace Images4487
open Compiler.Yul Emit

def imageFor (headSize strideBytes : Nat) (keys splits outputs roots stores : List Nat) :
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
      let mut word := if k == 0 then YulExpr.ident "w" else odd
      for (p,j) in roots.zipIdx do
        if inside p then
          unless p+3 ≤ off+32 do throw "root straddles a store"
          let dist := p - off
          let src := 3*j + k*18
          let ptr := if src < dist then YulExpr.call "sub" [.ident "recordPtr", .lit (dist-src)]
                     else offset "recordPtr" (src-dist)
          word ← inlineWord MLDSA65.Image65.insertRoot_model
            [word,.call "mload" [ptr],.hex (0xffffff <<< (8*(29-dist)))]
      pair := pair ++ [.exprStmt (.call "mstore" [offset "dst" (off+strideBytes*k),word])]
    body := body ++ [.block pair]
  return [
    .let_ "dst" (offset "image" 32),
    .let_ "src" (offset "seed" 32),
    .exprStmt (.call "mcopy" [.ident "dst",.ident "src",.lit headSize]),
    .assign "dst" (offset "dst" headSize),
    .let_ "templatePtr" (offset "src" headSize),
    .let_ "recordPtr" (offset "src" (headSize+strideBytes)),
    .for_ [.let_ "i" (.lit 0)] (.call "lt" [.ident "i",.lit 56])
      [.assign "i" (offset "i" 2),.assign "dst" (offset "dst" (2*strideBytes)),
       .assign "recordPtr" (offset "recordPtr" 36)] body,
    .exprStmt (.call "mcopy" [.ident "dst",.ident "recordPtr",
      .call "sub" [.call "mload" [.ident "image"],.lit (headSize+56*strideBytes)]])]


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


def generateImages (dir : String) : IO Unit := do
  IO.FS.createDirAll dir
  emit dir "image44" (← unwrap image44)
  emit dir "image87" (← unwrap image87)

#eval generateImages "generated"
end Images4487
