/- SPDX-License-Identifier: MIT
   L17a: the code of a frame of the generic ML-DSA-44 verifier `src/ZKNOX_dilithium.sol` (mldsa-verity 62886bc,
   solc 0.8.30 `--via-ir --optimize --optimize-runs 1000000 --evm-version osaka`, pinned in tests/generic by L12,
   tools/l12_pin.sh). The ML-DSA-44 instance of L12/Base65.lean.

   `VCode44 E hp hh fw mx`: the code of the frame is the pinned runtime `v44N` (L17a/Image44.lean) with the six
   PUSH32 operands that the constructor writes: the Keccak-f helper `hp` (at 142, 900, 1854), its selected code
   hash `hh` (867), the forward kernel `fw` (1898) and the matrix kernel `mx` (2021). The jump destinations of the
   frame include the JUMPDEST instructions of the image (`v44JD`, checked by `v44JD_valid`). -/
import MLDSA.KS.Evm4
import MLDSA.KS.Wire.Base
import L17a.Image44
set_option autoImplicit false

namespace L17a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

structure VCode44 (E : Env3) (hp hh fw mx : Nat) : Prop where
  hpLt : hp < 2^160
  hhLt : hh < 2^256
  fwLt : fw < 2^160
  mxLt : mx < 2^160
  code : ∀ p, v44Free p = true → E.toEnv.code p = v44Byte p
  i142 : CodeAt E.toEnv.code 142 ((assemble [Op.push 32 hp]).map UInt8.toNat)
  i867 : CodeAt E.toEnv.code 867 ((assemble [Op.push 32 hh]).map UInt8.toNat)
  i900 : CodeAt E.toEnv.code 900 ((assemble [Op.push 32 hp]).map UInt8.toNat)
  i1854 : CodeAt E.toEnv.code 1854 ((assemble [Op.push 32 hp]).map UInt8.toNat)
  i1898 : CodeAt E.toEnv.code 1898 ((assemble [Op.push 32 fw]).map UInt8.toNat)
  i2021 : CodeAt E.toEnv.code 2021 ((assemble [Op.push 32 mx]).map UInt8.toNat)
  jd : ∀ p, p ∈ v44JD → E.toEnv.jd p = true

/-- The bytes `bs` are the image from `pc` on, outside the operands of the immutables. -/
def v44Slice (pc : Nat) (bs : List Nat) : Bool :=
  (List.range bs.length).all fun i => v44Free (pc + i) && v44Byte (pc + i) == bs.getD i 0

variable {E : Env3} {hp hh fw mx : Nat}

theorem VCode44.at (C : VCode44 E hp hh fw mx) (pc : Nat) (bs : List Nat)
    (h : v44Slice pc bs = true) : CodeAt E.toEnv.code pc bs := by
  intro i hi
  have hi' := List.all_eq_true.mp h i (List.mem_range.mpr hi)
  simp only [Bool.and_eq_true, beq_iff_eq] at hi'
  rw [C.code _ hi'.1, hi'.2]

theorem VCode44.byte (C : VCode44 E hp hh fw mx) (pc o : Nat)
    (h : (v44Free pc && v44Byte pc == o) = true) : E.toEnv.code pc = o := by
  simp only [Bool.and_eq_true, beq_iff_eq] at h
  rw [C.code _ h.1, h.2]

theorem VCode44.lt256 (C : VCode44 E hp hh fw mx) : hp < 2^256 ∧ hh < 2^256 ∧ fw < 2^256 ∧ mx < 2^256 := by
  have := C.hpLt; have := C.hhLt; have := C.fwLt; have := C.mxLt
  refine ⟨?_, ?_, ?_, ?_⟩ <;> omega

/-- A straight-line segment of the image. -/
theorem run_segV44 (C : VCode44 E hp hh fw mx) (pc : Nat) (P : List Op) (n : Nat)
    (hk : v44Slice pc ((assemble P).map UInt8.toNat) = true ∧ seg3OK P = true ∧ (assemble P).length = n)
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

end L17a
