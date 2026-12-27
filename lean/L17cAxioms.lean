/- SPDX-License-Identifier: MIT -/
-- Theorems of L17c: the generic ML-DSA-44 verifier's kernels: the straight-line model with BYTE, the phase tail and
-- the whole matrix kernel (matrix44_row = evmRow .l44), the forward kernel's four modes (response: fwdSpec44; hint
-- decoder relocated from L5e; raw challenge; 128-byte draw record), witnesses.
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L17c.ByteRun
import L17c.Bits44
import L17c.Win44
import L17c.Check44
import L17c.Octet44
import L17c.Phase44
import L17c.PhaseRun44
import L17c.MatrixRow44
import L17c.FwdImage44
import L17c.FwdCode44
import L17c.FwdResp44
import L17c.FwdSpec44
import L17c.HFrame44
import L17c.HRows44
import L17c.HKern44
import L17c.FwdHint44
import L17c.FwdRaw44
import L17c.FwdDraw44
import L17c.Witness44
#print axioms L17c.runB_append
#print axioms L17c.runB_failed
#print axioms L17c.runB_returned
#print axioms L17c.stepB_of_ne
#print axioms L17c.runB_eq_run
#print axioms L17c.decB_reach3
#print axioms L17c.execB_reach3
#print axioms L17c.runB_of_run
#print axioms L17c.add_disj
#print axioms L17c.disj_of_testBit
#print axioms L17c.testBit_pk
#print axioms L17c.and_pk4
#print axioms L17c.and_mask_field
#print axioms L17c.testBit_lane
#print axioms L17c.fld_pk
#print axioms L17c.fld_lt
#print axioms L17c.byt_and
#print axioms L17c.byt_xor
#print axioms L17c.xor_split
#print axioms L17c.xor_pk4
#print axioms L17c.lane_lt
#print axioms L17c.and_lane
#print axioms L17c.xor_lane
#print axioms L17c.wand_fld
#print axioms L17c.wxor_fld
#print axioms L17c.fld_add
#print axioms L17c.wadd_fld
#print axioms L17c.testBit_packN6
#print axioms L17c.read_split
#print axioms L17c.lo32_pk
#print axioms L17c.read_lo32
#print axioms L17c.cellOf_lt
#print axioms L17c.hi7_pk
#print axioms L17c.lo7_pk
#print axioms L17c.mul88_pk
#print axioms L17c.cells_hi
#print axioms L17c.cells_lo
#print axioms L17c.mul_fld
#print axioms L17c.top_mod
#print axioms L17c.or_and_zero
#print axioms L17c.sum8_or
#print axioms L17c.topwin
#print axioms L17c.cc_correct
#print axioms L17c.byt_mu0
#print axioms L17c.byt_mu1
#print axioms L17c.mask0_fld
#print axioms L17c.mask1_fld
#print axioms L17c.f40_fld
#print axioms L17c.f128_fld
#print axioms L17c.flags_fld
#print axioms L17c.spread_fld
#print axioms L17c.fm_disj'
#print axioms L17c.fm_disj
#print axioms L17c.low0
#print axioms L17c.low1
#print axioms L17c.lowc
#print axioms L17c.mx_sum
#print axioms L17c.sup0
#print axioms L17c.sup1
#print axioms L17c.supc
#print axioms L17c.fm_bit
#print axioms L17c.table
#print axioms L17c.lowsum
#print axioms L17c.prod_bit
#print axioms L17c.xor3_bit
#print axioms L17c.octet_bits
#print axioms L17c.mphase44_split
#print axioms L17c.hdr_run
#print axioms L17c.pblk_run
#print axioms L17c.pLast_run
#print axioms L17c.wadd_comm'
#print axioms L17c.wmul_comm'
#print axioms L17c.wand_comm'
#print axioms L17c.lastW_eq
#print axioms L17c.memF_succ
#print axioms L17c.memF_hi
#print axioms L17c.wordAt_congr_from
#print axioms L17c.blkW_congr
#print axioms L17c.runs_blocks
#print axioms L17c.memF_byte
#print axioms L17c.lastW_congr
#print axioms L17c.phase_run
#print axioms L17c.cellK_lt
#print axioms L17c.byteOf_lt
#print axioms L17c.hbk_le
#print axioms L17c.xor_small
#print axioms L17c.blkV_fld
#print axioms L17c.blkW_bit
#print axioms L17c.digit_nat
#print axioms L17c.cell_dig
#print axioms L17c.fromDigit44
#print axioms L17c.cc_lt
#print axioms L17c.cellK_eq
#print axioms L17c.hbk_eq
#print axioms L17c.v_lt
#print axioms L17c.w1c44_lt
#print axioms L17c.coef44
#print axioms L17c.byte_bit
#print axioms L17c.byte_bit'
#print axioms L17c.byte44
#print axioms L17c.mphase44_spec
#print axioms L17c.matrixProg_split
#print axioms L17c.preProg_noByte
#print axioms L17c.preProg_ne
#print axioms L17c.matrix44_pre
#print axioms L17c.matrix44_returns
#print axioms L17c.rho_rho
#print axioms L17c.w1c44_noble
#print axioms L17c.matrix44_noble
#print axioms L17c.matrix44_row
#print axioms L17c.matrix44_row_reach3
#print axioms L17c.fwd44JD_valid
#print axioms L17c.fwd44Code_getD
#print axioms L17c.fwdSlice44_get
#print axioms L17c.FwdCode44.at
#print axioms L17c.FwdCode44.byte
#print axioms L17c.entF44_run
#print axioms L17c.resp_bytes
#print axioms L17c.fwdSlice_append
#print axioms L17c.opsAt_slice
#print axioms L17c.byte_slice
#print axioms L17c.slice_eq
#print axioms L17c.body_byte
#print axioms L17c.body_codeAt
#print axioms L17c.ret_byte
#print axioms L17c.fwd44_body
#print axioms L17c.fwd44_dec
#print axioms L17c.fwd44_resp
#print axioms L17c.fwdSpec44
#print axioms L17c.H44.hint44_code
#print axioms L17c.H44.dests_jd
#print axioms L17c.H44.hintCode44_of
#print axioms L17c.H44.seg44
#print axioms L17c.H44.byte44
#print axioms L17c.H44.jd44
#print axioms L17c.H44.ji44
#print axioms L17c.H44.jp44
#print axioms L17c.H44.head44_run
#print axioms L17c.H44.split44_run
#print axioms L17c.H44.fastPre44_run
#print axioms L17c.H44.fastA44_run
#print axioms L17c.H44.fastB44_run
#print axioms L17c.H44.store44_run
#print axioms L17c.H44.end44_run
#print axioms L17c.H44.slowPre44_run
#print axioms L17c.H44.slowA44_run
#print axioms L17c.H44.subT44_run
#print axioms L17c.H44.smallA44_run
#print axioms L17c.H44.chunkA44_run
#print axioms L17c.H44.chunkB44_run
#print axioms L17c.H44.bigA1_run
#print axioms L17c.H44.bigA2_run
#print axioms L17c.H44.bigB1_run
#print axioms L17c.H44.bigB2_run
#print axioms L17c.H44.bigC44_run
#print axioms L17c.H44.swap2_run44
#print axioms L17c.H44.p_chain44
#print axioms L17c.H44.chain_dests44
#print axioms L17c.H44.wsub_ce44
#print axioms L17c.H44.into_chain44
#print axioms L17c.H44.p_rej44
#print axioms L17c.H44.reject44_ret
#print axioms L17c.H44.jumpi_rej44
#print axioms L17c.H44.core44
#print axioms L17c.H44.p_chunk44
#print axioms L17c.H44.chunk44_call
#print axioms L17c.H44.fast_row44_gen
#print axioms L17c.H44.fast_dests44
#print axioms L17c.H44.fast_row44
#print axioms L17c.H44.rowinc_split
#print axioms L17c.H44.or_split
#print axioms L17c.H44.p_loop44
#print axioms L17c.H44.wsub30'
#print axioms L17c.H44.loop44
#print axioms L17c.H44.p_sub44
#print axioms L17c.H44.sub44_call
#print axioms L17c.H44.slow_row44_gen
#print axioms L17c.H44.slow_dests44
#print axioms L17c.H44.slow_row44
#print axioms L17c.H44.rows44_run
#print axioms L17c.H44.p_head44
#print axioms L17c.H44.rowA44_eq
#print axioms L17c.H44.hints44_from
#print axioms L17c.hint_disp_bytes
#print axioms L17c.fwd44_hints
#print axioms L17c.fwd44_hints_noble
#print axioms L17c.raw44_plain
#print axioms L17c.raw44_run
#print axioms L17c.raw_bytes44
#print axioms L17c.fwd44_raw
#print axioms L17c.fwd44_raw_full
#print axioms L17c.draw44_bytesG
#print axioms L17c.drawG44_run
#print axioms L17c.fwd44_draw
#print axioms L17c.fwdCode44_nonvacuous
#print axioms L17c.fwd44_dec_fires
#print axioms L17c.fwd44_resp_fires
#print axioms L17c.matrix44_returns_fires
#print axioms L17c.cd44_past
#print axioms L17c.fwd44_resp_fires_in
#print axioms L17c.fwd44_dec_fires_out
#print axioms L17c.fwd44_hints_fires
