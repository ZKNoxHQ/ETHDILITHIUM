/- SPDX-License-Identifier: MIT -/
-- Theorems of L18b: the host of DFQ87G3 (dispatcher/ABI, helper calls, decoder calls, µ, challenge stage, tail as
-- TailSpec87G3, refill as RefillSpec87G; verify3 against FIPS 204, from the selector). Each must depend on propext,
-- Classical.choice, Quot.sound at most.
import L18b.Entry
import L18b.Decode
import L18b.Loop
import L18b.Mu
import L18b.Stage
import L18b.StageRun
import L18b.Tail
import L18b.Challenge
import L18b.Verify
import L18b.VerifyN
import L18b.Full
import L18b.Reject
import L18b.Sel
import L18b.Witness
import L18b.CtxEntry
import L18b.CtxCore
import L18b.CtxFull
set_option autoImplicit false

#print axioms L18b.entry_run
#print axioms L18b.entry_length
#print axioms L18b.entry_setup
#print axioms L18b.e6_read
#print axioms L18b.rm_mark
#print axioms L18b.call_hint87
#print axioms L18b.call_poly87
#print axioms L18b.in0
#print axioms L18b.in1
#print axioms L18b.in2
#print axioms L18b.in3
#print axioms L18b.in4
#print axioms L18b.in5
#print axioms L18b.in6
#print axioms L18b.in7
#print axioms L18b.rej0
#print axioms L18b.rej1
#print axioms L18b.rej2
#print axioms L18b.rej3
#print axioms L18b.rej4
#print axioms L18b.rej5
#print axioms L18b.rej6
#print axioms L18b.rej7
#print axioms L18b.decode_path87
#print axioms L18b.d8_lt
#print axioms L18b.d8_fp
#print axioms L18b.d8_len
#print axioms L18b.d8_read
#print axioms L18b.decode_reject87
#print axioms L18b.decode_accept87
#print axioms L18b.linv87_len
#print axioms L18b.linv_step87
#print axioms L18b.tst87_run
#print axioms L18b.tst87_plain
#print axioms L18b.tst87_len
#print axioms L18b.exit_run87
#print axioms L18b.loop_run87
#print axioms L18b.filter_run87
#print axioms L18b.b1_ok
#print axioms L18b.b2_ok
#print axioms L18b.loop1_87
#print axioms L18b.loop2_87
#print axioms L18b.muIn_eq
#print axioms L18b.dir_extsize
#print axioms L18b.mu_run
#print axioms L18b.mu_badsize
#print axioms L18b.u1_read
#print axioms L18b.u1_lt
#print axioms L18b.u2_read
#print axioms L18b.batch1_87
#print axioms L18b.batch2_87
#print axioms L18b.record_ok87
#print axioms L18b.stA87
#print axioms L18b.stB87
#print axioms L18b.stC87
#print axioms L18b.sel_of_bytes
#print axioms L18b.stage_run87
#print axioms L18b.foldN87_congr
#print axioms L18b.noble_fold87
#print axioms L18b.draw87_sample
#print axioms L18b.stage_challenge87
#print axioms L18b.stage_tail87
#print axioms L18b.transcript_eq87
#print axioms L18b.dfq87g3_verify
#print axioms L18b.dfq87g3_verify_noble
#print axioms L18b.stageTail_first87G
#print axioms L18b.dfq87g3_verify_gen
#print axioms L18b.refillSpec87G_of_first
#print axioms L18b.refillSpec87G_sat
#print axioms L18b.stageTail_n87G
#print axioms L18b.stage_div87G
#print axioms L18b.dfq87g3_verify_n
#print axioms L18b.verify3_div87G
#print axioms L18b.dfq87g3_verify_verdict_gen
#print axioms L18b.dfq87g3_verify_iff_gen
#print axioms L18b.xofN87_hS
#print axioms L18b.dfq87g3_verify_verdict_full
#print axioms L18b.dfq87g3_verify_iff_full
#print axioms L18b.head_run87G
#print axioms L18b.verify3_dec87G
#print axioms L18b.entry_run3_87G
#print axioms L18b.verify3_length87G
#print axioms L18b.verify3_key87G
#print axioms L18b.abi3_of_ok87G
#print axioms L18b.dfq87g3_verify_iff_full_cd
#print axioms L18b.dfq87g3_verify_iff_full_sel
#print axioms L18b.pHeadSelf
#print axioms L18b.pEnter
#print axioms L18b.pLength
#print axioms L18b.pAbi3_0
#print axioms L18b.pBadKey3
#print axioms L18b.fwdSpec87G_none
#print axioms L18b.stageTail87G_of_first
#print axioms L18b.rejC0_87
#print axioms L18b.rejC1_87
#print axioms L18b.rejC2_87
#print axioms L18b.rejC3_87
#print axioms L18b.rejC4_87
#print axioms L18b.rejC5_87
#print axioms L18b.rejC6_87
#print axioms L18b.rejC7_87
#print axioms L18b.decode_pathC87
#print axioms L18b.decode_rejectC87
#print axioms L18b.decode_acceptC87
#print axioms L18b.entry_runC87
#print axioms L18b.entry_setupC87
#print axioms L18b.mu_runC87
#print axioms L18b.e6c87_read
#print axioms L18b.transcript_eqC87
#print axioms L18b.ctx_tail87
#print axioms L18b.mu_ne800_87
#print axioms L18b.ctx_core87
#print axioms L18b.muRun87G_all
#print axioms L18b.dfq87g3_verify_ctx_n
#print axioms L18b.verify4_div87G
#print axioms L18b.verdictC_ne87G
#print axioms L18b.dfq87g3_verify_ctx_verdict_gen
#print axioms L18b.dfq87g3_verify_ctx_iff_gen
#print axioms L18b.dfq87g3_verify_iff_full_ctx
