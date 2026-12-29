/- SPDX-License-Identifier: MIT
   L19f: the code of a frame of ZKNOX_ethdilithium (ZKNoxHQ main 9ddb195, solc 0.8.30 `--via-ir --optimize
   --optimize-runs 1000000 --evm-version osaka`, the settings of foundry.toml; pinned in tests/eth by
   tools/l19f_pin.sh, which also deploys it in pyrevm).

   `ECode E`: the code of the frame is the pinned runtime `ethN` (L19f/Image.lean; the contract has no
   immutables, so every byte is fixed) and its jump destinations include the JUMPDEST instructions of the image
   (`ethJD`, checked against the decoding from pc 0 by `ethJD_reach*` / `ethJD_chunk*`). -/
import MLDSA.KS.Evm4
import MLDSA.KS.Wire.Base
import L19f.Image
set_option autoImplicit false

namespace L19f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

structure ECode (E : Env3) : Prop where
  code : ∀ p, p < ethLen → E.toEnv.code p = ethByte p
  jd : ∀ p, p ∈ ethJD → E.toEnv.jd p = true

/-- The bytes `bs` are the image from `pc` on. -/
def ethSlice (pc : Nat) (bs : List Nat) : Bool :=
  (List.range bs.length).all fun i => decide (pc + i < ethLen) && ethByte (pc + i) == bs.getD i 0

variable {E : Env3}

theorem ECode.at (C : ECode E) (pc : Nat) (bs : List Nat) (h : ethSlice pc bs = true) :
    CodeAt E.toEnv.code pc bs := by
  intro i hi
  have hi' := List.all_eq_true.mp h i (List.mem_range.mpr hi)
  simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at hi'
  rw [C.code _ hi'.1, hi'.2]

theorem ECode.byte (C : ECode E) (pc o : Nat) (h : (decide (pc < ethLen) && ethByte pc == o) = true) :
    E.toEnv.code pc = o := by
  simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at h
  rw [C.code _ h.1, h.2]

/-- A straight-line segment of the image. -/
theorem run_segE (C : ECode E) (pc : Nat) (P : List Op) (n : Nat)
    (hk : ethSlice pc ((assemble P).map UInt8.toNat) = true ∧ seg3OK P = true ∧ (assemble P).length = n)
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

/-- **Non-vacuity of `ECode`**: a frame whose code is the image and whose jump destinations are `ethJD`. -/
def envOf (cd : Nat → UInt8) (cdsize self : Nat) : Env3 where
  toEnv := { code := ethByte, jd := fun p => decide (p ∈ ethJD), cd := cd, gas := 0, call := fun _ _ => none }
  cdsize := cdsize
  self := self

theorem ecode_envOf (cd : Nat → UInt8) (cdsize self : Nat) : ECode (envOf cd cdsize self) :=
  ⟨fun _ _ => rfl, fun p h => by simp [envOf, h]⟩

end L19f
