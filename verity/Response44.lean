-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Response65

/-! ML-DSA-44. Reuse the Verity MULMOD intrinsic and call context.
    Every full input comprises nine 24-bit little-endian triples.
    Four cyclic products place their 216 bits in four 64-bit lanes.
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

  -- In each lane, fields i, i+4, i+8 start at 18, 0, 36 respectively.
  -- Each product operates modulo 2^256-1.
  function scatter (w : Uint256, modulus : Uint256) : Uint256 := do
    let a := bitAnd (fullMulMod (bitAnd w 0x3ffff00000000000003ffff000000000000fc0000000fff00000000)
                       0x100000000000004000000000004000000 modulus)
                    0x3ffff0000000000000000fffffffff
    let b := bitAnd (fullMulMod (bitAnd w 0xfc0000000fff00003f000000000fff000000000000fff00000003f00)
                       0x40000000000001000000000001000000000000000000000000000040 modulus)
                    0x3fffffc00000000000000fffffffc00000000000000000
    let c := bitAnd (fullMulMod (bitAnd w 0xfff000000000fc0000fff00000003f000000000000ffffc000)
                       0x400000000040000000000000000000000000001000000000001000 modulus)
                    0x3ffff000000000000000003fffffff000000000000003f0000000000000000
    let d := bitAnd (fullMulMod (bitAnd w 0xffffc0000000000000ffffc003ffff00000000000000)
                       0x100000000000000000000000000000000400000000000010000000000000 modulus)
                    0xfffffffff00000000000000000000000000000000003ffff000000000
    return (add a (add b (add c d)))

  -- Right-align the final three triples. The lower 36 input bits
  -- need only a truncated product to reach their destination lanes.
  function gatherTail (left : Uint256, mid : Uint256) : Uint256 := do
    let delta := bitAnd (bitXor left mid) 0xff0000ff0000ff
    return (bitXor mid (mul delta 65537))

  function tail4 (w : Uint256, modulus : Uint256) : Uint256 := do
    let a := bitAnd (fullMulMod (bitAnd w 0xfffffffff000000000)
                       0x4000000000010000000000000000000000000000100000000000000000000000 modulus)
                    0xfff000000000000003f000000000003ffff
    let b := bitAnd (mul (bitAnd w 0xfffffffff)
                       0x40000000000100000000000000000000000400000000000)
                    0x3ffff000000000003f000000000000003ffc00000000000000000
    return (add a b)

  -- The first field outside [79, 262065] flips a boundary bit.
  function normFlags (fields : Uint256, bias : Uint256, prior : Uint256) : Uint256 := do
    let high := 0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1
    return (bitOr prior (bitXor (add fields bias) (sub high fields)))

  function unpackForward4 (v : Uint256, lifted : Uint256) : Uint256 := do
    return (sub lifted (bitAnd v 0x3ffff000000000003ffff000000000003ffff000000000003ffff))

end MLDSA44
