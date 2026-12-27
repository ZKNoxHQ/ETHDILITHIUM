/- SPDX-License-Identifier: MIT -/
-- Theorems of L5c: the tail glue, host and composition of DFQ44X2 (L5c/*).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L5c.Rows44
import L5c.Glue44
import L5c.Run44
import L5c.Tail44
import L5c.Witness44
import L5c.Fwd44Data
import L5c.Raw44

#print axioms MLDSA.KS.L5c.cases3
#print axioms MLDSA.KS.L5c.slot_rows44
#print axioms MLDSA.KS.L5c.ctr44_lt
#print axioms MLDSA.KS.L5c.ctr44_range
#print axioms MLDSA.KS.L5c.rowMem44_bytes
#print axioms MLDSA.KS.L5c.rowMem44_out
#print axioms MLDSA.KS.L5c.rowMem44_rest
#print axioms MLDSA.KS.L5c.rowMem44_row
#print axioms MLDSA.KS.L5c.rowMem44_w1
#print axioms MLDSA.KS.L5c.rowMem44_mask
#print axioms MLDSA.KS.L5c.slot44_ge
#print axioms MLDSA.KS.L5c.olen_le
#print axioms MLDSA.KS.L5c.row_next44
#print axioms MLDSA.KS.L5c.row_first44
#print axioms MLDSA.KS.L5c.row_words44
#print axioms MLDSA.KS.L5c.row44_block
#print axioms MLDSA.KS.L5c.row44_ok
#print axioms MLDSA.KS.L5c.cmp1_block
#print axioms MLDSA.KS.L5c.memCalls44_low
#print axioms MLDSA.KS.L5c.memCalls44_slab
#print axioms MLDSA.KS.L5c.memCalls44_bytes
#print axioms MLDSA.KS.L5c.calls44_ok
#print axioms MLDSA.KS.L5c.calls_44
#print axioms MLDSA.KS.L5c.glue44_ok
#print axioms MLDSA.KS.L5c.final_44
#print axioms MLDSA.KS.L5c.row_inv44
#print axioms MLDSA.KS.L5c.rows_run44
#print axioms MLDSA.KS.L5c.final_mem44
#print axioms MLDSA.KS.L5c.glue44_run
#print axioms MLDSA.KS.L5c.termOut44_get
#print axioms MLDSA.KS.L5c.termOut44_bytes
#print axioms MLDSA.KS.L5c.slabOut44_bytes
#print axioms MLDSA.KS.L5c.slabOut44_getD
#print axioms MLDSA.KS.L5c.slab_cd_word44
#print axioms MLDSA.KS.L5c.flat4_length
#print axioms MLDSA.KS.L5c.w1Bytes44_length
#print axioms MLDSA.KS.L5c.shape44
#print axioms MLDSA.KS.L5c.dfq44x2_tail
#print axioms MLDSA.KS.L5c.dfq44x2_tail_blocks
#print axioms MLDSA.KS.L5c.rowState44_nonvacuous
#print axioms MLDSA.KS.L5c.mem44W_words
#print axioms MLDSA.KS.L5c.tail44_world_nonvacuous
#print axioms MLDSA.KS.L5c.disp44_kern44_nonvacuous
#print axioms MLDSA.KS.L5c.kern44A_ok
#print axioms MLDSA.KS.L5c.kern44B_ok
#print axioms MLDSA.KS.L5c.kA_byte
#print axioms MLDSA.KS.L5c.kA_slice
#print axioms MLDSA.KS.L5c.kB_byte
#print axioms MLDSA.KS.L5c.kB_slice
#print axioms MLDSA.KS.L5c.fwd44_lift_ret
#print axioms MLDSA.KS.L5c.entry44_run
#print axioms MLDSA.KS.L5c.raw44_run
#print axioms MLDSA.KS.L5c.fwd44_raw
#print axioms MLDSA.KS.L5c.dispX44_len
#print axioms MLDSA.KS.L5c.head44_eq
#print axioms MLDSA.KS.L5c.sel44_ok
#print axioms MLDSA.KS.L5c.x44_dispatch
#print axioms MLDSA.KS.L5c.dfq44x2_raw
