/- SPDX-License-Identifier: MIT
   L21e: **closed wire headlines for ML-DSA-44** (ACVP ML-DSA-44 sigVer key of L5j, every transport kind).

   In the frame `wworld wire dig0 []` of `L21e/World.lean` (front end runtime with verifiers 4, 5, 6 and helper 1,
   calldata `verify(wire, dig0, [])`, generic verifiers and helper image installed), the wire headlines of L17e /
   L21e are applied with **every hypothesis discharged**: `WireCode`, `VerifierModel44S`, `FrontHelper`,
   `VerifyCall`, `hk256`, `hz`, `hmem`, `hv`, `hx`, `hs`, the key (`hk`, `hpk`: ExpandA of the ACVP key in the
   kernel, L5j), the transport (`plan.Valid`, `fipsT1`, mask), and `hdef`. The theorems below have no hypothesis.

   Transports: `explicitPlan` (mode 0, every polynomial explicit), `partialPlan` (mode 0, polynomial 0 of Â
   derived from one SHAKE128 block, the others explicit), `derivedPlan` (mode 0, every polynomial derived from one
   block, mask 0), `L6f.mode1Plan` (mode 1, every polynomial explicit) and `mode1DPlan` (mode 1, polynomial 0
   derived). The XOF budgets are (255, 1); the signature is the empty one, so FIPS 204 rejects (`hdef` holds by the
   length check of the verifier; an accepting ACVP signature would need nist-lean's verifier run in the kernel). -/
import L21e.World
import L21e.Front44
import L5j.Key
import L21e.Vec

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L21e
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

/-! ### ML-DSA-44 -/

theorem hk44 : expandFront .l44 (fips 255 1) L5j.K.pkLit = some L5j.K.keyLit :=
  expandFront_stable .l44 (by decide : 5 ≤ 255) (Nat.le_refl 1) _ _ (by rw [expand_eq]; exact L5j.K.expand_pkLit44 1)

theorem hpk44 : L5j.K.pkLit.length = Level.l44.pkBytes := by rw [L5j.K.pkLit_length]; rfl

/-- The wire key of the ACVP ML-DSA-44 key under a transport. -/
def wire44 (plan : MLDSA.Wire.Plan) : Bytes := MLDSA.Wire.encode .l44 (fips 255 1) L5j.K.pkLit L5j.K.keyLit plan

/-- The frame of the front end on `verify(wire44 plan, dig0, [])`. -/
noncomputable def W44 (plan : MLDSA.Wire.Plan) : Env5 := wworld (wire44 plan) dig0 []

/-- The accept output of the front end on the ACVP key. -/
noncomputable def acc44 (plan : MLDSA.Wire.Plan) : Res :=
  .ret (acceptOut ((W44 plan).keccak ((serialize L5j.K.keyLit).map UInt8.toNat)))

/-- **Closed, explicit transport** (L17e's `wire_frontend44_nist`, every hypothesis discharged). -/
theorem wire_frontend44_explicit_closed :
    RunEnd5 (W44 explicitPlan) ⟨0, [], fun _ => 0, 0⟩ [] (acc44 explicitPlan) ↔
      FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true :=
  L17e.wire_frontend44_nist (W44 explicitPlan) 4 5 6 1 1 1 (wireCode_w _ _ _) [] (fun _ => 0) 0 [] 255 1 ideal 0 0
    1 0 2 3 (vm44_w _ _ _) (hk256_w _ _ _) L5j.K.pkLit L5j.K.keyLit hpk44 hk44 dig0 [] (verifyCall_w _ _ _)
    (by decide) (by decide) (hdef_empty _ _ _ _ _ _ hpk44 hk44)

/-- **Closed, every mode-0 transport**: `wire_frontend44_nistP_W` (no `hperm`) on a valid mode-0 plan whose derived
    polynomials take one block. -/
theorem wire_frontend44_nistP_closed (plan : MLDSA.Wire.Plan) (hT : plan.fipsT1 = false)
    (h1 : ∀ f b, plan.blocks f = some b → b = 1) :
    RunEnd5 (W44 plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc44 plan) ↔
      FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true :=
  wire_frontend44_nistP_W (W44 plan) 4 5 6 1 1 1 (wireCode_w _ _ _) [] (fun _ => 0) 0 [] 255 1 ideal 0 0
    (by decide) 1 0 2 3 (vm44_w _ _ _) (hk256_w _ _ _) L5j.K.pkLit L5j.K.keyLit hpk44 hk44 plan hT
    (valid_of_one _ _ _ (by decide) _ plan h1) dig0 [] (verifyCall_w _ _ _) (by decide) (by decide)
    (fun _ => by decide) (fun i _ => hz_w _ _ _ i) (frontHelper_w _ _ _) (hdef_empty _ _ _ _ _ _ hpk44 hk44)

/-- **Closed, every mode-1 transport** (`wire_frontend44_mode1_W`) whose derived polynomials take one block. -/
theorem wire_frontend44_mode1_closed (plan : MLDSA.Wire.Plan) (hT : plan.fipsT1 = true)
    (h1 : ∀ f b, plan.blocks f = some b → b = 1) :
    RunEnd5 (W44 plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc44 plan) ↔
      FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true :=
  wire_frontend44_mode1_W (W44 plan) 4 5 6 1 1 1 (wireCode_w _ _ _) [] (fun _ => 0) 0 [] 255 1 ideal 0 0
    (by decide) 1 0 2 3 (vm44_w _ _ _) (hk256_w _ _ _) L5j.K.pkLit L5j.K.keyLit hpk44 hk44 plan hT
    (valid_of_one _ _ _ (by decide) _ plan h1) dig0 [] (verifyCall_w _ _ _) (by decide) (by decide)
    (fun _ => by decide) (fun i _ => hz_w _ _ _ i) (frontHelper_w _ _ _) (hdef_empty _ _ _ _ _ _ hpk44 hk44)

/-- **Closed, derived transport with a clear mask bit** (`wire_frontend44_nistD_W`). -/
theorem wire_frontend44_nistD_closed (plan : MLDSA.Wire.Plan) (hT : plan.fipsT1 = false)
    (h1 : ∀ f b, plan.blocks f = some b → b = 1) (hfull : MLDSA.Wire.maskOf 16 plan.blocks ≠ 2^16 - 1) :
    RunEnd5 (W44 plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc44 plan) ↔
      FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true :=
  wire_frontend44_nistD_W (W44 plan) 4 5 6 1 1 1 (wireCode_w _ _ _) [] (fun _ => 0) 0 [] 255 1 ideal 0 0
    (by decide) 1 0 2 3 (vm44_w _ _ _) (hk256_w _ _ _) L5j.K.pkLit L5j.K.keyLit hpk44 hk44 plan hT
    (valid_of_one _ _ _ (by decide) _ plan h1) hfull dig0 [] (verifyCall_w _ _ _) (by decide) (by decide)
    (fun _ => by decide) (fun i _ => hz_w _ _ _ i) (frontHelper_w _ _ _) (hdef_empty _ _ _ _ _ _ hpk44 hk44)

/-- **Closed, soundness, derived transport** (`wire_frontend44_soundD_W`): an accepting run is a FIPS 204 accept or
    a keccak collision. -/
theorem wire_frontend44_soundD_closed (plan : MLDSA.Wire.Plan) (hT : plan.fipsT1 = false)
    (h1 : ∀ f b, plan.blocks f = some b → b = 1) (hfull : MLDSA.Wire.maskOf 16 plan.blocks ≠ 2^16 - 1)
    (hacc : RunEnd5 (W44 plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc44 plan)) :
    FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize L5j.K.keyLit).map UInt8.toNat ∧
        (W44 plan).keccak B = (W44 plan).keccak ((serialize L5j.K.keyLit).map UInt8.toNat) := by
  have hpv := valid_of_one .l44 255 1 (by decide) (L5j.K.pkLit.take 32) plan h1
  have htr := (expanded_layout .l44 (fips 255 1) _ _ (fips_length 255 1 64 L5j.K.pkLit) hk44).digest
  have hn1 := L6d.encode_length_ge .l44 (fips 255 1) _ _ plan hT hfull (by rw [hpk44]; decide) htr
  have hhead := L6d.encode_take .l44 (fips 255 1) L5j.K.pkLit L5j.K.keyLit plan 3 rfl
  rw [hT] at hhead
  have hdec := MLDSA.Wire.decode_encode .l44 (fips 255 1) _ _ plan hpk44 hk44 (fips_length 255 1 64 _) hpv
  exact wire_frontend44_soundD_W (W44 plan) 4 5 6 1 1 1 (wireCode_w _ _ _) [] (fun _ => 0) 0 [] 255 1 ideal 0 0
    (by decide) 1 0 2 3 (vm44_w _ _ _) (hk256_w _ _ _) (wire44 plan) dig0 [] (verifyCall_w _ _ _) _ hn1 hhead
    (MLDSA.Wire.maskOf_lt _ _) hfull ⟨_, _, hdec⟩ (by decide) (by decide) (fun _ => by decide)
    (fun i _ => hz_w _ _ _ i) (frontHelper_w _ _ _) .l44 L5j.K.pkLit L5j.K.keyLit hpk44 hk44
    (hwallet_empty _ _ _ _ _ _ _ _ _ hpk44 hk44) hacc

/-- **Closed, soundness, mode 1** (`wire_frontend44_mode1_sound_W`). -/
theorem wire_frontend44_mode1_sound_closed (plan : MLDSA.Wire.Plan) (hT : plan.fipsT1 = true)
    (h1 : ∀ f b, plan.blocks f = some b → b = 1)
    (hacc : RunEnd5 (W44 plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc44 plan)) :
    FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize L5j.K.keyLit).map UInt8.toNat ∧
        (W44 plan).keccak B = (W44 plan).keccak ((serialize L5j.K.keyLit).map UInt8.toNat) := by
  have hpv := valid_of_one .l44 255 1 (by decide) (L5j.K.pkLit.take 32) plan h1
  have hhead := L6d.encode_take .l44 (fips 255 1) L5j.K.pkLit L5j.K.keyLit plan 3 rfl
  rw [hT] at hhead
  have hdec := MLDSA.Wire.decode_encode .l44 (fips 255 1) _ _ plan hpk44 hk44 (fips_length 255 1 64 _) hpv
  exact wire_frontend44_mode1_sound_W (W44 plan) 4 5 6 1 1 1 (wireCode_w _ _ _) [] (fun _ => 0) 0 [] 255 1 ideal 0 0
    (by decide) 1 0 2 3 (vm44_w _ _ _) (hk256_w _ _ _) (wire44 plan) dig0 [] (verifyCall_w _ _ _) _ hhead
    (MLDSA.Wire.maskOf_lt _ _) ⟨_, _, hdec⟩ (by decide) (by decide) (fun _ => by decide)
    (fun i _ => hz_w _ _ _ i) (frontHelper_w _ _ _) .l44 L5j.K.pkLit L5j.K.keyLit hpk44 hk44
    (hwallet_empty _ _ _ _ _ _ _ _ _ hpk44 hk44) hacc

/-! #### The four transport kinds, no hypothesis at all -/

theorem wire_frontend44_explicitP_closed :
    RunEnd5 (W44 explicitPlan) ⟨0, [], fun _ => 0, 0⟩ [] (acc44 explicitPlan) ↔
      FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true :=
  wire_frontend44_nistP_closed explicitPlan rfl explicit_one

theorem wire_frontend44_partial_closed :
    RunEnd5 (W44 partialPlan) ⟨0, [], fun _ => 0, 0⟩ [] (acc44 partialPlan) ↔
      FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true :=
  wire_frontend44_nistD_closed partialPlan rfl partial_one (by decide)

theorem wire_frontend44_derived_closed :
    RunEnd5 (W44 derivedPlan) ⟨0, [], fun _ => 0, 0⟩ [] (acc44 derivedPlan) ↔
      FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true :=
  wire_frontend44_nistD_closed derivedPlan rfl derived_one (by decide)

theorem wire_frontend44_mode1E_closed :
    RunEnd5 (W44 L6f.mode1Plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc44 L6f.mode1Plan) ↔
      FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true :=
  wire_frontend44_mode1_closed L6f.mode1Plan rfl mode1_one

theorem wire_frontend44_mode1D_closed :
    RunEnd5 (W44 mode1DPlan) ⟨0, [], fun _ => 0, 0⟩ [] (acc44 mode1DPlan) ↔
      FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true :=
  wire_frontend44_mode1_closed mode1DPlan rfl mode1D_one

theorem wire_frontend44_partial_sound_closed (hacc : RunEnd5 (W44 partialPlan) ⟨0, [], fun _ => 0, 0⟩ [] (acc44 partialPlan)) :
    FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize L5j.K.keyLit).map UInt8.toNat ∧
        (W44 partialPlan).keccak B = (W44 partialPlan).keccak ((serialize L5j.K.keyLit).map UInt8.toNat) :=
  wire_frontend44_soundD_closed partialPlan rfl partial_one (by decide) hacc

theorem wire_frontend44_mode1D_sound_closed (hacc : RunEnd5 (W44 mode1DPlan) ⟨0, [], fun _ => 0, 0⟩ [] (acc44 mode1DPlan)) :
    FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize L5j.K.keyLit).map UInt8.toNat ∧
        (W44 mode1DPlan).keccak B = (W44 mode1DPlan).keccak ((serialize L5j.K.keyLit).map UInt8.toNat) :=
  wire_frontend44_mode1_sound_closed mode1DPlan rfl mode1D_one hacc

/-! #### The front end does not accept the empty signature, for every transport kind -/

theorem wire_frontend44_rejects_closed (plan : MLDSA.Wire.Plan) (h1 : ∀ f b, plan.blocks f = some b → b = 1) :
    ¬ RunEnd5 (W44 plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc44 plan) := by
  intro h
  cases hT : plan.fipsT1
  · exact fips_empty _ _ _ _ _ _ hpk44 hk44 ((wire_frontend44_nistP_closed plan hT h1).1 h)
  · exact fips_empty _ _ _ _ _ _ hpk44 hk44 ((wire_frontend44_mode1_closed plan hT h1).1 h)

end L21e
