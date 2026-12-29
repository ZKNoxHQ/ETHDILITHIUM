/- SPDX-License-Identifier: MIT
   L23c: names used in the statements of the generated pieces (L23c/Paths.lean).

   `padW x n` is the word of the row helper of `_parseHintCalldata44` after it fills the bytes above the low n
   bytes of x with copies of the low byte (`x := or(and(x, mask), shl(len, mul(and(255, x), ones)))`).
   `bt k x` (MLDSA.KS.Dec) is byte k of x, counted from the most significant one (EVM BYTE). -/
import MLDSA.KS.Arith
import MLDSA.KS.Dec.DrawDefs
set_option autoImplicit false

namespace L23c
open MLDSA.KS

/-- The padded word of the row helper. -/
def padW (x n : Nat) : Nat :=
  wor (wand x (2^256 - 1 - (wshl (wshl 3 n) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff)))
    (wshl (wshl 3 n) (wmul (wand 255 x) 0x101010101010101010101010101010101010101010101010101010101010101))

/-- OR of the one-hot words of bytes lo, ..., lo + c - 1 of v (counted from the most significant one). -/
def ohs (v : Nat) : Nat → Nat → Nat
  | _, 0 => 0
  | lo, c + 1 => wor (wshl (Dec.bt lo v) 1) (ohs v (lo + 1) c)

theorem wand255 (v : Nat) : wand v 255 = Dec.bt 31 v := by
  show v &&& (2 ^ 8 - 1) = (if 31 < 32 then v / 256 ^ (31 - 31) % 256 else 0)
  rw [Nat.and_two_pow_sub_one_eq_mod, if_pos (by decide)]
  simp

end L23c
