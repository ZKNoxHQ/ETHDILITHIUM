-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Emit
import L8Bits

/-! Specialize the paired matrix constructor for the three parameter sets.
    Each pair shares the base word and even relocation. -/
namespace Images4487
set_option maxHeartbeats 40000000
set_option linter.unusedSimpArgs false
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
  have h : bytes = 0 ∨ bytes = 1 ∨ bytes = 2 ∨ bytes = 3 ∨ bytes = 4 ∨ bytes = 5 ∨ bytes = 6 ∨
      bytes = 7 ∨ bytes = 8 ∨ bytes = 9 ∨ bytes = 10 ∨ bytes = 11 ∨ bytes = 12 ∨ bytes = 13 := by
    revert bytes; decide
  rcases h with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
  (try simp only [BitVec.shiftLeft_eq']) <;>
  (try simp only [BitVec.reduceSetWidth, BitVec.reduceShiftLeft, BitVec.reduceSub, BitVec.reduceToNat]) <;>
  bit_ext

#print axioms pairedInsert

/-- A split read remains inside its 3080-byte slot. On the key side
    the low 96 bits selected by DME start at least 32 bytes into
    that polynomial, beyond its header, even on the odd pass. -/
theorem dotWindows (column n odd : Nat) (hn : n < 64) (hp : odd ≤ 1) :
    let split := 3080*column + 48*n + 24*odd
    let key := 1056*column + 32*(n/2) + 32 - 16*(n%2) - 4*odd
    split + 32 ≤ 3080*(column+1) ∧
    1056*column + 32 ≤ key + 20 ∧ key + 32 ≤ 1056*(column+1) := by
  omega

/-- Descending quartets share a template. The split and store
    offsets decrease uniformly. For the key, every other quartet
    needs the 32-byte adjustment made by the paired constructor. -/
theorem dotRelocation (i odd : Nat) (hi : i < 62) (hp : odd ≤ 1) :
    let key := fun n : Nat => 32*(n/2) + 32 - 16*(n%2) - 4*odd
    let n := 63 - i
    key n + 16*i = key 63 + 32*(i%2) ∧
    48*n + 24*odd + 48*i = 48*63 + 24*odd ∧
    32*n + 32*i = 32*63 := by
  dsimp only
  omega

#print axioms dotWindows
#print axioms dotRelocation


def imageFor (headSize strideBytes level : Nat) (keys splits outputs roots stores : List Nat) :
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
    .let_ "src" (offset "seed" 32)] ++ columnAddresses (level == 87) ++ [
    .exprStmt (.call "mcopy" [.ident "dst",.ident "src",.lit headSize]),
    .assign "dst" (offset "dst" headSize),
    .let_ "templatePtr" (offset "src" headSize),
    .let_ "recordPtr" (offset "src" (headSize+strideBytes)),
    .for_ [.let_ "i" (.lit 0)] (.call "lt" [.ident "i",.lit 62])
      [.assign "i" (offset "i" 2),.assign "dst" (offset "dst" (2*strideBytes)),
       .assign "recordPtr" (offset "recordPtr" 37)] body] ++ inverseTail 0 ++
    -- At levels 44 and 65 all thirteen roots still use the standard patches.
    -- The trailing 26 bytes of the last copy are overwritten by the
    -- literal register schedule, beginning immediately after its root uses.
    (if level != 87 then [.assign "dst" (.call "sub" [.ident "dst",.lit 26])] else []) ++
    (if level != 44 then
      -- Each paired suffix packs two groups together. It is already
      -- compressed with the other literals in the creation image.
      [.exprStmt (.call "mcopy" [.ident "dst",.ident "recordPtr",
        .call "sub" [.call "add" [offset "image" 32,.call "mload" [.ident "image"]],.ident "dst"]])]
     else phaseTail44)


def image44 := imageFor 111 227 44
  [2, 15, 27, 39, 51, 65, 78, 90, 102, 114]
  [8, 21, 33, 45, 57, 71, 84, 96, 108, 120]
  [137, 163, 196, 224] [141, 157, 172, 188, 200, 216]
  [0, 32, 64, 95, 126, 141, 172, 195]

def image65 := imageFor 111 251 65
  [2, 15, 27, 39, 51, 63, 77, 90, 102, 114, 126, 138]
  [8, 21, 33, 45, 57, 69, 83, 96, 108, 120, 132, 144]
  [161, 187, 220, 248] [165, 181, 196, 212, 224, 240]
  [0, 31, 62, 94, 126, 158, 189, 219]

def image87 := imageFor 111 299 87
  [2, 15, 27, 39, 51, 63, 75, 87, 101, 114, 126, 138, 150, 162, 174, 186]
  [8, 21, 33, 45, 57, 69, 81, 93, 107, 120, 132, 144, 156, 168, 180, 192]
  [209, 235, 268, 296] [213, 229, 244, 260, 272, 288]
  [0, 29, 59, 90, 122, 152, 182, 211, 237, 267]


def generateImages (dir : String) : IO Unit := do
  IO.FS.createDirAll dir
  emit dir "image44" (← unwrap image44)
  emit dir "image" (← unwrap image65)
  emit dir "image87" (← unwrap image87)

#eval generateImages "generated"
end Images4487
