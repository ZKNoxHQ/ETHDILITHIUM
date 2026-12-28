/- SPDX-License-Identifier: MIT -/
import MLDSA.Params

/-!
Executable FIPS 202 SHAKE128 and SHAKE256 for the ML-DSA verification model.
Index x + 5*y selects a Keccak lane. Within a lane the first byte is the
least significant byte. The differential test compares this implementation
with Python hashlib on both absorption and squeezing boundaries.
-/

namespace MLDSA
namespace Shake

private def rc : Array UInt64 := #[
  0x0000000000000001, 0x0000000000008082, 0x800000000000808a, 0x8000000080008000,
  0x000000000000808b, 0x0000000080000001, 0x8000000080008081, 0x8000000000008009,
  0x000000000000008a, 0x0000000000000088, 0x0000000080008009, 0x000000008000000a,
  0x000000008000808b, 0x800000000000008b, 0x8000000000008089, 0x8000000000008003,
  0x8000000000008002, 0x8000000000000080, 0x000000000000800a, 0x800000008000000a,
  0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008]

private def rho : Array UInt64 := #[
   0,  1, 62, 28, 27,
  36, 44,  6, 55, 20,
   3, 10, 43, 25, 39,
  41, 45, 15, 21,  8,
  18,  2, 61, 56, 14]

@[inline] private def rol (x n : UInt64) : UInt64 :=
  if n == 0 then x else (x <<< n) ||| (x >>> (64 - n))

private def round (a : Array UInt64) (constant : UInt64) : Array UInt64 := Id.run do
  let mut c := #[]
  for x in [:5] do
    c := c.push (a[x]! ^^^ a[x+5]! ^^^ a[x+10]! ^^^ a[x+15]! ^^^ a[x+20]!)
  let mut b := Array.replicate 25 (0 : UInt64)
  for x in [:5] do
    let d := c[(x+4)%5]! ^^^ rol c[(x+1)%5]! 1
    for y in [:5] do
      let i := x + 5*y
      let j := y + 5*((2*x+3*y)%5)
      b := b.set! j (rol (a[i]! ^^^ d) rho[i]!)
  let mut out := #[]
  for y in [:5] do
    for x in [:5] do
      out := out.push (b[x+5*y]! ^^^ ((~~~b[(x+1)%5+5*y]!) &&& b[(x+2)%5+5*y]!))
  return out.set! 0 (out[0]! ^^^ constant)

private def permute (state : Array UInt64) : Array UInt64 := rc.foldl round state

@[inline] private def inject (state : Array UInt64) (i : Nat) (b : UInt8) : Array UInt64 :=
  let word := i/8
  let mixed := state[word]! ^^^ (b.toUInt64 <<< (8*(i%8)).toUInt64)
  state.set! word mixed

private def padded (rate : Nat) (bytes : List UInt8) : Array UInt64 := Id.run do
  let mut state := Array.replicate 25 (0 : UInt64)
  let mut pos := 0
  for b in bytes do
    state := inject state pos b
    pos := pos + 1
    if pos == rate then
      state := permute state
      pos := 0
  -- Byte-aligned SHAKE suffix and pad10*1. The two bytes overlap
  -- exactly when one rate byte is left, producing 0x9f by XOR.
  state := inject state pos 0x1f
  state := inject state (rate - 1) 0x80
  return state

private def squeeze (rate : Nat) : Nat → Array UInt64 → Array UInt8 → List UInt8
  | 0, _, out => out.toList
  | n+1, state, out =>
    let offset := out.size % rate
    let next := if offset == 0 then permute state else state
    let b := ((next[offset/8]! >>> (8*(offset%8)).toUInt64).toUInt8)
    squeeze rate n next (out.push b)

private theorem squeeze_length (rate n : Nat) (state : Array UInt64) (out : Array UInt8) :
    (squeeze rate n state out).length = out.size + n := by
  induction n generalizing state out with
  | zero => simp [squeeze]
  | succ n ih =>
    rw [squeeze, ih, Array.size_push]
    omega

private def sponge (rate : Nat) (bytes : List UInt8) (outputBytes : Nat) : List UInt8 :=
  squeeze rate outputBytes (padded rate bytes) #[]

private theorem sponge_length (r : Nat) (xs : List UInt8) (n : Nat) :
    (sponge r xs n).length = n := by
  simp [sponge, squeeze_length]

end Shake

def shake128 (bytes : List UInt8) (outputBytes : Nat) : List UInt8 :=
  Shake.sponge 168 bytes outputBytes

def shake256 (bytes : List UInt8) (outputBytes : Nat) : List UInt8 :=
  Shake.sponge 136 bytes outputBytes

theorem shake256_length (bytes : List UInt8) (n : Nat) :
    (shake256 bytes n).length = n :=
  Shake.sponge_length 136 bytes n

end MLDSA
