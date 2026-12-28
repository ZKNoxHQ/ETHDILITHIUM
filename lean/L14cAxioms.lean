/- SPDX-License-Identifier: MIT -/
-- Theorems of L14c: DFQ87X2 (ML-DSA-87) end to end without the one-block condition, from the deployment:
-- `dfq87x2_correct_full`, `dfq87x2_correct_ctx`, the selector forms `dfq87x2_correct_sel`/`_ctx_sel` (the ABI
-- rejection paths), the refill of the challenge and the context entry they rest on, and their closed joint
-- non-vacuity witnesses (ACVP ML-DSA-87 key). Each must depend on propext, Classical.choice, Quot.sound at most.
import L14c.Rf87
import L14c.Pre87
import L14c.StageG87
import L14c.Refill87
import L14c.Loop87
import L14c.Verify87N
import L14c.Full87
import L14c.RtRegX87
import L14c.CtxEntry87
import L14c.CtxCore87
import L14c.SpRun87
import L14c.Ctx800_87
import L14c.CtxFull87
import L14c.Headline87
import L14c.Reject87
import L14c.Sound87
import L14c.Witness87F
import L14c.Witness87S
set_option autoImplicit false
#print axioms MLDSA.KS.H87.sample_fy87
#print axioms MLDSA.KS.H87.rev_a87
#print axioms MLDSA.KS.H87.xor_step0_87
#print axioms MLDSA.KS.H87.rev_d87
#print axioms MLDSA.KS.H87.rev_e87
#print axioms MLDSA.KS.H87.short_block3
#print axioms MLDSA.KS.H87.xor_step32_87
#print axioms MLDSA.KS.H87.rf_absorb87
#print axioms MLDSA.KS.H87.rf_inner87
#print axioms MLDSA.KS.H87.sq_next87
#print axioms MLDSA.KS.H87.rf_squeeze87
#print axioms MLDSA.KS.H87.rf_done87
#print axioms MLDSA.KS.H87.rf_blocks87
#print axioms MLDSA.KS.H87.rf_run87
#print axioms MLDSA.KS.H87.loop_runQ87
#print axioms MLDSA.KS.H87.filter_runQ87
#print axioms MLDSA.KS.H87.pend_step87
#print axioms MLDSA.KS.H87.zinv_step87
#print axioms MLDSA.KS.H87.split32_87
#print axioms MLDSA.KS.H87.stR87
#print axioms MLDSA.KS.H87.stage_post87
#print axioms MLDSA.KS.H87.stage_pre87
#print axioms MLDSA.KS.H87.stAG87
#print axioms MLDSA.KS.H87.stBG87
#print axioms MLDSA.KS.H87.stCG87
#print axioms MLDSA.KS.H87.stage_runG87
#print axioms MLDSA.KS.H87.stage_challengeG87
#print axioms MLDSA.KS.H87.stage_tailG87
#print axioms MLDSA.KS.H87.sample_prefix87
#print axioms MLDSA.KS.H87.sample_first87
#print axioms MLDSA.KS.H87.sample_lt87
#print axioms MLDSA.KS.H87.stageTail_rec87
#print axioms MLDSA.KS.H87.stageTail_refill87
#print axioms MLDSA.KS.H87.stageTail_n87
#print axioms MLDSA.KS.H87.sample_of_fy87
#print axioms MLDSA.KS.H87.rf_loop_div87
#print axioms MLDSA.KS.H87.rf_loop_div87'
#print axioms MLDSA.KS.H87.rf_run_div87
#print axioms MLDSA.KS.H87.stage_div87
#print axioms MLDSA.KS.H87.dfq87x2_verify_gen
#print axioms MLDSA.KS.H87.dfq87x2_verify_n
#print axioms MLDSA.KS.H87.core_xofN87
#print axioms MLDSA.KS.H87.xofN87_fips
#print axioms MLDSA.KS.H87.xofN87_shakeH
#print axioms MLDSA.KS.H87.core_none87
#print axioms MLDSA.KS.H87.verify_of_core87
#print axioms MLDSA.KS.H87.verify3_div87
#print axioms MLDSA.KS.H87.dfq87x2_verify_verdict_gen
#print axioms MLDSA.KS.H87.dfq87x2_verify_iff_gen
#print axioms MLDSA.KS.H87.dfq87x2_verify_verdict
#print axioms MLDSA.KS.H87.dfq87x2_verify_nist_full
#print axioms MLDSA.KS.H87.dfq87x2_verify_iff_full
#print axioms MLDSA.KS.H87.dfq87x2_verify_verdictH
#print axioms MLDSA.KS.H87.dfq87x2_verify_nist_fullH
#print axioms MLDSA.KS.H87.dfq87x2_verify_iff_fullH
#print axioms L14c.rk_hK
#print axioms L14c.rk_hV
#print axioms L14c.rk_hH
#print axioms L14c.rk_hI
#print axioms L14c.rk_hJ
#print axioms L14c.rk_hM
#print axioms L14c.rk_hN
#print axioms L14c.rk_hR
#print axioms L14c.rk_hP
#print axioms L14c.rk_hG
#print axioms L14c.rk_hW
#print axioms L14c.rk_hQ
#print axioms L14c.jdx_rt
#print axioms MLDSA.KS.H87.rejC0_87
#print axioms MLDSA.KS.H87.rejC1_87
#print axioms MLDSA.KS.H87.rejC2_87
#print axioms MLDSA.KS.H87.rejC3_87
#print axioms MLDSA.KS.H87.rejC4_87
#print axioms MLDSA.KS.H87.rejC5_87
#print axioms MLDSA.KS.H87.rejC6_87
#print axioms MLDSA.KS.H87.rejC7_87
#print axioms MLDSA.KS.H87.decode_pathC87
#print axioms MLDSA.KS.H87.decode_rejectC87
#print axioms MLDSA.KS.H87.decode_acceptC87
#print axioms MLDSA.KS.H87.entry_runC87
#print axioms MLDSA.KS.H87.entry_setupC87
#print axioms MLDSA.KS.H87.mu_runC87
#print axioms MLDSA.KS.H87.e6c87_read
#print axioms MLDSA.KS.H87.transcript_eqC87
#print axioms MLDSA.KS.H87.ctx_tail87
#print axioms MLDSA.KS.H87.mu_ne800_87
#print axioms MLDSA.KS.H87.ctx_core87
#print axioms MLDSA.KS.H87.rev_b87
#print axioms MLDSA.KS.H87.rev_c87
#print axioms MLDSA.KS.H87.xor_step64_87
#print axioms MLDSA.KS.H87.xor_step96_87
#print axioms MLDSA.KS.H87.xor_chain87
#print axioms MLDSA.KS.H87.block_full87
#print axioms MLDSA.KS.H87.block_last87
#print axioms MLDSA.KS.H87.blocks_run87
#print axioms MLDSA.KS.H87.u1_facts87
#print axioms MLDSA.KS.H87.mu_run800_87
#print axioms MLDSA.KS.H87.mu_800_87
#print axioms MLDSA.KS.H87.dfq87x2_verify_ctx_n
#print axioms MLDSA.KS.H87.verify4_div87
#print axioms MLDSA.KS.H87.verdictC_ne87
#print axioms MLDSA.KS.H87.dfq87x2_verify_ctx_verdict_gen
#print axioms MLDSA.KS.H87.dfq87x2_verify_ctx_iff_gen
#print axioms MLDSA.KS.H87.perm800_shakeK87
#print axioms MLDSA.KS.H87.dfq87x2_verify_ctx_verdict
#print axioms MLDSA.KS.H87.dfq87x2_verify_ctx_nist_full
#print axioms MLDSA.KS.H87.dfq87x2_verify_ctx_iff_full
#print axioms MLDSA.KS.H87.perm800_shakeH87
#print axioms MLDSA.KS.H87.dfq87x2_verify_ctx_verdictH
#print axioms MLDSA.KS.H87.dfq87x2_verify_ctx_nist_fullH
#print axioms MLDSA.KS.H87.dfq87x2_verify_ctx_iff_fullH
#print axioms L14c.hostCode87X_of_rt
#print axioms L14c.deployed_full87
#print axioms L14c.dfq87x2_correct_full
#print axioms L14c.dfq87x2_returns_verdict
#print axioms L14c.dfq87x2_correct_ctx
#print axioms L14c.dfq87x2_returns_verdict_ctx
#print axioms L14c.head_run87
#print axioms L14c.verify3_dec87
#print axioms L14c.entry_run3_87
#print axioms L14c.verify3_length87
#print axioms L14c.verify3_key87
#print axioms L14c.verify4_dec87
#print axioms L14c.entry_run4_87
#print axioms L14c.verify4_length87
#print axioms L14c.verify4_key87
#print axioms L14c.verify4_ctx87
#print axioms L14c.not_ok_of_end
#print axioms L14c.abi3_of_ok87
#print axioms L14c.abi4_of_ok87
#print axioms L14c.verify3_cd_iff87
#print axioms L14c.verify3_sel_iff87
#print axioms L14c.verify4_cd_iff87
#print axioms L14c.verify4_sel_iff87
#print axioms L14c.dfq87x2_correct_sel
#print axioms L14c.dfq87x2_correct_ctx_sel
#print axioms L14c.dfq87x2_correct_full_nonvacuous
#print axioms L14c.dfq87x2_correct_full_nonvacuous_closed
#print axioms L14c.dfq87x2_correct_full_fires
#print axioms L14c.deployed_full87_nonvacuous
#print axioms L14c.cdB87_zero
#print axioms L14c.abi4_87
#print axioms L14c.dfq87x2_correct_ctx_nonvacuous
#print axioms L14c.dfq87x2_correct_ctx_nonvacuous_closed
#print axioms L14c.dfq87x2_correct_ctx_fires
#print axioms L14c.dfq87x2_correct_sel_nonvacuous_closed
#print axioms L14c.dfq87x2_correct_ctx_sel_nonvacuous_closed
#print axioms L14c.dfq87x2_correct_sel_fires
#print axioms L14c.dfq87x2_correct_ctx_sel_fires
