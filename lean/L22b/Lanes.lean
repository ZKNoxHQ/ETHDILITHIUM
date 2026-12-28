/- SPDX-License-Identifier: MIT
   L22b: words of four 64-bit lanes (the packed challenge of `sampleInBallKeccakPacked`): the address and shift
   arithmetic of the draw (`8 * (j & 0xfc)`, `64 * (j & 3)`), the read of a lane and its replacement by the
   SUB/ADD of the bytecode. -/
import MLDSA.KS.Wire.Base
set_option autoImplicit false

namespace L22b
open MLDSA MLDSA.KS MLDSA.KS.Evm

/-- A word of four 64-bit lanes, lane 0 lowest. -/
def pk4 (a b c d : Nat) : Nat := a + 2^64 * b + 2^128 * c + 2^192 * d

/-- Lane `l` (0..3) of the four. -/
def sel4 (a b c d l : Nat) : Nat := if l = 0 then a else if l = 1 then b else if l = 2 then c else d

/-- The four lanes with lane `l` replaced by `t`. -/
def upd4 (a b c d l t : Nat) : Nat :=
  pk4 (if l = 0 then t else a) (if l = 1 then t else b) (if l = 2 then t else c) (if l = 3 then t else d)

theorem pk4_lt (a b c d : Nat) (ha : a < 2^64) (hb : b < 2^64) (hc : c < 2^64) (hd : d < 2^64) :
    pk4 a b c d < 2^256 := by
  unfold pk4; omega

theorem addr_j (j : Nat) (hj : j < 256) : wand (wshl 3 j) 0x7e0 = 32 * (j / 4) := by
  revert j; unfold wand wshl W; decide +kernel

theorem shift_j (j : Nat) (hj : j < 256) : wand (wshl 6 j) 192 = 64 * (j % 4) := by
  revert j; unfold wand wshl W; decide +kernel

theorem lane_get (a b c d l : Nat) (hl : l < 4) (ha : a < 2^64) (hb : b < 2^64) (hc : c < 2^64) (hd : d < 2^64) :
    wand (wshr (64 * l) (pk4 a b c d)) 0xffffffffffffffff = sel4 a b c d l := by
  unfold wand wshr
  rw [if_pos (by omega), show (0xffffffffffffffff : Nat) = 2^64 - 1 by decide, Nat.and_two_pow_sub_one_eq_mod]
  unfold pk4 sel4
  have : l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3 := by omega
  rcases this with h | h | h | h <;> subst h <;> simp <;> omega

theorem lane_set (a b c d l t : Nat) (hl : l < 4) (ha : a < 2^64) (hb : b < 2^64) (hc : c < 2^64) (hd : d < 2^64)
    (ht : t < 2^64) :
    wadd (wsub (pk4 a b c d) (wshl (64 * l) (sel4 a b c d l))) (wshl (64 * l) t) = upd4 a b c d l t := by
  unfold wadd wsub wshl upd4 pk4 sel4 W
  rw [if_pos (by omega)]
  have : l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3 := by omega
  rcases this with h | h | h | h <;> subst h <;> simp <;> omega

theorem lane_add (a b c d l v : Nat) (hl : l < 4) (ha : a < 2^64) (hb : b < 2^64) (hc : c < 2^64) (hd : d < 2^64)
    (hv : v < 2^64) (h0 : sel4 a b c d l = 0) :
    wadd (pk4 a b c d) (wshl (64 * l) v) = upd4 a b c d l v := by
  unfold wadd wshl upd4 pk4 sel4 W at *
  rw [if_pos (by omega)]
  have : l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3 := by omega
  rcases this with h | h | h | h <;> subst h <;> simp at h0 ⊢ <;> omega

end L22b
