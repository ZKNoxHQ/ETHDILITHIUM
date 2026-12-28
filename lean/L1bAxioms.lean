/- SPDX-License-Identifier: MIT -/
-- Theorems of L1b: the frame of DFQ65X2 against FIPS 204 without budgets and against Anthropic's
-- ML_DSA.Verify (L7.AVerify). Each must depend on propext, Classical.choice, Quot.sound at most.
import L1b.Anthropic

#print axioms MLDSA.FIPS204.noble_of_verify
#print axioms MLDSA.KS.Host.expandNoble_stable
#print axioms MLDSA.KS.Host.expandA_isSome
#print axioms MLDSA.KS.Host.verify_lift
#print axioms MLDSA.KS.Host.expandNoble_ball
#print axioms MLDSA.KS.Host.key_at
#print axioms MLDSA.KS.Host.fips_of_nonreject
#print axioms MLDSA.KS.Host.dfq65x2_verify_verdict
#print axioms MLDSA.KS.Host.dfq65x2_verify_ctx_verdict
#print axioms MLDSA.KS.Host.dfq65x2_verify_sound_verdict
#print axioms MLDSA.KS.Host.dfq65x2_verify_ctx_sound_verdict
#print axioms MLDSA.KS.Host.anthropic_of_fips
#print axioms MLDSA.KS.Host.dfq65x2_verify_anthropic
#print axioms MLDSA.KS.Host.dfq65x2_verify_ctx_anthropic
#print axioms MLDSA.KS.Host.dfq65x2_verify_sound_anthropic
#print axioms MLDSA.KS.Host.dfq65x2_verify_ctx_sound_anthropic
