/- SPDX-License-Identifier: MIT
   The code of the creation transaction of DFQ65X2 and the jump destinations of its constructor. -/
import MLDSA.KS.Deploy.Image

set_option linter.deprecated false

namespace MLDSA.KS.Deploy
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

/-- The code of the creation transaction with argument `helper`. -/
def initCode (helper : Nat) : Nat → Nat := fun p =>
  if p < initLen then initByte p else if p < initLen + 32 then helper / 256 ^ (initLen + 31 - p) % 256 else 0

/-- The init code without the argument, for the kernel. -/
def initK : Nat → Nat := fun p => if p < initLen then initByte p else 0

theorem walk_congr (c1 c2 : Nat → Nat) (t : Nat) (h : ∀ p, p ≤ t → c1 p = c2 p) :
    ∀ f pc, walk c1 f pc t = walk c2 f pc t := by
  intro f
  induction f with
  | zero => intro pc; rfl
  | succ f ih =>
    intro pc
    simp only [walk]
    by_cases h1 : pc = t
    · simp [h1]
    · by_cases h2 : t < pc
      · simp [h1, h2]
      · simp only [h1, h2, if_false]
        rw [h pc (by omega), ih]

theorem isJD_congr (c1 c2 : Nat → Nat) (d : Nat) (h : ∀ p, p ≤ d → c1 p = c2 p) : isJD c1 d = isJD c2 d := by
  unfold isJD
  rw [walk_congr c1 c2 d h, h d (Nat.le_refl d)]

set_option maxRecDepth 100000 in
theorem ctorJD_ok : ∀ d ∈ ctorJD, isJD initK d = true := by decide +kernel

theorem ctorJD_le : ∀ d ∈ ctorJD, d < 6548 := by decide

theorem isJD_init (helper d : Nat) (hd : d ∈ ctorJD) : isJD (initCode helper) d = true := by
  rw [isJD_congr (initCode helper) initK d (fun p hp => by
    have := ctorJD_le d hd
    simp only [initCode, initK]
    rw [if_pos (by unfold initLen; omega), if_pos (by unfold initLen; omega)])]
  exact ctorJD_ok d hd

/-! The runtime image as one number: `rtNat` holds the bytes 6548 to 6548 + 24438 of the init code. -/

theorem rtB0 : (List.range 4073).all (fun i => initByte (6548 + 0 + i) == nthB 24438 rtNat (0 + i)) = true := by
  decide +kernel

theorem rtB1 : (List.range 4073).all (fun i => initByte (6548 + 4073 + i) == nthB 24438 rtNat (4073 + i)) = true := by
  decide +kernel

theorem rtB2 : (List.range 4073).all (fun i => initByte (6548 + 8146 + i) == nthB 24438 rtNat (8146 + i)) = true := by
  decide +kernel

theorem rtB3 : (List.range 4073).all (fun i => initByte (6548 + 12219 + i) == nthB 24438 rtNat (12219 + i)) = true := by
  decide +kernel

theorem rtB4 : (List.range 4073).all (fun i => initByte (6548 + 16292 + i) == nthB 24438 rtNat (16292 + i)) = true := by
  decide +kernel

theorem rtB5 : (List.range 4073).all (fun i => initByte (6548 + 20365 + i) == nthB 24438 rtNat (20365 + i)) = true := by
  decide +kernel

theorem rt_byte (i : Nat) (hi : i < 24438) : initByte (6548 + i) = nthB 24438 rtNat i := by
  have key : ∀ j, j < 6 → (List.range 4073).all (fun i => initByte (6548 + 4073 * j + i) == nthB 24438 rtNat (4073 * j + i)) = true := by
    intro j hj
    match j, hj with
    | 0, _ => exact rtB0
    | 1, _ => exact rtB1
    | 2, _ => exact rtB2
    | 3, _ => exact rtB3
    | 4, _ => exact rtB4
    | 5, _ => exact rtB5
  have := List.all_eq_true.mp (key (i / 4073) (by omega)) (i % 4073) (List.mem_range.mpr (Nat.mod_lt _ (by decide)))
  rw [show 6548 + 4073 * (i / 4073) + i % 4073 = 6548 + i by omega, show 4073 * (i / 4073) + i % 4073 = i by omega] at this
  exact beq_iff_eq.mp this

end MLDSA.KS.Deploy
