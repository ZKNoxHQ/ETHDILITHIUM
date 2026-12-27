/- SPDX-License-Identifier: MIT
   L17b: the code of a frame of the generic ML-DSA-87 verifier `src/ZKNOX_dilithium87.sol` (mldsa-verity 62886bc,
   solc 0.8.30 `--via-ir --optimize --optimize-runs 1000000 --evm-version osaka`, pinned in tests/generic,
   tools/l12_pin.sh).

   `VCode87 E hp hh fw mx`: the code of the frame is the pinned runtime `v87N` (L17b/Image87.lean) with the seven
   PUSH32 operands that the constructor writes: the Keccak-f helper `hp` (pcs 142, 903, 3342), its selected code hash
   `hh` (870), the forward kernel `fw` (3386) and the matrix kernel `mx` (3515, 4194). The jump destinations of the frame include the
   JUMPDEST instructions of the image (`v87JD`, checked by `v87JD_valid`).
   As Wire/Base.lean (L6) for the wire front end. -/
import MLDSA.KS.Evm4
import MLDSA.KS.Wire.Base
import L17b.Image87
set_option autoImplicit false

namespace L17b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

structure VCode87 (E : Env3) (hp hh fw mx : Nat) : Prop where
  hpLt : hp < 2^160
  hhLt : hh < 2^256
  fwLt : fw < 2^160
  mxLt : mx < 2^160
  code : ∀ p, v87Free p = true → E.toEnv.code p = v87Byte p
  i142 : CodeAt E.toEnv.code 142 ((assemble [Op.push 32 hp]).map UInt8.toNat)
  i870 : CodeAt E.toEnv.code 870 ((assemble [Op.push 32 hh]).map UInt8.toNat)
  i903 : CodeAt E.toEnv.code 903 ((assemble [Op.push 32 hp]).map UInt8.toNat)
  i3342 : CodeAt E.toEnv.code 3342 ((assemble [Op.push 32 hp]).map UInt8.toNat)
  i3386 : CodeAt E.toEnv.code 3386 ((assemble [Op.push 32 fw]).map UInt8.toNat)
  i3515 : CodeAt E.toEnv.code 3515 ((assemble [Op.push 32 mx]).map UInt8.toNat)
  i4194 : CodeAt E.toEnv.code 4194 ((assemble [Op.push 32 mx]).map UInt8.toNat)
  jd : ∀ p, p ∈ v87JD → E.toEnv.jd p = true

/-- The bytes `bs` are the image from `pc` on, outside the operands of the immutables. -/
def v87Slice (pc : Nat) (bs : List Nat) : Bool :=
  (List.range bs.length).all fun i => v87Free (pc + i) && v87Byte (pc + i) == bs.getD i 0

variable {E : Env3} {hp hh fw mx : Nat}

theorem VCode87.at (C : VCode87 E hp hh fw mx) (pc : Nat) (bs : List Nat)
    (h : v87Slice pc bs = true) : CodeAt E.toEnv.code pc bs := by
  intro i hi
  have hi' := List.all_eq_true.mp h i (List.mem_range.mpr hi)
  simp only [Bool.and_eq_true, beq_iff_eq] at hi'
  rw [C.code _ hi'.1, hi'.2]

theorem VCode87.byte (C : VCode87 E hp hh fw mx) (pc o : Nat)
    (h : (v87Free pc && v87Byte pc == o) = true) : E.toEnv.code pc = o := by
  simp only [Bool.and_eq_true, beq_iff_eq] at h
  rw [C.code _ h.1, h.2]

theorem VCode87.lt256 (C : VCode87 E hp hh fw mx) : hp < 2^256 ∧ hh < 2^256 ∧ fw < 2^256 ∧ mx < 2^256 := by
  have := C.hpLt; have := C.hhLt; have := C.fwLt; have := C.mxLt
  refine ⟨?_, ?_, ?_, ?_⟩ <;> omega

/-- A straight-line segment of the image. -/
theorem run_segV (C : VCode87 E hp hh fw mx) (pc : Nat) (P : List Op) (n : Nat)
    (hk : v87Slice pc ((assemble P).map UInt8.toNat) = true ∧ seg3OK P = true ∧ (assemble P).length = n)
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

end L17b
