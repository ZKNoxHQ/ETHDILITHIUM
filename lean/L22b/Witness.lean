/- SPDX-License-Identifier: MIT
   L22b: non-vacuity. A concrete frame (the pinned runtime, `L19f.envOf` with empty calldata, a Keccak function
   (the constant 0) below 2^256) and a concrete memory (free pointer 160, c̃ = 32 zero bytes at 96) satisfy every
   hypothesis of `sample_run` with nH = 2 (SampleIn ends: 56 zero draws) and of `sample_short` with nH = 1
   (SampleIn needs 39 draws, block 0 holds 24): both conclusions are reached on this frame. The internal
   predicates (`CW`, `Pool`, `TapeOK`, `LFrame`) are built from these hypotheses inside `sample_pre`/`loop`. -/
import L22b.Sample
set_option autoImplicit false

namespace L22b.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f L22b

def X0 : Env6 := ⟨envOf (fun _ => 0) 0 0, fun _ => 0, fun _ => 0, fun _ _ => none⟩

def mem0 : Nat → Nat := mstore (mstore (fun _ => 0) 64 160) 96 32

def ct0 : Bytes := List.replicate 32 0

theorem cdz0 : ∀ i, X0.E.cdsize ≤ i → X0.E.toEnv.cd i = 0 := fun _ _ => rfl

theorem fp0 : wordAt mem0 64 = 160 := by
  unfold mem0; rw [rd_ne _ _ _ _ (by omega), rd_same]

theorem ctl0 : wordAt mem0 96 = 32 := by unfold mem0; rw [rd_same]

theorem ctb0 : readMem mem0 (96 + 32) 32 = ct0.map UInt8.toNat := by
  unfold mem0 mstore readMem ct0; decide

theorem some2 : (sampleNoble .l44 (signs (stream X0.keccak 2 ct0)) (draws (stream X0.keccak 2 ct0))).isSome = true := by
  decide +kernel

theorem none1 : sampleNoble .l44 (signs (stream X0.keccak 1 ct0)) (draws (stream X0.keccak 1 ct0)) = none := by
  decide +kernel

/-- `sample_run` fires on a concrete frame. -/
theorem sample_run_fires : ∃ (c : Poly) (mem' : Nat → Nat),
    Run6 X0 ⟨2790, 0 :: 96 :: 0 :: 0 :: 0 :: 2420 :: 0 :: 1697 :: 486 :: 504 :: 0 :: [], mem0, 0⟩ []
      ⟨3984, L21c.core2Stack 0 0 160 0 0 0 0 [], mem', 0⟩ [] ∧
    L21c.Packed mem' 160 c ∧ wordAt mem' 64 = 160 + 0x820 := by
  obtain ⟨c, hc⟩ := Option.isSome_iff_exists.mp some2
  obtain ⟨mem', r, hp, hf, _⟩ := sample_run X0 (ecode_envOf _ _ _) cdz0 [] mem0 0 [] 160 0 96 0 0 0 0 0 ct0 2 c
    fp0 ctl0 ctb0 (by omega) (by omega) (by omega) hc
  exact ⟨c, mem', r, hp, hf⟩

/-- `sample_short` fires on a concrete frame. -/
theorem sample_short_fires : ∃ (mem' : Nat → Nat) (s' i' ctr' : Nat),
    Run6 X0 ⟨2790, 0 :: 96 :: 0 :: 0 :: 0 :: 2420 :: 0 :: 1697 :: 486 :: 504 :: 0 :: [], mem0, 0⟩ []
      ⟨3199, 0 :: 40 :: 1 :: s' :: i' :: ctr' :: 0 :: 160 :: 0 :: 0 :: 0 :: 2420 :: 0 :: 1697 :: 486 :: 504 :: 0 :: [],
        mem', 0⟩ [] ∧ readMem mem' 0 40 = (state X0.keccak ct0 ++ be64 1).map UInt8.toNat ∧ i' < 256 :=
  sample_short X0 (ecode_envOf _ _ _) cdz0 [] mem0 0 [] 160 0 96 0 0 0 0 0 ct0 1 (by omega) fp0 ctl0 ctb0 (by omega)
    (by omega) (by omega) none1

end L22b.W
