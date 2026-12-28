/- SPDX-License-Identifier: MIT -/
-- The theorems of L17d (generic ML-DSA-87 kernels of ZKNOX_dilithium87): the step model with NOT (EvmN) and its
-- bridge to Evm3, the stack-floor lemma (Floor), the matrix kernel's closing code (MTail87) and the full row
-- matrix87_row = nist-lean evmRow .l87 (Row87); the forward87 kernel: image (FwdImage87, FwdCode87), response
-- decoder + NTT body = fwdSpec87 (FwdResp87), challenge lift (FwdRaw87), draw (FwdDraw87), hint decoder (H87*,
-- the L5i proof at +8111, and FwdHint87); and the witnesses (Witness).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L17d.EvmN
import L17d.Floor
import L17d.MTail87
import L17d.Row87
import L17d.FwdImage87
import L17d.FwdCode87
import L17d.FwdResp87
import L17d.FwdRaw87
import L17d.FwdDraw87
import L17d.H87Data
import L17d.H87Frame
import L17d.H87Counts
import L17d.H87Rows
import L17d.H87Kernel
import L17d.H87Spec
import L17d.FwdHint87
import L17d.Witness
#print axioms L17d.stepN_of_ne
#print axioms L17d.runN_append
#print axioms L17d.runN_cons
#print axioms L17d.runN_eq_run
#print axioms L17d.noNot_sound
#print axioms L17d.runN_failed
#print axioms L17d.runN_returned
#print axioms L17d.ext_not
#print axioms L17d.decN_reach3
#print axioms L17d.execN_reach3
#print axioms L17d.execN_eq_exec
#print axioms L17d.getElem?_app
#print axioms L17d.step_floor
#print axioms L17d.run_failed'
#print axioms L17d.run_returned'
#print axioms L17d.run_floor
#print axioms L17d.extR_returned
#print axioms L17d.tail87_hint
#print axioms L17d.mtail87_split
#print axioms L17d.wf_trs87
#print axioms L17d.nocdl_tail87
#print axioms L17d.noNot_rest
#print axioms L17d.depth_body87
#print axioms L17d.hdrStk87_split
#print axioms L17d.decode_nil
#print axioms L17d.matrix87_execN_eq
#print axioms L17d.noNot_pre87
#print axioms L17d.pre87_run
#print axioms L17d.matrix87_execN_tail
#print axioms L17d.hdrM87_run
#print axioms L17d.run_pc
#print axioms L17d.run_gen
#print axioms L17d.mrest87_sim
#print axioms L17d.cdM_mask
#print axioms L17d.cdM_win
#print axioms L17d.winL87_mem
#print axioms L17d.groups87_noble
#print axioms L17d.groupsMem87_lt
#print axioms L17d.cdIn87
#print axioms L17d.ks87_returns
#print axioms L17d.matrix87_returns
#print axioms L17d.matrix87_noble
#print axioms L17d.dotEvm87
#print axioms L17d.rawX87_dot
#print axioms L17d.transformE_rawX87
#print axioms L17d.rawX87_bound
#print axioms L17d.matrix87_row
#print axioms L17d.matrix87_reach3
#print axioms L17d.fwd87JD_valid
#print axioms L17d.fwd87Code_getD
#print axioms L17d.fwd87Slice_get
#print axioms L17d.FwdCode87.at
#print axioms L17d.FwdCode87.byte
#print axioms L17d.fwdCode87_nonvacuous
#print axioms L17d.dec87_bytes
#print axioms L17d.fwd87_dec
#print axioms L17d.opsAt87_sound
#print axioms L17d.body_code87
#print axioms L17d.fwd87_body
#print axioms L17d.fwd87_resp
#print axioms L17d.fwd87_resp_noble
#print axioms L17d.fwdSpec87
#print axioms L17d.fwd87_resp_bad
#print axioms L17d.raw87_plain
#print axioms L17d.raw87_run
#print axioms L17d.disp87_bytes
#print axioms L17d.raw87_bytes
#print axioms L17d.route87
#print axioms L17d.fwd87_raw
#print axioms L17d.fwd87_raw_full
#print axioms L17d.fwd87_raw_words
#print axioms L17d.drawG87_bytes
#print axioms L17d.headG87_run0
#print axioms L17d.midG87_run0
#print axioms L17d.headG87_run
#print axioms L17d.midG87_run
#print axioms L17d.drawG87_run
#print axioms L17d.lift87
#print axioms L17d.fwd87_draw
#print axioms L17d.fwd87_draw_words
#print axioms MLDSA.KS.L17dH.hint87_code
#print axioms MLDSA.KS.L17dH.dests_jd
#print axioms MLDSA.KS.L17dH.dests_fwd
#print axioms MLDSA.KS.L17dH.hintCode87_of
#print axioms MLDSA.KS.L17dH.seg87
#print axioms MLDSA.KS.L17dH.codeOf87
#print axioms MLDSA.KS.L17dH.byte87
#print axioms MLDSA.KS.L17dH.jd87
#print axioms MLDSA.KS.L17dH.ji87
#print axioms MLDSA.KS.L17dH.jp87
#print axioms MLDSA.KS.L17dH.kOf_eq
#print axioms MLDSA.KS.L17dH.hd_run
#print axioms MLDSA.KS.L17dH.split_run
#print axioms MLDSA.KS.L17dH.inPre_run
#print axioms MLDSA.KS.L17dH.inA_run
#print axioms MLDSA.KS.L17dH.inB_run
#print axioms MLDSA.KS.L17dH.inStore_run
#print axioms MLDSA.KS.L17dH.store_run
#print axioms MLDSA.KS.L17dH.end_run
#print axioms MLDSA.KS.L17dH.widePre_run
#print axioms MLDSA.KS.L17dH.wideA_run
#print axioms MLDSA.KS.L17dH.subT_run
#print axioms MLDSA.KS.L17dH.smallA_run
#print axioms MLDSA.KS.L17dH.chunkA_run
#print axioms MLDSA.KS.L17dH.chunkB_run
#print axioms MLDSA.KS.L17dH.bigA1_run
#print axioms MLDSA.KS.L17dH.bigA2_run
#print axioms MLDSA.KS.L17dH.bigB1_run
#print axioms MLDSA.KS.L17dH.bigB2_run
#print axioms MLDSA.KS.L17dH.bigC_run
#print axioms MLDSA.KS.L17dH.swap2_run
#print axioms MLDSA.KS.L17dH.p_chain
#print axioms MLDSA.KS.L17dH.chain_dests
#print axioms MLDSA.KS.L17dH.wsub_ce
#print axioms MLDSA.KS.L17dH.into_chain
#print axioms MLDSA.KS.L17dH.p_rej
#print axioms MLDSA.KS.L17dH.reject_ret
#print axioms MLDSA.KS.L17dH.cnt87_lt
#print axioms MLDSA.KS.L17dH.cw87_eq
#print axioms MLDSA.KS.L17dH.bt24
#print axioms MLDSA.KS.L17dH.bytes8
#print axioms MLDSA.KS.L17dH.cases8
#print axioms MLDSA.KS.L17dH.bt8_of
#print axioms MLDSA.KS.L17dH.cw87_bytes
#print axioms MLDSA.KS.L17dH.dlt87_all
#print axioms MLDSA.KS.L17dH.dw_eq87
#print axioms MLDSA.KS.L17dH.cw87_lt
#print axioms MLDSA.KS.L17dH.dw87_expand
#print axioms MLDSA.KS.L17dH.dlt87_le
#print axioms MLDSA.KS.L17dH.dw87_bytes
#print axioms MLDSA.KS.L17dH.dw87_8_bytes
#print axioms MLDSA.KS.L17dH.mask_zero8
#print axioms MLDSA.KS.L17dH.m80_bits8
#print axioms MLDSA.KS.L17dH.m80_only8
#print axioms MLDSA.KS.L17dH.m20_bits8
#print axioms MLDSA.KS.L17dH.m20_only8
#print axioms MLDSA.KS.L17dH.m40_bits8
#print axioms MLDSA.KS.L17dH.m40_only8
#print axioms MLDSA.KS.L17dH.expand8
#print axioms MLDSA.KS.L17dH.digits8
#print axioms MLDSA.KS.L17dH.f1_core
#print axioms MLDSA.KS.L17dH.f1_zero87
#print axioms MLDSA.KS.L17dH.and_or_split8
#print axioms MLDSA.KS.L17dH.split87_ok
#print axioms MLDSA.KS.L17dH.pad_lo87
#print axioms MLDSA.KS.L17dH.pad_mid87
#print axioms MLDSA.KS.L17dH.pad_hi87
#print axioms MLDSA.KS.L17dH.head87_ok
#print axioms MLDSA.KS.L17dH.jumpi_rej87
#print axioms MLDSA.KS.L17dH.core87
#print axioms MLDSA.KS.L17dH.p_chunk87
#print axioms MLDSA.KS.L17dH.chunk87_call
#print axioms MLDSA.KS.L17dH.p_loop87
#print axioms MLDSA.KS.L17dH.loop87
#print axioms MLDSA.KS.L17dH.p_sub87
#print axioms MLDSA.KS.L17dH.sub87_call
#print axioms MLDSA.KS.L17dH.wide_row_gen
#print axioms MLDSA.KS.L17dH.wide_dests
#print axioms MLDSA.KS.L17dH.wide_row
#print axioms MLDSA.KS.L17dH.chainB6_len
#print axioms MLDSA.KS.L17dH.chain6_blk
#print axioms MLDSA.KS.L17dH.blk6_plain
#print axioms MLDSA.KS.L17dH.blk6_run
#print axioms MLDSA.KS.L17dH.chain6_run
#print axioms MLDSA.KS.L17dH.in_dests
#print axioms MLDSA.KS.L17dH.wsub_tgt
#print axioms MLDSA.KS.L17dH.in_row_gen
#print axioms MLDSA.KS.L17dH.p_in
#print axioms MLDSA.KS.L17dH.inA_ok
#print axioms MLDSA.KS.L17dH.in_row
#print axioms MLDSA.KS.L17dH.maskMem87_word
#print axioms MLDSA.KS.L17dH.rows87_run
#print axioms MLDSA.KS.L17dH.p_head
#print axioms MLDSA.KS.L17dH.rowA87_eq
#print axioms MLDSA.KS.L17dH.hints87_from
#print axioms MLDSA.KS.L17dH.row_dense87
#print axioms MLDSA.KS.L17dH.slices_spec87
#print axioms MLDSA.KS.L17dH.cnt87_list
#print axioms MLDSA.KS.L17dH.cnt87_vals
#print axioms MLDSA.KS.L17dH.rowA87_mono
#print axioms MLDSA.KS.L17dH.hints87_noble
#print axioms MLDSA.KS.L17dH.noble_of_acc87
#print axioms L17d.fwd87_hints
#print axioms L17d.fwd87_hints_noble
#print axioms L17d.hintCode87_nonvacuous
#print axioms L17d.krow87_empty
#print axioms L17d.zrow87_empty
#print axioms L17d.matrix87_row_fires
#print axioms L17d.fwd87_hints_fires
#print axioms L17d.cdG87_idx
#print axioms L17d.cdG87_sgn
#print axioms L17d.fwd87_draw_fires
