/- SPDX-License-Identifier: MIT
   L20c: small tactics for addresses `bs + k` with a symbolic free pointer bs (bs < 2^32). -/
import MLDSA.KS.Arith
set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS

/-- `wadd` of addresses below 2^256: unfold the modulus and let omega decide. -/
macro "wad" : tactic => `(tactic| (unfold wadd W; omega))

/-- A concrete fact (`decide`), else an address equation (`wad`), else linear arithmetic. -/
macro "dw" : tactic => `(tactic| first | decide | (unfold wadd W; omega) | omega)

theorem wadd_lin (a b : Nat) (h : a + b < 2^256) : wadd a b = a + b := Nat.mod_eq_of_lt h

end L20c

namespace L20c
open MLDSA MLDSA.KS

/-- The overflow test of an allocation of 800 bytes at x (`_refillBall` / `_shake256Prefix64Compact`, pc 4098). -/
theorem alloc_ok (x : Nat) (hx : x + 800 < 2^64) :
    wor (if wadd 800 x < x then 1 else 0) (if 18446744073709551615 < wadd 800 x then 1 else 0) = 0 := by
  rw [wadd_lin _ _ (by omega), if_neg (by omega), if_neg (by omega)]; decide

end L20c
