/- SPDX-License-Identifier: MIT
   L6c: the word arithmetic of `derive` (src/ZKNOX_mldsa_wire.sol) on a block of SHAKE128 output.

   A rate block is 21 lanes of 64 bits, stored one per word by the helper. `derive` reads three lanes as
   one 192-bit group x = l0 + 2^64 l1 + 2^128 l2 (24 bytes, little-endian), masks the eight 3-byte
   candidates to 23 bits (`m24`), compares them with q in one addition (`over`), and moves the eight
   fields from bits 24t to bits 32t in three rounds (`swar24`), or reads one field `x >> 24t & 0x7fffff`. -/
import MLDSA.KS.Wire.Swar

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire

theorem or_shift (a b k : Nat) (ha : a < 2^k) : a ||| 2^k * b = 2^k * b + a := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_or, Nat.testBit_two_pow_mul_add _ ha]
  by_cases hi : i < k
  · rw [if_pos hi, Nat.testBit_two_pow_mul, decide_eq_false (by omega), Bool.false_and, Bool.or_false]
  · rw [if_neg hi, Nat.testBit_two_pow_mul, Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le ha (Nat.pow_le_pow_right
      (by decide +kernel) (by omega))), decide_eq_true (by omega), Bool.true_and, Bool.false_or]

/-- Three lanes of a group, as the bytecode combines them. -/
theorem group3 (A B C : Nat) (hA : A < 2^64) (hB : B < 2^64) (hC : C < 2^64) :
    wor (wor A (wshl 64 B)) (wshl 128 C) = A + 2^64 * B + 2^128 * C := by
  unfold wor wshl W
  rw [if_pos (by decide +kernel), if_pos (by decide +kernel), Nat.mod_eq_of_lt (by omega), Nat.mod_eq_of_lt (by omega),
    Nat.mul_comm B, Nat.mul_comm C, or_shift A B 64 hA, or_shift _ C 128 (by omega)]
  omega

/-- Field t of a group: the 3-byte candidate t, masked to 23 bits. -/
def cf (x t : Nat) : Nat := x / 2^(24*t) % 2^23

/-- The masked group: the eight candidates at bits 24t. -/
def m24 (x : Nat) : Nat :=
  cf x 0 + 2^24 * cf x 1 + 2^48 * cf x 2 + 2^72 * cf x 3 + 2^96 * cf x 4 + 2^120 * cf x 5 + 2^144 * cf x 6 +
    2^168 * cf x 7

abbrev MASK24 : Nat := 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff

theorem mask24_split : MASK24 = 2^24 * (2^24 * (2^24 * (2^24 * (2^24 * (2^24 * (2^24 * (2^23 - 1) + (2^23 - 1)) +
    (2^23 - 1)) + (2^23 - 1)) + (2^23 - 1)) + (2^23 - 1)) + (2^23 - 1)) + (2^23 - 1) := by decide +kernel

theorem land_low (x w : Nat) : x &&& (2^w - 1) = x % 2^w := Nat.and_two_pow_sub_one_eq_mod x w

theorem and_mask24 (x : Nat) : x &&& MASK24 = m24 x := by
  have l := fun (y : Nat) (B : Nat) => land_split y (2^23 - 1) B 24 (by decide +kernel)
  rw [mask24_split, l, l, l, l, l, l, l, land_low, land_low, land_low, land_low, land_low, land_low, land_low,
    land_low]
  unfold m24 cf
  simp only [Nat.div_div_eq_div_mul, ← Nat.pow_add, Nat.mul_zero, Nat.pow_zero, Nat.div_one]
  simp only [Nat.reducePow, Nat.reduceMul, Nat.reduceAdd]
  omega


theorem cf_lt (x t : Nat) : cf x t < 2^23 := Nat.mod_lt _ (by decide +kernel)

/-! ### Comparison with q: `over` -/

/-- Digits in base 2^w, least significant first. -/
def dig (w : Nat) : List Nat → Nat
  | [] => 0
  | g :: gs => g + 2^w * dig w gs

theorem and_low (x A w : Nat) (hA : A < 2^w) : x &&& A = (x % 2^w) &&& A := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_and, Nat.testBit_and, Nat.testBit_mod_two_pow]
  by_cases hi : i < w
  · rw [decide_eq_true hi, Bool.true_and]
  · rw [decide_eq_false hi, Bool.false_and, Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hA
      (Nat.pow_le_pow_right (by decide +kernel) (by omega))), Bool.and_false, Bool.and_false]

theorem dig_and (w : Nat) : ∀ (gs ms : List Nat), gs.length = ms.length → (∀ g ∈ gs, g < 2^w) →
    (∀ m ∈ ms, m < 2^w) → dig w gs &&& dig w ms = dig w (List.zipWith (· &&& ·) gs ms)
  | [], [], _, _, _ => by simp [dig]
  | g :: gs, m :: ms, hl, hg, hm => by
    have hg0 := hg g (List.mem_cons_self ..)
    have hm0 := hm m (List.mem_cons_self ..)
    have ih := dig_and w gs ms (by simpa using hl) (fun x hx => hg x (List.mem_cons_of_mem _ hx))
      (fun x hx => hm x (List.mem_cons_of_mem _ hx))
    simp only [dig, List.zipWith_cons_cons]
    have e1 : (g + 2^w * dig w gs) / 2^w = dig w gs := by
      rw [Nat.add_comm, Nat.mul_add_div (Nat.two_pow_pos w), Nat.div_eq_of_lt hg0, Nat.add_zero]
    have e2 : (g + 2^w * dig w gs) &&& m = g &&& m := by
      rw [and_low _ m w hm0, Nat.add_comm, Nat.mul_add_mod, Nat.mod_eq_of_lt hg0]
    rw [Nat.add_comm m, land_split _ m _ w hm0, e1, e2, ih]
    omega

theorem dig_zero (w : Nat) : ∀ gs : List Nat, dig w gs = 0 ↔ ∀ g ∈ gs, g = 0
  | [] => by simp [dig]
  | g :: gs => by
    simp only [dig, List.mem_cons, forall_eq_or_imp]
    rw [← dig_zero w gs]
    constructor
    · intro h
      have := Nat.two_pow_pos w
      constructor
      · omega
      · rcases Nat.eq_zero_or_pos (dig w gs) with h1 | h1
        · exact h1
        · have := Nat.mul_le_mul_left (2^w) h1
          omega
    · rintro ⟨h1, h2⟩
      rw [h1, h2]
      simp

theorem m24_dig (x : Nat) : m24 x = dig 24 ((List.range 8).map (cf x)) := by
  simp only [m24, dig, List.range_succ, List.range_zero, List.nil_append, List.map_cons,
    List.map_nil, List.cons_append]
  omega

abbrev C1FFF : Nat := 0x1fff001fff001fff001fff001fff001fff001fff001fff
abbrev OVER : Nat := 0x800000800000800000800000800000800000800000800000

theorem c1fff_dig : C1FFF = dig 24 ((List.range 8).map fun _ => 8191) := by decide +kernel
theorem over_dig : OVER = dig 24 ((List.range 8).map fun _ => 2^23) := by decide +kernel

theorem dig_add8 (f g : Nat → Nat) :
    dig 24 ((List.range 8).map f) + dig 24 ((List.range 8).map g) = dig 24 ((List.range 8).map fun t => f t + g t) := by
  simp only [dig, List.range_succ, List.range_zero, List.nil_append, List.map_cons,
    List.map_nil, List.cons_append]
  omega

theorem and_bit23 (g : Nat) (hg : g < 2^24) : g &&& 2^23 = 0 ↔ g < 2^23 := by
  have e := land_split g 0 1 23 (by decide +kernel)
  rw [Nat.mul_one, Nat.add_zero, Nat.and_zero, Nat.add_zero, Nat.and_one_is_mod] at e
  rw [e]
  omega

theorem zip_map8 (f g : Nat → Nat) (op : Nat → Nat → Nat) :
    List.zipWith op ((List.range 8).map f) ((List.range 8).map g) = (List.range 8).map fun t => op (f t) (g t) := by
  simp [List.range_succ]

/-- **over**: no candidate of the group is rejected, read in bit 23 of each field of `m24 x + 0x1fff…`. -/
theorem over_iff (x : Nat) : (m24 x + C1FFF) &&& OVER = 0 ↔ ∀ t, t < 8 → cf x t < q := by
  rw [m24_dig, c1fff_dig, dig_add8, over_dig, dig_and 24 _ _ (by simp) (by
      intro g hg
      obtain ⟨t, _, rfl⟩ := List.mem_map.mp hg
      have := cf_lt x t
      omega) (by
      intro g hg
      obtain ⟨t, _, rfl⟩ := List.mem_map.mp hg
      decide), zip_map8, dig_zero]
  constructor
  · intro h t ht
    have := (and_bit23 _ (by have := cf_lt x t; omega)).1 (h _ (List.mem_map.mpr ⟨t, List.mem_range.mpr ht, rfl⟩))
    unfold q
    omega
  · intro h g hg
    obtain ⟨t, ht, rfl⟩ := List.mem_map.mp hg
    have := h t (List.mem_range.mp ht)
    apply (and_bit23 _ (by have := cf_lt x t; omega)).2
    unfold q at this
    omega

theorem m24_lt (x : Nat) : m24 x < 2^192 := by
  have := cf_lt x 0; have := cf_lt x 1; have := cf_lt x 2; have := cf_lt x 3
  have := cf_lt x 4; have := cf_lt x 5; have := cf_lt x 6; have := cf_lt x 7
  unfold m24
  omega


/-! ### The three rounds: fields from bits 24t to bits 32t -/

abbrev M1D : Nat := 0x7fffff7fffff7fffff7fffff000000000000000000000000
abbrev M2D : Nat := 0xffffffffffff00000000000000000000ffffffffffff000000000000
abbrev M3D : Nat := 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000

theorem m1d_eq (raw : Nat) : raw &&& M1D = m24 raw &&& (2^96 * (2^96 - 1)) := by
  rw [← and_mask24, Nat.and_assoc]
  congr 1

theorem m2d_split : M2D = 2^128 * (2^48 * (2^48 - 1)) + 2^48 * (2^48 - 1) := by decide +kernel
theorem m3d_split : M3D = 2^64 * (2^64 * (2^64 * (2^24 * (2^24 - 1)) + 2^24 * (2^24 - 1)) + 2^24 * (2^24 - 1)) +
    2^24 * (2^24 - 1) := by decide +kernel

/-- The first round, in the two operand orders of the bytecode. -/
def sw1 (raw : Nat) : Nat := wadd (wmul (wand raw M1D) 0xffffffff) (wand raw MASK24)
def sw1' (raw : Nat) : Nat := wadd (wand raw MASK24) (wmul 0xffffffff (wand M1D raw))

theorem sw1'_eq (raw : Nat) : sw1' raw = sw1 raw := by
  unfold sw1 sw1' wadd wmul wand
  rw [Nat.add_comm, Nat.mul_comm 0xffffffff, Nat.and_comm M1D]

/-- The three rounds on a group. -/
def swar24 (raw : Nat) : Nat := swarStep (swarStep (sw1 raw) M2D 0xffff) M3D 255

section
variable (f0 f1 f2 f3 f4 f5 f6 f7 : Nat)

theorem s24_a1 (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (f0 + 2^24 * f1 + 2^48 * f2 + 2^72 * f3 + 2^96 * f4 + 2^120 * f5 + 2^144 * f6 + 2^168 * f7) / 2^96 % 2^96 =
      f4 + 2^24 * f5 + 2^48 * f6 + 2^72 * f7 := by
  simp only [Nat.reducePow] at *
  omega

theorem s24_a2 (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (2^96 * (f4 + 2^24 * f5 + 2^48 * f6 + 2^72 * f7) * 0xffffffff % 2^256 +
      (f0 + 2^24 * f1 + 2^48 * f2 + 2^72 * f3 + 2^96 * f4 + 2^120 * f5 + 2^144 * f6 + 2^168 * f7)) % 2^256 =
      f0 + 2^24 * f1 + 2^48 * f2 + 2^72 * f3 + 2^128 * (f4 + 2^24 * f5 + 2^48 * f6 + 2^72 * f7) := by
  simp only [Nat.reducePow] at *
  omega

theorem s24_a3 (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (f0 + 2^24 * f1 + 2^48 * f2 + 2^72 * f3 + 2^128 * (f4 + 2^24 * f5 + 2^48 * f6 + 2^72 * f7)) / 2^128 / 2^48 % 2^48
      = f6 + 2^24 * f7 := by
  simp only [Nat.reducePow] at *
  omega

theorem s24_a4 (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (f0 + 2^24 * f1 + 2^48 * f2 + 2^72 * f3 + 2^128 * (f4 + 2^24 * f5 + 2^48 * f6 + 2^72 * f7)) / 2^48 % 2^48
      = f2 + 2^24 * f3 := by
  simp only [Nat.reducePow] at *
  omega

theorem s24_a5 (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    ((2^128 * (2^48 * (f6 + 2^24 * f7)) + 2^48 * (f2 + 2^24 * f3)) * 0xffff % 2^256 +
      (f0 + 2^24 * f1 + 2^48 * f2 + 2^72 * f3 + 2^128 * (f4 + 2^24 * f5 + 2^48 * f6 + 2^72 * f7))) % 2^256 =
      f0 + 2^24 * f1 + 2^64 * (f2 + 2^24 * f3) + 2^128 * (f4 + 2^24 * f5) + 2^192 * (f6 + 2^24 * f7) := by
  simp only [Nat.reducePow] at *
  omega

theorem s24_a6 (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (f0 + 2^24 * f1 + 2^64 * (f2 + 2^24 * f3) + 2^128 * (f4 + 2^24 * f5) + 2^192 * (f6 + 2^24 * f7))
      / 2^64 / 2^64 / 2^64 / 2^24 % 2^24 = f7 := by
  simp only [Nat.reducePow] at *
  omega

theorem s24_a7 (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (f0 + 2^24 * f1 + 2^64 * (f2 + 2^24 * f3) + 2^128 * (f4 + 2^24 * f5) + 2^192 * (f6 + 2^24 * f7))
      / 2^64 / 2^64 / 2^24 % 2^24 = f5 := by
  simp only [Nat.reducePow] at *
  omega

theorem s24_a8 (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (f0 + 2^24 * f1 + 2^64 * (f2 + 2^24 * f3) + 2^128 * (f4 + 2^24 * f5) + 2^192 * (f6 + 2^24 * f7))
      / 2^64 / 2^24 % 2^24 = f3 := by
  simp only [Nat.reducePow] at *
  omega

theorem s24_a9 (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (f0 + 2^24 * f1 + 2^64 * (f2 + 2^24 * f3) + 2^128 * (f4 + 2^24 * f5) + 2^192 * (f6 + 2^24 * f7))
      / 2^24 % 2^24 = f1 := by
  simp only [Nat.reducePow] at *
  omega

theorem s24_a10 (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (2^64 * (2^64 * (2^64 * (2^24 * f7) + 2^24 * f5) + 2^24 * f3) + 2^24 * f1) * 255 +
      (f0 + 2^24 * f1 + 2^64 * (f2 + 2^24 * f3) + 2^128 * (f4 + 2^24 * f5) + 2^192 * (f6 + 2^24 * f7)) < 2^256 := by
  simp only [Nat.reducePow] at *
  omega

theorem s24_a11 (_b0 : f0 < 2^23) (_b1 : f1 < 2^23) (_b2 : f2 < 2^23) (_b3 : f3 < 2^23)
    (_b4 : f4 < 2^23) (_b5 : f5 < 2^23) (_b6 : f6 < 2^23) (_b7 : f7 < 2^23) :
    (2^64 * (2^64 * (2^64 * (2^24 * f7) + 2^24 * f5) + 2^24 * f3) + 2^24 * f1) * 255 < 2^256 := by
  simp only [Nat.reducePow] at *
  omega
end

set_option backward.isDefEq.lazyWhnfCore true in
theorem swar24_eq (raw : Nat) :
    swar24 raw = packN 32 ((List.range 8).map (cf raw)) := by
  have b0 := cf_lt raw 0; have b1 := cf_lt raw 1; have b2 := cf_lt raw 2; have b3 := cf_lt raw 3
  have b4 := cf_lt raw 4; have b5 := cf_lt raw 5; have b6 := cf_lt raw 6; have b7 := cf_lt raw 7
  have hm : wand raw MASK24 = m24 raw := and_mask24 raw
  unfold swar24 sw1 swarStep
  rw [hm]
  rw [show wand raw M1D = raw &&& M1D from rfl, wand, wand]
  rw [m1d_eq, land_range]
  unfold m24
  simp only [packN, List.range_succ, List.range_zero, List.nil_append, List.map_append, List.map_cons,
    List.map_nil, List.foldr_append, List.foldr_cons, List.foldr_nil]
  generalize cf raw 0 = f0 at *
  generalize cf raw 1 = f1 at *
  generalize cf raw 2 = f2 at *
  generalize cf raw 3 = f3 at *
  generalize cf raw 4 = f4 at *
  generalize cf raw 5 = f5 at *
  generalize cf raw 6 = f6 at *
  generalize cf raw 7 = f7 at *
  unfold wadd wmul W
  rw [s24_a1 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7, s24_a2 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7]
  rw [m2d_split, land_split _ _ _ 128 (by decide +kernel), land_range, land_range, s24_a3 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7,
    s24_a4 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7, s24_a5 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7]
  have r := fun z => land_range z 24 24
  rw [m3d_split, land_split _ _ _ 64 (by decide +kernel), land_split _ _ _ 64 (by decide +kernel),
    land_split _ _ _ 64 (by decide +kernel), r, r, r, r, s24_a6 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7,
    s24_a7 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7, s24_a8 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7,
    s24_a9 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7,
    Nat.mod_eq_of_lt (s24_a11 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7),
    Nat.mod_eq_of_lt (s24_a10 _ _ _ _ _ _ _ _ b0 b1 b2 b3 b4 b5 b6 b7)]
  rw [Nat.mod_eq_of_lt (show f0 < 2^32 by omega), Nat.mod_eq_of_lt (show f1 < 2^32 by omega),
    Nat.mod_eq_of_lt (show f2 < 2^32 by omega), Nat.mod_eq_of_lt (show f3 < 2^32 by omega),
    Nat.mod_eq_of_lt (show f4 < 2^32 by omega), Nat.mod_eq_of_lt (show f5 < 2^32 by omega),
    Nat.mod_eq_of_lt (show f6 < 2^32 by omega), Nat.mod_eq_of_lt (show f7 < 2^32 by omega)]
  simp only [Nat.reducePow] at *
  omega

end L6c
