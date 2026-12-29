/- SPDX-License-Identifier: MIT
   L21d: generic facts for the loops of the kernel routines: iterated runs, word arithmetic without wrap-around. -/
import L21d.Mem
import L19f.Base
set_option autoImplicit false

namespace L21d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem run_refl (E : Env3) (a : St) (buf : List Nat) : Run E a buf a buf := fun m => ⟨m, reach4_refl E _⟩

/-- `n` iterations of a loop whose state after `k` iterations is `st k`. -/
theorem run_iter (E : Env3) (buf : List Nat) (st : Nat → St) (n : Nat)
    (h : ∀ k, k < n → Run E (st k) buf (st (k + 1)) buf) : Run E (st 0) buf (st n) buf := by
  induction n with
  | zero => exact run_refl E _ buf
  | succ n ih => exact run_trans (ih (fun k hk => h k (by omega))) (h n (by omega))

theorem wadd_c (a b : Nat) (h : a + b < 2 ^ 32) : wadd a b = a + b := wadd_s a b (by omega)

theorem wsub_c (a b : Nat) (h : b ≤ a) (ha : a < 2 ^ 32) : wsub a b = a - b := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt (show b < 2^256 by omega)]
  rw [show a + (2^256 - b) = (a - b) + 2^256 by omega, Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

/-- `pa + c + (t − pa) = t + c` in words, whatever the order of `pa` and `t`. -/
theorem wadd_wsub (pa t c : Nat) (hp : pa < 2 ^ 32) (ht : t + c < 2 ^ 32) : wadd (pa + c) (wsub t pa) = t + c := by
  unfold wadd wsub W
  rw [Nat.mod_eq_of_lt (show pa < 2^256 by omega)]
  rw [Nat.add_mod, Nat.mod_mod, ← Nat.add_mod]
  rw [show pa + c + (t + (2^256 - pa)) = (t + c) + 2^256 by omega, Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

theorem wsub_ne (a b : Nat) (ha : a < 2 ^ 32) (hb : b < 2 ^ 32) (h : a ≠ b) : wsub a b ≠ 0 := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt (show b < 2^256 by omega)]
  intro h0
  have := Nat.dvd_of_mod_eq_zero h0
  obtain ⟨c, hc⟩ := this
  rcases c with _ | _ | c
  · omega
  · omega
  · have : 2 ^ 256 * (c + 2) ≥ 2 ^ 256 * 2 := Nat.mul_le_mul_left _ (by omega)
    omega

theorem lt_if (a b : Nat) (h : a < b) : (if a < b then 1 else 0) ≠ 0 := by rw [if_pos h]; decide
theorem nlt_if (a b : Nat) (h : ¬ a < b) : (if a < b then 1 else 0) = 0 := by rw [if_neg h]

end L21d
