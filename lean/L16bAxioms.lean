/- SPDX-License-Identifier: MIT -/
-- Theorems of L16b: the response decoder and the forward kernel of DFS44G3 (sring 1.0.1) in the host frame
-- (s_dec + s_fwd, `kernel_run` / `kernel_spec`), the range guard and the reply of a rejected signature
-- (`guard_ok`, `guard_reject`, `guard_iff_range`), the bridge to L16a's word-level `fwdE` (`fwdModel_eq`)
-- and the non-vacuity witnesses. Each must depend on propext, Classical.choice, Quot.sound at most.
import L16b.Bridge
import L16b.BridgeCheck
import L16b.Bytes
import L16b.CheckD
import L16b.CheckF
import L16b.Code
import L16b.DecAbs
import L16b.DecC0
import L16b.DecC1
import L16b.DecC2
import L16b.DecC3
import L16b.DecC4
import L16b.DecCheck
import L16b.DecMain
import L16b.DecSem
import L16b.DecStates
import L16b.Dom
import L16b.Final
import L16b.Frame
import L16b.FwdSem
import L16b.Main
import L16b.Ref
import L16b.Run
import L16b.S16a
import L16b.Sym
import L16b.Witness
set_option autoImplicit false
#print axioms L16b.eqC_sound
#print axioms L16b.rArg_eval
#print axioms L16b.look_cons
#print axioms L16b.erep_cons
#print axioms L16b.rStep_sound
#print axioms L16b.rRun_sound
#print axioms L16b.W_eq
#print axioms L16b.q_eq
#print axioms L16b.phase_gen
#print axioms L16b.phaseE_eval
#print axioms L16b.add256_eq
#print axioms L16b.sub256_eq
#print axioms L16b.mulmod_eq
#print axioms L16b.zdft8E_eval
#print axioms L16b.liftedE_eval
#print axioms L16b.fwdIn1E_eval
#print axioms L16b.fwdT2E_eval
#print axioms L16b.fwdEE_eval
#print axioms L16b.bridgeOK_true
#print axioms L16b.rEnv0_look
#print axioms L16b.resid2
#print axioms L16b.fwdModel_eq
#print axioms L16b.xw_eq
#print axioms L16b.liftF_le
#print axioms L16b.dec_checked
#print axioms L16b.dec_okD
#print axioms L16b.fwd_checked
#print axioms L16b.fwd_okD
#print axioms L16b.fvS_FB
#print axioms L16b.fvS_sigM
#print axioms L16b.gap18
#print axioms L16b.renderAt_eval
#print axioms L16b.parse_sound
#print axioms L16b.lookE_cons
#print axioms L16b.lookM_cons
#print axioms L16b.lookM_prune
#print axioms L16b.aget_rep
#print axioms L16b.pkAddA_sound
#print axioms L16b.pkSubA_sound
#print axioms L16b.pkAndA_sound
#print axioms L16b.grdA_sound
#print axioms L16b.binop_eq
#print axioms L16b.abin_sound
#print axioms L16b.rep_upd
#print axioms L16b.astepPI_sound
#print axioms L16b.lookE_filter
#print axioms L16b.weaken_sound
#print axioms L16b.aexec_sound
#print axioms L16b.dstep0
#print axioms L16b.dstep1
#print axioms L16b.dstep2
#print axioms L16b.dstep3
#print axioms L16b.dstep4
#print axioms L16b.dstep5
#print axioms L16b.dstep6
#print axioms L16b.dstep7
#print axioms L16b.dstep8
#print axioms L16b.dstep9
#print axioms L16b.dstep10
#print axioms L16b.dstep11
#print axioms L16b.dstep12
#print axioms L16b.dstep13
#print axioms L16b.dstep14
#print axioms L16b.dstep15
#print axioms L16b.dstep16
#print axioms L16b.dstep17
#print axioms L16b.stepOK_sound
#print axioms L16b.take_split
#print axioms L16b.ext_step
#print axioms L16b.decP_length
#print axioms L16b.dec_chain
#print axioms L16b.decOut_shape
#print axioms L16b.fin_x
#print axioms L16b.fin_acc
#print axioms L16b.fin_cover
#print axioms L16b.fin_ids
#print axioms L16b.fin_mem
#print axioms L16b.byte_bv
#print axioms L16b.am0_ag
#print axioms L16b.init_srep
#print axioms L16b.lookM_far
#print axioms L16b.pk_xw
#print axioms L16b.guard_iff
#print axioms L16b.dec_run
#print axioms L16b.sval_le
#print axioms L16b.slotOK_iff
#print axioms L16b.validS_cons
#print axioms L16b.headP_le
#print axioms L16b.sorted_le
#print axioms L16b.sval_lt
#print axioms L16b.pk_shape
#print axioms L16b.pk_lt
#print axioms L16b.testBit_of_lt
#print axioms L16b.testBit_pk
#print axioms L16b.headP_addC
#print axioms L16b.headP_subC
#print axioms L16b.pkVal_addC
#print axioms L16b.pkVal_subC
#print axioms L16b.pkVal_or
#print axioms L16b.and_kept
#print axioms L16b.and_dropped
#print axioms L16b.andM_or
#print axioms L16b.compat_iff
#print axioms L16b.grd_union
#print axioms L16b.bit18
#print axioms L16b.sep19_sound
#print axioms L16b.grd_of
#print axioms L16b.grd_mask
#print axioms L16b.fwdOut_new
#print axioms L16b.kernel_spec
#print axioms L16b.fwd_entry
#print axioms L16b.kernB_eq
#print axioms L16b.guardB_eq
#print axioms L16b.diffB_eq
#print axioms L16b.asmD_dec_len
#print axioms L16b.asmD_fwd_len
#print axioms L16b.code44_witness
#print axioms L16b.codeAt_sub
#print axioms L16b.codeAt_byte
#print axioms L16b.Code44.dec_at
#print axioms L16b.Code44.fwd_at
#print axioms L16b.Code44.byte_k
#print axioms L16b.Code44.jd_dec
#print axioms L16b.Code44.jd_fwd
#print axioms L16b.Code44.jump_fwd
#print axioms L16b.Code44.guard_at
#print axioms L16b.Code44.guard_push
#print axioms L16b.Code44.guard_jumpi
#print axioms L16b.Code44.diff_jd
#print axioms L16b.Code44.diff_at
#print axioms L16b.Code44.diff_ret
#print axioms L16b.evalL_old
#print axioms L16b.fwd_reads
#print axioms L16b.okA_eq
#print axioms L16b.agree_upd
#print axioms L16b.readsB_agree
#print axioms L16b.fwdOut_ids
#print axioms L16b.fwd_defs
#print axioms L16b.fwdE_out
#print axioms L16b.fwd_run
#print axioms L16b.fwdIn_shape
#print axioms L16b.fwdOut_head
#print axioms L16b.xOrder_lt
#print axioms L16b.kernel_run
#print axioms L16b.asmD_ops'
#print axioms L16b.push_bytes
#print axioms L16b.guard_runP
#print axioms L16b.or_zero_iff
#print axioms L16b.guardVal_zero
#print axioms L16b.guard_ok
#print axioms L16b.guard_reject
#print axioms L16b.and_or_zero
#print axioms L16b.zfM_lt
#print axioms L16b.not_oor_iff
#print axioms L16b.guard_iff_range
#print axioms L16b.headD_not_call
#print axioms L16b.segP4_run
#print axioms L16b.run_segD
#print axioms L16b.evalL_append
#print axioms L16b.evalL_n
#print axioms L16b.aval_upd
#print axioms L16b.map_upd
#print axioms L16b.argLt_mono
#print axioms L16b.getElem?_map'
#print axioms L16b.swapG_map
#print axioms L16b.mem_swapG
#print axioms L16b.step_bin
#print axioms L16b.wf_new
#print axioms L16b.ev1
#print axioms L16b.sstep_sound
#print axioms L16b.symRun_sound
#print axioms L16b.wf_of
#print axioms L16b.checked_run
#print axioms L16b.kernel_hyps_witness
#print axioms L16b.kernel_spec_witness
#print axioms L16b.srep_witness
#print axioms L16b.grdRep_witness
#print axioms L16b.agree_witness
#print axioms L16b.erep_witness
#print axioms L16b.checked_witness
