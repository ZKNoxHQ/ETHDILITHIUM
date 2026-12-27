/- SPDX-License-Identifier: MIT
   L14b: the code of the creation transaction of DFQ87X2 and the jump destinations of its constructor
   (port of L5j/Init.lean). -/
import L14b.Image87
import MLDSA.KS.Deploy.Init

set_option autoImplicit false
set_option linter.deprecated false

namespace L14b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy hiding initCode initLen initByte initK ctorJD rtNat imgLit imgLen imgNat initT isJD_init rt_byte ctorJD_ok ctorJD_le

/-- The code of the creation transaction with argument `helper`. -/
def initCode (helper : Nat) : Nat → Nat := fun p =>
  if p < initLen then initByte p else if p < initLen + 32 then helper / 256 ^ (initLen + 31 - p) % 256 else 0

/-- The init code without the argument, for the kernel. -/
def initK : Nat → Nat := fun p => if p < initLen then initByte p else 0

set_option maxRecDepth 100000 in
theorem ctorJD_ok : ∀ d ∈ ctorJD, isJD initK d = true := by decide +kernel

theorem ctorJD_le : ∀ d ∈ ctorJD, d < 6145 := by decide

theorem isJD_init (helper d : Nat) (hd : d ∈ ctorJD) : isJD (initCode helper) d = true := by
  rw [isJD_congr (initCode helper) initK d (fun p hp => by
    have := ctorJD_le d hd
    simp only [initCode, initK]
    rw [if_pos (by unfold initLen; omega), if_pos (by unfold initLen; omega)])]
  exact ctorJD_ok d hd

/-! The runtime image as one number: `rtNat` holds the bytes 6145 to 6145 + 24464 of the init code. -/

theorem rtB0 : (List.range 3058).all (fun i => initByte (6145 + 0 + i) == nthB 24464 rtNat (0 + i)) = true := by
  decide +kernel

theorem rtB1 : (List.range 3058).all (fun i => initByte (6145 + 3058 + i) == nthB 24464 rtNat (3058 + i)) = true := by
  decide +kernel

theorem rtB2 : (List.range 3058).all (fun i => initByte (6145 + 6116 + i) == nthB 24464 rtNat (6116 + i)) = true := by
  decide +kernel

theorem rtB3 : (List.range 3058).all (fun i => initByte (6145 + 9174 + i) == nthB 24464 rtNat (9174 + i)) = true := by
  decide +kernel

theorem rtB4 : (List.range 3058).all (fun i => initByte (6145 + 12232 + i) == nthB 24464 rtNat (12232 + i)) = true := by
  decide +kernel

theorem rtB5 : (List.range 3058).all (fun i => initByte (6145 + 15290 + i) == nthB 24464 rtNat (15290 + i)) = true := by
  decide +kernel

theorem rtB6 : (List.range 3058).all (fun i => initByte (6145 + 18348 + i) == nthB 24464 rtNat (18348 + i)) = true := by
  decide +kernel

theorem rtB7 : (List.range 3058).all (fun i => initByte (6145 + 21406 + i) == nthB 24464 rtNat (21406 + i)) = true := by
  decide +kernel

theorem rb0_eq : rb0 = (List.range 3058).map fun j => initByte (6145 + 0 + j) := by decide +kernel
theorem rb1_eq : rb1 = (List.range 3058).map fun j => initByte (6145 + 3058 + j) := by decide +kernel
theorem rb2_eq : rb2 = (List.range 3058).map fun j => initByte (6145 + 6116 + j) := by decide +kernel
theorem rb3_eq : rb3 = (List.range 3058).map fun j => initByte (6145 + 9174 + j) := by decide +kernel
theorem rb4_eq : rb4 = (List.range 3058).map fun j => initByte (6145 + 12232 + j) := by decide +kernel
theorem rb5_eq : rb5 = (List.range 3058).map fun j => initByte (6145 + 15290 + j) := by decide +kernel
theorem rb6_eq : rb6 = (List.range 3058).map fun j => initByte (6145 + 18348 + j) := by decide +kernel
theorem rb7_eq : rb7 = (List.range 3058).map fun j => initByte (6145 + 21406 + j) := by decide +kernel

theorem range_map_add (f : Nat → Nat) (a b : Nat) :
    (List.range (a + b)).map f = (List.range a).map f ++ (List.range b).map (fun j => f (a + j)) := by
  rw [List.range_add, List.map_append, List.map_map]
  rfl

/-- The literal bytes of the runtime image are the bytes 6145 to 6145 + 24464 of the init code. -/
theorem rtBytes_eq : rtBytes = (List.range 24464).map fun i => initByte (6145 + i) := by
  rw [show (24464 : Nat) = 3058 + 3058 + 3058 + 3058 + 3058 + 3058 + 3058 + 3058 from rfl, range_map_add, range_map_add, range_map_add, range_map_add, range_map_add, range_map_add, range_map_add]
  unfold rtBytes
  rw [rb0_eq, rb1_eq, rb2_eq, rb3_eq, rb4_eq, rb5_eq, rb6_eq, rb7_eq]
  simp only [List.append_assoc, ← Nat.add_assoc, Nat.reduceAdd]

theorem rt_byte (i : Nat) (hi : i < 24464) : initByte (6145 + i) = nthB 24464 rtNat i := by
  have key : ∀ j, j < 8 → (List.range 3058).all (fun i => initByte (6145 + 3058 * j + i) == nthB 24464 rtNat (3058 * j + i)) = true := by
    intro j hj
    match j, hj with
    | 0, _ => exact rtB0
    | 1, _ => exact rtB1
    | 2, _ => exact rtB2
    | 3, _ => exact rtB3
    | 4, _ => exact rtB4
    | 5, _ => exact rtB5
    | 6, _ => exact rtB6
    | 7, _ => exact rtB7
  have := List.all_eq_true.mp (key (i / 3058) (by omega)) (i % 3058) (List.mem_range.mpr (Nat.mod_lt _ (by decide)))
  rw [show 6145 + 3058 * (i / 3058) + i % 3058 = 6145 + i by omega, show 3058 * (i / 3058) + i % 3058 = i by omega] at this
  exact beq_iff_eq.mp this

end L14b
