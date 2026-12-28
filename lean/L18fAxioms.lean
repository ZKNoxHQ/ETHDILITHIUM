/- SPDX-License-Identifier: MIT
   L18f: axiom gate (every theorem of L18f depends at most on propext, Classical.choice, Quot.sound). -/
import L18f.B.Challenge
import L18f.B.CtxCore
import L18f.B.CtxFull
import L18f.B.Full
import L18f.B.Sel
import L18f.B.VerifyN
import L18f.Closed
import L18f.Code
import L18f.E.Loop
import L18f.E.Mu800
import L18f.E.Refill
import L18f.E.Spec
import L18f.Env
import L18f.Route
import L18f.Spec
import L18f.TailS
import L18f.Witness
set_option autoImplicit false

#print axioms L18f.B.stage_tail87S
#print axioms L18f.B.ctx_tail87S
#print axioms L18f.B.mu_ne800_87S
#print axioms L18f.B.ctx_core87S
#print axioms L18f.B.muRun87G_allS
#print axioms L18f.B.dfq87g3_verify_ctx_nS
#print axioms L18f.B.verify4_div87GS
#print axioms L18f.B.dfq87g3_verify_ctx_verdict_genS
#print axioms L18f.B.dfq87g3_verify_ctx_iff_genS
#print axioms L18f.B.dfq87g3_verify_iff_full_ctxS
#print axioms L18f.B.stageTail_n87GS
#print axioms L18f.B.dfq87g3_verify_nS
#print axioms L18f.B.verify3_div87GS
#print axioms L18f.B.dfq87g3_verify_verdict_genS
#print axioms L18f.B.dfq87g3_verify_iff_genS
#print axioms L18f.B.dfq87g3_verify_verdict_fullS
#print axioms L18f.B.dfq87g3_verify_iff_fullS
#print axioms L18f.B.dfq87g3_verify_iff_full_cdS
#print axioms L18f.B.dfq87g3_verify_iff_full_selS
#print axioms L18f.B.stageTail_first87GS
#print axioms L18f.B.dfq87g3_verify_genS
#print axioms L18f.verifyIff87G3
#print axioms L18f.verifyIff87G3Ctx
#print axioms L18f.dfq87g3_correct_closed
#print axioms L18f.dfq87g3_correct_ctx_closed
#print axioms L18f.dfq87g3_correct_sel_closed
#print axioms L18f.dfq87g3_closed_sides
#print axioms L18f.dfq87g3_correct_world
#print axioms L18f.dfq87g3_correct_ctx_world
#print axioms L18f.G3c.r_hA
#print axioms L18f.G3c.r_hE
#print axioms L18f.G3c.r_hF
#print axioms L18f.G3c.r_hN
#print axioms L18f.G3c.r_hL
#print axioms L18f.G3c.r_hW
#print axioms L18f.G3c.r_p1
#print axioms L18f.G3c.r_p57338
#print axioms L18f.G3c.r_p57371
#print axioms L18f.G3c.r_p57773
#print axioms L18f.G3c.r_disp
#print axioms L18f.G3c.r_b39
#print axioms L18f.G3c.r_b802
#print axioms L18f.G3c.r_sel
#print axioms L18f.G3c.r_b818
#print axioms L18f.G3c.r_b35778
#print axioms L18f.G3c.r_kern
#print axioms L18f.G3c.r_rA
#print axioms L18f.G3c.r_b829
#print axioms L18f.G3c.r_rB
#print axioms L18f.G3c.r_b838
#print axioms L18f.G3c.r_b844
#print axioms L18f.G3c.r_rC
#print axioms L18f.G3c.r_b855
#print axioms L18f.G3c.r_b18307
#print axioms L18f.G3c.r_b1129
#print axioms L18f.G3c.r_rR
#print axioms L18f.G3c.r_b864
#print axioms L18f.G3c.r_term
#print axioms L18f.G3c.r_helper
#print axioms L18f.G3c.jd_host
#print axioms L18f.G3c.jd_more
#print axioms L18f.G3c.jd_kern
#print axioms L18f.G3c.push_bytes
#print axioms L18f.G3c.push32_len
#print axioms L18f.G3c.seg
#print axioms L18f.G3c.byte
#print axioms L18f.G3c.jdL
#print axioms L18f.G3c.push0
#print axioms L18f.G3c.hostCode_of_rt
#print axioms L18f.G3c.disp_of_rt
#print axioms L18f.G3c.kern_of_rt
#print axioms L18f.G3c.termRoute_of_rt
#print axioms L18f.G3c.shakeRoute_of_rt
#print axioms L18f.G3c.rawRoute_of_rt
#print axioms L18f.G3c.hcode_of_rt
#print axioms L18f.E.stage_div87GS
#print axioms L18f.E.mu800Spec87G_ofS
#print axioms L18f.E.stageTail_refill87GS
#print axioms L18f.E.refillSpec87G_ofS
#print axioms L18f.E.dfq87g3_verify_iff_fullRS
#print axioms L18f.E.dfq87g3_verify_verdict_fullRS
#print axioms L18f.E.dfq87g3_verify_iff_fullR_selS
#print axioms L18f.E.dfq87g3_verify_iff_fullR_ctxS
#print axioms L18f.fwdSpec87G3
#print axioms L18f.fwdRaw87G3
#print axioms L18f.selfKC
#print axioms L18f.selfCall_env
#print axioms L18f.term_env
#print axioms L18f.shake_env
#print axioms L18f.helperCallM_env
#print axioms L18f.permEnv_env
#print axioms L18f.slab_env
#print axioms L18f.hostEnvS_env
#print axioms L18f.routeC87_run
#print axioms L18f.pre819
#print axioms L18f.shake_dispatch87
#print axioms L18f.mid855
#print axioms L18f.term_dispatch87
#print axioms L18f.raw_dispatch87
#print axioms L18f.termProg87_split
#print axioms L18f.termBody87_run
#print axioms L18f.evm1All87_true
#print axioms L18f.termBody87_ok
#print axioms L18f.termImage87_split
#print axioms L18f.templateB87_length
#print axioms L18f.termBody87_len
#print axioms L18f.term_body87
#print axioms L18f.term_route87
#print axioms L18f.TailSpec87G3S.toTailSpec
#print axioms L18f.hostEnv87G3_vacuous
#print axioms L18f.T.term_sel87
#print axioms L18f.T.callsGS
#print axioms L18f.T.glueG_runS
#print axioms L18f.T.tailGS
#print axioms L18f.T.tailSpec87G3S_iff
#print axioms L18f.T.tailSpec87G3S_of
#print axioms L18f.T.tailSpec87G2S_of
#print axioms L18f.T.tailSpec87G3S_rt
#print axioms L18f.T.tailSpec87G3S_env
#print axioms L18f.T.tailSpec87G2S_env
#print axioms L18f.W.hostEnvS_nonvacuous
#print axioms L18f.W.tailS_termRoute_nonvacuous
#print axioms L18f.W.dfq87g3_closed_nonvacuous
#print axioms L18f.W.dfq87g3_sel_nonvacuous
#print axioms L18f.W.dfq87g3_world_nonvacuous
#print axioms L18f.W.dfq87g3_closed_fires
#print axioms L18f.W.dfq87g3_ctx_closed_fires
#print axioms L18f.W.dfq87g3_world_closed_fires
#print axioms L18f.W.dfq87g3_sides_fires
