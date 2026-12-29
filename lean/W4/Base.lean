/- SPDX-License-Identifier: MIT
   The deployed code of the wire front end with the 4-way helper, `src/ZKNOX_mldsa_wire4x.sol`
   (tests/wire4x/SOURCE gives the compiler and its options).

   `W4Code E K`: the code of the frame is the pinned runtime `w4N` (W4/Image.lean) with the PUSH32 operands that the
   constructor writes: the three verifiers (two places each), their three Keccak helpers (one place each) and the
   4-way helper (three places). The jump destinations of the frame include the JUMPDEST instructions of the image
   (`w4JD`, checked against the decoding from pc 0 by `w4JD_valid`). -/
import MLDSA.KS.Wire.Base
import L6c.Rev
import W4.Image

set_option autoImplicit false

namespace W4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire

/-- The immutables of the front end. -/
structure Imms where
  v44 : Nat
  v65 : Nat
  v87 : Nat
  h44 : Nat
  h65 : Nat
  h87 : Nat
  k4 : Nat

def Imms.all (K : Imms) : List Nat := [K.v44, K.v65, K.v87, K.h44, K.h65, K.h87, K.k4]

/-- The code of a frame of the front end deployed with the immutables K. -/
structure W4Code (E : Env3) (K : Imms) : Prop where
  lt : ∀ x ∈ K.all, x < 2^160
  code : ∀ p, w4Free p = true → E.toEnv.code p = w4Byte p
  i695 : CodeAt E.toEnv.code 695 ((assemble [Op.push 32 K.v44]).map UInt8.toNat)
  i6917 : CodeAt E.toEnv.code 6917 ((assemble [Op.push 32 K.v44]).map UInt8.toNat)
  i585 : CodeAt E.toEnv.code 585 ((assemble [Op.push 32 K.v65]).map UInt8.toNat)
  i6974 : CodeAt E.toEnv.code 6974 ((assemble [Op.push 32 K.v65]).map UInt8.toNat)
  i176 : CodeAt E.toEnv.code 176 ((assemble [Op.push 32 K.v87]).map UInt8.toNat)
  i7034 : CodeAt E.toEnv.code 7034 ((assemble [Op.push 32 K.v87]).map UInt8.toNat)
  i7103 : CodeAt E.toEnv.code 7103 ((assemble [Op.push 32 K.h44]).map UInt8.toNat)
  i7160 : CodeAt E.toEnv.code 7160 ((assemble [Op.push 32 K.h65]).map UInt8.toNat)
  i7220 : CodeAt E.toEnv.code 7220 ((assemble [Op.push 32 K.h87]).map UInt8.toNat)
  i475 : CodeAt E.toEnv.code 475 ((assemble [Op.push 32 K.k4]).map UInt8.toNat)
  i13020 : CodeAt E.toEnv.code 13020 ((assemble [Op.push 32 K.k4]).map UInt8.toNat)
  i13243 : CodeAt E.toEnv.code 13243 ((assemble [Op.push 32 K.k4]).map UInt8.toNat)
  jd : ∀ p, p ∈ w4JD → E.toEnv.jd p = true

/-- The bytes `bs` are the image from `pc` on, outside the operands of the immutables. -/
def w4Slice (pc : Nat) (bs : List Nat) : Bool :=
  (List.range bs.length).all fun i => w4Free (pc + i) && w4Byte (pc + i) == bs.getD i 0

variable {E : Env3} {K : Imms}

theorem W4Code.at (C : W4Code E K) (pc : Nat) (bs : List Nat) (h : w4Slice pc bs = true) :
    CodeAt E.toEnv.code pc bs := by
  intro i hi
  have hi' := List.all_eq_true.mp h i (List.mem_range.mpr hi)
  simp only [Bool.and_eq_true, beq_iff_eq] at hi'
  rw [C.code _ hi'.1, hi'.2]

theorem W4Code.byte (C : W4Code E K) (pc o : Nat) (h : (w4Free pc && w4Byte pc == o) = true) :
    E.toEnv.code pc = o := by
  simp only [Bool.and_eq_true, beq_iff_eq] at h
  rw [C.code _ h.1, h.2]

theorem W4Code.lt256 (C : W4Code E K) (x : Nat) (h : x ∈ K.all) : x < 2^256 := by
  have := C.lt x h
  omega

/-- A straight-line segment of the image. -/
theorem run_segC (C : W4Code E K) (pc : Nat) (P : List Op) (n : Nat)
    (hk : w4Slice pc ((assemble P).map UInt8.toNat) = true ∧ seg3OK P = true ∧ (assemble P).length = n)
    (pc' : Nat) (hpc' : pc + n = pc')
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (st' : List Nat) (mem' : Nat → Nat)
    (h : ∀ m, ∃ m', run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')) :
    Run E ⟨pc, st, mem, rds⟩ buf ⟨pc', st', mem', rds⟩ buf := by
  intro m
  obtain ⟨m', hr⟩ := h m
  subst hpc'
  have := seg4_run E P (seg3OK_sound _ hk.2.1) pc st mem rds m st' mem' m' buf (C.at pc _ hk.1) hr
  rw [hk.2.2] at this
  exact ⟨m', P.length, this⟩

/-- One turn of two rounds of the spreading of bits: x or-ed with itself shifted by a and masked, then by b. -/
def spr (a b x m1 m2 : Nat) : Nat :=
  wor (wand (wor (wshl a x) x) m1) (wand (wshl b (wor (wshl a x) x)) m2)

end W4
