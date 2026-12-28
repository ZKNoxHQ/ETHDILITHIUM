/- SPDX-License-Identifier: MIT -/
-- 97 theorems of L12b (generic ML-DSA-65 verifier, continued): the key-coefficient bound and the
-- restricted verifier hypotheses (Canon), the lanes of the matrix kernel's accumulators (Lanes65), the 64 dot
-- groups against Noble's first two inverse layers (Group65, GroupMem65) and nist-lean's transformE (Noble2). Each must depend on propext,
-- Classical.choice, Quot.sound at most.
import L12b.Canon
import L12b.Lanes65
import L12b.Group65
import L12b.GroupMem65
import L12b.Noble2

#print axioms L12b.getD_lt
#print axioms L12b.keyBound_of
#print axioms L12b.fields23_lt
#print axioms L12b.wPolys_lt
#print axioms L12b.getD_mem_or
#print axioms L12b.keySlots_key65_lt
#print axioms L12b.keySlots_key65_length
#print axioms L12b.keyBound_vkey65
#print axioms L12b.verifierCallW_of_B
#print axioms L12b.verifierCallW_nonvacuous
#print axioms L12b.verify65_modelW
#print axioms L12b.wire_frontend65_nistW
#print axioms L12b.wire_frontend65_soundW
#print axioms L12b.verifierAccept65W_of
#print axioms L12b.verifierAccept65W_nonvacuous
#print axioms L12b.verifierCallW_of
#print axioms L12b.wire_frontend65_nistGW
#print axioms L12b.wire_frontend65_soundGW
#print axioms L12b.doffe_eq
#print axioms L12b.matrixIn65_nonvacuous
#print axioms L12b.int_wadd
#print axioms L12b.int_wmul
#print axioms L12b.int_sub_gen
#print axioms L12b.int_wsub
#print axioms L12b.cg_add
#print axioms L12b.cg_sub
#print axioms L12b.cg_mul
#print axioms L12b.prod_lanes
#print axioms L12b.prod_cg
#print axioms L12b.chain_cg
#print axioms L12b.mask_dln02
#print axioms L12b.poly_eq
#print axioms L12b.prod_le
#print axioms L12b.prod_lt
#print axioms L12b.acc_lanes
#print axioms L12b.dbias_eq
#print axioms L12b.twOK
#print axioms L12b.k0OK
#print axioms L12b.twCond_of
#print axioms L12b.two_lanes_mul
#print axioms L12b.wmul_lanes
#print axioms L12b.wshr_lanes
#print axioms L12b.wadd_lanes
#print axioms L12b.wsub_lanes
#print axioms L12b.cq_add
#print axioms L12b.cq_sub
#print axioms L12b.cq_mul
#print axioms L12b.cq_nat
#print axioms L12b.cq_p128
#print axioms L12b.cq_bias
#print axioms L12b.wmod_q
#print axioms L12b.lohi
#print axioms L12b.modForm
#print axioms L12b.topForm
#print axioms L12b.rawX_le
#print axioms L12b.mul_lt_of
#print axioms L12b.toNat_cast
#print axioms L12b.quartet_le
#print axioms L12b.g4
#print axioms L12b.g4c
#print axioms L12b.m4c
#print axioms L12b.out24
#print axioms L12b.zeta_le
#print axioms L12b.cast_w
#print axioms L12b.neg_cong
#print axioms L12b.tw_facts
#print axioms L12b.out16
#print axioms L12b.out8
#print axioms L12b.ring3
#print axioms L12b.out0
#print axioms L12b.div_big
#print axioms L12b.store_step
#print axioms L12b.st4_step
#print axioms L12b.fold_st4
#print axioms L12b.lanesFrom_256
#print axioms L12b.inv2_lt
#print axioms L12b.gW_st4
#print axioms L12b.foldl_eq_of
#print axioms L12b.groups65_mem
#print axioms L12b.evm_eq
#print axioms L12b.sched_split
#print axioms L12b.startL_size
#print axioms L12b.startL_getD
#print axioms L12b.updL_size
#print axioms L12b.updL_getD
#print axioms L12b.st0_fold
#print axioms L12b.st1_fold
#print axioms L12b.inv2_eq
#print axioms L12b.stage2_getD
#print axioms L12b.transformE_split
#print axioms L12b.inv2_read
#print axioms L12b.groups65_noble
#print axioms L12b.dotEvm65
#print axioms L12b.rawX_dot
#print axioms L12b.startL_congr
#print axioms L12b.transformE_congr
#print axioms L12b.transformE_rawX
