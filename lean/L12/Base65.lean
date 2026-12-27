/- SPDX-License-Identifier: MIT
   L12: the code of a frame of the generic ML-DSA-65 verifier `src/ZKNOX_dilithium65.sol` (mldsa-verity 62886bc,
   solc 0.8.30 `--via-ir --optimize --optimize-runs 1000000 --evm-version osaka`, pinned in tests/generic,
   tools/l12_pin.sh).

   `VCode65 E hp hh fw mx`: the code of the frame is the pinned runtime `v65N` (L12/Image65.lean) with the six
   PUSH32 operands that the constructor writes: the Keccak-f helper `hp` (three places), its selected code hash
   `hh`, the forward kernel `fw` and the matrix kernel `mx`. The jump destinations of the frame include the
   JUMPDEST instructions of the image (`v65JD`, checked by `v65JD_valid`).
   As Wire/Base.lean (L6) for the wire front end. -/
import MLDSA.KS.Evm4
import MLDSA.KS.Wire.Base
import L12.Image65
set_option autoImplicit false

namespace L12
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

structure VCode65 (E : Env3) (hp hh fw mx : Nat) : Prop where
  hpLt : hp < 2^160
  hhLt : hh < 2^256
  fwLt : fw < 2^160
  mxLt : mx < 2^160
  code : ∀ p, v65Free p = true → E.toEnv.code p = v65Byte p
  i142 : CodeAt E.toEnv.code 142 ((assemble [Op.push 32 hp]).map UInt8.toNat)
  i867 : CodeAt E.toEnv.code 867 ((assemble [Op.push 32 hh]).map UInt8.toNat)
  i900 : CodeAt E.toEnv.code 900 ((assemble [Op.push 32 hp]).map UInt8.toNat)
  i2301 : CodeAt E.toEnv.code 2301 ((assemble [Op.push 32 hp]).map UInt8.toNat)
  i2345 : CodeAt E.toEnv.code 2345 ((assemble [Op.push 32 fw]).map UInt8.toNat)
  i2469 : CodeAt E.toEnv.code 2469 ((assemble [Op.push 32 mx]).map UInt8.toNat)
  jd : ∀ p, p ∈ v65JD → E.toEnv.jd p = true

/-- The bytes `bs` are the image from `pc` on, outside the operands of the immutables. -/
def v65Slice (pc : Nat) (bs : List Nat) : Bool :=
  (List.range bs.length).all fun i => v65Free (pc + i) && v65Byte (pc + i) == bs.getD i 0

variable {E : Env3} {hp hh fw mx : Nat}

theorem VCode65.at (C : VCode65 E hp hh fw mx) (pc : Nat) (bs : List Nat)
    (h : v65Slice pc bs = true) : CodeAt E.toEnv.code pc bs := by
  intro i hi
  have hi' := List.all_eq_true.mp h i (List.mem_range.mpr hi)
  simp only [Bool.and_eq_true, beq_iff_eq] at hi'
  rw [C.code _ hi'.1, hi'.2]

theorem VCode65.byte (C : VCode65 E hp hh fw mx) (pc o : Nat)
    (h : (v65Free pc && v65Byte pc == o) = true) : E.toEnv.code pc = o := by
  simp only [Bool.and_eq_true, beq_iff_eq] at h
  rw [C.code _ h.1, h.2]

theorem VCode65.lt256 (C : VCode65 E hp hh fw mx) : hp < 2^256 ∧ hh < 2^256 ∧ fw < 2^256 ∧ mx < 2^256 := by
  have := C.hpLt; have := C.hhLt; have := C.fwLt; have := C.mxLt
  refine ⟨?_, ?_, ?_, ?_⟩ <;> omega

/-- A straight-line segment of the image. -/
theorem run_segV (C : VCode65 E hp hh fw mx) (pc : Nat) (P : List Op) (n : Nat)
    (hk : v65Slice pc ((assemble P).map UInt8.toNat) = true ∧ seg3OK P = true ∧ (assemble P).length = n)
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

end L12
