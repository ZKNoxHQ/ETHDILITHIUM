/- SPDX-License-Identifier: MIT -/
-- L0 smoke test: the FIPS 204 transcription (vendor/standards) and the base model (MLDSA) are
-- reachable from one module on Lean 4.36.0. No relation between them is claimed here.
import MLDSA.Concrete
import Standards.Fips204

open Standards in
/-- FIPS 204, Algorithm 3 (ML-DSA.Verify), for ML-DSA-65 with the functions of the text of FIPS 202. -/
example : @Fips204.ML_DSA.Verify Fips204.ML_DSA_65 Fips202.Functions.text =
    fun pk M σ ctx => @Fips204.ML_DSA.Verify Fips204.ML_DSA_65 Fips202.Functions.text pk M σ ctx := rfl

/-- The base model: Noble's verification, parametric in the XOF, here the finite SHAKE prefixes `fips`. -/
example : MLDSA.verifyNoble .l65 (MLDSA.fips 5 1) =
    fun pk msg sig ctx => MLDSA.verifyNoble .l65 (MLDSA.fips 5 1) pk msg sig ctx := rfl

#check @Standards.Fips204.ML_DSA.Verify
#check @MLDSA.verifyNoble
#check (@Standards.Fips204.ML_DSA.Verify Standards.Fips204.ML_DSA_65 Standards.Fips202.Functions.text)
#check (MLDSA.verifyNoble .l65 (MLDSA.fips 5 1))

#print axioms Standards.Fips204.ML_DSA.Verify
#print axioms MLDSA.verifyNoble
#print axioms MLDSA.verify_eq
