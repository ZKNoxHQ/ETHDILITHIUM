/- SPDX-License-Identifier: MIT
   L22e: the in-word inverse constants of `_TW_DOT` (words 96..143, three per four packed words) against the inverse
   twiddles of Noble's first two inverse layers (`MLDSA.KS.tw0/tw1/tw2`, i.e. `q − ζ` of `schedule true`). -/
import L22e.Tab
import L22e.MvSlot
import MLDSA.KS.Quartet
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS

/-- Table word `m` (0..2) of the group of packed word n. -/
def tq (n m : Nat) : Nat := TW.getD (96 + 3 * (n / 4) + m) 0

/-- The six congruences used by `outLanes_eq` for packed word n (field shift 32 (n mod 4)). -/
def tabOK (n : Nat) : Bool :=
  let s := 32 * (n % 4)
  decide (tf1 (tq n 0) s % q = tw0 n % q) && decide (tf0 (tq n 0) s % q = tw1 n % q) &&
  decide ((tf0 (tq n 1) s + 2 ^ 128 * tf1 (tq n 1) s) % q = tw2 n % q) &&
  decide ((2 ^ 128 * tf0 (tq n 1) s) % q = (q - tw2 n % q) % q) &&
  decide (tf1 (tq n 2) s % q = (tw0 n * tw2 n) % q) &&
  decide (tf0 (tq n 2) s % q = (q - (tw1 n * tw2 n) % q) % q)

theorem tabOK_all : ∀ n, n < 64 → tabOK n = true := by decide

end L22e
