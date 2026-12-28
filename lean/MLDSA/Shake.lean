/- SPDX-License-Identifier: MIT -/
import MLDSA.Params

/-!
Executable FIPS 202 SHAKE128 and SHAKE256 for the ML-DSA verification model.
Index x + 5*y selects a Keccak lane. Within a lane the first byte is the
least significant byte. `MLDSA/Nist/Sponge.lean` proves that these functions
are SHAKE128 and SHAKE256 of the transcription of FIPS 202 in `Fips202.lean`.
The differential test also compares them with Python hashlib on both
absorption and squeezing boundaries.
-/

namespace MLDSA
namespace Shake

def rc : Array UInt64 := #[
  0x0000000000000001, 0x0000000000008082, 0x800000000000808a, 0x8000000080008000,
  0x000000000000808b, 0x0000000080000001, 0x8000000080008081, 0x8000000000008009,
  0x000000000000008a, 0x0000000000000088, 0x0000000080008009, 0x000000008000000a,
  0x000000008000808b, 0x800000000000008b, 0x8000000000008089, 0x8000000000008003,
  0x8000000000008002, 0x8000000000000080, 0x000000000000800a, 0x800000008000000a,
  0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008]

def rho : Array UInt64 := #[
   0,  1, 62, 28, 27,
  36, 44,  6, 55, 20,
   3, 10, 43, 25, 39,
  41, 45, 15, 21,  8,
  18,  2, 61, 56, 14]

@[inline] def rol (x n : UInt64) : UInt64 :=
  if n == 0 then x else (x <<< n) ||| (x >>> (64 - n))

/-- θ, first half: the parity of each column of lanes. -/
def columns (a : Array UInt64) : Array UInt64 :=
  Array.ofFn (n := 5) fun x =>
    a.getD x.val 0 ^^^ a.getD (x.val + 5) 0 ^^^ a.getD (x.val + 10) 0 ^^^
      a.getD (x.val + 15) 0 ^^^ a.getD (x.val + 20) 0

/-- θ, second half: the word added to every lane of column x. -/
def effect (a : Array UInt64) : Array UInt64 :=
  let c := columns a
  Array.ofFn (n := 5) fun x =>
    c.getD ((x.val + 4) % 5) 0 ^^^ rol (c.getD ((x.val + 1) % 5) 0) 1

/-- θ, ρ and π together: lane (X, Y) of the result is lane ((X + 3Y) mod 5, X)
after θ, rotated by its offset. -/
def moved (a : Array UInt64) : Array UInt64 :=
  let d := effect a
  Array.ofFn (n := 25) fun j =>
    let x := (j.val % 5 + 3 * (j.val / 5)) % 5
    let y := j.val % 5
    rol (a.getD (x + 5 * y) 0 ^^^ d.getD x 0) (rho.getD (x + 5 * y) 0)

/-- One round on the 25 lanes: χ on the moved lanes, and the round constant
on lane 0. -/
def round (a : Array UInt64) (constant : UInt64) : Array UInt64 :=
  let b := moved a
  Array.ofFn (n := 25) fun i =>
    let x := i.val % 5
    let y := i.val / 5
    let v := b.getD i.val 0 ^^^
      ((~~~b.getD ((x + 1) % 5 + 5 * y) 0) &&& b.getD ((x + 2) % 5 + 5 * y) 0)
    if i.val = 0 then v ^^^ constant else v

def permute (state : Array UInt64) : Array UInt64 := rc.foldl round state

@[inline] def inject (state : Array UInt64) (i : Nat) (b : UInt8) : Array UInt64 :=
  state.setIfInBounds (i / 8) (state.getD (i / 8) 0 ^^^ (b.toUInt64 <<< (8 * (i % 8)).toUInt64))

/-- Absorb the message one byte at a time, with a permutation after each
full block. Returns the state and the position in the current block. -/
def absorb (rate : Nat) : List UInt8 → Array UInt64 → Nat → Array UInt64 × Nat
  | [], state, pos => (state, pos)
  | b :: bytes, state, pos =>
    if pos + 1 == rate then absorb rate bytes (permute (inject state pos b)) 0
    else absorb rate bytes (inject state pos b) (pos + 1)

/-- The state before the last permutation of the absorbing phase: the message,
then the byte-aligned SHAKE suffix and pad10*1. The two bytes overlap
exactly when one rate byte is left, producing 0x9f by XOR. -/
def padded (rate : Nat) (bytes : List UInt8) : Array UInt64 :=
  let last := absorb rate bytes (Array.replicate 25 (0 : UInt64)) 0
  inject (inject last.1 last.2 0x1f) (rate - 1) 0x80

def squeeze (rate : Nat) : Nat → Array UInt64 → Array UInt8 → List UInt8
  | 0, _, out => out.toList
  | n+1, state, out =>
    let offset := out.size % rate
    let next := if offset == 0 then permute state else state
    let b := ((next.getD (offset / 8) 0 >>> (8 * (offset % 8)).toUInt64).toUInt8)
    squeeze rate n next (out.push b)

theorem squeeze_length (rate n : Nat) (state : Array UInt64) (out : Array UInt8) :
    (squeeze rate n state out).length = out.size + n := by
  induction n generalizing state out with
  | zero => simp [squeeze]
  | succ n ih =>
    rw [squeeze, ih, Array.size_push]
    omega

def sponge (rate : Nat) (bytes : List UInt8) (outputBytes : Nat) : List UInt8 :=
  squeeze rate outputBytes (padded rate bytes) #[]

theorem sponge_length (r : Nat) (xs : List UInt8) (n : Nat) :
    (sponge r xs n).length = n := by
  simp [sponge, squeeze_length]

/-- The bytes already written are a prefix of the output. -/
theorem squeeze_prefix (rate : Nat) : ∀ (n : Nat) (state : Array UInt64) (out : Array UInt8),
    out.toList <+: squeeze rate n state out
  | 0, _, out => by simp [squeeze]
  | n + 1, state, out => by
    rw [squeeze]
    refine List.IsPrefix.trans ?_ (squeeze_prefix rate n _ (out.push _))
    rw [Array.toList_push]
    exact List.prefix_append _ _

/-- Asking for fewer bytes gives the first bytes of the longer output. -/
theorem squeeze_take (rate : Nat) : ∀ (n m : Nat) (state : Array UInt64) (out : Array UInt8),
    n ≤ m → (squeeze rate m state out).take (out.size + n) = squeeze rate n state out
  | 0, m, state, out, _ => by
    obtain ⟨t, ht⟩ := squeeze_prefix rate m state out
    rw [← ht, squeeze, Nat.add_zero, ← Array.length_toList, List.take_left']
    rfl
  | n + 1, 0, _, _, h => by omega
  | n + 1, m + 1, state, out, h => by
    rw [squeeze, squeeze]
    have ih := squeeze_take rate n m
      (if out.size % rate == 0 then permute state else state)
      (out.push (((if out.size % rate == 0 then permute state else state).getD (out.size % rate / 8) 0 >>>
        (8 * (out.size % rate % 8)).toUInt64).toUInt8)) (by omega)
    rw [Array.size_push] at ih
    rw [show out.size + (n + 1) = out.size + 1 + n by omega]
    exact ih

end Shake

def shake128 (bytes : List UInt8) (outputBytes : Nat) : List UInt8 :=
  Shake.sponge 168 bytes outputBytes

def shake256 (bytes : List UInt8) (outputBytes : Nat) : List UInt8 :=
  Shake.sponge 136 bytes outputBytes

theorem shake256_length (bytes : List UInt8) (n : Nat) :
    (shake256 bytes n).length = n :=
  Shake.sponge_length 136 bytes n

theorem shake128_length (bytes : List UInt8) (n : Nat) :
    (shake128 bytes n).length = n :=
  Shake.sponge_length 168 bytes n

/-- SHAKE128 as an output stream: a shorter request is a prefix of a longer one. -/
theorem shake128_take (bytes : List UInt8) (n m : Nat) (h : n ≤ m) :
    (shake128 bytes m).take n = shake128 bytes n := by
  have := Shake.squeeze_take 168 n m (Shake.padded 168 bytes) #[] h
  simpa [shake128, Shake.sponge] using this

/-- SHAKE256 as an output stream: a shorter request is a prefix of a longer one. -/
theorem shake256_take (bytes : List UInt8) (n m : Nat) (h : n ≤ m) :
    (shake256 bytes m).take n = shake256 bytes n := by
  have := Shake.squeeze_take 136 n m (Shake.padded 136 bytes) #[] h
  simpa [shake256, Shake.sponge] using this

end MLDSA
