/- SPDX-License-Identifier: MIT
   The deployed code of the wire front end `src/ZKNOX_mldsa_wire.sol` (mldsa-verity 62886bc, solc 0.8.30,
   `--via-ir --optimize --optimize-runs 1000000 --evm-version osaka`, the command of
   `formal/tests/check_wire.py` and of `bench/mldsa/negative/run.py`).

   `WireCode E v44 v65 v87 h44 h65 h87`: the code of the frame is the pinned runtime `wireN`
   (Wire/Image.lean) with the nine PUSH32 operands that the constructor writes: the three verifiers
   (two places each) and their three Keccak helpers (one place each). The jump destinations of the frame
   include the JUMPDEST instructions of the image (`wireJD`, checked against the decoding from pc 0 by
   `wireJD_valid`).

   The lemmas of this file turn a decided byte comparison with the image into the facts that the path
   theorems of Evm4 (`run_seg`, `byteAt`) take. -/
import MLDSA.KS.Evm4
import MLDSA.KS.Wire.Image
import MLDSA.KS.Inv.Read
import MLDSA.KS.Wire.Swar

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The code of a frame of the front end, deployed with verifiers `v44 v65 v87` and helpers `h44 h65 h87`. -/
structure WireCode (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) : Prop where
  v44Lt : v44 < 2^160
  v65Lt : v65 < 2^160
  v87Lt : v87 < 2^160
  h44Lt : h44 < 2^160
  h65Lt : h65 < 2^160
  h87Lt : h87 < 2^160
  code : ∀ p, wireFree p = true → E.toEnv.code p = wireByte p
  i566 : CodeAt E.toEnv.code 566 ((assemble [Op.push 32 v44]).map UInt8.toNat)
  i4659 : CodeAt E.toEnv.code 4659 ((assemble [Op.push 32 v44]).map UInt8.toNat)
  i456 : CodeAt E.toEnv.code 456 ((assemble [Op.push 32 v65]).map UInt8.toNat)
  i4716 : CodeAt E.toEnv.code 4716 ((assemble [Op.push 32 v65]).map UInt8.toNat)
  i164 : CodeAt E.toEnv.code 164 ((assemble [Op.push 32 v87]).map UInt8.toNat)
  i4776 : CodeAt E.toEnv.code 4776 ((assemble [Op.push 32 v87]).map UInt8.toNat)
  i4845 : CodeAt E.toEnv.code 4845 ((assemble [Op.push 32 h44]).map UInt8.toNat)
  i4902 : CodeAt E.toEnv.code 4902 ((assemble [Op.push 32 h65]).map UInt8.toNat)
  i4962 : CodeAt E.toEnv.code 4962 ((assemble [Op.push 32 h87]).map UInt8.toNat)
  jd : ∀ p, p ∈ wireJD → E.toEnv.jd p = true

/-- The bytes `bs` are the image from `pc` on, outside the operands of the immutables. -/
def wireSlice (pc : Nat) (bs : List Nat) : Bool :=
  (List.range bs.length).all fun i => wireFree (pc + i) && wireByte (pc + i) == bs.getD i 0

variable {E : Env3} {v44 v65 v87 h44 h65 h87 : Nat}

theorem WireCode.at (C : WireCode E v44 v65 v87 h44 h65 h87) (pc : Nat) (bs : List Nat)
    (h : wireSlice pc bs = true) : CodeAt E.toEnv.code pc bs := by
  intro i hi
  have hi' := List.all_eq_true.mp h i (List.mem_range.mpr hi)
  simp only [Bool.and_eq_true, beq_iff_eq] at hi'
  rw [C.code _ hi'.1, hi'.2]

theorem WireCode.byte (C : WireCode E v44 v65 v87 h44 h65 h87) (pc o : Nat)
    (h : (wireFree pc && wireByte pc == o) = true) : E.toEnv.code pc = o := by
  simp only [Bool.and_eq_true, beq_iff_eq] at h
  rw [C.code _ h.1, h.2]

theorem WireCode.lt256 (C : WireCode E v44 v65 v87 h44 h65 h87) :
    v44 < 2^256 ∧ v65 < 2^256 ∧ v87 < 2^256 ∧ h44 < 2^256 ∧ h65 < 2^256 ∧ h87 < 2^256 := by
  have := C.v44Lt; have := C.v65Lt; have := C.v87Lt; have := C.h44Lt; have := C.h65Lt; have := C.h87Lt
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩ <;> omega

/-- A straight-line segment of the image. -/
theorem run_segW (C : WireCode E v44 v65 v87 h44 h65 h87) (pc : Nat) (P : List Op) (n : Nat)
    (hk : wireSlice pc ((assemble P).map UInt8.toNat) = true ∧ seg3OK P = true ∧ (assemble P).length = n)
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

/-! Reading back a word of memory: the facts that the path generator substitutes. -/

theorem rd_same (m : Nat → Nat) (a v : Nat) : wordAt (mstore m a v) a = v % 2^256 :=
  Inv.wordAt_mstore_same m a v

theorem rd_ne (m : Nat → Nat) (a v b : Nat) (h : a + 32 ≤ b ∨ b + 32 ≤ a) :
    wordAt (mstore m a v) b = wordAt m b := by
  rw [wordAt_eq, wordAt_eq]
  apply wordN_congr
  intro i _
  unfold mstore
  rw [if_neg (by omega)]

theorem rd_wm (m : Nat → Nat) (d : Nat) (o : List Nat) (b : Nat) (h : d + o.length ≤ b ∨ b + 32 ≤ d) :
    wordAt (writeMem m d o) b = wordAt m b := by
  rw [wordAt_eq, wordAt_eq]
  apply wordN_congr
  intro i hi
  exact writeMem_out m d o (b + i) (by omega)

theorem len_map_range (n : Nat) (f : Nat → Nat) : ((List.range n).map f).length = n := by simp

end MLDSA.KS.Wire
