/- SPDX-License-Identifier: MIT -/
-- Theorems of L5b: the inlined ML-DSA-44 inverse kernel of DFQ44X2 against Noble (L5b/*).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L5b.Inv44Data
import L5b.Kernel44
import L5b.Trans44
import L5b.Post44Defs
import L5b.Post44C0
import L5b.Post44C1
import L5b.Pre44Eq
import L5b.Bytes
import L5b.Gather44
import L5b.Stage44S
import L5b.Oct44
import L5b.Stage44
import L5b.Noble44
import L5b.Inl44
import L5b.Row44
import L5b.Call44

#print axioms MLDSA.KS.L5b.bsum_lt
#print axioms MLDSA.KS.L5b.testBit_bsum
#print axioms MLDSA.KS.L5b.bsum_add
#print axioms MLDSA.KS.L5b.bsum_congr
#print axioms MLDSA.KS.L5b.xor_lt256
#print axioms MLDSA.KS.L5b.bsum_xor
#print axioms MLDSA.KS.L5b.ones_eq
#print axioms MLDSA.KS.L5b.and_ones_shr
#print axioms MLDSA.KS.L5b.swap16_jump
#print axioms MLDSA.KS.L5b.invCode44_deployed
#print axioms MLDSA.KS.L5b.inl44_plainB
#print axioms MLDSA.KS.L5b.inl44_plain
#print axioms MLDSA.KS.L5b.inv_call44
#print axioms MLDSA.KS.L5b.regsV_eq
#print axioms MLDSA.KS.L5b.gath_run
#print axioms MLDSA.KS.L5b.qL_lt
#print axioms MLDSA.KS.L5b.word_early
#print axioms MLDSA.KS.L5b.word_lt
#print axioms MLDSA.KS.L5b.pk_lt
#print axioms MLDSA.KS.L5b.wmul_pk
#print axioms MLDSA.KS.L5b.and_field
#print axioms MLDSA.KS.L5b.wshr32_pk
#print axioms MLDSA.KS.L5b.pk_congr
#print axioms MLDSA.KS.L5b.m32_eq
#print axioms MLDSA.KS.L5b.lane_lo
#print axioms MLDSA.KS.L5b.lane_q
#print axioms MLDSA.KS.L5b.T_eq
#print axioms MLDSA.KS.L5b.gExpr_eq
#print axioms MLDSA.KS.L5b.mem44_lt
#print axioms MLDSA.KS.L5b.body44_run
#print axioms MLDSA.KS.L5b.okB_body44
#print axioms MLDSA.KS.L5b.loads_body44
#print axioms MLDSA.KS.L5b.cdOf44_word
#print axioms MLDSA.KS.L5b.cdOf44_mask
#print axioms MLDSA.KS.L5b.rows44_ge
#print axioms MLDSA.KS.L5b.inl_row44
#print axioms MLDSA.KS.L5b.colOps_split
#print axioms MLDSA.KS.L5b.inl44_bytesB
#print axioms MLDSA.KS.L5b.inl44_bytes
#print axioms MLDSA.KS.L5b.digit_lane
#print axioms MLDSA.KS.L5b.cell44
#print axioms MLDSA.KS.L5b.fold_cell
#print axioms MLDSA.KS.L5b.kOf_slot
#print axioms MLDSA.KS.L5b.byteOf_div
#print axioms MLDSA.KS.L5b.byteOf_mod
#print axioms MLDSA.KS.L5b.slotT_mul
#print axioms MLDSA.KS.L5b.hpos_eq
#print axioms MLDSA.KS.L5b.coeff44
#print axioms MLDSA.KS.L5b.packN6_testBit
#print axioms MLDSA.KS.L5b.fold44_lt
#print axioms MLDSA.KS.L5b.stage_noble
#print axioms MLDSA.KS.L5b.octOps_eq
#print axioms MLDSA.KS.L5b.postOK_all
#print axioms MLDSA.KS.L5b.stOK_all
#print axioms MLDSA.KS.L5b.regsV_eq6
#print axioms MLDSA.KS.L5b.hnt_run
#print axioms MLDSA.KS.L5b.gV
#print axioms MLDSA.KS.L5b.vB_lt
#print axioms MLDSA.KS.L5b.hB_le
#print axioms MLDSA.KS.L5b.xor_small
#print axioms MLDSA.KS.L5b.xB_lt
#print axioms MLDSA.KS.L5b.hExpr_eq
#print axioms MLDSA.KS.L5b.oct_run
#print axioms MLDSA.KS.L5b.preOK44_true
#print axioms MLDSA.KS.L5b.postOK_0
#print axioms MLDSA.KS.L5b.postOK_1
#print axioms MLDSA.KS.L5b.postOK_2
#print axioms MLDSA.KS.L5b.postOK_3
#print axioms MLDSA.KS.L5b.postOK_4
#print axioms MLDSA.KS.L5b.postOK_5
#print axioms MLDSA.KS.L5b.postOK_6
#print axioms MLDSA.KS.L5b.postOK_7
#print axioms MLDSA.KS.L5b.preA44_eq
#print axioms MLDSA.KS.L5b.pat7_bit
#print axioms MLDSA.KS.L5b.expTT44_bit
#print axioms MLDSA.KS.L5b.zOf44_get
#print axioms MLDSA.KS.L5b.zOf44_canon
#print axioms MLDSA.KS.L5b.cOf44_canon
#print axioms MLDSA.KS.L5b.dotEvm_cong4
#print axioms MLDSA.KS.L5b.v44_cong
#print axioms MLDSA.KS.L5b.rowSpec44
#print axioms MLDSA.KS.L5b.res_lt''
#print axioms MLDSA.KS.L5b.o44_lt
#print axioms MLDSA.KS.L5b.y44_lt
#print axioms MLDSA.KS.L5b.vOf_y44
#print axioms MLDSA.KS.L5b.quartetWord_y44
#print axioms MLDSA.KS.L5b.w1_44
#print axioms MLDSA.KS.L5b.wordAt_congr'
#print axioms MLDSA.KS.L5b.xB_congr
#print axioms MLDSA.KS.L5b.stBody_eq
#print axioms MLDSA.KS.L5b.octs_run
#print axioms MLDSA.KS.L5b.stage44_run
#print axioms MLDSA.KS.L5b.evalTT7_sound
#print axioms MLDSA.KS.L5b.SAg_append
#print axioms MLDSA.KS.L5b.SAg_append_inv
#print axioms MLDSA.KS.L5b.SAg_unique
#print axioms MLDSA.KS.L5b.SAg_single
#print axioms MLDSA.KS.L5b.consts_ag
#print axioms MLDSA.KS.L5b.regsV_lt
#print axioms MLDSA.KS.L5b.regs_ag
#print axioms MLDSA.KS.L5b.amem0_ag
#print axioms MLDSA.KS.L5b.amem0_unique
#print axioms MLDSA.KS.L5b.pre_sound0
#print axioms MLDSA.KS.L5b.pre_sound
#print axioms MLDSA.KS.L5b.slotT_lt
#print axioms MLDSA.KS.L5b.byteOf_lt
#print axioms MLDSA.KS.L5b.x1_ag
#print axioms MLDSA.KS.L5b.idx_vars7
#print axioms MLDSA.KS.L5b.post_sound0
#print axioms MLDSA.KS.L5b.post_sound
#print axioms MLDSA.KS.L5b.stOK_cases
#print axioms MLDSA.KS.L5b.stOK_run
#print axioms MLDSA.KS.L5b.run_returned
#print axioms MLDSA.KS.L5b.trans44_run
#print axioms MLDSA.KS.L5b.colWord_lt
#print axioms MLDSA.KS.L5b.mem44_word
