-- SPDX-License-Identifier: MIT
import L8Bits
import Emit

namespace HintDelta

-- All operands are unrestricted. This also covers arbitrary prefix bytes,
-- inter-byte borrows and wraparound in the EVM SUB and ADD instructions.
theorem orderMask (x y u : BitVec 256) :
    (~~~(x ^^^ (y ^^^ (x-y-u)))) &&& (u-1) =
    ((x ^^^ y) ^^^ (y-x+(u-1))) &&& (u-1) := by
  have h : ~~~(x - y - u) = y - x + (u - 1) := by
    apply BitVec.eq_of_toNat_eq
    simp only [BitVec.toNat_not, BitVec.toNat_sub, BitVec.toNat_add]
    have := x.isLt; have := y.isLt; have := u.isLt
    have h1 : (1 : BitVec 256).toNat = 1 := rfl
    rw [h1]
    omega
  rw [← BitVec.xor_assoc, BitVec.not_xor_right, h]

#print axioms orderMask

-- The linker dispatches only fixed-size hint frames. Defer the order
-- mask until the header has passed. The quotient is unchanged for all
-- three frame lengths and avoids a 32-byte literal.
theorem maskLiteral (size : BitVec 256) (h : size = 116 ∨ size = 93 ∨ size = 115) :
    (~~~size / 255) = BitVec.ofNat 256 ((2^256-1)/255-1) := by
  rcases h with rfl | rfl | rfl <;> decide +kernel

#print axioms maskLiteral
end HintDelta

namespace MLDSA65
open Verity hiding pure bind
open Verity.EVM.Uint256

verity_contract HintHeader where
  storage

  function invalidLanes (counts : Uint256, widths : Uint256, high : Uint256) : Uint256 := do
    return (bitAnd (bitOr counts widths) high)

  function paddingTail (word : Uint256, capacity : Uint256, used : Uint256) : Uint256 := do
    return (bitAnd word (bitNot (shl (sub capacity used) (bitNot 0))))

  -- Check only the active suffix of an unaligned 32-byte window.
  -- orderMask above replaces the complemented subtraction in ordered.
  function badSuffix (x : Uint256, y : Uint256, mask : Uint256, distance : Uint256) : Uint256 := do
    return (shl (sub 256 distance)
      (bitAnd (bitXor (bitXor x y) (add (sub y x) mask)) mask))

end MLDSA65

namespace HintDelta
open Emit Compiler.Yul MLDSA65.Response65 MLDSA65.HintHeader

-- Both a malformed count and nonzero padding reject the signature.
-- Even malformed counts use only fixed CALLDATALOAD offsets, so both
-- tests can run before a single branch. Oversized EVM shifts yield zero.
def header (rows omega : Nat) : Except String (List S × String) := do
  let high := 128*((256^rows-1)/255)
  let load := fun p => YulExpr.call "calldataload" [.lit p]
  let d ← inlineWord widths_model [.ident "counts"]
  let invalid ← inlineWord invalidLanes_model [.ident "counts",.ident "widths",.hex high]
  let tail ← inlineWord paddingTail_model [load omega,.lit (8*omega),.ident "bits"]
  let mut yul := [
    YulStmt.let_ "counts" (.call "shr" [.lit (256-8*rows),load (32+omega)]),
    .let_ "widths" d, .let_ "used" (.call "byte" [.lit 31,.ident "counts"]),
    .let_ "bad" (.call "or" [invalid,.call "gt" [.ident "used",.lit omega]]),
    .let_ "bits" (.call "shl" [.lit 3,.ident "used"]),
    .let_ "pad" (.call "shl" [.ident "bits",load 32])]
  -- [one, counts, widths] stay below the two pending checks. Reuse
  -- the final cumulative count for the capacity and padding tests.
  -- Extract used below the invalid-lane value to avoid a SWAP1.
  let .call "sub" [.ident "counts",.call "shr" [.lit 8,.ident "counts"]] := d
    | throw "unexpected width expression"
  let .call "and" [.call "or" [.ident "counts",.ident "widths"],.hex flags] := invalid
    | throw "unexpected count check"
  let mut code := (← push 1) ++ (← push (32+omega)) ++ "35" ++
    (← push (256-8*rows)) ++ "1c8060081c810381601f1a818317" ++ (← push flags) ++ "16" ++
    (← push omega) ++ "8211179060031b602035811b"
  if omega > 64 then
    let shift := YulExpr.call "mul" [.call "sub" [.ident "bits",.lit 256],
      .call "gt" [.ident "bits",.lit 255]]
    yul := yul ++ [.assign "pad" (.call "or" [.ident "pad",.call "shl" [shift,load 64]])]
    -- Keep bits below the first two words until their OR.
    code := code ++ "604035610100830360ff8411021b17"
  yul := yul ++ [.assign "bad" (.call "or" [.ident "bad",.call "or" [.ident "pad",tail]])]
  let .call "and" [.call "calldataload" [.lit off],.call "not" [.call "shl"
      [.call "sub" [.lit capacity,.ident "bits"],.call "not" [.lit 0]]]] := tail
    | throw "unexpected tail mask"
  code := code ++ "90" ++ (← push capacity) ++ "035f19901b19" ++ (← push off) ++ "35161717"
  return (yul, code)

def generateHints : IO Unit := do
  for (level,rows,omega) in [(44,4,80),(65,6,55),(87,8,75)] do
    let (body,code) ← unwrap (header rows omega)
    let name := "hintHeader" ++ toString level
    emit "generated" name body
    IO.FS.writeFile ("generated/" ++ name ++ ".hex") (code ++ "\n")

#eval generateHints

-- In a short ML-DSA-87 row, the byte containing 8*n selects exactly
-- the last n steps of this table. Target 248 is the final JUMPDEST.
theorem shortRange87 (n : Nat) (hn : n < 32) :
    248 - 8*n = 8*(31-n) ∧ (248 - 8*n) + 8*n = 248 := by omega

theorem shortIndex87 (n i : Nat) (hn : n < 32) (hi : i < n) :
    1 + (31-n) + i = 32-n+i ∧ 32-n+i < 32 := by omega

#print axioms shortRange87
#print axioms shortIndex87

-- The row's order test has already succeeded. Lower the 31 guarded
-- insertions to jump destinations followed by a fixed eight-byte step.
-- The linker keeps [one, counts, widths, mask, x, acc] on the stack.
def shortSteps87 : Except String (List S × String) := do
  let mut code := ""
  let mut yul : List S := [.assign "acc" (.lit 0)]
  for i in [1:32] do
    let bit ← inlineWord oneHot_model [.ident "x",.lit i]
    let .call "shl" [.call "byte" [.lit index,.ident "x"],.lit 1] := bit
      | throw "unexpected one-hot expression"
    unless i == index do throw "unexpected one-hot byte"
    yul := yul ++ [.if_ (.call "gt" [.ident "n",.lit (31-i)])
        [.assign "acc" (.call "or" [.ident "acc",bit])]]
    code := code ++ "5b858260" ++ byteHex index ++ "1a1b17"
  unless code.length == 496 do throw "incorrect short row size"
  return ([.funcDef "shortMask87" ["x","n"] ["acc"] yul], code)

def generateShort87 : IO Unit := do
  let (body,code) ← unwrap shortSteps87
  emit "generated" "shortMask87" body
  IO.FS.writeFile "generated/shortMask87.hex" (code ++ "\n")

#eval generateShort87


-- ML-DSA-44 and 65 share one insertion table across their rows. Lower each
-- short-row check directly. The 87 variant rejects immediately and jumps
-- to an inlined table at finish - distance.
def shortRows (rows : Nat) (inlined : Bool) : Except String (List S × String) := do
  let mut code := ""
  let mut source : List S := []
  for i in [32-rows:32] do
    let bad ← inlineWord badSuffix_model [.ident "x",.ident "y",.ident "mask",.ident "distance"]
    let .call "shl" [.call "sub" [.lit width,.ident "distance"],
        .call "and" [.call "xor" [.call "xor" [.ident "x",.ident "y"],
          .call "add" [.call "sub" [.ident "y",.ident "x"],.ident "mask"]],.ident "mask"]] := bad
      | throw "unexpected suffix check"
    let rowIx ← push i
    if inlined then
      -- [one, counts, distances, mask] -> [..., x, 0, distance, bad].
      code := code ++ "82" ++ rowIx ++ "1a355f83" ++ rowIx ++
        "1a828060081c81810386011818841681" ++ (← push width) ++ "031b\n"
    else
      -- [one, counts, distances, finish, mask, ret] -> [..., x, 0, distance, bad]
      code := code ++ "84" ++ rowIx ++ "1a355f85" ++ rowIx ++
        "1a828060081c81810387011818851681" ++ (← push width) ++ "031b\n"
    source := source ++ [.funcDef ("checkRow" ++ toString (i-(32-rows))) ["counts","distances","mask"]
      ["x","distance","bad"] [
        .assign "x" (.call "calldataload" [.call "byte" [.lit i,.ident "counts"]]),
        .assign "distance" (.call "byte" [.lit i,.ident "distances"]),
        .let_ "y" (.call "shr" [.lit 8,.ident "x"]),
        .assign "bad" bad]]
  return (source,code)

def generateShortRows : IO Unit := do
  for (level,rows) in [(44,4),(65,6),(87,8)] do
    let (body,code) ← unwrap (shortRows rows (level == 87))
    let name := "shortRows" ++ toString level
    emit "generated" name body
    IO.FS.writeFile ("generated/" ++ name ++ ".hex") code

#eval generateShortRows

-- The header has ruled out widths over 75. After the wide-row guard
-- the remaining widths are at most 31 and the jump offsets are aligned.
theorem guarded87 (w : BitVec 64) (h : w &&& 0x8080808080808080 = 0)
    (s : w &&& 0x6060606060606060 = 0) :
    (w <<< 3) &&& 0x0707070707070707 = 0 := by
  rw [L8.and_eq_zero_iff] at h s ⊢
  simp only [L8.allBelow, BitVec.getLsbD_ofNat, BitVec.getLsbD_shiftLeft] at h s ⊢
  simp (config := { decide := true }) only [true_and, false_implies, true_implies, and_true,
    Bool.true_and, Bool.not_false, Bool.false_and, Bool.not_true] at h s ⊢
  simp_all

#print axioms guarded87

end HintDelta
