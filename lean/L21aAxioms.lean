/- SPDX-License-Identifier: MIT -/
-- The theorems of L21a (DFQ44G3 headlines closed; DFQ44G2 host theory L21a/G2, ported from L20b by
-- tools/l21a_port.py, generated pieces L21a/G2/H*.lean by tools/l21a_gen.py; DFQ44G2 headlines closed).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L21a.Closed2
import L21a.Closed3
import L21a.WitG2
import L21a.G2.Challenge
import L21a.G2.Closed
import L21a.G2.ClosedCtx
import L21a.G2.Code
import L21a.G2.CtxCore
import L21a.G2.CtxEntry
import L21a.G2.CtxFull
import L21a.G2.Decode
import L21a.G2.Entry
import L21a.G2.Env
import L21a.G2.Full
import L21a.G2.Loop
import L21a.G2.Mu
import L21a.G2.Mu800
import L21a.G2.Pre
import L21a.G2.Refill
import L21a.G2.Reject
import L21a.G2.Rf
import L21a.G2.RfLoop
import L21a.G2.Sel
import L21a.G2.Sp
import L21a.G2.Spec
import L21a.G2.StageRun
import L21a.G2.Tail
import L21a.G2.Verify
import L21a.G2.Witness

set_option autoImplicit false

#print axioms L21a.tailRt44G2
#print axioms L21a.verifyIff44G2
#print axioms L21a.verifyIff44G2Ctx
#print axioms L21a.dfq44g2_correct_closed
#print axioms L21a.dfq44g2_closed_sides
#print axioms L21a.dfq44g2_correct_world
#print axioms L21a.dfq44g2_correct_sel_closed
#print axioms L21a.dfq44g2_correct_ctx_closed
#print axioms L21a.dfq44g2_correct_ctx_world
#print axioms L21a.W2.hostEnvS_nonvacuous
#print axioms L21a.W2.dfq44g2_closed_fires
#print axioms L21a.W2.dfq44g2_world_closed_fires
#print axioms L21a.W2.dfq44g2_sides_fires
#print axioms L21a.W2.dfq44g2_ctx_closed_fires
#print axioms L21a.W2.dfq44g2_ctx_world_closed_fires
#print axioms L21a.W2.dfq44g2_closed_nonvacuous
#print axioms L21a.tailRt44G3
#print axioms L21a.verifyIff44G3
#print axioms L21a.verifyIff44G3Ctx
#print axioms L21a.dfq44g3_correct_closed
#print axioms L21a.dfq44g3_closed_sides
#print axioms L21a.dfq44g3_correct_world
#print axioms L21a.dfq44g3_correct_sel_closed
#print axioms L21a.dfq44g3_correct_ctx_closed
#print axioms L21a.dfq44g3_correct_ctx_world
#print axioms L21a.W.hostEnvS_nonvacuous
#print axioms L21a.W.dfq44g3_closed_fires
#print axioms L21a.W.dfq44g3_world_closed_fires
#print axioms L21a.W.dfq44g3_sides_fires
#print axioms L21a.W.dfq44g3_ctx_closed_fires
#print axioms L21a.W.dfq44g3_ctx_world_closed_fires
#print axioms L21a.W.dfq44g3_closed_nonvacuous
#print axioms L21a.W2.dfq44g2_correct_fires
#print axioms L21a.W2.dfq44g2_correct_ctx_fires
#print axioms L21a.W2.dfq44g2_ctx_world_fires
#print axioms L21a.G2.stage_challenge44G
#print axioms L21a.G2.stage_tail44G
#print axioms L21a.G2.verifyIff44G2
#print axioms L21a.G2.dfq44g2_correct_closed
#print axioms L21a.G2.dfq44g2_closed_sides
#print axioms L21a.G2.dfq44g2_correct_world
#print axioms L21a.G2.dfq44g2_correct_sel_closed
#print axioms L21a.G2.dfq44g2_verify_iff_fullR_ctx
#print axioms L21a.G2.verifyIff44G2Ctx
#print axioms L21a.G2.dfq44g2_correct_ctx_closed
#print axioms L21a.G2.dfq44g2_correct_ctx_world
#print axioms L21a.G2.dfq44g2_ctx_closed_fires
#print axioms L21a.G2.dfq44g2_ctx_world_closed_fires
#print axioms L21a.G2.HC.r_hA
#print axioms L21a.G2.HC.r_hE
#print axioms L21a.G2.HC.r_hS
#print axioms L21a.G2.HC.r_hF
#print axioms L21a.G2.HC.r_hN
#print axioms L21a.G2.HC.r_hL
#print axioms L21a.G2.HC.r_hW
#print axioms L21a.G2.HC.r_p1
#print axioms L21a.G2.HC.r_p58007
#print axioms L21a.G2.HC.r_p58041
#print axioms L21a.G2.HC.r_p58439
#print axioms L21a.G2.HC.jd_host
#print axioms L21a.G2.HC.jd_tail
#print axioms L21a.G2.HC.seg
#print axioms L21a.G2.HC.jdL
#print axioms L21a.G2.HC.hostCode_of_rt
#print axioms L21a.G2.ctx_tail44
#print axioms L21a.G2.mu_ne800_44
#print axioms L21a.G2.ctx_core44
#print axioms L21a.G2.rejC0
#print axioms L21a.G2.rejC1
#print axioms L21a.G2.rejC2
#print axioms L21a.G2.rejC3
#print axioms L21a.G2.rejC4
#print axioms L21a.G2.decode_pathC
#print axioms L21a.G2.decode_rejectC
#print axioms L21a.G2.decode_acceptC
#print axioms L21a.G2.entry_runC44
#print axioms L21a.G2.entry_setupC44
#print axioms L21a.G2.mu_runC44
#print axioms L21a.G2.e6c44_read
#print axioms L21a.G2.transcript_eqC44
#print axioms L21a.G2.verdictC_ne44G
#print axioms L21a.G2.muRun44G_all
#print axioms L21a.G2.dfq44g2_verify_ctx_n
#print axioms L21a.G2.verify4_div44G
#print axioms L21a.G2.dfq44g2_verify_ctx_verdict_gen
#print axioms L21a.G2.dfq44g2_verify_ctx_iff_gen
#print axioms L21a.G2.dfq44g2_verify_iff_full_ctx
#print axioms L21a.G2.rm_mark
#print axioms L21a.G2.call_hint44
#print axioms L21a.G2.call_poly44
#print axioms L21a.G2.in0
#print axioms L21a.G2.in1
#print axioms L21a.G2.in2
#print axioms L21a.G2.in3
#print axioms L21a.G2.in4
#print axioms L21a.G2.rej0
#print axioms L21a.G2.rej1
#print axioms L21a.G2.rej2
#print axioms L21a.G2.rej3
#print axioms L21a.G2.rej4
#print axioms L21a.G2.decode_path
#print axioms L21a.G2.d5_lt
#print axioms L21a.G2.d5_fp
#print axioms L21a.G2.d5_len
#print axioms L21a.G2.d5_read
#print axioms L21a.G2.decode_reject
#print axioms L21a.G2.decode_accept
#print axioms L21a.G2.entry_run
#print axioms L21a.G2.entry_length
#print axioms L21a.G2.entry_setup
#print axioms L21a.G2.e6_read
#print axioms L21a.G2.selfCall_env
#print axioms L21a.G2.tail_env
#print axioms L21a.G2.hostEnvS_env
#print axioms L21a.G2.refillSpec44G_of_first
#print axioms L21a.G2.refillSpec44G_sat
#print axioms L21a.G2.stageTail_n44G
#print axioms L21a.G2.stage_div44G
#print axioms L21a.G2.dfq44g2_verify_n
#print axioms L21a.G2.verify3_div44G
#print axioms L21a.G2.dfq44g2_verify_verdict_gen
#print axioms L21a.G2.dfq44g2_verify_iff_gen
#print axioms L21a.G2.dfq44g2_verify_verdict_full
#print axioms L21a.G2.dfq44g2_verify_iff_full
#print axioms L21a.G2.tst44G_run
#print axioms L21a.G2.tst44G_plain
#print axioms L21a.G2.tst44G_len
#print axioms L21a.G2.exit_run44G
#print axioms L21a.G2.loop_runQ44G
#print axioms L21a.G2.loop_run44G
#print axioms L21a.G2.filter_run44G
#print axioms L21a.G2.loop1_44G
#print axioms L21a.G2.loop2_44G
#print axioms L21a.G2.muIn_eq
#print axioms L21a.G2.dir_extsize
#print axioms L21a.G2.mu_run
#print axioms L21a.G2.mu_badsize
#print axioms L21a.G2.u1_read
#print axioms L21a.G2.u1_lt
#print axioms L21a.G2.u2_read
#print axioms L21a.G2.blocks_run44G
#print axioms L21a.G2.u1_facts44G
#print axioms L21a.G2.mu_run800_44G
#print axioms L21a.G2.mu800Spec44G_of
#print axioms L21a.G2.filter_runQ44G
#print axioms L21a.G2.stR44G
#print axioms L21a.G2.stage_post44G
#print axioms L21a.G2.stage_pre44G
#print axioms L21a.G2.fwdRaw44G2_of
#print axioms L21a.G2.stageTail_refill44G
#print axioms L21a.G2.head_run44G
#print axioms L21a.G2.verify3_dec44G
#print axioms L21a.G2.entry_run3_44G
#print axioms L21a.G2.verify3_length44G
#print axioms L21a.G2.verify3_key44G
#print axioms L21a.G2.abi3_of_ok44G
#print axioms L21a.G2.rev_a44G
#print axioms L21a.G2.xor_step0_44G
#print axioms L21a.G2.rev_d44G
#print axioms L21a.G2.rev_e44G
#print axioms L21a.G2.xor_step32_44G
#print axioms L21a.G2.rf_absorb44G
#print axioms L21a.G2.rf_inner44G
#print axioms L21a.G2.sq_next44G
#print axioms L21a.G2.rf_squeeze44G
#print axioms L21a.G2.rf_done44G
#print axioms L21a.G2.rf_blocks44G
#print axioms L21a.G2.rf_run44G
#print axioms L21a.G2.sample_of_fy44G
#print axioms L21a.G2.rf_loop_div44G
#print axioms L21a.G2.rf_loop_div44G'
#print axioms L21a.G2.rf_run_div44G
#print axioms L21a.G2.stage_div44G_rt
#print axioms L21a.G2.dfq44g2_verify_iff_full_cd
#print axioms L21a.G2.dfq44g2_verify_iff_full_sel
#print axioms L21a.G2.dfq44g2_verify_iff_fullR_sel
#print axioms L21a.G2.rev_b44G
#print axioms L21a.G2.rev_c44G
#print axioms L21a.G2.xor_step64_44G
#print axioms L21a.G2.xor_step96_44G
#print axioms L21a.G2.xor_chain44G
#print axioms L21a.G2.block_full44G
#print axioms L21a.G2.block_last44G
#print axioms L21a.G2.refillSpec44G_of
#print axioms L21a.G2.dfq44g2_verify_iff_fullR
#print axioms L21a.G2.dfq44g2_verify_verdict_fullR
#print axioms L21a.G2.stA44
#print axioms L21a.G2.stB44
#print axioms L21a.G2.stC44
#print axioms L21a.G2.sel_of_bytes
#print axioms L21a.G2.stage_run44G
#print axioms L21a.G2.transcript_eq44G
#print axioms L21a.G2.stageTail_first44G
#print axioms L21a.G2.dfq44g2_verify_gen
#print axioms L21a.G2.W.hostEnvS_nonvacuous
#print axioms L21a.G2.W.hostCode_nonvacuous
#print axioms L21a.G2.W.dfq44g2_closed_nonvacuous
#print axioms L21a.G2.W.dfq44g2_world_nonvacuous
#print axioms L21a.G2.W.dfq44g2_closed_fires
#print axioms L21a.G2.W.dfq44g2_world_closed_fires
#print axioms L21a.G2.W.dfq44g2_sides_fires
#print axioms L21a.G2.W.dfq44g2_sel_nonvacuous
