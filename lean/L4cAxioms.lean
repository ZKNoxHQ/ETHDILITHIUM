/- SPDX-License-Identifier: MIT -/
-- Theorems of L4c: the refill, the context entry and the corollaries of the hosts of DFQ65G2 and DFQ65G3.
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import MLDSA.KS.HostG2.SpRun
import MLDSA.KS.HostG2.RfRun
import MLDSA.KS.HostG2.Refill
import MLDSA.KS.HostG2.Full
import MLDSA.KS.HostG3.SpRun
import MLDSA.KS.HostG3.RfRun
import MLDSA.KS.HostG3.Refill
import MLDSA.KS.HostG3.Full
import L4c.G2Loop
import L4c.G2Reach
import L4c.G2Complete
import L4c.G3Loop
import L4c.G3Reach
import L4c.G3Complete
import MLDSA.KS.HostG2.Ctx
import L4c.G2Ctx
import MLDSA.KS.HostG3.Ctx
import L4c.G3Ctx
import MLDSA.KS.HostG2.Ctx800
import MLDSA.KS.HostG2.StageF
import L4c.G2CtxAny
import MLDSA.KS.HostG3.Ctx800
import MLDSA.KS.HostG3.StageF
import L4c.G3CtxAny
import MLDSA.KS.HostG2.Revert4
import L4c.G2CtxSound
import MLDSA.KS.HostG3.Revert4
import L4c.G3CtxSound

#print axioms MLDSA.KS.Host.ws0G
#print axioms MLDSA.KS.Host.ws32G
#print axioms MLDSA.KS.Host.ws64G
#print axioms MLDSA.KS.Host.ws96G
#print axioms MLDSA.KS.Host.rev_aG
#print axioms MLDSA.KS.Host.rev_bG
#print axioms MLDSA.KS.Host.rev_cG
#print axioms MLDSA.KS.Host.xor_step0G
#print axioms MLDSA.KS.Host.xor_step32G
#print axioms MLDSA.KS.Host.xor_step64G
#print axioms MLDSA.KS.Host.xor_step96G
#print axioms MLDSA.KS.Host.xor_chainG
#print axioms MLDSA.KS.Host.rev_dG
#print axioms MLDSA.KS.Host.rev_eG
#print axioms MLDSA.KS.Host.rf_absorbG
#print axioms MLDSA.KS.Host.rf_innerG
#print axioms MLDSA.KS.Host.sq_nextG
#print axioms MLDSA.KS.Host.rf_squeezeG
#print axioms MLDSA.KS.Host.rf_doneG
#print axioms MLDSA.KS.Host.rf_blocksG
#print axioms MLDSA.KS.Host.rf_runG
#print axioms MLDSA.KS.Host.stage_preG
#print axioms MLDSA.KS.Host.stage_postG
#print axioms MLDSA.KS.Host.StageTailG.g1
#print axioms MLDSA.KS.Host.stageTail_refillG
#print axioms MLDSA.KS.Host.stageTail_nG
#print axioms MLDSA.KS.Host.verify3_genG1
#print axioms MLDSA.KS.Host.dfq65g2_verify_n
#print axioms MLDSA.KS.Host.dfq65g2_verify_n_noble
#print axioms MLDSA.KS.Host.dfq65g2_verify_sound_n
#print axioms MLDSA.KS.Host.dfq65g2_verify_sound_n_noble
#print axioms MLDSA.KS.Host.dfq65g2_verify_fips
#print axioms MLDSA.KS.Host.dfq65g2_verify_sound_fips
#print axioms MLDSA.KS.Host.dfq65g2_verify_nist
#print axioms MLDSA.KS.Host.dfq65g2_verify_accept_nist
#print axioms MLDSA.KS.Host.dfq65g2_verify_sound_nist
#print axioms MLDSA.KS.Host.ws0G3
#print axioms MLDSA.KS.Host.ws32G3
#print axioms MLDSA.KS.Host.ws64G3
#print axioms MLDSA.KS.Host.ws96G3
#print axioms MLDSA.KS.Host.rev_aG3
#print axioms MLDSA.KS.Host.rev_bG3
#print axioms MLDSA.KS.Host.rev_cG3
#print axioms MLDSA.KS.Host.xor_step0G3
#print axioms MLDSA.KS.Host.xor_step32G3
#print axioms MLDSA.KS.Host.xor_step64G3
#print axioms MLDSA.KS.Host.xor_step96G3
#print axioms MLDSA.KS.Host.xor_chainG3
#print axioms MLDSA.KS.Host.rev_dG3
#print axioms MLDSA.KS.Host.rev_eG3
#print axioms MLDSA.KS.Host.rf_absorbG3
#print axioms MLDSA.KS.Host.rf_innerG3
#print axioms MLDSA.KS.Host.sq_nextG3
#print axioms MLDSA.KS.Host.rf_squeezeG3
#print axioms MLDSA.KS.Host.rf_doneG3
#print axioms MLDSA.KS.Host.rf_blocksG3
#print axioms MLDSA.KS.Host.rf_runG3
#print axioms MLDSA.KS.Host.stage_preG3
#print axioms MLDSA.KS.Host.stage_postG3
#print axioms MLDSA.KS.Host.StageTailG3.g1
#print axioms MLDSA.KS.Host.stageTail_refillG3
#print axioms MLDSA.KS.Host.stageTail_nG3
#print axioms MLDSA.KS.Host.verify3_genG3x
#print axioms MLDSA.KS.Host.dfq65g3_verify_n
#print axioms MLDSA.KS.Host.dfq65g3_verify_n_noble
#print axioms MLDSA.KS.Host.dfq65g3_verify_sound_n
#print axioms MLDSA.KS.Host.dfq65g3_verify_sound_n_noble
#print axioms MLDSA.KS.Host.dfq65g3_verify_fips
#print axioms MLDSA.KS.Host.dfq65g3_verify_sound_fips
#print axioms MLDSA.KS.Host.dfq65g3_verify_nist
#print axioms MLDSA.KS.Host.dfq65g3_verify_accept_nist
#print axioms MLDSA.KS.Host.dfq65g3_verify_sound_nist
#print axioms MLDSA.KS.Host.rf_loop_divG
#print axioms MLDSA.KS.Host.rf_loop_divG'
#print axioms MLDSA.KS.Host.rf_run_divG
#print axioms MLDSA.KS.Host.stage_divG
#print axioms MLDSA.KS.Host.verify3_divG
#print axioms MLDSA.KS.Host.dfq65g2_verify_sound_ends
#print axioms MLDSA.KS.Host.dfq65g2_verify_verdict
#print axioms MLDSA.KS.Host.dfq65g2_verify_sound_verdict
#print axioms MLDSA.KS.Host.dfq65g2_verify_anthropic
#print axioms MLDSA.KS.Host.dfq65g2_verify_sound_anthropic
#print axioms MLDSA.KS.Host.dfq65g2_verify_sound_budget
#print axioms MLDSA.KS.Host.dfq65g2_verify_sound_complete
#print axioms MLDSA.KS.Host.dfq65g2_verify_sound_complete_anthropic
#print axioms MLDSA.KS.Host.dfq65g2_verify_iff
#print axioms MLDSA.KS.Host.dfq65g2_verify_iff_anthropic
#print axioms MLDSA.KS.Host.rf_loop_divG3
#print axioms MLDSA.KS.Host.rf_loop_divG3'
#print axioms MLDSA.KS.Host.rf_run_divG3
#print axioms MLDSA.KS.Host.stage_divG3
#print axioms MLDSA.KS.Host.verify3_divG3
#print axioms MLDSA.KS.Host.dfq65g3_verify_sound_ends
#print axioms MLDSA.KS.Host.dfq65g3_verify_verdict
#print axioms MLDSA.KS.Host.dfq65g3_verify_sound_verdict
#print axioms MLDSA.KS.Host.dfq65g3_verify_anthropic
#print axioms MLDSA.KS.Host.dfq65g3_verify_sound_anthropic
#print axioms MLDSA.KS.Host.dfq65g3_verify_sound_budget
#print axioms MLDSA.KS.Host.dfq65g3_verify_sound_complete
#print axioms MLDSA.KS.Host.dfq65g3_verify_sound_complete_anthropic
#print axioms MLDSA.KS.Host.dfq65g3_verify_iff
#print axioms MLDSA.KS.Host.dfq65g3_verify_iff_anthropic
#print axioms MLDSA.KS.Host.rejC0G
#print axioms MLDSA.KS.Host.rejC1G
#print axioms MLDSA.KS.Host.rejC2G
#print axioms MLDSA.KS.Host.rejC3G
#print axioms MLDSA.KS.Host.rejC4G
#print axioms MLDSA.KS.Host.rejC5G
#print axioms MLDSA.KS.Host.decode_pathCG
#print axioms MLDSA.KS.Host.decode_rejectCG
#print axioms MLDSA.KS.Host.decode_acceptCG
#print axioms MLDSA.KS.Host.entry_runCG
#print axioms MLDSA.KS.Host.entry_setupCG
#print axioms MLDSA.KS.Host.mu_runCG
#print axioms MLDSA.KS.Host.e6cG_read
#print axioms MLDSA.KS.Host.transcript_eqCG
#print axioms MLDSA.KS.Host.mu_ne800G
#print axioms MLDSA.KS.Host.ctx_coreG
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_n
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_n_noble
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_fips
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_nist
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_accept_nist
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_verdict
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_anthropic
#print axioms MLDSA.KS.Host.rejC0G3
#print axioms MLDSA.KS.Host.rejC1G3
#print axioms MLDSA.KS.Host.rejC2G3
#print axioms MLDSA.KS.Host.rejC3G3
#print axioms MLDSA.KS.Host.rejC4G3
#print axioms MLDSA.KS.Host.rejC5G3
#print axioms MLDSA.KS.Host.decode_pathCG3
#print axioms MLDSA.KS.Host.decode_rejectCG3
#print axioms MLDSA.KS.Host.decode_acceptCG3
#print axioms MLDSA.KS.Host.entry_runCG3
#print axioms MLDSA.KS.Host.entry_setupCG3
#print axioms MLDSA.KS.Host.mu_runCG3
#print axioms MLDSA.KS.Host.e6cG3_read
#print axioms MLDSA.KS.Host.transcript_eqCG3
#print axioms MLDSA.KS.Host.mu_ne800G3
#print axioms MLDSA.KS.Host.ctx_coreG3
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_n
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_n_noble
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_fips
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_nist
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_accept_nist
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_verdict
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_anthropic
#print axioms MLDSA.KS.Host.block_fullG
#print axioms MLDSA.KS.Host.block_lastG
#print axioms MLDSA.KS.Host.blocks_runG
#print axioms MLDSA.KS.Host.u1G_facts
#print axioms MLDSA.KS.Host.mu_run800G
#print axioms MLDSA.KS.Host.stageTail_recGF
#print axioms MLDSA.KS.Host.stageTail_refillGF
#print axioms MLDSA.KS.Host.stageTail_nGF
#print axioms MLDSA.KS.Host.MuRunG.f
#print axioms MLDSA.KS.Host.mu_800G
#print axioms MLDSA.KS.Host.ctx_coreGF
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_any_n
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_any_n_noble
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_any_fips
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_any_nist
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_any_accept_nist
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_any_verdict
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_any_anthropic
#print axioms MLDSA.KS.Host.block_fullG3
#print axioms MLDSA.KS.Host.block_lastG3
#print axioms MLDSA.KS.Host.blocks_runG3
#print axioms MLDSA.KS.Host.u1G3_facts
#print axioms MLDSA.KS.Host.mu_run800G3
#print axioms MLDSA.KS.Host.stageTail_recG3F
#print axioms MLDSA.KS.Host.stageTail_refillG3F
#print axioms MLDSA.KS.Host.stageTail_nG3F
#print axioms MLDSA.KS.Host.MuRunG3.f
#print axioms MLDSA.KS.Host.mu_800G3
#print axioms MLDSA.KS.Host.ctx_coreG3F
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_any_n
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_any_n_noble
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_any_fips
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_any_nist
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_any_accept_nist
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_any_verdict
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_any_anthropic
#print axioms MLDSA.KS.Host.head_run4G
#print axioms MLDSA.KS.Host.verify4_decG
#print axioms MLDSA.KS.Host.entry_run4G
#print axioms MLDSA.KS.Host.verify4_lengthG
#print axioms MLDSA.KS.Host.verify4_keyG
#print axioms MLDSA.KS.Host.verify4_ctxG
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_sound_n
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_sound_n_noble
#print axioms MLDSA.KS.Host.verify4_divG
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_sound_ends
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_sound_fips
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_sound_nist
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_sound_verdict
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_sound_anthropic
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_sound_budget
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_sound_complete
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_sound_complete_anthropic
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_iff
#print axioms MLDSA.KS.Host.dfq65g2_verify_ctx_iff_anthropic
#print axioms MLDSA.KS.Host.head_run4G3
#print axioms MLDSA.KS.Host.verify4_decG3
#print axioms MLDSA.KS.Host.entry_run4G3
#print axioms MLDSA.KS.Host.verify4_lengthG3
#print axioms MLDSA.KS.Host.verify4_keyG3
#print axioms MLDSA.KS.Host.verify4_ctxG3
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_sound_n
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_sound_n_noble
#print axioms MLDSA.KS.Host.verify4_divG3
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_sound_ends
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_sound_fips
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_sound_nist
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_sound_verdict
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_sound_anthropic
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_sound_budget
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_sound_complete
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_sound_complete_anthropic
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_iff
#print axioms MLDSA.KS.Host.dfq65g3_verify_ctx_iff_anthropic
