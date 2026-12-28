/- SPDX-License-Identifier: MIT -/
-- Theorems of L10: the headline theorem of DFQ65X2 (Headline.lean), the L1b/L1c chain for the helper function of
-- the code (IffH), the environment from the account model (World), the non-vacuity witnesses (Witness).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import Headline
import Headline.Witness

#print axioms L10.tapeN_shakeH
#print axioms L10.perm800_shakeH
#print axioms L10.fips_sample_of_tapeH
#print axioms L10.verify_fipsH
#print axioms L10.verify_ctx_fipsH
#print axioms L10.sound_fipsH
#print axioms L10.ctx_sound_fipsH
#print axioms L10.verify_verdictH
#print axioms L10.verify_ctx_verdictH
#print axioms L10.sound_completeH
#print axioms L10.ctx_sound_completeH
#print axioms L10.verify_iffH
#print axioms L10.verify_ctx_iffH
#print axioms L10.CallModelD.of_world
#print axioms L10.selfOf_spec
#print axioms L10.selfCall_of_D
#print axioms L10.rawCode_of_D
#print axioms L10.helper_jdS
#print axioms L10.helperOf_spec
#print axioms L10.helperCallB_of_D
#print axioms L10.helperRest_of_D
#print axioms L10.helperImg_length
#print axioms L10.term_of_D
#print axioms L10.keyHelperRest_of_D
#print axioms L10.deployed_env
#print axioms L10.sig_length_of_accept
#print axioms L10.verify_ctx_iff_all
#print axioms L10.dfq65x2_correct
#print axioms L10.dfq65x2_correct_ctx
#print axioms L10.helper_of_hash
#print axioms L10.tr_of_expandWith
#print axioms L10.tr_length
#print axioms L10.H0_allowed
#print axioms L10.helperImg_ne_imgLit
#print axioms L10.C0_ctor
#print axioms L10.deploy_exists
#print axioms L10.C0_returns
#print axioms L10.run_failed
#print axioms L10.exec_push32_other
#print axioms L10.rt0_getD
#print axioms L10.rt0_length
#print axioms L10.exec_rt_failed
#print axioms L10.W0_1
#print axioms L10.W0_2
#print axioms L10.W0_3
#print axioms L10.W0_key
#print axioms L10.selfAns0_spec
#print axioms L10.C0_self
#print axioms L10.C0_codehash2
#print axioms L10.C0_kec_helper
#print axioms L10.installed0
#print axioms L10.runsCode0
#print axioms L10.selfFrame0_byte
#print axioms L10.callModelD0
#print axioms L10.keyReg0
#print axioms L10.helperHash0
#print axioms L10.correct_hyps_nonvacuous
#print axioms L10.cdA_zero
#print axioms L10.abi3_example
#print axioms L10.dfq65x2_correct_nonvacuous
#print axioms L10.cdB_zero
#print axioms L10.abi4_example
#print axioms L10.dfq65x2_correct_ctx_nonvacuous
