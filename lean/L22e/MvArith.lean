/- SPDX-License-Identifier: MIT
   L22e: generic word arithmetic of `_matvecRowDotMem` (ZKNOX_ethdilithium): key-word masks, lane products, the
   offset accumulators, the lane split into sums and differences, and the four reductions of an output word.
   Every lemma is stated on abstract lanes; the generated pieces (L21d/PMv.lean) are instances. -/
import MLDSA.KS.Inv.Swar
import MLDSA.KS.Inv.Read
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS MLDSA.KS.Inv

/-- Three 64-bit lanes (lane 3 zero). -/
def T3 (a b c : Nat) : Nat := a + 2 ^ 64 * b + 2 ^ 128 * c

/-- A key word: eight 32-bit fields (the compact key layout). -/
def kw8 (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) : Nat :=
  f0 + 2 ^ 32 * f1 + 2 ^ 64 * f2 + 2 ^ 96 * f3 + 2 ^ 128 * f4 + 2 ^ 160 * f5 + 2 ^ 192 * f6 + 2 ^ 224 * f7

theorem two64sq : (2 : Nat) ^ 64 * 2 ^ 64 = 2 ^ 128 := by decide

theorem mul_lt32 (a b : Nat) (ha : a < 2 ^ 32) (hb : b < 2 ^ 32) : a * b < 2 ^ 64 :=
  Nat.lt_of_lt_of_le (Nat.mul_lt_mul'' ha hb) (by decide)

/-! ## Products of lane pairs -/

theorem prodE (a b f g : Nat) (ha : a < 2 ^ 32) (hb : b < 2 ^ 32) (hf : f < 2 ^ 32) (hg : g < 2 ^ 32) :
    wmul (a + 2 ^ 64 * b) (f + 2 ^ 64 * g) = T3 (a * f) (a * g + b * f) (b * g) := by
  unfold wmul W T3
  rw [expand2, two64sq]
  have h1 := mul_lt32 a f ha hf
  have h2 := mul_lt32 a g ha hg
  have h3 := mul_lt32 b f hb hf
  have h4 := mul_lt32 b g hb hg
  omega

theorem prodO (a b f g : Nat) (ha : a < 2 ^ 32) (hb : b < 2 ^ 32) (hf : f < 2 ^ 32) (hg : g < 2 ^ 32) :
    wmul (a + 2 ^ 64 * b) (2 ^ 32 * (f + 2 ^ 64 * g)) = 2 ^ 32 * T3 (a * f) (a * g + b * f) (b * g) := by
  unfold wmul W T3
  rw [Nat.mul_left_comm, expand2, two64sq]
  have h1 := mul_lt32 a f ha hf
  have h2 := mul_lt32 a g ha hg
  have h3 := mul_lt32 b f hb hf
  have h4 := mul_lt32 b g hb hg
  omega

theorem addT (a0 a1 a2 b0 b1 b2 : Nat) (h0 : a0 + b0 < 2 ^ 64) (h1 : a1 + b1 < 2 ^ 64) (h2 : a2 + b2 < 2 ^ 64) :
    wadd (T3 a0 a1 a2) (T3 b0 b1 b2) = T3 (a0 + b0) (a1 + b1) (a2 + b2) := by
  unfold wadd W T3; omega

theorem addT32 (a0 a1 a2 b0 b1 b2 : Nat) (h0 : a0 + b0 < 2 ^ 64) (h1 : a1 + b1 < 2 ^ 64) (h2 : a2 + b2 < 2 ^ 64) :
    wadd (2 ^ 32 * T3 a0 a1 a2) (2 ^ 32 * T3 b0 b1 b2) = 2 ^ 32 * T3 (a0 + b0) (a1 + b1) (a2 + b2) := by
  unfold wadd W T3; omega

theorem wsub_le (X Y : Nat) (hY : Y ≤ X) (hX : X < 2 ^ 256) : wsub X Y = X - Y := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt (show Y < 2 ^ 256 by omega),
    show X + (2 ^ 256 - Y) = (X - Y) + 2 ^ 256 * 1 by omega, Nat.add_mul_mod_self_left,
    Nat.mod_eq_of_lt (by omega)]

theorem wadd_lt (X Y : Nat) (h : X + Y < 2 ^ 256) : wadd X Y = X + Y := by
  unfold wadd W; exact Nat.mod_eq_of_lt h

theorem wsub_add (D X Y : Nat) (hY : Y ≤ X) (h : D + X < 2 ^ 256) : wadd D (wsub X Y) = D + X - Y := by
  rw [wsub_le X Y hY (by omega), wadd_lt _ _ (by omega)]; omega

/-- `D + (X − Y)` in words, whenever `Y ≤ D + X` and no wrap of the result. -/
theorem wsub_off (D X Y : Nat) (hY : Y < 2 ^ 256) (hX : X < 2 ^ 256) (h : Y ≤ D + X) (h2 : D + X - Y < 2 ^ 256) :
    wadd D (wsub X Y) = D + X - Y := by
  unfold wadd wsub W
  rewrite [Nat.mod_eq_of_lt hY, Nat.add_mod_mod, show D + (X + (2 ^ 256 - Y)) = (D + X - Y) + 2 ^ 256 * 1 by omega,
    Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt h2]
  rfl

/-- `D + X − Y` with lane-wise nonnegative results. -/
theorem offT (d0 d1 d2 x0 x1 x2 y0 y1 y2 : Nat) (h0 : y0 ≤ d0 + x0) (h1 : y1 ≤ d1 + x1) (h2 : y2 ≤ d2 + x2)
    (l0 : d0 + x0 < 2 ^ 64) (l1 : d1 + x1 < 2 ^ 64) (l2 : d2 + x2 < 2 ^ 64) (m0 : y0 < 2 ^ 64) (m1 : y1 < 2 ^ 64)
    (m2 : y2 < 2 ^ 64) :
    wadd (T3 d0 d1 d2) (wsub (T3 x0 x1 x2) (T3 y0 y1 y2)) = T3 (d0 + x0 - y0) (d1 + x1 - y1) (d2 + x2 - y2) := by
  rewrite [wsub_off _ _ _ (by unfold T3; omega) (by unfold T3; omega) (by unfold T3; omega) (by unfold T3; omega)]
  unfold T3; omega

theorem offT32 (d0 d1 d2 x0 x1 x2 y0 y1 y2 : Nat) (h0 : y0 ≤ d0 + x0) (h1 : y1 ≤ d1 + x1) (h2 : y2 ≤ d2 + x2)
    (l0 : d0 + x0 < 2 ^ 64) (l1 : d1 + x1 < 2 ^ 64) (l2 : d2 + x2 < 2 ^ 64) (m0 : y0 < 2 ^ 64) (m1 : y1 < 2 ^ 64)
    (m2 : y2 < 2 ^ 64) :
    wadd (2 ^ 32 * T3 d0 d1 d2) (wsub (2 ^ 32 * T3 x0 x1 x2) (2 ^ 32 * T3 y0 y1 y2)) =
      2 ^ 32 * T3 (d0 + x0 - y0) (d1 + x1 - y1) (d2 + x2 - y2) := by
  rewrite [wsub_off _ _ _ (by unfold T3; omega) (by unfold T3; omega) (by unfold T3; omega) (by unfold T3; omega)]
  unfold T3; omega

/-- The difference branch: `BIAS + e − o` on the two 128-bit lanes. -/
theorem biasT (d x0 x2 y0 y2 : Nat) (h0 : y0 ≤ d + x0) (h2 : y2 ≤ d + x2) (l0 : d + x0 < 2 ^ 64)
    (l2 : d + x2 < 2 ^ 64) (m0 : y0 < 2 ^ 64) (m2 : y2 < 2 ^ 64) :
    wadd (T3 d 0 d) (wsub (T3 x0 0 x2) (T3 y0 0 y2)) = T3 (d + x0 - y0) 0 (d + x2 - y2) := by
  have e := offT d 0 d x0 0 x2 y0 0 y2 h0 (by omega) h2 l0 (by omega) l2 m0 (by omega) m2
  rewrite [e]; rfl

/-! ## Constants -/

def DOFF : Nat := T3 (q * 2 ^ 23) (2 ^ 48) (q * 2 ^ 23)
def BIAS : Nat := T3 (q * 2 ^ 26) 0 (q * 2 ^ 26)

theorem doffe_eq : (0x3ff000800000000100000000000000003ff000800000 : Nat) = DOFF := by
  unfold DOFF T3 q; decide
theorem doffo_eq : (0x3ff000800000000100000000000000003ff00080000000000000 : Nat) = 2 ^ 32 * DOFF := by
  unfold DOFF T3 q; decide
theorem bias_eq : (0x1ff800400000000000000000000000001ff8004000000 : Nat) = BIAS := by
  unfold BIAS T3 q; decide

/-! ## Key-word masks -/

theorem and_lo32 (a b : Nat) (ha : a < 2 ^ 32) (hb : b < 2 ^ 32) : (a + 2 ^ 32 * b) &&& 0xffffffff = a := by
  rw [and_lo]; omega

theorem and_hi32 (a b : Nat) (ha : a < 2 ^ 32) (hb : b < 2 ^ 32) :
    (a + 2 ^ 32 * b) &&& 0xffffffff00000000 = 2 ^ 32 * b := by
  rw [and_hi _ (by omega)]; omega

/-- The key word with its fields regrouped in 64-bit lanes. -/
theorem kw8_lanes (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) :
    kw8 f0 f1 f2 f3 f4 f5 f6 f7 =
      (f0 + 2 ^ 32 * f1) + 2 ^ 64 * ((f2 + 2 ^ 32 * f3) + 2 ^ 64 * ((f4 + 2 ^ 32 * f5) + 2 ^ 64 * (f6 + 2 ^ 32 * f7))) := by
  unfold kw8; omega

theorem kw8_shr (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (h0 : f0 < 2 ^ 32) (h1 : f1 < 2 ^ 32) (h2 : f2 < 2 ^ 32)
    (h3 : f3 < 2 ^ 32) :
    wshr 128 (kw8 f0 f1 f2 f3 f4 f5 f6 f7) = (f4 + 2 ^ 32 * f5) + 2 ^ 64 * (f6 + 2 ^ 32 * f7) := by
  unfold wshr kw8; rw [if_pos (by decide)]; omega

theorem mask_e (a b c d : Nat) (ha : a < 2 ^ 32) (hb : b < 2 ^ 32) (hc : c < 2 ^ 32) (hd : d < 2 ^ 32) (r : Nat) :
    ((a + 2 ^ 32 * b) + 2 ^ 64 * ((c + 2 ^ 32 * d) + 2 ^ 64 * r)) &&& 0xffffffff00000000ffffffff = a + 2 ^ 64 * c := by
  rw [show (0xffffffff00000000ffffffff : Nat) = 0xffffffff + 2 ^ 64 * (0xffffffff + 2 ^ 64 * 0) by decide,
    and_split _ _ _ _ (by omega) (by decide), and_split _ _ _ _ (by omega) (by decide), Nat.and_zero,
    and_lo32 _ _ ha hb, and_lo32 _ _ hc hd]
  omega

theorem mask_o (a b c d : Nat) (ha : a < 2 ^ 32) (hb : b < 2 ^ 32) (hc : c < 2 ^ 32) (hd : d < 2 ^ 32) (r : Nat) :
    ((a + 2 ^ 32 * b) + 2 ^ 64 * ((c + 2 ^ 32 * d) + 2 ^ 64 * r)) &&& 0xffffffff00000000ffffffff00000000 =
      2 ^ 32 * (b + 2 ^ 64 * d) := by
  rw [show (0xffffffff00000000ffffffff00000000 : Nat) = 0xffffffff00000000 + 2 ^ 64 * (0xffffffff00000000 + 2 ^ 64 * 0)
      by decide,
    and_split _ _ _ _ (by omega) (by decide), and_split _ _ _ _ (by omega) (by decide), Nat.and_zero,
    and_hi32 _ _ ha hb, and_hi32 _ _ hc hd]
  omega

/-- The four masked forms of a key word in the generated code. -/
theorem kmask_le (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (h0 : f0 < 2 ^ 32) (h1 : f1 < 2 ^ 32) (h2 : f2 < 2 ^ 32)
    (h3 : f3 < 2 ^ 32) : wand (kw8 f0 f1 f2 f3 f4 f5 f6 f7) 0xffffffff00000000ffffffff = f0 + 2 ^ 64 * f2 := by
  unfold wand; rw [kw8_lanes, mask_e _ _ _ _ h0 h1 h2 h3]

theorem kmask_lo (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (h0 : f0 < 2 ^ 32) (h1 : f1 < 2 ^ 32) (h2 : f2 < 2 ^ 32)
    (h3 : f3 < 2 ^ 32) :
    wand (kw8 f0 f1 f2 f3 f4 f5 f6 f7) 0xffffffff00000000ffffffff00000000 = 2 ^ 32 * (f1 + 2 ^ 64 * f3) := by
  unfold wand; rw [kw8_lanes, mask_o _ _ _ _ h0 h1 h2 h3]

theorem kmask_he (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (h0 : f0 < 2 ^ 32) (h1 : f1 < 2 ^ 32) (h2 : f2 < 2 ^ 32)
    (h3 : f3 < 2 ^ 32) (h4 : f4 < 2 ^ 32) (h5 : f5 < 2 ^ 32) (h6 : f6 < 2 ^ 32) (h7 : f7 < 2 ^ 32) :
    wand (wshr 128 (kw8 f0 f1 f2 f3 f4 f5 f6 f7)) 0xffffffff00000000ffffffff = f4 + 2 ^ 64 * f6 := by
  unfold wand; rw [kw8_shr _ _ _ _ _ _ _ _ h0 h1 h2 h3, show (f4 + 2 ^ 32 * f5) + 2 ^ 64 * (f6 + 2 ^ 32 * f7) =
    (f4 + 2 ^ 32 * f5) + 2 ^ 64 * ((f6 + 2 ^ 32 * f7) + 2 ^ 64 * 0) by omega, mask_e _ _ _ _ h4 h5 h6 h7]

theorem kmask_ho (f0 f1 f2 f3 f4 f5 f6 f7 : Nat) (h0 : f0 < 2 ^ 32) (h1 : f1 < 2 ^ 32) (h2 : f2 < 2 ^ 32)
    (h3 : f3 < 2 ^ 32) (h4 : f4 < 2 ^ 32) (h5 : f5 < 2 ^ 32) (h6 : f6 < 2 ^ 32) (h7 : f7 < 2 ^ 32) :
    wand 0xffffffff00000000ffffffff00000000 (wshr 128 (kw8 f0 f1 f2 f3 f4 f5 f6 f7)) = 2 ^ 32 * (f5 + 2 ^ 64 * f7) := by
  unfold wand; rw [Nat.and_comm, kw8_shr _ _ _ _ _ _ _ _ h0 h1 h2 h3,
    show (f4 + 2 ^ 32 * f5) + 2 ^ 64 * (f6 + 2 ^ 32 * f7) =
    (f4 + 2 ^ 32 * f5) + 2 ^ 64 * ((f6 + 2 ^ 32 * f7) + 2 ^ 64 * 0) by omega, mask_o _ _ _ _ h4 h5 h6 h7]

/-! ## Lane split: sums and differences -/

theorem mask02 (l0 l1 l2 : Nat) (h0 : l0 < 2 ^ 64) (h1 : l1 < 2 ^ 64) (h2 : l2 < 2 ^ 64) :
    wand 0xffffffffffffffff0000000000000000ffffffffffffffff (T3 l0 l1 l2) = T3 l0 0 l2 := by
  unfold wand T3
  rw [show (0xffffffffffffffff0000000000000000ffffffffffffffff : Nat) =
      (2 ^ 64 - 1) + 2 ^ 64 * (0 + 2 ^ 64 * ((2 ^ 64 - 1) + 2 ^ 64 * 0)) by decide,
    show l0 + 2 ^ 64 * l1 + 2 ^ 128 * l2 = l0 + 2 ^ 64 * (l1 + 2 ^ 64 * (l2 + 2 ^ 64 * 0)) by omega,
    and_split _ _ _ _ (by decide) h0, and_split _ _ _ _ (by decide) h1, and_split _ _ _ _ (by decide) h2,
    Nat.zero_and, Nat.and_zero, Nat.and_comm (2 ^ 64 - 1), Nat.and_comm (2 ^ 64 - 1),
    Nat.and_two_pow_sub_one_eq_mod, Nat.and_two_pow_sub_one_eq_mod]
  omega

theorem shr32 (X : Nat) : wshr 32 (2 ^ 32 * X) = X := by
  unfold wshr; rw [if_pos (by decide)]; omega

/-! ## The four reductions of an output word (s = sl + 2^128 sh, e = el + 2^128 eh, table pair (t0, t1)) -/

theorem modhi (x y : Nat) (hx : x < 2 ^ 256) : (x + 2 ^ 256 * y) % 2 ^ 256 = x := by
  rw [Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt hx]

theorem divhi (x y : Nat) (hx : x < 2 ^ 128) : (x + 2 ^ 128 * y) / 2 ^ 128 = y := by
  rw [Nat.add_mul_div_left _ _ (by decide), Nat.div_eq_of_lt hx, Nat.zero_add]

theorem outY0 (a b : Nat) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) :
    wmod (wshr 128 (wmul 0x100000000000000000000000000000001 (T3 a 0 b))) 0x7fe001 = (a + b) % q := by
  unfold wmod wshr wmul W T3 q
  rw [if_neg (by decide), if_pos (by decide)]
  have e : (0x100000000000000000000000000000001 : Nat) * (a + 2 ^ 64 * 0 + 2 ^ 128 * b) =
      (a + 2 ^ 128 * (a + b)) + 2 ^ 256 * b := by omega
  rw [e, modhi _ _ (by omega), divhi _ _ (by omega)]

/-- A table pair: fields t0 (bits 0..31) and t1 (bits 128..159). -/
def TP (t0 t1 : Nat) : Nat := t0 + 2 ^ 128 * t1

theorem outY1 (u v a b : Nat) (hu : u < 2 ^ 32) (hv : v < 2 ^ 32) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) :
    wmod (wshr 128 (wmul (TP u v) (T3 a 0 b))) 0x7fe001 = (a * v + b * u) % q := by
  unfold wmod wshr wmul W T3 TP q
  rw [if_neg (by decide), if_pos (by decide)]
  have e : (u + 2 ^ 128 * v) * (a + 2 ^ 64 * 0 + 2 ^ 128 * b) =
      (u * a + 2 ^ 128 * (a * v + b * u)) + 2 ^ 256 * (v * b) := by
    rw [Nat.mul_zero, Nat.add_zero, expand2, show (2 : Nat) ^ 128 * 2 ^ 128 = 2 ^ 256 by decide,
      Nat.mul_comm u b, Nat.mul_comm v a]; omega
  have h1 : u * a < 2 ^ 96 := Nat.lt_of_lt_of_le (Nat.mul_lt_mul'' hu ha) (by decide)
  have h2 : a * v < 2 ^ 96 := Nat.lt_of_lt_of_le (Nat.mul_lt_mul'' ha hv) (by decide)
  have h3 : b * u < 2 ^ 96 := Nat.lt_of_lt_of_le (Nat.mul_lt_mul'' hb hu) (by decide)
  rw [e]
  rw [modhi _ _ (by omega), divhi _ _ (by omega)]

theorem outY1' (u v a b : Nat) (hu : u < 2 ^ 32) (hv : v < 2 ^ 32) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) :
    wmod (wshr 128 (wmul (T3 a 0 b) (TP u v))) 0x7fe001 = (a * v + b * u) % q := by
  rw [show wmul (T3 a 0 b) (TP u v) = wmul (TP u v) (T3 a 0 b) by unfold wmul; rw [Nat.mul_comm]]
  exact outY1 u v a b hu hv ha hb

theorem outY2 (u v a b : Nat) (hu : u < 2 ^ 32) (hv : v < 2 ^ 32) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) :
    wmod (wmul (T3 a 0 b) (TP u v)) 0x7fe001 = (a * u + 2 ^ 128 * (a * v + b * u)) % q := by
  unfold wmod wmul W T3 TP q
  rw [if_neg (by decide)]
  have e : (a + 2 ^ 64 * 0 + 2 ^ 128 * b) * (u + 2 ^ 128 * v) =
      (a * u + 2 ^ 128 * (a * v + b * u)) + 2 ^ 256 * (b * v) := by
    rw [Nat.mul_zero, Nat.add_zero, expand2, show (2 : Nat) ^ 128 * 2 ^ 128 = 2 ^ 256 by decide]
  have h1 : a * u < 2 ^ 96 := Nat.lt_of_lt_of_le (Nat.mul_lt_mul'' ha hu) (by decide)
  have h2 : a * v < 2 ^ 96 := Nat.lt_of_lt_of_le (Nat.mul_lt_mul'' ha hv) (by decide)
  have h3 : b * u < 2 ^ 96 := Nat.lt_of_lt_of_le (Nat.mul_lt_mul'' hb hu) (by decide)
  rw [e]
  rw [modhi _ _ (by omega)]

/-! ## Table masks -/

theorem tmask0 (P : Nat) :
    wand P 0xffffffff000000000000000000000000ffffffff = TP (P % 2 ^ 32) (P / 2 ^ 128 % 2 ^ 32) := by
  unfold wand TP
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_and, show (0xffffffff000000000000000000000000ffffffff : Nat) =
    (2 ^ 32 - 1) + 2 ^ 128 * (2 ^ 32 - 1) by decide]
  have hl : P % 2 ^ 32 < 2 ^ 128 := by omega
  rw [Nat.add_comm (2 ^ 32 - 1), Nat.testBit_two_pow_mul_add _ (by decide : 2 ^ 32 - 1 < 2 ^ 128),
    Nat.add_comm (P % 2 ^ 32), Nat.testBit_two_pow_mul_add _ hl]
  split
  · rw [Nat.testBit_mod_two_pow, Nat.testBit_two_pow_sub_one]
    cases decide (i < 32) <;> simp
  · rw [Nat.testBit_mod_two_pow, Nat.testBit_two_pow_sub_one, Nat.testBit_div_two_pow, show i - 128 + 128 = i by omega]
    cases decide (i - 128 < 32) <;> simp

theorem tmaskS (P s : Nat) (hs : s < 256) :
    wand 0xffffffff000000000000000000000000ffffffff (wshr s P) =
      TP (P / 2 ^ s % 2 ^ 32) (P / 2 ^ s / 2 ^ 128 % 2 ^ 32) := by
  have e : wand 0xffffffff000000000000000000000000ffffffff (wshr s P) =
      wand (P / 2 ^ s) 0xffffffff000000000000000000000000ffffffff := by
    unfold wand wshr; rw [if_pos hs, Nat.and_comm]
  rw [e, tmask0]

/-! ## Assembling an output word -/

theorem or_split (a m r s k : Nat) (ha : a < 2 ^ k) (hm : m < 2 ^ k) :
    (a + 2 ^ k * r) ||| (m + 2 ^ k * s) = (a ||| m) + 2 ^ k * (r ||| s) := by
  apply Nat.eq_of_testBit_eq
  intro i
  have hor : a ||| m < 2 ^ k := Nat.or_lt_two_pow ha hm
  rw [Nat.testBit_or, Nat.add_comm a, Nat.add_comm m, Nat.add_comm (a ||| m),
    Nat.testBit_two_pow_mul_add _ ha, Nat.testBit_two_pow_mul_add _ hm,
    Nat.testBit_two_pow_mul_add _ hor, Nat.testBit_or, Nat.testBit_or]
  split <;> rfl

theorem or_shl (x y : Nat) (k : Nat) (hx : x < 2 ^ k) : x ||| 2 ^ k * y = x + 2 ^ k * y := by
  have e := or_split x 0 0 y k hx (Nat.two_pow_pos k)
  simp only [Nat.mul_zero, Nat.add_zero, Nat.zero_add, Nat.or_zero, Nat.zero_or] at e
  exact e

theorem shl_eq (s v : Nat) (hs : s < 256) (hv : v * 2 ^ s < 2 ^ 256) : wshl s v = 2 ^ s * v := by
  unfold wshl W; rw [if_pos hs, Nat.mod_eq_of_lt hv, Nat.mul_comm]

theorem lt_shift (v : Nat) (s : Nat) (hv : v < 2 ^ 64) (hs : s + 64 ≤ 256) : v * 2 ^ s < 2 ^ 256 := by
  have h1 : v * 2 ^ s < 2 ^ 64 * 2 ^ s := Nat.mul_lt_mul_of_pos_right hv (Nat.two_pow_pos s)
  have h2 : (2 : Nat) ^ 64 * 2 ^ s ≤ 2 ^ 256 := by
    rw [← Nat.pow_add]; exact Nat.pow_le_pow_right (by decide) (by omega)
  omega

theorem wor_shl (x y : Nat) (k : Nat) (hx : x < 2 ^ k) : wor x (2 ^ k * y) = x + 2 ^ k * y := or_shl x y k hx

/-- The output word: four lanes below 2^64. -/
theorem outWord (x y z w : Nat) (hx : x < 2 ^ 64) (hy : y < 2 ^ 64) (hz : z < 2 ^ 64) (hw : w < 2 ^ 64) :
    wor (wor x (wshl 64 y)) (wor (wshl 128 z) (wshl 192 w)) = pk x y z w := by
  have h1 := shl_eq 64 y (by decide) (lt_shift y 64 hy (by decide))
  have h2 := shl_eq 128 z (by decide) (lt_shift z 128 hz (by decide))
  have h3 := shl_eq 192 w (by decide) (lt_shift w 192 hw (by decide))
  have e1 : (2 : Nat) ^ 192 * w = 2 ^ 128 * (2 ^ 64 * w) := by rw [← Nat.mul_assoc, ← Nat.pow_add]
  have hlow : x + 2 ^ 64 * y < 2 ^ 128 := by
    have := Nat.mul_le_mul_left (2 ^ 64) (Nat.le_sub_one_of_lt hy)
    have e3 : (2 : Nat) ^ 64 * (2 ^ 64 - 1) + 2 ^ 64 = 2 ^ 128 := by decide
    omega
  have e2 : (2 : Nat) ^ 128 * (z + 2 ^ 64 * w) = 2 ^ 128 * z + 2 ^ 128 * (2 ^ 64 * w) := Nat.mul_add _ _ _
  rewrite [h1, h2, h3, wor_shl _ _ _ hx, e1]
  have h4 : wor (2 ^ 128 * z) (2 ^ 128 * (2 ^ 64 * w)) = 2 ^ 128 * (z + 2 ^ 64 * w) := by
    have := or_split 0 0 z (2 ^ 64 * w) 128 (by decide) (by decide)
    simp only [Nat.zero_add, Nat.or_zero] at this
    exact this.trans (congrArg (2 ^ 128 * ·) (or_shl z w 64 hz))
  rewrite [h4, wor_shl _ _ _ hlow]
  unfold pk
  omega
end L22e
