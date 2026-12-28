/- SPDX-License-Identifier: MIT
   The routing of eight 23-bit fields into 32-bit lanes, as the wire front end computes it.

   `unpack23` and the explicit polynomials of `_expand` read a group of 23 bytes as the word
   `x = calldataload(ptr) >> 72` (a big-endian integer of 184 bits, field t at bits 23t) and write
   three rounds that move half of the fields up by 36, 18 and 9 bits:

       x := add(x, mul(and(x, M1), 0xfffffffff))
       x := add(x, mul(and(x, M2), 0x3ffff))
       x := add(x, mul(and(x, M3), 0x1ff))

   `swar23` is this computation in the order of the operands of the bytecode (Wire/Code.lean), and
   `swar23_eq` states its result: field t of x at bits 32t, the word that `Key.serializePoly` writes for
   eight coefficients. No bit-blasting: the masks are split into ranges of bits (`land_split`), and the
   arithmetic of the three rounds is linear with division and remainder by constants (`omega`). -/
import MLDSA.KS.Arith
import MLDSA.Codec

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS

theorem land_split (x A B i : Nat) (hA : A < 2^i) :
    x &&& (2^i * B + A) = 2^i * (x / 2^i &&& B) + (x &&& A) := by
  have hxA : x &&& A < 2^i := Nat.and_lt_two_pow x hA
  apply Nat.eq_of_testBit_eq
  intro j
  rw [Nat.testBit_and, Nat.testBit_two_pow_mul_add _ hA, Nat.testBit_two_pow_mul_add _ hxA]
  by_cases hj : j < i
  · rw [if_pos hj, if_pos hj, Nat.testBit_and]
  · rw [if_neg hj, if_neg hj, Nat.testBit_and, Nat.testBit_div_two_pow, Nat.sub_add_cancel (by omega)]

theorem land_range (x a w : Nat) : x &&& (2^a * (2^w - 1)) = 2^a * (x / 2^a % 2^w) := by
  have := land_split x 0 (2^w - 1) a (Nat.two_pow_pos a)
  rw [Nat.add_zero, Nat.and_zero, Nat.add_zero, Nat.and_two_pow_sub_one_eq_mod] at this
  exact this

/-- The masks and multipliers of the three rounds. -/
abbrev M1 : Nat := 0xfffffffffffffffffffffff00000000000000000000000
abbrev M2 : Nat := 0x0fffffffffffc00000000000000000000fffffffffffc00000000000
abbrev M3 : Nat := 0x3fffff80000000003fffff80000000003fffff80000000003fffff800000

/-- One round, with the operands in the order of the bytecode (top of the stack first). -/
def swarStep (x M c : Nat) : Nat := wadd (wmul (wand x M) c) x

/-- One round with its operands in any of the orders that the compiler emits: `o1` puts the product
    first in the addition, `o2` the mask term first in the product, `o3` x first in the mask term. -/
def swo (o1 o2 o3 : Bool) (x M c : Nat) : Nat :=
  if o1 then wadd (if o2 then wmul (if o3 then wand x M else wand M x) c else wmul c (if o3 then wand x M else wand M x)) x
  else wadd x (if o2 then wmul (if o3 then wand x M else wand M x) c else wmul c (if o3 then wand x M else wand M x))

theorem swo_eq (o1 o2 o3 : Bool) (x M c : Nat) : swo o1 o2 o3 x M c = swarStep x M c := by
  have h1 : ∀ a b, wadd a b = wadd b a := fun a b => by unfold wadd; rw [Nat.add_comm]
  have h2 : ∀ a b, wmul a b = wmul b a := fun a b => by unfold wmul; rw [Nat.mul_comm]
  have h3 : ∀ a b, wand a b = wand b a := fun a b => by unfold wand; rw [Nat.and_comm]
  unfold swo swarStep
  cases o1 <;> cases o2 <;> cases o3 <;> simp only [Bool.false_eq_true, if_true, if_false, h1 x, h2 c, h3 M]

/-- The three rounds. -/
def swar23 (x : Nat) : Nat := swarStep (swarStep (swarStep x M1 0xfffffffff) M2 0x3ffff) M3 0x1ff

theorem m1_split : M1 = 2^92 * (2^92 - 1) := by decide +kernel
theorem m2_split : M2 = 2^128 * (2^46 * (2^46 - 1)) + 2^46 * (2^46 - 1) := by decide +kernel
theorem m3_split : M3 = 2^64 * (2^64 * (2^64 * (2^23 * (2^23 - 1)) + 2^23 * (2^23 - 1)) + 2^23 * (2^23 - 1)) +
    2^23 * (2^23 - 1) := by decide +kernel

/-- The word of eight 23-bit fields of x, field t at bits 32t. -/
def lanes23 (x : Nat) : Nat :=
  x % 2^23 + 2^32 * (x / 2^23 % 2^23) + 2^64 * (x / 2^46 % 2^23) + 2^96 * (x / 2^69 % 2^23) +
    2^128 * (x / 2^92 % 2^23) + 2^160 * (x / 2^115 % 2^23) + 2^192 * (x / 2^138 % 2^23) +
    2^224 * (x / 2^161 % 2^23)

/-! The three rounds on eight fields f0..f7 < 2^23 (linear arithmetic with division by constants). -/

theorem swar_a1 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (f0 + 2^23 * f1 + 2^46 * f2 + 2^69 * f3 + 2^92 * f4 + 2^115 * f5 + 2^138 * f6 + 2^161 * f7) / 2^92 % 2^92 = (f4 + 2^23 * f5 + 2^46 * f6 + 2^69 * f7) := by
  simp only [Nat.reducePow] at *
  omega

theorem swar_a2 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (2^92 * (f4 + 2^23 * f5 + 2^46 * f6 + 2^69 * f7) * 0xfffffffff % 2^256 + (f0 + 2^23 * f1 + 2^46 * f2 + 2^69 * f3 + 2^92 * f4 + 2^115 * f5 + 2^138 * f6 + 2^161 * f7)) % 2^256 = (f0 + 2^23 * f1 + 2^46 * f2 + 2^69 * f3 + 2^128 * (f4 + 2^23 * f5 + 2^46 * f6 + 2^69 * f7)) := by
  simp only [Nat.reducePow] at *
  omega

theorem swar_a3 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (f0 + 2^23 * f1 + 2^46 * f2 + 2^69 * f3 + 2^128 * (f4 + 2^23 * f5 + 2^46 * f6 + 2^69 * f7)) / 2^128 / 2^46 % 2^46 = f6 + 2^23 * f7 := by
  simp only [Nat.reducePow] at *
  omega

theorem swar_a4 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (f0 + 2^23 * f1 + 2^46 * f2 + 2^69 * f3 + 2^128 * (f4 + 2^23 * f5 + 2^46 * f6 + 2^69 * f7)) / 2^46 % 2^46 = f2 + 2^23 * f3 := by
  simp only [Nat.reducePow] at *
  omega

theorem swar_a5 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    ((2^128 * (2^46 * (f6 + 2^23 * f7)) + 2^46 * (f2 + 2^23 * f3)) * 0x3ffff % 2^256 + (f0 + 2^23 * f1 + 2^46 * f2 + 2^69 * f3 + 2^128 * (f4 + 2^23 * f5 + 2^46 * f6 + 2^69 * f7))) % 2^256 = (f0 + 2^23 * f1 + 2^64 * (f2 + 2^23 * f3) + 2^128 * (f4 + 2^23 * f5) + 2^192 * (f6 + 2^23 * f7)) := by
  simp only [Nat.reducePow] at *
  omega

theorem swar_a6 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (f0 + 2^23 * f1 + 2^64 * (f2 + 2^23 * f3) + 2^128 * (f4 + 2^23 * f5) + 2^192 * (f6 + 2^23 * f7)) / 2^64 / 2^64 / 2^64 / 2^23 % 2^23 = f7 := by
  simp only [Nat.reducePow] at *
  omega

theorem swar_a7 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (f0 + 2^23 * f1 + 2^64 * (f2 + 2^23 * f3) + 2^128 * (f4 + 2^23 * f5) + 2^192 * (f6 + 2^23 * f7)) / 2^64 / 2^64 / 2^23 % 2^23 = f5 := by
  simp only [Nat.reducePow] at *
  omega

theorem swar_a8 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (f0 + 2^23 * f1 + 2^64 * (f2 + 2^23 * f3) + 2^128 * (f4 + 2^23 * f5) + 2^192 * (f6 + 2^23 * f7)) / 2^64 / 2^23 % 2^23 = f3 := by
  simp only [Nat.reducePow] at *
  omega

theorem swar_a9 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (f0 + 2^23 * f1 + 2^64 * (f2 + 2^23 * f3) + 2^128 * (f4 + 2^23 * f5) + 2^192 * (f6 + 2^23 * f7)) / 2^23 % 2^23 = f1 := by
  simp only [Nat.reducePow] at *
  omega

theorem swar_a10 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (2^64 * (2^64 * (2^64 * (2^23 * f7) + 2^23 * f5) + 2^23 * f3) + 2^23 * f1) * 0x1ff < 2^256 := by
  simp only [Nat.reducePow] at *
  omega

theorem swar_a11 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (2^64 * (2^64 * (2^64 * (2^23 * f7) + 2^23 * f5) + 2^23 * f3) + 2^23 * f1) * 0x1ff + (f0 + 2^23 * f1 + 2^64 * (f2 + 2^23 * f3) + 2^128 * (f4 + 2^23 * f5) + 2^192 * (f6 + 2^23 * f7)) < 2^256 := by
  simp only [Nat.reducePow] at *
  omega

theorem round1 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (b0 : f0 < 2^23) (b1 : f1 < 2^23) (b2 : f2 < 2^23) (b3 : f3 < 2^23)
    (b4 : f4 < 2^23) (b5 : f5 < 2^23) (b6 : f6 < 2^23) (b7 : f7 < 2^23) :
    swarStep (f0 + 2^23 * f1 + 2^46 * f2 + 2^69 * f3 + 2^92 * f4 + 2^115 * f5 + 2^138 * f6 + 2^161 * f7) M1 0xfffffffff = (f0 + 2^23 * f1 + 2^46 * f2 + 2^69 * f3 + 2^128 * (f4 + 2^23 * f5 + 2^46 * f6 + 2^69 * f7)) := by
  unfold swarStep wadd wmul wand W
  rw [m1_split, land_range, swar_a1 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7, swar_a2 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7]

theorem round2 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (b0 : f0 < 2^23) (b1 : f1 < 2^23) (b2 : f2 < 2^23) (b3 : f3 < 2^23)
    (b4 : f4 < 2^23) (b5 : f5 < 2^23) (b6 : f6 < 2^23) (b7 : f7 < 2^23) :
    swarStep (f0 + 2^23 * f1 + 2^46 * f2 + 2^69 * f3 + 2^128 * (f4 + 2^23 * f5 + 2^46 * f6 + 2^69 * f7)) M2 0x3ffff = (f0 + 2^23 * f1 + 2^64 * (f2 + 2^23 * f3) + 2^128 * (f4 + 2^23 * f5) + 2^192 * (f6 + 2^23 * f7)) := by
  unfold swarStep wadd wmul wand W
  rw [m2_split, land_split _ _ _ 128 (by decide +kernel), land_range, land_range, swar_a3 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7, swar_a4 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7,
    swar_a5 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7]

theorem round3 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (b0 : f0 < 2^23) (b1 : f1 < 2^23) (b2 : f2 < 2^23) (b3 : f3 < 2^23)
    (b4 : f4 < 2^23) (b5 : f5 < 2^23) (b6 : f6 < 2^23) (b7 : f7 < 2^23) :
    swarStep (f0 + 2^23 * f1 + 2^64 * (f2 + 2^23 * f3) + 2^128 * (f4 + 2^23 * f5) + 2^192 * (f6 + 2^23 * f7)) M3 0x1ff = (f0 + 2^32 * f1 + 2^64 * f2 + 2^96 * f3 + 2^128 * f4 + 2^160 * f5 + 2^192 * f6 + 2^224 * f7) := by
  unfold swarStep wadd wmul wand W
  have r := fun z => land_range z 23 23
  rw [m3_split, land_split _ _ _ 64 (by decide +kernel), land_split _ _ _ 64 (by decide +kernel),
    land_split _ _ _ 64 (by decide +kernel), r, r, r, r, swar_a6 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7, swar_a7 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7, swar_a8 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7, swar_a9 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7,
    Nat.mod_eq_of_lt (swar_a10 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7), Nat.mod_eq_of_lt (swar_a11 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7)]
  simp only [Nat.reducePow] at *
  omega

theorem swar23_lanes (x : Nat) (hx : x < 2^184) : swar23 x = lanes23 x := by
  have hdec : x = x % 2^23 + 2^23 * (x / 2^23 % 2^23) + 2^46 * (x / 2^46 % 2^23) + 2^69 * (x / 2^69 % 2^23) +
      2^92 * (x / 2^92 % 2^23) + 2^115 * (x / 2^115 % 2^23) + 2^138 * (x / 2^138 % 2^23) +
      2^161 * (x / 2^161 % 2^23) := by omega
  unfold lanes23
  have b0 := Nat.mod_lt x (Nat.two_pow_pos 23)
  have b1 := Nat.mod_lt (x / 2^23) (Nat.two_pow_pos 23)
  have b2 := Nat.mod_lt (x / 2^46) (Nat.two_pow_pos 23)
  have b3 := Nat.mod_lt (x / 2^69) (Nat.two_pow_pos 23)
  have b4 := Nat.mod_lt (x / 2^92) (Nat.two_pow_pos 23)
  have b5 := Nat.mod_lt (x / 2^115) (Nat.two_pow_pos 23)
  have b6 := Nat.mod_lt (x / 2^138) (Nat.two_pow_pos 23)
  have b7 := Nat.mod_lt (x / 2^161) (Nat.two_pow_pos 23)
  generalize x % 2^23 = f0 at *
  generalize x / 2^23 % 2^23 = f1 at *
  generalize x / 2^46 % 2^23 = f2 at *
  generalize x / 2^69 % 2^23 = f3 at *
  generalize x / 2^92 % 2^23 = f4 at *
  generalize x / 2^115 % 2^23 = f5 at *
  generalize x / 2^138 % 2^23 = f6 at *
  generalize x / 2^161 % 2^23 = f7 at *
  subst hdec
  unfold swar23
  rw [round1 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7, round2 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7, round3 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7]

set_option maxRecDepth 100000 in
set_option maxHeartbeats 2000000 in
/-- The result as the packing of the eight fields (`Key.serializePoly` writes `packE 32`). -/
theorem swar23_eq (x : Nat) (hx : x < 2^184) :
    swar23 x = packE 32 ((List.range 8).map fun j => fieldN 23 x j) := by
  rw [swar23_lanes x hx, pack_eq]
  simp only [List.range_succ, List.range_zero, List.nil_append, List.map_append, List.map_cons, List.map_nil,
    List.cons_append, packN, List.foldr, fieldN, lanes23]
  omega

end MLDSA.KS.Wire
