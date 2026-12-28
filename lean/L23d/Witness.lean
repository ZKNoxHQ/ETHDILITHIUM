/- SPDX-License-Identifier: MIT
   L23d: non-vacuity. On a concrete frame (the pinned runtime, `L19f.envOf` with 2420 zero calldata bytes) and a
   concrete memory (free pointer 96, word 0 anything) every hypothesis of `unpack_run` and of `zRun` (L22a's `ZRun`)
   is met, so both conclusions are reached; `KeyWords` holds for L22a's key-read memory `dTab`; `cdz` holds for
   every frame of L15's world (`cdz_frame6`) and for `envOf (fun _ => 0)`. -/
import L23d.World
set_option autoImplicit false

namespace L23d.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L21c L22a L23d

def E0 : Env3 := envOf (fun _ => 0) 2420 0

def mem0 : Nat → Nat := mstore (fun _ => 0) 64 96

def memN : Nat → Nat := mstore (fun _ => 0) 0 (2 ^ 256 - 1)

theorem fp0 : wordAt mem0 64 = 96 := by unfold mem0; rw [rd_same]

theorem n0 : wordAt memN 0 = 2 ^ 256 - 1 := by unfold memN; rw [rd_same]

/-- `unpack_run` fires: one z row read from calldata offset 0 into a row at 96. -/
theorem unpack_run_fires : ∃ (mem' : Nat → Nat) (fl : Nat),
    Run E0 ⟨4726, 0 :: 96 :: 0xe28 :: [], memN, 0⟩ [] ⟨0xe28, fl :: [], mem', 0⟩ [] ∧
    Packed mem' 96 (fun k => zq - fieldAt E0.toEnv.cd 0 k) := by
  obtain ⟨mem', fl, r, _, _, pk⟩ := unpack_run E0 (ecode_envOf _ _ _) 0 96 0xe28 [] memN 0 [] (by decide) (by decide)
    (by decide) n0 (by decide)
  exact ⟨mem', fl, r, pk⟩

/-- `ZRun` fires (its hypotheses are met on a concrete frame): the run 3508 → 2753 exists. -/
theorem zRun_fires : ∃ (mem' : Nat → Nat) (buf' : List Nat) (b : Nat),
    Run E0 ⟨3508, 0x974 :: 0xac1 :: 0 :: 0 :: [], mem0, 0⟩ [] ⟨2753, 0 :: 96 :: b :: [], mem', 0⟩ buf' ∧
    wordAt mem' 64 = 96 + 0x6540 := by
  obtain ⟨mem', buf', b, r, h64, _⟩ := zRun E0 (ecode_envOf _ _ _) 0 0 96 [] mem0 0 [] (by decide) (by decide) fp0
    (by decide) (by decide)
  exact ⟨mem', buf', b, r, h64⟩

/-- `KeyWords` is inhabited (by the memory of L22a's key read). -/
theorem keyWords_nonvacuous : ∃ mem : Nat → Nat, KeyWords mem := ⟨_, keyWords_dTab E0 (fun _ => 0) 0⟩

/-- `cdz` holds on the frame of the witnesses. -/
theorem cdz0 : ∀ i, E0.cdsize ≤ i → E0.toEnv.cd i = 0 := fun _ _ => rfl

end L23d.W
