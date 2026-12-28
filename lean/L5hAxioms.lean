/- SPDX-License-Identifier: MIT -/
-- Theorems of L5h: DFQ44X2 (ML-DSA-44) with the refill of the challenge (any number of SHAKE256 blocks) and
-- the context entry verify(bytes,bytes,bytes,bytes), against coreNoble .l44 and FIPS 204 .l44 in both
-- directions (L5h/*). Each must depend on propext, Classical.choice, Quot.sound at most.
import L5h.Ctx800_44
import L5h.CtxCore44
import L5h.CtxEntry44
import L5h.CtxFull44
import L5h.Full44
import L5h.Loop44
import L5h.Pre44
import L5h.Refill44
import L5h.Rf44
import L5h.SpRun44
import L5h.Verify44N
import L5h.Witness5h

#print axioms MLDSA.KS.H44.blocks_run44
#print axioms MLDSA.KS.H44.u1_facts44
#print axioms MLDSA.KS.H44.mu_run800_44
#print axioms MLDSA.KS.H44.mu_800_44
#print axioms MLDSA.KS.H44.ctx_tail44
#print axioms MLDSA.KS.H44.mu_ne800_44
#print axioms MLDSA.KS.H44.ctx_core44
#print axioms MLDSA.KS.H44.rejC44_0
#print axioms MLDSA.KS.H44.rejC44_1
#print axioms MLDSA.KS.H44.rejC44_2
#print axioms MLDSA.KS.H44.rejC44_3
#print axioms MLDSA.KS.H44.rejC44_4
#print axioms MLDSA.KS.H44.decode_pathC44
#print axioms MLDSA.KS.H44.decode_rejectC44
#print axioms MLDSA.KS.H44.decode_acceptC44
#print axioms MLDSA.KS.H44.entry_runC44
#print axioms MLDSA.KS.H44.entry_setupC44
#print axioms MLDSA.KS.H44.mu_runC44
#print axioms MLDSA.KS.H44.e6c44_read
#print axioms MLDSA.KS.H44.transcript_eqC44
#print axioms MLDSA.KS.H44.dfq44x2_verify_ctx_n
#print axioms MLDSA.KS.H44.verify4_div44
#print axioms MLDSA.KS.H44.verdictC_ne
#print axioms MLDSA.KS.H44.dfq44x2_verify_ctx_verdict_gen
#print axioms MLDSA.KS.H44.dfq44x2_verify_ctx_iff_gen
#print axioms MLDSA.KS.H44.perm800_shakeK44
#print axioms MLDSA.KS.H44.dfq44x2_verify_ctx_verdict
#print axioms MLDSA.KS.H44.dfq44x2_verify_ctx_nist_full
#print axioms MLDSA.KS.H44.dfq44x2_verify_ctx_iff_full
#print axioms MLDSA.KS.H44.perm800_shakeH44
#print axioms MLDSA.KS.H44.dfq44x2_verify_ctx_verdictH
#print axioms MLDSA.KS.H44.dfq44x2_verify_ctx_nist_fullH
#print axioms MLDSA.KS.H44.dfq44x2_verify_ctx_iff_fullH
#print axioms MLDSA.KS.H44.dfq44x2_verify_verdict_gen
#print axioms MLDSA.KS.H44.dfq44x2_verify_iff_gen
#print axioms MLDSA.KS.H44.dfq44x2_verify_verdict
#print axioms MLDSA.KS.H44.dfq44x2_verify_nist_full
#print axioms MLDSA.KS.H44.dfq44x2_verify_iff_full
#print axioms MLDSA.KS.H44.dfq44x2_verify_verdictH
#print axioms MLDSA.KS.H44.dfq44x2_verify_nist_fullH
#print axioms MLDSA.KS.H44.dfq44x2_verify_iff_fullH
#print axioms MLDSA.KS.H44.sample_of_fy44
#print axioms MLDSA.KS.H44.rf_loop_div44
#print axioms MLDSA.KS.H44.rf_loop_div44'
#print axioms MLDSA.KS.H44.rf_run_div44
#print axioms MLDSA.KS.H44.stage_div44
#print axioms MLDSA.KS.H44.nohalt5_of_nohalt
#print axioms MLDSA.KS.H44.reach5_det
#print axioms MLDSA.KS.H44.div5_of_run5
#print axioms MLDSA.KS.R44.pend_step44
#print axioms MLDSA.KS.R44.zinv_step44
#print axioms MLDSA.KS.R44.split24_44
#print axioms MLDSA.KS.R44.filter_runQ44
#print axioms MLDSA.KS.R44.stage_pre44
#print axioms MLDSA.KS.R44.stage_post44
#print axioms MLDSA.KS.H44.sample_prefix44
#print axioms MLDSA.KS.H44.sample_first44
#print axioms MLDSA.KS.H44.sample_lt44
#print axioms MLDSA.KS.H44.stageTail_rec44
#print axioms MLDSA.KS.H44.stageTail_refill44
#print axioms MLDSA.KS.H44.stageTail_n44
#print axioms MLDSA.KS.H44.sample_fy44
#print axioms MLDSA.KS.H44.rev_a44
#print axioms MLDSA.KS.H44.xor_step0_44
#print axioms MLDSA.KS.H44.rev_d44
#print axioms MLDSA.KS.H44.rev_e44
#print axioms MLDSA.KS.H44.rf_absorb44
#print axioms MLDSA.KS.H44.rf_inner44
#print axioms MLDSA.KS.H44.sq_next44
#print axioms MLDSA.KS.H44.rf_squeeze44
#print axioms MLDSA.KS.H44.rf_done44
#print axioms MLDSA.KS.H44.rf_blocks44
#print axioms MLDSA.KS.H44.rf_run44
#print axioms MLDSA.KS.H44.rev_b44
#print axioms MLDSA.KS.H44.rev_c44
#print axioms MLDSA.KS.H44.xor_step3244
#print axioms MLDSA.KS.H44.xor_step6444
#print axioms MLDSA.KS.H44.xor_step9644
#print axioms MLDSA.KS.H44.xor_chain44
#print axioms MLDSA.KS.H44.block_full44
#print axioms MLDSA.KS.H44.block_last44
#print axioms MLDSA.KS.H44.dfq44x2_verify_gen
#print axioms MLDSA.KS.H44.dfq44x2_verify_n
#print axioms MLDSA.KS.H44.core_xofN44
#print axioms MLDSA.KS.H44.xofN44_fips
#print axioms MLDSA.KS.H44.xofN44_shakeH
#print axioms MLDSA.KS.H44.core_none44
#print axioms MLDSA.KS.H44.verify_of_core44
#print axioms MLDSA.KS.H44.verify3_div44
#print axioms MLDSA.KS.H44.xofN44_nonvacuous
#print axioms MLDSA.KS.H44.muRun44_any
#print axioms MLDSA.KS.H44.stageTail44_of_env
