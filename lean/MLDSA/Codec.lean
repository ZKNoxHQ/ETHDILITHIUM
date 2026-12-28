/- SPDX-License-Identifier: MIT -/
import MLDSA.Params

namespace MLDSA
abbrev Bytes := List UInt8
abbrev Poly := Nat → Nat

/-- Little endian byte strings for the FIPS coefficient encodings. -/
def little : Bytes → Nat
 | [] => 0
 | b :: rest => 256 * little rest + b.toNat

def big (bs : Bytes) := little bs.reverse

theorem little_inj (a b : Bytes) (hl : a.length = b.length)
    (h : little a = little b) : a = b := by
  induction a generalizing b with
  | nil => simpa using hl.symm
  | cons x xs ih =>
    cases b with
    | nil => simp at hl
    | cons y ys =>
      simp only [little] at h
      have hx := x.toNat_lt
      have hy := y.toNat_lt
      have he : x = y := UInt8.toNat_inj.mp (by omega)
      rw [he, ih ys (by simpa using hl) (by omega)]

theorem big_inj (a b : Bytes) (hl : a.length = b.length)
    (h : big a = big b) : a = b :=
  List.reverse_inj.mp (little_inj _ _ (by simpa using hl) h)

private theorem orXor (a b c d : Nat) :
    (a ^^^ b) ||| (c ^^^ d) = 0 ↔ a = b ∧ c = d := by
  constructor
  · intro h
    have hh (i : Nat) := congrArg (fun n : Nat => n.testBit i) h
    constructor <;> apply Nat.eq_of_testBit_eq <;> intro i <;>
      have t := hh i <;> simp only [Nat.testBit_or, Nat.testBit_xor] at t <;>
      cases ha : a.testBit i <;> cases hb : b.testBit i <;>
      cases hc : c.testBit i <;> cases hd : d.testBit i <;> simp_all
  · rintro ⟨rfl,rfl⟩
    simp

/-- A CALLDATALOAD or MLOAD of a 16-byte suffix also reads 16 bytes
outside the challenge. Their contents can differ arbitrarily. -/
theorem mask_tail (a b spareA spareB : Nat) :
    ((a * 2^128 + spareA % 2^128) ^^^ (b * 2^128 + spareB % 2^128)) >>> 128
     = a ^^^ b := by
  have hh (u v : Nat) : (u * 2^128 + v % 2^128) >>> 128 = u := by
    rw [Nat.shiftRight_eq_div_pow, Nat.mul_comm u, Nat.mul_add_div (by decide),
      Nat.div_eq_of_lt (Nat.mod_lt _ (by decide)), Nat.add_zero]
  have distr (u v : Nat) : (u ^^^ v) >>> 128 = (u >>> 128) ^^^ (v >>> 128) := by
    apply Nat.eq_of_testBit_eq
    intro i
    simp only [Nat.testBit_shiftRight, Nat.testBit_xor]
  rw [distr, hh, hh]

def diffTail (p : Level) (a b spareA spareB : Nat) : Nat :=
  if p = .l65 then
    ((a * 2^128 + spareA % 2^128) ^^^ (b * 2^128 + spareB % 2^128)) >>> 128
  else a ^^^ b

/-- On 44 the second word is empty and its numerical value is zero. -/
def compareWords (p : Level) (a b : Bytes) (spareA spareB : Nat) : Bool :=
  let head := big (a.take 32) ^^^ big (b.take 32)
  let tail := diffTail p (big (a.drop 32)) (big (b.drop 32)) spareA spareB
  decide (head ||| tail = 0)

theorem compareWords_eq (p : Level) (a b : Bytes) (spareA spareB : Nat)
    (hl : a.length = b.length) :
    compareWords p a b spareA spareB = decide (a = b) := by
  have ht (x y : Nat) : diffTail p x y spareA spareB = x ^^^ y := by
    unfold diffTail
    split
    · exact mask_tail _ _ _ _
    · rfl
  apply Bool.eq_iff_iff.mpr
  simp only [compareWords, ht, decide_eq_true_eq, orXor]
  constructor
  · rintro ⟨h₁,h₂⟩
    have e₁ := big_inj _ _ (by simp [hl]) h₁
    have e₂ := big_inj _ _ (by simp [hl]) h₂
    calc
      _ = a.take 32 ++ a.drop 32 := (List.take_append_drop 32 a).symm
      _ = b.take 32 ++ b.drop 32 := by rw [e₁, e₂]
      _ = b := List.take_append_drop 32 b
  · rintro rfl
    exact ⟨rfl, rfl⟩

/-- The bit cursor in the Noble bitsCoder (whole input interpreted little endian). -/
def fieldN (w x i : Nat) := (x / 2^(w*i)) % (2^w)

/-- EVM field after a right shift and mask. Earlier SWAR routing is a
separate obligation, checked against the generated decoder in the tests. -/
def fieldE (w x i : Nat) := (x >>> (w*i)) &&& (2^w - 1)

theorem field_eq (w x i : Nat) : fieldE w x i = fieldN w x i := by
  rw [fieldE, Nat.and_two_pow_sub_one_eq_mod, Nat.shiftRight_eq_div_pow]
  rfl

theorem field_bound (p : Level) (x i : Nat) : fieldN p.zBits x i < 2*p.gamma1 := by
  rw [← (Level.widths p).1]
  exact Nat.mod_lt _ (Nat.pow_pos (by decide))

/-- The two row encoders use the same coefficient order. Coefficients are
placed at successive little-endian bit positions. -/
def emitLE (n x : Nat) : Bytes :=
  (List.range n).map (fun i => UInt8.ofNat (x >>> (8*i)))

def packN (w : Nat) (xs : List Nat) : Nat :=
  xs.foldr (fun a rest => a % 2^w + 2^w * rest) 0

def packE (w : Nat) (xs : List Nat) : Nat :=
  xs.foldr (fun a rest => (rest <<< w) + (a &&& (2^w - 1))) 0

theorem pack_eq (w : Nat) (xs : List Nat) : packE w xs = packN w xs := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    unfold packE packN at *
    rw [List.foldr_cons, List.foldr_cons, ih, Nat.shiftLeft_eq, Nat.and_two_pow_sub_one_eq_mod]
    rw [Nat.add_comm, Nat.mul_comm]

/-- Every encoded cell can be recovered at its exact starting bit. -/
theorem pack_read (w : Nat) (xs : List Nat) (i : Nat) (hi : i < xs.length) :
    fieldN w (packN w xs) i = xs[i] % 2^w := by
  induction xs generalizing i with
  | nil => simp at hi
  | cons x xs ih =>
    have powPos : 0 < 2^w := Nat.pow_pos (by decide)
    have h : packN w (x :: xs) = 2^w * packN w xs + x % 2^w := Nat.add_comm _ _
    cases i with
    | zero => simp [fieldN, h, Nat.mul_add_mod]
    | succ i =>
      have h' : packN w (x::xs) / 2^w = packN w xs := by
        rw [h, Nat.mul_add_div powPos, Nat.div_eq_of_lt (Nat.mod_lt _ powPos), Nat.add_zero]
      rw [fieldN, Nat.mul_succ, Nat.add_comm, Nat.pow_add, ← Nat.div_div_eq_div_mul, h']
      exact ih i (by simpa using hi)
end MLDSA
