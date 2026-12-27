/- SPDX-License-Identifier: MIT -/
-- Theorems of L5d: ML-DSA-87 (DFQ87X2): the inlined inverse kernel against Noble (symbolic equivalence
-- of its transform with the 65 one, bit-level tail), the deployed subroutine, the level-87 Noble link
-- and the tail glue (dfq87x2_tail). Each must depend on propext, Classical.choice, Quot.sound at most.
import L5d.Sym
import L5d.SymData
import L5d.SymTab
import L5d.Sym65_0
import L5d.Sym65_1
import L5d.Sym65_2
import L5d.Sym65_3
import L5d.Sym87_0
import L5d.Sym87_1
import L5d.Sym87_2
import L5d.Sym87_3
import L5d.Inv87Data
import L5d.Trans87
import L5d.Tail87Bits
import L5d.Tail87P
import L5d.Tail87C0
import L5d.Tail87C1
import L5d.Tail87C2
import L5d.Tail87C3
import L5d.Tail87C4
import L5d.Tail87C5
import L5d.Tail87C6
import L5d.Tail87C7
import L5d.Tail87Spec
import L5d.Kernel87
import L5d.Call87
import L5d.Row87
import L5d.GlueA87
import L5d.GlueB87
import L5d.GlueM87
import L5d.Glue87
import L5d.GlueRun87
import L5d.Tail87
import L5d.Witness87

#print axioms MLDSA.KS.L5d.tabOkFrom_get
#print axioms MLDSA.KS.L5d.tabOk_get
#print axioms MLDSA.KS.L5d.denL_lt
#print axioms MLDSA.KS.L5d.tv_eq
#print axioms MLDSA.KS.L5d.W_eq
#print axioms MLDSA.KS.L5d.opF_lt
#print axioms MLDSA.KS.L5d.tv_lt
#print axioms MLDSA.KS.L5d.den_lt
#print axioms MLDSA.KS.L5d.mlook_mset
#print axioms MLDSA.KS.L5d.opF_comm
#print axioms MLDSA.KS.L5d.mkNode_sound
#print axioms MLDSA.KS.L5d.map_set
#print axioms MLDSA.KS.L5d.bin_step
#print axioms MLDSA.KS.L5d.bin_sound
#print axioms MLDSA.KS.L5d.sstep_sound
#print axioms MLDSA.KS.L5d.srun_sound
#print axioms MLDSA.KS.L5d.symT_ok
#print axioms MLDSA.KS.L5d.run65_0
#print axioms MLDSA.KS.L5d.run65_1
#print axioms MLDSA.KS.L5d.run65_2
#print axioms MLDSA.KS.L5d.run65_3
#print axioms MLDSA.KS.L5d.run87_0
#print axioms MLDSA.KS.L5d.run87_1
#print axioms MLDSA.KS.L5d.run87_2
#print axioms MLDSA.KS.L5d.run87_3
#print axioms MLDSA.KS.L5d.chain_step
#print axioms MLDSA.KS.L5d.chain4
#print axioms MLDSA.KS.L5d.len65
#print axioms MLDSA.KS.L5d.len87
#print axioms MLDSA.KS.L5d.fin65_eq
#print axioms MLDSA.KS.L5d.fin87_eq
#print axioms MLDSA.KS.L5d.sym65
#print axioms MLDSA.KS.L5d.hdr_ok
#print axioms MLDSA.KS.L5d.sym87
#print axioms MLDSA.KS.L5d.slots_ok
#print axioms MLDSA.KS.L5d.fin65_stk
#print axioms MLDSA.KS.L5d.col65_den
#print axioms MLDSA.KS.L5d.trs87_run
#print axioms MLDSA.KS.L5d.preA87_eq
#print axioms MLDSA.KS.L5d.preOK87_true
#print axioms MLDSA.KS.L5d.bytesOK87_0
#print axioms MLDSA.KS.L5d.bytesOK87_1
#print axioms MLDSA.KS.L5d.bytesOK87_2
#print axioms MLDSA.KS.L5d.bytesOK87_3
#print axioms MLDSA.KS.L5d.bytesOK87_4
#print axioms MLDSA.KS.L5d.bytesOK87_5
#print axioms MLDSA.KS.L5d.bytesOK87_6
#print axioms MLDSA.KS.L5d.bytesOK87_7
#print axioms MLDSA.KS.L5d.sigT_low
#print axioms MLDSA.KS.L5d.sigT_high
#print axioms MLDSA.KS.L5d.svWs_ag
#print axioms MLDSA.KS.L5d.nodesL_map_length
#print axioms MLDSA.KS.L5d.mem0_ag87
#print axioms MLDSA.KS.L5d.chunkOK87
#print axioms MLDSA.KS.L5d.chunk87_facts
#print axioms MLDSA.KS.L5d.out_bytes87
#print axioms MLDSA.KS.L5d.nodesL_len
#print axioms MLDSA.KS.L5d.fin87_ok
#print axioms MLDSA.KS.L5d.tail87_spec
#print axioms MLDSA.KS.L5d.tail87_split
#print axioms MLDSA.KS.L5d.inl87_bytesB
#print axioms MLDSA.KS.L5d.inl87_bytes
#print axioms MLDSA.KS.L5d.okB_body87
#print axioms MLDSA.KS.L5d.loads_body87
#print axioms MLDSA.KS.L5d.len_body87
#print axioms MLDSA.KS.L5d.noret_body87
#print axioms MLDSA.KS.L5d.body87_run
#print axioms MLDSA.KS.L5d.cdOf87_word
#print axioms MLDSA.KS.L5d.cdOf87_mask
#print axioms MLDSA.KS.L5d.rows87_ge
#print axioms MLDSA.KS.L5d.inl_row87
#print axioms MLDSA.KS.L5d.run1_of_run
#print axioms MLDSA.KS.L5d.invCode87_deployed
#print axioms MLDSA.KS.L5d.inl87_plainB
#print axioms MLDSA.KS.L5d.hdr87_run
#print axioms MLDSA.KS.L5d.retSeg_run
#print axioms MLDSA.KS.L5d.retSeg_ok
#print axioms MLDSA.KS.L5d.fixed_word'
#print axioms MLDSA.KS.L5d.inv_call87
#print axioms MLDSA.KS.L5d.zOf87_get
#print axioms MLDSA.KS.L5d.zOf87_canon
#print axioms MLDSA.KS.L5d.cOf87_canon
#print axioms MLDSA.KS.L5d.dotEvm_cong7
#print axioms MLDSA.KS.L5d.v87_cong
#print axioms MLDSA.KS.L5d.rowSpec87
#print axioms MLDSA.KS.L5d.o87_lt
#print axioms MLDSA.KS.L5d.y87_lt
#print axioms MLDSA.KS.L5d.vOf_y87
#print axioms MLDSA.KS.L5d.quartetWord_y87
#print axioms MLDSA.KS.L5d.hint87_65
#print axioms MLDSA.KS.L5d.w1_87
#print axioms MLDSA.KS.L5d.retA_ge
#print axioms MLDSA.KS.L5d.memT_low
#print axioms MLDSA.KS.L5d.memK_low
#print axioms MLDSA.KS.L5d.callsA87_ok
#print axioms MLDSA.KS.L5d.callsA87
#print axioms MLDSA.KS.L5d.byteNZ
#print axioms MLDSA.KS.L5d.codeNZ
#print axioms MLDSA.KS.L5d.glueB87_ok
#print axioms MLDSA.KS.L5d.row0B87
#print axioms MLDSA.KS.L5d.copy87
#print axioms MLDSA.KS.L5d.rowB87
#print axioms MLDSA.KS.L5d.finalB87
#print axioms MLDSA.KS.L5d.six
#print axioms MLDSA.KS.L5d.retA_lt
#print axioms MLDSA.KS.L5d.nqC_le
#print axioms MLDSA.KS.L5d.reg_disj
#print axioms MLDSA.KS.L5d.memT_bytes
#print axioms MLDSA.KS.L5d.memK_bytes
#print axioms MLDSA.KS.L5d.memK_reg
#print axioms MLDSA.KS.L5d.copyK_bytes
#print axioms MLDSA.KS.L5d.copyK_out
#print axioms MLDSA.KS.L5d.copyK_out6
#print axioms MLDSA.KS.L5d.copyK_in
#print axioms MLDSA.KS.L5d.rowsC_ok
#print axioms MLDSA.KS.L5d.rowsC
#print axioms MLDSA.KS.L5d.lift
#print axioms MLDSA.KS.L5d.row_kernel
#print axioms MLDSA.KS.L5d.row_step
#print axioms MLDSA.KS.L5d.rm_add
#print axioms MLDSA.KS.L5d.rm_rows
#print axioms MLDSA.KS.L5d.fm_congr
#print axioms MLDSA.KS.L5d.jd87_mem
#print axioms MLDSA.KS.L5d.glue87_run
#print axioms MLDSA.KS.L5d.memK_frame
#print axioms MLDSA.KS.L5d.read_disj
#print axioms MLDSA.KS.L5d.term_bytes87
#print axioms MLDSA.KS.L5d.wordN_zero_bytes
#print axioms MLDSA.KS.L5d.term_top
#print axioms MLDSA.KS.L5d.termOut_getD87
#print axioms MLDSA.KS.L5d.memT_rec
#print axioms MLDSA.KS.L5d.w1Bytes_len
#print axioms MLDSA.KS.L5d.dfq87x2_tail
#print axioms MLDSA.KS.L5d.wordAt_zero
#print axioms MLDSA.KS.L5d.rowInv_nonvacuous
