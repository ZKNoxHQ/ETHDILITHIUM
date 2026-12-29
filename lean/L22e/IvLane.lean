/- SPDX-License-Identifier: MIT
   L22e: four 64-bit lanes in a word (`P4 f = pk (f 0) (f 1) (f 2) (f 3)`) under the operations of the first loop of
   `nttInvPhaseTailTb`: lane-wise sums, lifted differences, lane extraction of the factor words, the recovery `rec`
   (KS.Inv.Recover) of a product by a factor in the bytecode's operand orders. -/
import MLDSA.KS.Inv.Lanes
import L22e.IvRoots
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS MLDSA.KS.Inv

/-- Word of four lanes given as a function. -/
def P4 (f : Nat → Nat) : Nat := pk (f 0) (f 1) (f 2) (f 3)

/-- Every lane below 2^64. -/
def L4 (f : Nat → Nat) : Prop := ∀ l, l < 4 → f l < 2 ^ 64

theorem P4_lt (f : Nat → Nat) (h : L4 f) : P4 f < 2 ^ 256 := by
  have := h 0 (by decide); have := h 1 (by decide); have := h 2 (by decide); have := h 3 (by decide)
  unfold P4 pk; omega

theorem P4_add (f g : Nat → Nat) (h : L4 (fun l => f l + g l)) :
    wadd (P4 f) (P4 g) = P4 (fun l => f l + g l) := by
  have := h 0 (by decide); have := h 1 (by decide); have := h 2 (by decide); have := h 3 (by decide)
  unfold wadd W P4 pk
  dsimp only at *
  rw [Nat.mod_eq_of_lt (by omega)]
  omega

/-- `L + (a − b)` with a lift L: no lane borrows. -/
theorem P4_addsub (L a b : Nat → Nat) (hb : ∀ l, l < 4 → b l ≤ L l + a l) (h : L4 (fun l => L l + a l)) :
    wadd (P4 L) (wsub (P4 a) (P4 b)) = P4 (fun l => L l + a l - b l) := by
  have := h 0 (by decide); have := h 1 (by decide); have := h 2 (by decide); have := h 3 (by decide)
  have := hb 0 (by decide); have := hb 1 (by decide); have := hb 2 (by decide); have := hb 3 (by decide)
  unfold wadd wsub W P4 pk
  dsimp only at *
  generalize L 0 = L0 at *; generalize L 1 = L1 at *; generalize L 2 = L2 at *; generalize L 3 = L3 at *
  generalize a 0 = a0 at *; generalize a 1 = a1 at *; generalize a 2 = a2 at *; generalize a 3 = a3 at *
  generalize b 0 = b0 at *; generalize b 1 = b1 at *; generalize b 2 = b2 at *; generalize b 3 = b3 at *
  omega

/-- `(a − b) + L`. -/
theorem P4_subadd (L a b : Nat → Nat) (hb : ∀ l, l < 4 → b l ≤ a l + L l) (h : L4 (fun l => a l + L l)) :
    wadd (wsub (P4 a) (P4 b)) (P4 L) = P4 (fun l => a l + L l - b l) := by
  have := h 0 (by decide); have := h 1 (by decide); have := h 2 (by decide); have := h 3 (by decide)
  have := hb 0 (by decide); have := hb 1 (by decide); have := hb 2 (by decide); have := hb 3 (by decide)
  unfold wadd wsub W P4 pk
  dsimp only at *
  generalize L 0 = L0 at *; generalize L 1 = L1 at *; generalize L 2 = L2 at *; generalize L 3 = L3 at *
  generalize a 0 = a0 at *; generalize a 1 = a1 at *; generalize a 2 = a2 at *; generalize a 3 = a3 at *
  generalize b 0 = b0 at *; generalize b 1 = b1 at *; generalize b 2 = b2 at *; generalize b 3 = b3 at *
  omega

/-- `a − b` when no lane borrows. -/
theorem P4_sub (a b : Nat → Nat) (hb : ∀ l, l < 4 → b l ≤ a l) (h : L4 a) :
    wsub (P4 a) (P4 b) = P4 (fun l => a l - b l) := by
  have := h 0 (by decide); have := h 1 (by decide); have := h 2 (by decide); have := h 3 (by decide)
  have := hb 0 (by decide); have := hb 1 (by decide); have := hb 2 (by decide); have := hb 3 (by decide)
  unfold wsub W P4 pk
  dsimp only at *
  generalize a 0 = a0 at *; generalize a 1 = a1 at *; generalize a 2 = a2 at *; generalize a 3 = a3 at *
  generalize b 0 = b0 at *; generalize b 1 = b1 at *; generalize b 2 = b2 at *; generalize b 3 = b3 at *
  omega

theorem wmul_comm (a b : Nat) : wmul a b = wmul b a := by unfold wmul; rw [Nat.mul_comm]

theorem wmulmod_comm (a b n : Nat) : wmulmod a b n = wmulmod b a n := by unfold wmulmod; rw [Nat.mul_comm]

theorem wand_comm (a b : Nat) : wand a b = wand b a := by unfold wand; exact Nat.and_comm _ _

/-- The recovery as the bytecode writes it in the inverse routine (product first, then the constant). -/
theorem recA (P : Nat) :
    wand 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff
      (wmulmod (wand 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000 P)
        0x7fe001000000000000000000000000000000000000000000000000
        0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff) = rec P := by
  rw [wmulmod_comm]; exact rec_num P

theorem recB (P : Nat) :
    wand 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff
      (wmulmod (wand P 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000)
        0x7fe001000000000000000000000000000000000000000000000000
        0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff) = rec P := by
  rw [wand_comm P]; exact recA P

/-- One product by a factor, recovered, lane-wise. -/
theorem rec_P4 (A : Nat) (f : Nat → Nat) (hA : A < 8380417) (h : ∀ l, l < 4 → 8380417 < f l ∧ f l < 24 * 8380417) :
    rec (wmul (factor A) (P4 f)) = P4 (fun l => A * f l % 8380417) := by
  unfold P4
  exact rec_single A _ _ _ _ hA (h 0 (by decide)) (h 1 (by decide)) (h 2 (by decide)) (h 3 (by decide))

/-! Lanes of a factor word. -/

theorem lane0 (a b c d : Nat) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) (hc : c < 2 ^ 64) (hd : d < 2 ^ 64) :
    wand (pk a b c d) 0xffffffffffffffff = a := by
  unfold wand
  rw [show (0xffffffffffffffff : Nat) = 2 ^ 64 - 1 by decide, Nat.and_two_pow_sub_one_eq_mod]
  unfold pk; omega

theorem lane1 (a b c d : Nat) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) (hc : c < 2 ^ 64) (hd : d < 2 ^ 64) :
    wand 0xffffffffffffffff (wshr 64 (pk a b c d)) = b := by
  unfold wand wshr
  rw [if_pos (by decide), Nat.and_comm, show (0xffffffffffffffff : Nat) = 2 ^ 64 - 1 by decide,
    Nat.and_two_pow_sub_one_eq_mod]
  unfold pk; omega

theorem lane2 (a b c d : Nat) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) (hc : c < 2 ^ 64) (hd : d < 2 ^ 64) :
    wand 0xffffffffffffffff (wshr 128 (pk a b c d)) = c := by
  unfold wand wshr
  rw [if_pos (by decide), Nat.and_comm, show (0xffffffffffffffff : Nat) = 2 ^ 64 - 1 by decide,
    Nat.and_two_pow_sub_one_eq_mod]
  unfold pk; omega

theorem lane3s (a b c d : Nat) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) (hc : c < 2 ^ 64) (hd : d < 2 ^ 64) :
    wshr 192 (pk a b c d) = d := by
  unfold wshr; rw [if_pos (by decide)]; unfold pk; omega

theorem lane2s (a b c : Nat) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) (hc : c < 2 ^ 64) :
    wshr 128 (pk a b c 0) = c := by
  unfold wshr; rw [if_pos (by decide)]; unfold pk; omega

/-! The lift words. -/

theorem lit2 : (0xffc0020000000000ffc0020000000000ffc0020000000000ffc002 : Nat) = P4 (fun _ => 16760834) := by
  unfold P4 pk; rfl
theorem lit4 : (0x1ff80040000000001ff80040000000001ff80040000000001ff8004 : Nat) = P4 (fun _ => 33521668) := by
  unfold P4 pk; rfl
theorem lit8 : (0x3ff00080000000003ff00080000000003ff00080000000003ff0008 : Nat) = P4 (fun _ => 67043336) := by
  unfold P4 pk; rfl
theorem lit80 : (0x27f600500000000027f600500000000027f600500000000027f60050 : Nat) = P4 (fun _ => 670433360) := by
  unfold P4 pk; rfl

theorem factor_lt (r : Nat) (hr : r < 8380417) : factor r < 2 ^ 64 := by unfold factor; omega

end L22e
