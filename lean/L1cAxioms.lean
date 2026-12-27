/- SPDX-License-Identifier: MIT -/
-- Theorems of L1c: soundness of DFQ65X2 without a bound on the refill of the challenge, and the iff forms
-- against FIPS 204 and Anthropic's ML_DSA.Verify. Each must depend on propext, Classical.choice, Quot.sound
-- at most.
import L1c.Complete

#print axioms MLDSA.KS.Host.reach4_det
#print axioms MLDSA.KS.Host.div_of_run
#print axioms MLDSA.KS.Host.noble_of_fy
#print axioms MLDSA.KS.Host.sample_of_fy
#print axioms MLDSA.KS.Host.rf_loop_div
#print axioms MLDSA.KS.Host.rf_loop_div'
#print axioms MLDSA.KS.Host.rf_run_div
#print axioms MLDSA.KS.Host.stage_div
#print axioms MLDSA.KS.Host.core_hint_none
#print axioms MLDSA.KS.Host.core_good_false
#print axioms MLDSA.KS.Host.core_some
#print axioms MLDSA.KS.Host.verify3_div
#print axioms MLDSA.KS.Host.verify4_div
#print axioms MLDSA.KS.Host.dfq65x2_verify_sound_ends
#print axioms MLDSA.KS.Host.dfq65x2_verify_ctx_sound_ends
#print axioms MLDSA.KS.Host.fips_sample_of_tape
#print axioms MLDSA.KS.Host.cdBytes_of
#print axioms MLDSA.KS.Host.sigDecode_take
#print axioms MLDSA.KS.Host.dfq65x2_verify_sound_budget
#print axioms MLDSA.KS.Host.dfq65x2_verify_ctx_sound_budget
#print axioms MLDSA.KS.Host.dfq65x2_verify_sound_complete
#print axioms MLDSA.KS.Host.dfq65x2_verify_ctx_sound_complete
#print axioms MLDSA.KS.Host.dfq65x2_verify_sound_complete_anthropic
#print axioms MLDSA.KS.Host.dfq65x2_verify_ctx_sound_complete_anthropic
#print axioms MLDSA.KS.Host.dfq65x2_verify_iff
#print axioms MLDSA.KS.Host.dfq65x2_verify_ctx_iff
#print axioms MLDSA.KS.Host.dfq65x2_verify_iff_anthropic
#print axioms MLDSA.KS.Host.dfq65x2_verify_ctx_iff_anthropic
