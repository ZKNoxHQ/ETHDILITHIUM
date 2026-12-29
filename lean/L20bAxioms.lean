/- SPDX-License-Identifier: MIT -/
-- The theorems of L20b (the host of DFQ44G3 [58189, 61028) and its headlines; the generated path pieces
-- L20b/H*.lean are used by them). Each must depend on propext, Classical.choice, Quot.sound at most.
import L20b.Challenge
import L20b.Closed
import L20b.ClosedCtx
import L20b.Code
import L20b.CtxCore
import L20b.CtxEntry
import L20b.CtxFull
import L20b.Decode
import L20b.Entry
import L20b.Env
import L20b.Full
import L20b.Loop
import L20b.Mu
import L20b.Mu800
import L20b.Pre
import L20b.Refill
import L20b.Reject
import L20b.Rf
import L20b.RfLoop
import L20b.Sel
import L20b.Sp
import L20b.Spec
import L20b.StageRun
import L20b.Tail
import L20b.Verify
import L20b.Witness

set_option autoImplicit false

#print axioms L20b.stage_challenge44G
#print axioms L20b.stage_tail44G
#print axioms L20b.verifyIff44G3
#print axioms L20b.dfq44g3_correct_closed
#print axioms L20b.dfq44g3_closed_sides
#print axioms L20b.dfq44g3_correct_world
#print axioms L20b.dfq44g3_correct_sel_closed
#print axioms L20b.dfq44g3_verify_iff_fullR_ctx
#print axioms L20b.verifyIff44G3Ctx
#print axioms L20b.dfq44g3_correct_ctx_closed
#print axioms L20b.dfq44g3_correct_ctx_world
#print axioms L20b.dfq44g3_ctx_closed_fires
#print axioms L20b.dfq44g3_ctx_world_closed_fires
#print axioms L20b.HC.r_hA
#print axioms L20b.HC.r_hE
#print axioms L20b.HC.r_hS
#print axioms L20b.HC.r_hF
#print axioms L20b.HC.r_hN
#print axioms L20b.HC.r_hL
#print axioms L20b.HC.r_hW
#print axioms L20b.HC.r_p1
#print axioms L20b.HC.r_p58560
#print axioms L20b.HC.r_p58594
#print axioms L20b.HC.r_p58992
#print axioms L20b.HC.jd_host
#print axioms L20b.HC.jd_tail
#print axioms L20b.HC.seg
#print axioms L20b.HC.jdL
#print axioms L20b.HC.hostCode_of_rt
#print axioms L20b.ctx_tail44
#print axioms L20b.mu_ne800_44
#print axioms L20b.ctx_core44
#print axioms L20b.rejC0
#print axioms L20b.rejC1
#print axioms L20b.rejC2
#print axioms L20b.rejC3
#print axioms L20b.rejC4
#print axioms L20b.decode_pathC
#print axioms L20b.decode_rejectC
#print axioms L20b.decode_acceptC
#print axioms L20b.entry_runC44
#print axioms L20b.entry_setupC44
#print axioms L20b.mu_runC44
#print axioms L20b.e6c44_read
#print axioms L20b.transcript_eqC44
#print axioms L20b.verdictC_ne44G
#print axioms L20b.muRun44G_all
#print axioms L20b.dfq44g3_verify_ctx_n
#print axioms L20b.verify4_div44G
#print axioms L20b.dfq44g3_verify_ctx_verdict_gen
#print axioms L20b.dfq44g3_verify_ctx_iff_gen
#print axioms L20b.dfq44g3_verify_iff_full_ctx
#print axioms L20b.rm_mark
#print axioms L20b.call_hint44
#print axioms L20b.call_poly44
#print axioms L20b.in0
#print axioms L20b.in1
#print axioms L20b.in2
#print axioms L20b.in3
#print axioms L20b.in4
#print axioms L20b.rej0
#print axioms L20b.rej1
#print axioms L20b.rej2
#print axioms L20b.rej3
#print axioms L20b.rej4
#print axioms L20b.decode_path
#print axioms L20b.d5_lt
#print axioms L20b.d5_fp
#print axioms L20b.d5_len
#print axioms L20b.d5_read
#print axioms L20b.decode_reject
#print axioms L20b.decode_accept
#print axioms L20b.entry_run
#print axioms L20b.entry_length
#print axioms L20b.entry_setup
#print axioms L20b.e6_read
#print axioms L20b.selfCall_env
#print axioms L20b.tail_env
#print axioms L20b.hostEnvS_env
#print axioms L20b.refillSpec44G_of_first
#print axioms L20b.refillSpec44G_sat
#print axioms L20b.stageTail_n44G
#print axioms L20b.stage_div44G
#print axioms L20b.dfq44g3_verify_n
#print axioms L20b.verify3_div44G
#print axioms L20b.dfq44g3_verify_verdict_gen
#print axioms L20b.dfq44g3_verify_iff_gen
#print axioms L20b.dfq44g3_verify_verdict_full
#print axioms L20b.dfq44g3_verify_iff_full
#print axioms L20b.tst44G_run
#print axioms L20b.tst44G_plain
#print axioms L20b.tst44G_len
#print axioms L20b.exit_run44G
#print axioms L20b.loop_runQ44G
#print axioms L20b.loop_run44G
#print axioms L20b.filter_run44G
#print axioms L20b.loop1_44G
#print axioms L20b.loop2_44G
#print axioms L20b.muIn_eq
#print axioms L20b.dir_extsize
#print axioms L20b.mu_run
#print axioms L20b.mu_badsize
#print axioms L20b.u1_read
#print axioms L20b.u1_lt
#print axioms L20b.u2_read
#print axioms L20b.blocks_run44G
#print axioms L20b.u1_facts44G
#print axioms L20b.mu_run800_44G
#print axioms L20b.mu800Spec44G_of
#print axioms L20b.filter_runQ44G
#print axioms L20b.stR44G
#print axioms L20b.stage_post44G
#print axioms L20b.stage_pre44G
#print axioms L20b.fwdRaw44G3_of
#print axioms L20b.stageTail_refill44G
#print axioms L20b.head_run44G
#print axioms L20b.verify3_dec44G
#print axioms L20b.entry_run3_44G
#print axioms L20b.verify3_length44G
#print axioms L20b.verify3_key44G
#print axioms L20b.abi3_of_ok44G
#print axioms L20b.rev_a44G
#print axioms L20b.xor_step0_44G
#print axioms L20b.rev_d44G
#print axioms L20b.rev_e44G
#print axioms L20b.xor_step32_44G
#print axioms L20b.rf_absorb44G
#print axioms L20b.rf_inner44G
#print axioms L20b.sq_next44G
#print axioms L20b.rf_squeeze44G
#print axioms L20b.rf_done44G
#print axioms L20b.rf_blocks44G
#print axioms L20b.rf_run44G
#print axioms L20b.sample_of_fy44G
#print axioms L20b.rf_loop_div44G
#print axioms L20b.rf_loop_div44G'
#print axioms L20b.rf_run_div44G
#print axioms L20b.stage_div44G_rt
#print axioms L20b.dfq44g3_verify_iff_full_cd
#print axioms L20b.dfq44g3_verify_iff_full_sel
#print axioms L20b.dfq44g3_verify_iff_fullR_sel
#print axioms L20b.rev_b44G
#print axioms L20b.rev_c44G
#print axioms L20b.xor_step64_44G
#print axioms L20b.xor_step96_44G
#print axioms L20b.xor_chain44G
#print axioms L20b.block_full44G
#print axioms L20b.block_last44G
#print axioms L20b.refillSpec44G_of
#print axioms L20b.dfq44g3_verify_iff_fullR
#print axioms L20b.dfq44g3_verify_verdict_fullR
#print axioms L20b.stA44
#print axioms L20b.stB44
#print axioms L20b.stC44
#print axioms L20b.sel_of_bytes
#print axioms L20b.stage_run44G
#print axioms L20b.transcript_eq44G
#print axioms L20b.stageTail_first44G
#print axioms L20b.dfq44g3_verify_gen
#print axioms L20b.W.hostEnvS_nonvacuous
#print axioms L20b.W.hostCode_nonvacuous
#print axioms L20b.W.dfq44g3_closed_nonvacuous
#print axioms L20b.W.dfq44g3_world_nonvacuous
#print axioms L20b.W.dfq44g3_closed_fires
#print axioms L20b.W.dfq44g3_world_closed_fires
#print axioms L20b.W.dfq44g3_sides_fires
#print axioms L20b.W.dfq44g3_sel_nonvacuous
