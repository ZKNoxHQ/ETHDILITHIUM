/- SPDX-License-Identifier: MIT -/
-- Theorems of L5: the slab terminals and key contracts of ML-DSA-44 and ML-DSA-87 (L5/*).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L5.TSpec
import L5.Term44
import L5.TSpec44
import L5.Term87
import L5.TSpec87
import L5.Slab44
import L5.Slab44Arith
import L5.Slab44Spec
import L5.Phase44
import L5.Slab87
import L5.Slab87Arith
import L5.Slab87Spec
import L5.Phase87
import L5.Witness

#print axioms MLDSA.KS.L5.term_transformN
#print axioms MLDSA.KS.L5.forwardOutN_of_blocks
#print axioms MLDSA.KS.QT44.quartet_run
#print axioms MLDSA.KS.QT44.quartets_run
#print axioms MLDSA.KS.QT44.term_run
#print axioms MLDSA.KS.QT44.qOK_true
#print axioms MLDSA.KS.QT44.term_plain
#print axioms MLDSA.KS.QT44.term_exec
#print axioms MLDSA.KS.QT44.tOK_true
#print axioms MLDSA.KS.QT44.quartet_template
#print axioms MLDSA.KS.QT44.template_eq
#print axioms MLDSA.KS.QT44.wmulmod_comm
#print axioms MLDSA.KS.QT44.relStores_offs
#print axioms MLDSA.KS.QT44.later_addr
#print axioms MLDSA.KS.QT44.read_rec
#print axioms MLDSA.KS.QT44.zv_read
#print axioms MLDSA.KS.QT44.fw_small
#print axioms MLDSA.KS.QT44.ldW_shift
#print axioms MLDSA.KS.QT44.record_z
#print axioms MLDSA.KS.QT44.term_out
#print axioms MLDSA.KS.QT87.quartet_run
#print axioms MLDSA.KS.QT87.quartets_run
#print axioms MLDSA.KS.QT87.term_run
#print axioms MLDSA.KS.QT87.qOK_true
#print axioms MLDSA.KS.QT87.term_plain
#print axioms MLDSA.KS.QT87.term_exec
#print axioms MLDSA.KS.QT87.tOK_true
#print axioms MLDSA.KS.QT87.quartet_template
#print axioms MLDSA.KS.QT87.template_eq
#print axioms MLDSA.KS.QT87.wmulmod_comm
#print axioms MLDSA.KS.QT87.relStores_offs
#print axioms MLDSA.KS.QT87.later_addr
#print axioms MLDSA.KS.QT87.read_rec
#print axioms MLDSA.KS.QT87.z_pieces
#print axioms MLDSA.KS.QT87.zv_read
#print axioms MLDSA.KS.QT87.fw_small
#print axioms MLDSA.KS.QT87.ldW_shift
#print axioms MLDSA.KS.QT87.lane_v0
#print axioms MLDSA.KS.QT87.lane_vj
#print axioms MLDSA.KS.QT87.zLanes_val
#print axioms MLDSA.KS.QT87.record_z
#print axioms MLDSA.KS.QT87.term_out
#print axioms MLDSA.KS.S44.bias_eq
#print axioms MLDSA.KS.S44.fixed_eq
#print axioms MLDSA.KS.S44.row_run
#print axioms MLDSA.KS.S44.hdr_run
#print axioms MLDSA.KS.S44.hdr_run_dup
#print axioms MLDSA.KS.S44.rows_run
#print axioms MLDSA.KS.S44.quartet_run
#print axioms MLDSA.KS.S44.quartet_run_dup
#print axioms MLDSA.KS.S44.quartets_run_dup
#print axioms MLDSA.KS.S44.quartets_run
#print axioms MLDSA.KS.S44.slab_run
#print axioms MLDSA.KS.S44.row_plain
#print axioms MLDSA.KS.S44.hdr_plain
#print axioms MLDSA.KS.S44.quartet_plain
#print axioms MLDSA.KS.S44.mem_quartetsOps
#print axioms MLDSA.KS.S44.slab_plain
#print axioms MLDSA.KS.S44.slab_exec
#print axioms MLDSA.KS.S44.quartets_bytes
#print axioms MLDSA.KS.S44.template_eq
#print axioms MLDSA.KS.S44.sOK_22
#print axioms MLDSA.KS.S44.sOK_21
#print axioms MLDSA.KS.S44.sOK_64
#print axioms MLDSA.KS.S44.template_22
#print axioms MLDSA.KS.S44.template_21
#print axioms MLDSA.KS.S44.template_64
#print axioms MLDSA.KS.S44.constOK_all
#print axioms MLDSA.KS.S44.fixedOK
#print axioms MLDSA.KS.S44.lanes_eq
#print axioms MLDSA.KS.S44.lanesOK'
#print axioms MLDSA.KS.S44.colv_lt
#print axioms MLDSA.KS.S44.aQ_lt
#print axioms MLDSA.KS.S44.zS_lt
#print axioms MLDSA.KS.S44.laneQ_lt
#print axioms MLDSA.KS.S44.pairQ
#print axioms MLDSA.KS.S44.sumS
#print axioms MLDSA.KS.S44.diffD
#print axioms MLDSA.KS.S44.outM
#print axioms MLDSA.KS.S44.laneQ_cong
#print axioms MLDSA.KS.S44.slab_eq
#print axioms MLDSA.KS.S44.rowStores_addr
#print axioms MLDSA.KS.S44.quartet_addr
#print axioms MLDSA.KS.S44.quartet_split
#print axioms MLDSA.KS.S44.rowWide_wides
#print axioms MLDSA.KS.S44.below
#print axioms MLDSA.KS.S44.above
#print axioms MLDSA.KS.S44.slab_word
#print axioms MLDSA.KS.S44.kOK_true
#print axioms MLDSA.KS.S44.kq_fits
#print axioms MLDSA.KS.S44.keyFits
#print axioms MLDSA.KS.S44.slabCode_exec
#print axioms MLDSA.KS.S44.rowVals_congr
#print axioms MLDSA.KS.S44.slab_rows
#print axioms MLDSA.KS.S44.slab_terminal
#print axioms MLDSA.KS.S87.bias_eq
#print axioms MLDSA.KS.S87.dot_eq
#print axioms MLDSA.KS.S87.fixed_eq
#print axioms MLDSA.KS.S87.row_run
#print axioms MLDSA.KS.S87.hdr_run
#print axioms MLDSA.KS.S87.hdr_run_dup
#print axioms MLDSA.KS.S87.rows_run
#print axioms MLDSA.KS.S87.quartet_run
#print axioms MLDSA.KS.S87.quartet_run_dup
#print axioms MLDSA.KS.S87.quartets_run_dup
#print axioms MLDSA.KS.S87.quartets_run
#print axioms MLDSA.KS.S87.slab_run
#print axioms MLDSA.KS.S87.row_plain
#print axioms MLDSA.KS.S87.hdr_plain
#print axioms MLDSA.KS.S87.quartet_plain
#print axioms MLDSA.KS.S87.mem_quartetsOps
#print axioms MLDSA.KS.S87.slab_plain
#print axioms MLDSA.KS.S87.slab_exec
#print axioms MLDSA.KS.S87.quartets_bytes
#print axioms MLDSA.KS.S87.template_eq
#print axioms MLDSA.KS.S87.sOK_11
#print axioms MLDSA.KS.S87.sOK_10
#print axioms MLDSA.KS.S87.sOK_22
#print axioms MLDSA.KS.S87.sOK_21
#print axioms MLDSA.KS.S87.template_11
#print axioms MLDSA.KS.S87.template_10
#print axioms MLDSA.KS.S87.template_22
#print axioms MLDSA.KS.S87.template_21
#print axioms MLDSA.KS.S87.lanesOK
#print axioms MLDSA.KS.S87.expand4
#print axioms MLDSA.KS.S87.kron_split
#print axioms MLDSA.KS.S87.dotLo
#print axioms MLDSA.KS.S87.and_dot
#print axioms MLDSA.KS.S87.dotHi
#print axioms MLDSA.KS.S87.constOK_all
#print axioms MLDSA.KS.S87.fixedOK
#print axioms MLDSA.KS.S87.aQ_lt
#print axioms MLDSA.KS.S87.zS_lt
#print axioms MLDSA.KS.S87.dot4_lt
#print axioms MLDSA.KS.S87.laneQ_lt
#print axioms MLDSA.KS.S87.pairQ
#print axioms MLDSA.KS.S87.sumS
#print axioms MLDSA.KS.S87.diffD
#print axioms MLDSA.KS.S87.outM
#print axioms MLDSA.KS.S87.laneQ_cong
#print axioms MLDSA.KS.S87.slab_eq
#print axioms MLDSA.KS.S87.rowStores_addr
#print axioms MLDSA.KS.S87.quartet_addr
#print axioms MLDSA.KS.S87.quartet_split
#print axioms MLDSA.KS.S87.rowWide_wides
#print axioms MLDSA.KS.S87.below
#print axioms MLDSA.KS.S87.above
#print axioms MLDSA.KS.S87.slab_word
#print axioms MLDSA.KS.S87.kOK_true
#print axioms MLDSA.KS.S87.kq_fits
#print axioms MLDSA.KS.S87.kronA4_lt
#print axioms MLDSA.KS.S87.keyFits
#print axioms MLDSA.KS.S87.slabCode_exec
#print axioms MLDSA.KS.S87.rowVals_congr
#print axioms MLDSA.KS.S87.slab_rows
#print axioms MLDSA.KS.S87.wordN_one
#print axioms MLDSA.KS.S87.wordN_congr'
#print axioms MLDSA.KS.S87.wordN_zero
#print axioms MLDSA.KS.S87.kron4_lt
#print axioms MLDSA.KS.S87.split_200
#print axioms MLDSA.KS.S87.late_word
#print axioms MLDSA.KS.S87.slab_terminal
#print axioms MLDSA.KS.L5W.termMem44_lt
#print axioms MLDSA.KS.L5W.termMem87_lt
#print axioms MLDSA.KS.L5W.toNat_ofNat_lt
#print axioms MLDSA.KS.L5W.slice44_hw
#print axioms MLDSA.KS.L5W.slice87_hyps
