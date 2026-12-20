-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Response65

/-! ML-DSA-44. Reuse the Verity MULMOD intrinsic and call context.
    Every full input comprises nine 24-bit little-endian triples.
    Three cyclic products and one truncated product place their 216 bits in four 64-bit lanes.
    See check_packed44.py for coverage and carry checks on each mask. -/
namespace MLDSA44
open Verity hiding pure bind
open Verity.EVM.Uint256
open MLDSA65

verity_contract Response44 where
  storage

  -- Two overlapping loads are two bytes apart. Exchange the end bytes
  -- of each triple. Four bytes above and one below the triples are ignored.
  function gather (left : Uint256, mid : Uint256) : Uint256 := do
    let delta := bitAnd (bitXor left mid) 0xff0000ff0000ff0000ff0000ff0000ff0000ff0000ff0000ff00
    return (bitXor mid (mul delta 65537))

  -- In each lane, fields i, i+4, i+8 start at 26, 0, 44 respectively.
  -- This permutation lets d use MUL. Only a, b and c wrap at 256 bits.
  function scatter (w : Uint256, modulus : Uint256) : Uint256 := do
    let a := bitAnd (fullMulMod (bitAnd w 0xffffff00000000000003fffffff000000000000000000fff00000000)
                       0x100000000000400000000000000001000 modulus)
                    0xfff3ffc0000fc00000000000ffffc03ffff
    let b := bitAnd (fullMulMod (bitAnd w 0xffffff000000000000000fffffffc000000000000000003f00)
                       0x40000000000100000000000000000400000000000000000000000000 modulus)
                    0x3ffff3f00003ffc00000000000fff0003ffc00000000000000000
    let c := bitAnd (fullMulMod (bitAnd w 0xfc000000000000000003fffffff00000000000)
                       0x10000000000000000040000000000100000000000000000000000000000000 modulus)
                    0xfff00000000000000000000000003f3ffff00000000000
    let d := bitAnd (mul (bitAnd w 0xffffff00000000000000003ffc0000000000ffffc000)
                       0x40000000000000000000000000000000000000001000000400004000)
                    0x3ffffffffc00000000000fc00003f0000003f000000000000000000000000000
    return (add a (add b (add c d)))

  -- CALLDATALOAD at byte 573 of a 582-byte input gives the last nine
  -- bytes and 184 zero bits. A second copy sits 172 bits below them.
  function gatherTail (word : Uint256) : Uint256 := do
    return (bitOr word (shr 172 word))

  -- The two masks below jointly select one copy of each input bit.
  function tail4 (w : Uint256, modulus : Uint256) : Uint256 := do
    let a := bitAnd (fullMulMod (bitAnd w 0xff0000ffff0000000000000000000000000000000ff0003000000000000000)
                       0x100000001000100000000000400000000000000000000001000000 modulus)
                    0xfff000000000003c000000000000003ffff
    let b := bitAnd (mul (bitAnd w 0xff0000000000000000000000000000000fcff0000ff00ff000)
                       0x400000004000000000010000000000000000000000040004)
                    0x3ffff000000000003f0000000000000003fff0000000000000000
    return (add a b)

  -- The first field outside [79, 262065] flips a boundary bit.
  function normFlags (fields : Uint256, bias : Uint256, prior : Uint256) : Uint256 := do
    let high := 0x3ffb1ffec403ffb13ffb1ffec403ffb13ffb1ffec403ffb13ffb1ffec403ffb1
    return (bitOr prior (bitXor (add fields bias) (sub high fields)))

  function unpackForward4 (v : Uint256, lifted : Uint256) : Uint256 := do
    return (sub lifted (bitAnd v 0x3ffff000000000003ffff000000000003ffff000000000003ffff))

end MLDSA44
