/- SPDX-License-Identifier: MIT -/
import L23c.Defs
import L23c.Code
import L23c.Paths
import L23c.Trees
import L23c.Order
import L23c.Mask
import L23c.Row
import L23c.Head
import L23c.Hint
import L23c.Witness
set_option autoImplicit false
-- Theorems of L23c: ZKNOX_ethdilithium, L22a's `HintRun` (`_parseHintCalldata44`, pc 4425 -> 3500) from the
-- bytecode (`L23c.hintRun`), its row helper (`rowRun`), the count/padding/order/mask lemmas, `preDecode_of_zrun`,
-- witnesses. Only propext, Classical.choice and Quot.sound are allowed.
#print axioms L23c.wand255
#print axioms L23c.k4426
#print axioms L23c.r4426
#print axioms L23c.k4441
#print axioms L23c.r4441
#print axioms L23c.k4496
#print axioms L23c.r4496
#print axioms L23c.k4505
#print axioms L23c.r4505
#print axioms L23c.k4636
#print axioms L23c.r4636
#print axioms L23c.k4653
#print axioms L23c.r4653
#print axioms L23c.k4672
#print axioms L23c.r4672
#print axioms L23c.k4696
#print axioms L23c.r4696
#print axioms L23c.k4711
#print axioms L23c.r4711
#print axioms L23c.k22671
#print axioms L23c.r22671
#print axioms L23c.k22684
#print axioms L23c.r22684
#print axioms L23c.k22691
#print axioms L23c.r22691
#print axioms L23c.k22696
#print axioms L23c.r22696
#print axioms L23c.k22724
#print axioms L23c.r22724
#print axioms L23c.k22739
#print axioms L23c.r22739
#print axioms L23c.k22922
#print axioms L23c.r22922
#print axioms L23c.k22986
#print axioms L23c.r22986
#print axioms L23c.k23049
#print axioms L23c.r23049
#print axioms L23c.k23053
#print axioms L23c.r23053
#print axioms L23c.k23057
#print axioms L23c.r23057
#print axioms L23c.k23120
#print axioms L23c.r23120
#print axioms L23c.k23125
#print axioms L23c.r23125
#print axioms L23c.k23129
#print axioms L23c.r23129
#print axioms L23c.k23190
#print axioms L23c.r23190
#print axioms L23c.k23195
#print axioms L23c.r23195
#print axioms L23c.k23208
#print axioms L23c.r23208
#print axioms L23c.hRej
#print axioms L23c.hAcc
#print axioms L23c.rF1
#print axioms L23c.rF2
#print axioms L23c.rF3
#print axioms L23c.rS
#print axioms L23c.lB
#print axioms L23c.lX
#print axioms L23c.c1
#print axioms L23c.c2
#print axioms L23c.c3
#print axioms L23c.c4
#print axioms L23c.tree_rF1
#print axioms L23c.tree_rF2
#print axioms L23c.tree_rF3
#print axioms L23c.testBit_not256'
#print axioms L23c.testBit_ge256
#print axioms L23c.kh_lit
#print axioms L23c.wadd_lt
#print axioms L23c.wsub_lt
#print axioms L23c.xor_lt256
#print axioms L23c.sub_compl
#print axioms L23c.not_eq_XW
#print axioms L23c.lowmask_bit
#print axioms L23c.errW_zero
#print axioms L23c.wshl_one
#print axioms L23c.ohs_bit
#print axioms L23c.ohs_lt
#print axioms L23c.testBit_bt
#print axioms L23c.bt_ext
#print axioms L23c.ones_lit
#print axioms L23c.padW_bit
#print axioms L23c.bt_padW
#print axioms L23c.ohs_padW
#print axioms L23c.ohs_cdword
#print axioms L23c.fast_mask
#print axioms L23c.iz_iz
#print axioms L23c.loop_run
#print axioms L23c.orRange_snoc
#print axioms L23c.orRange_lt_pow
#print axioms L23c.rowInc_lt
#print axioms L23c.pk_iff
#print axioms L23c.errW_def
#print axioms L23c.fast_err
#print axioms L23c.ret_jd
#print axioms L23c.ite_ne
#print axioms L23c.ite_eq
#print axioms L23c.rowRun
#print axioms L23c.cdword_cdS
#print axioms L23c.orRange_cdS
#print axioms L23c.rowInc_cdS
#print axioms L23c.slice_range
#print axioms L23c.slice_cdS
#print axioms L23c.sig_indices
#print axioms L23c.sig_counts
#print axioms L23c.cw_C
#print axioms L23c.shr232
#print axioms L23c.and_g8
#print axioms L23c.cnt_lt32
#print axioms L23c.dw_lt32
#print axioms L23c.counts_test
#print axioms L23c.and7f8
#print axioms L23c.b_eq
#print axioms L23c.mid_eq
#print axioms L23c.pad_test
#print axioms L23c.cnt_bt
#print axioms L23c.dw_bt
#print axioms L23c.row_cdS
#print axioms L23c.wadd_small
#print axioms L23c.wadd_m32
#print axioms L23c.row_then
#print axioms L23c.hint_spec
#print axioms L23c.hintRun
#print axioms L23c.preDecode_of_zrun
#print axioms L23c.W.memA_fp
#print axioms L23c.W.accA
#print axioms L23c.W.hint_accept_fires
#print axioms L23c.W.hint_reject_fires
