/- SPDX-License-Identifier: MIT
   L21d: memory lemmas used by the generated pieces of the kernel routines (L21d/P*.lean): stores outside a byte,
   reads that do not see a store (the read-through of the generator), additions without wrap-around. -/
import MLDSA.KS.Wire.Base
set_option autoImplicit false

namespace L21d
open MLDSA MLDSA.KS MLDSA.KS.Evm

theorem wadd_s (a b : Nat) (h : a + b < 2 ^ 256) : wadd a b = a + b := Nat.mod_eq_of_lt h

theorem mstore_out (m : Nat → Nat) (p v x : Nat) (h : x < p ∨ p + 32 ≤ x) : mstore m p v x = m x := by
  unfold mstore
  rw [if_neg (by omega)]

theorem mstore_out_w (m : Nat → Nat) (y c v x : Nat) (hy : y + c < 2 ^ 256) (h : x < y + c ∨ y + c + 32 ≤ x) :
    mstore m (wadd y c) v x = m x := by
  rw [wadd_s y c hy]
  exact mstore_out m _ v x h

theorem mstore_out_w' (m : Nat → Nat) (c y v x : Nat) (hy : c + y < 2 ^ 256) (h : x < y + c ∨ y + c + 32 ≤ x) :
    mstore m (wadd c y) v x = m x := by
  rw [wadd_s c y hy]
  exact mstore_out m _ v x (by omega)

theorem wordAt_ext (M M' : Nat → Nat) (b : Nat) (h : ∀ x, b ≤ x → x < b + 32 → M x = M' x) :
    wordAt M b = wordAt M' b := by
  rw [wordAt_eq, wordAt_eq]
  apply wordN_congr
  intro i hi
  exact h _ (by omega) (by omega)

theorem wordAt_ext_w (M M' : Nat → Nat) (y c : Nat) (hy : y + c < 2 ^ 256)
    (h : ∀ x, y + c ≤ x → x < y + c + 32 → M x = M' x) : wordAt M (wadd y c) = wordAt M' (wadd y c) := by
  rw [wadd_s y c hy]
  exact wordAt_ext M M' _ h

theorem wordAt_ext_w' (M M' : Nat → Nat) (c y : Nat) (hy : c + y < 2 ^ 256)
    (h : ∀ x, c + y ≤ x → x < c + y + 32 → M x = M' x) : wordAt M (wadd c y) = wordAt M' (wadd c y) := by
  rw [wadd_s c y hy]
  exact wordAt_ext M M' _ h

end L21d

namespace L21d

/-- `x` is outside the words stored at `y + c` for `c ∈ cs`. -/
def WOut (y : Nat) (cs : List Nat) (x : Nat) : Prop := ∀ c ∈ cs, x < y + c ∨ y + c + 32 ≤ x

end L21d

namespace L21d

theorem WOut_of (y L : Nat) (cs : List Nat) (x : Nat) (h : ∀ c ∈ cs, c + 32 ≤ L) (hx : x < y ∨ y + L ≤ x) :
    WOut y cs x := fun c hc => by have := h c hc; omega

end L21d
