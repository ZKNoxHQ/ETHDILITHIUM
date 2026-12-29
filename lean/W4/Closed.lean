/- SPDX-License-Identifier: MIT
   W4: **closed forms of W4/Final.lean**: the frame `world4` (W4/World.lean) on the ACVP sigVer keys of ML-DSA-44, 65
   and 87 (L5j, as L21e/Closed44.lean), the zero digest and the empty signature, with each of the two 4-way helpers and
   every transport whose derived polynomials take one block (`partialPlan`, `derivedPlan`, `mode1DPlan`, `mode1Plan`
   and `explicitPlan` are such transports). No hypothesis on the world is left: the hypotheses of the headlines are
   jointly satisfiable. FIPS 204 rejects the empty signature, so the front end does not accept it. -/
import W4.World
import L21e.Closed44
import L21e.Closed65
import L21e.Closed87

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (codeOsaka codeBogota)
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host
open L21e (dig0 valid_of_one hdef_empty hwallet_empty fips_empty)

/-! ### ML-DSA-44 -/

/-- The wire key of the ACVP ML-DSA-44 key under a transport. -/
def key4_44 (plan : MLDSA.Wire.Plan) : Bytes := Wire4x.encode .l44 (fips 255 1) L5j.K.pkLit L5j.K.keyLit plan

/-- The front end on `verify(key4_44 plan, dig0, [])`, with the 4-way helper c. -/
noncomputable def W4_44 (c : List UInt8) (plan : MLDSA.Wire.Plan) : Env5 := world4 c (key4_44 plan) dig0 []

noncomputable def acc4_44 (c : List UInt8) (plan : MLDSA.Wire.Plan) : Res :=
  .ret (acceptOut ((W4_44 c plan).keccak ((serialize L5j.K.keyLit).map UInt8.toNat)))

theorem wire4_44_closed (c : List UInt8) (hc : c = codeOsaka ∨ c = codeBogota) (plan : MLDSA.Wire.Plan)
    (h1 : ∀ f b, plan.blocks f = some b → b = 1) :
    RunEnd5 (W4_44 c plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc4_44 c plan) ↔
      FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true := by
  obtain ⟨C, m44, m65, m87, HF, H4, D, hk, hz⟩ := world4_hyps c hc (key4_44 plan) dig0 []
  exact wire4_44_nist (W4_44 c plan) KW C [] (fun _ => 0) 0 [] 255 1 ideal 0 0 (by decide) 1 0 2 3 m44 hk
    L5j.K.pkLit L5j.K.keyLit L21e.hpk44 L21e.hk44 plan (valid_of_one _ _ _ (by decide) _ plan h1) dig0 [] D (by decide)
    (by decide) (fun _ => by decide) hz HF H4 (hdef_empty _ _ _ _ _ _ L21e.hpk44 L21e.hk44)

theorem wire4_44_sound_closed (c : List UInt8) (hc : c = codeOsaka ∨ c = codeBogota) (plan : MLDSA.Wire.Plan)
    (h1 : ∀ f b, plan.blocks f = some b → b = 1)
    (hacc : RunEnd5 (W4_44 c plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc4_44 c plan)) :
    FIPS204.Verify .l44 (FIPS204.shake 255 1) L5j.K.pkLit dig0.val [] [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize L5j.K.keyLit).map UInt8.toNat ∧
        (W4_44 c plan).keccak B = (W4_44 c plan).keccak ((serialize L5j.K.keyLit).map UInt8.toNat) := by
  obtain ⟨C, m44, m65, m87, HF, H4, D, hk, hz⟩ := world4_hyps c hc (key4_44 plan) dig0 []
  have hdec := Wire4x.decode_encode .l44 (fips 255 1) _ _ plan L21e.hpk44 L21e.hk44 (fips_length 255 1 64 _)
    (valid_of_one _ _ _ (by decide) _ plan h1)
  exact wire4_44_sound (W4_44 c plan) KW C [] (fun _ => 0) 0 [] 255 1 ideal 0 0 (by decide) 1 0 2 3 m44 hk
    (key4_44 plan) dig0 [] D ⟨_, hdec⟩ (by decide) (by decide) (fun _ => by decide) hz HF H4
    .l44 L5j.K.pkLit L5j.K.keyLit L21e.hpk44 L21e.hk44 (hwallet_empty _ _ _ _ _ _ _ _ _ L21e.hpk44 L21e.hk44) hacc

/-- The front end does not accept the empty signature. -/
theorem wire4_44_rejects (c : List UInt8) (hc : c = codeOsaka ∨ c = codeBogota) (plan : MLDSA.Wire.Plan)
    (h1 : ∀ f b, plan.blocks f = some b → b = 1) :
    ¬ RunEnd5 (W4_44 c plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc4_44 c plan) := fun h =>
  fips_empty _ _ _ _ _ _ L21e.hpk44 L21e.hk44 ((wire4_44_closed c hc plan h1).1 h)

/-! ### ML-DSA-65 -/

/-- The wire key of the ACVP ML-DSA-65 key under a transport. -/
def key4_65 (plan : MLDSA.Wire.Plan) : Bytes := Wire4x.encode .l65 (fips 255 1) L11.pkLit L11.keyLit plan

/-- The front end on `verify(key4_65 plan, dig0, [])`, with the 4-way helper c. -/
noncomputable def W4_65 (c : List UInt8) (plan : MLDSA.Wire.Plan) : Env5 := world4 c (key4_65 plan) dig0 []

noncomputable def acc4_65 (c : List UInt8) (plan : MLDSA.Wire.Plan) : Res :=
  .ret (acceptOut ((W4_65 c plan).keccak ((serialize L11.keyLit).map UInt8.toNat)))

theorem wire4_65_closed (c : List UInt8) (hc : c = codeOsaka ∨ c = codeBogota) (plan : MLDSA.Wire.Plan)
    (h1 : ∀ f b, plan.blocks f = some b → b = 1) :
    RunEnd5 (W4_65 c plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc4_65 c plan) ↔
      FIPS204.Verify .l65 (FIPS204.shake 255 1) L11.pkLit dig0.val [] [] = some true := by
  obtain ⟨C, m44, m65, m87, HF, H4, D, hk, hz⟩ := world4_hyps c hc (key4_65 plan) dig0 []
  exact wire4_65_nist (W4_65 c plan) KW C [] (fun _ => 0) 0 [] 255 1 ideal 0 0 (by decide) 1 0 2 3 m65 hk
    L11.pkLit L11.keyLit L21e.hpk65 L21e.hk65 plan (valid_of_one _ _ _ (by decide) _ plan h1) dig0 [] D (by decide)
    (by decide) (fun _ => by decide) hz HF H4 (hdef_empty _ _ _ _ _ _ L21e.hpk65 L21e.hk65)

theorem wire4_65_sound_closed (c : List UInt8) (hc : c = codeOsaka ∨ c = codeBogota) (plan : MLDSA.Wire.Plan)
    (h1 : ∀ f b, plan.blocks f = some b → b = 1)
    (hacc : RunEnd5 (W4_65 c plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc4_65 c plan)) :
    FIPS204.Verify .l65 (FIPS204.shake 255 1) L11.pkLit dig0.val [] [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize L11.keyLit).map UInt8.toNat ∧
        (W4_65 c plan).keccak B = (W4_65 c plan).keccak ((serialize L11.keyLit).map UInt8.toNat) := by
  obtain ⟨C, m44, m65, m87, HF, H4, D, hk, hz⟩ := world4_hyps c hc (key4_65 plan) dig0 []
  have hdec := Wire4x.decode_encode .l65 (fips 255 1) _ _ plan L21e.hpk65 L21e.hk65 (fips_length 255 1 64 _)
    (valid_of_one _ _ _ (by decide) _ plan h1)
  exact wire4_65_sound (W4_65 c plan) KW C [] (fun _ => 0) 0 [] 255 1 ideal 0 0 (by decide) 1 0 2 3 m65 hk
    (key4_65 plan) dig0 [] D ⟨_, hdec⟩ (by decide) (by decide) (fun _ => by decide) hz HF H4
    .l65 L11.pkLit L11.keyLit L21e.hpk65 L21e.hk65 (hwallet_empty _ _ _ _ _ _ _ _ _ L21e.hpk65 L21e.hk65) hacc

/-- The front end does not accept the empty signature. -/
theorem wire4_65_rejects (c : List UInt8) (hc : c = codeOsaka ∨ c = codeBogota) (plan : MLDSA.Wire.Plan)
    (h1 : ∀ f b, plan.blocks f = some b → b = 1) :
    ¬ RunEnd5 (W4_65 c plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc4_65 c plan) := fun h =>
  fips_empty _ _ _ _ _ _ L21e.hpk65 L21e.hk65 ((wire4_65_closed c hc plan h1).1 h)

/-! ### ML-DSA-87 -/

/-- The wire key of the ACVP ML-DSA-87 key under a transport. -/
def key4_87 (plan : MLDSA.Wire.Plan) : Bytes := Wire4x.encode .l87 (fips 255 1) L14b.K.pkLit L14b.K.keyLit plan

/-- The front end on `verify(key4_87 plan, dig0, [])`, with the 4-way helper c. -/
noncomputable def W4_87 (c : List UInt8) (plan : MLDSA.Wire.Plan) : Env5 := world4 c (key4_87 plan) dig0 []

noncomputable def acc4_87 (c : List UInt8) (plan : MLDSA.Wire.Plan) : Res :=
  .ret (acceptOut ((W4_87 c plan).keccak ((serialize L14b.K.keyLit).map UInt8.toNat)))

theorem wire4_87_closed (c : List UInt8) (hc : c = codeOsaka ∨ c = codeBogota) (plan : MLDSA.Wire.Plan)
    (h1 : ∀ f b, plan.blocks f = some b → b = 1) :
    RunEnd5 (W4_87 c plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc4_87 c plan) ↔
      FIPS204.Verify .l87 (FIPS204.shake 255 1) L14b.K.pkLit dig0.val [] [] = some true := by
  obtain ⟨C, m44, m65, m87, HF, H4, D, hk, hz⟩ := world4_hyps c hc (key4_87 plan) dig0 []
  exact wire4_87_nist (W4_87 c plan) KW C [] (fun _ => 0) 0 [] 255 1 ideal 0 0 (by decide) 1 0 2 3 m87 hk
    L14b.K.pkLit L14b.K.keyLit L21e.hpk87 L21e.hk87 plan (valid_of_one _ _ _ (by decide) _ plan h1) dig0 [] D (by decide)
    (by decide) (fun _ => by decide) hz HF H4 (hdef_empty _ _ _ _ _ _ L21e.hpk87 L21e.hk87)

theorem wire4_87_sound_closed (c : List UInt8) (hc : c = codeOsaka ∨ c = codeBogota) (plan : MLDSA.Wire.Plan)
    (h1 : ∀ f b, plan.blocks f = some b → b = 1)
    (hacc : RunEnd5 (W4_87 c plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc4_87 c plan)) :
    FIPS204.Verify .l87 (FIPS204.shake 255 1) L14b.K.pkLit dig0.val [] [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize L14b.K.keyLit).map UInt8.toNat ∧
        (W4_87 c plan).keccak B = (W4_87 c plan).keccak ((serialize L14b.K.keyLit).map UInt8.toNat) := by
  obtain ⟨C, m44, m65, m87, HF, H4, D, hk, hz⟩ := world4_hyps c hc (key4_87 plan) dig0 []
  have hdec := Wire4x.decode_encode .l87 (fips 255 1) _ _ plan L21e.hpk87 L21e.hk87 (fips_length 255 1 64 _)
    (valid_of_one _ _ _ (by decide) _ plan h1)
  exact wire4_87_sound (W4_87 c plan) KW C [] (fun _ => 0) 0 [] 255 1 ideal 0 0 (by decide) 1 0 2 3 m87 hk
    (key4_87 plan) dig0 [] D ⟨_, hdec⟩ (by decide) (by decide) (fun _ => by decide) hz HF H4
    .l87 L14b.K.pkLit L14b.K.keyLit L21e.hpk87 L21e.hk87 (hwallet_empty _ _ _ _ _ _ _ _ _ L21e.hpk87 L21e.hk87) hacc

/-- The front end does not accept the empty signature. -/
theorem wire4_87_rejects (c : List UInt8) (hc : c = codeOsaka ∨ c = codeBogota) (plan : MLDSA.Wire.Plan)
    (h1 : ∀ f b, plan.blocks f = some b → b = 1) :
    ¬ RunEnd5 (W4_87 c plan) ⟨0, [], fun _ => 0, 0⟩ [] (acc4_87 c plan) := fun h =>
  fips_empty _ _ _ _ _ _ L21e.hpk87 L21e.hk87 ((wire4_87_closed c hc plan h1).1 h)

end W4
