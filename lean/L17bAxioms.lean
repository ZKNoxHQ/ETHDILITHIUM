/- SPDX-License-Identifier: MIT -/
-- The theorems of L17b (generic ML-DSA-87 verifier ZKNOX_dilithium87): the generated runtime segments and reject
-- pieces (Code87, Paths87), the matrix kernel as a program and its 64 dot groups (MatrixTpl87, Matrix87), the lanes
-- and the exact key-field bound 2^23 + 1 (Lanes87, Group87, Tight87), the reject paths (Reject87), VerifierModel87 /
-- VerifierCallV / the ML-DSA-87 wire frontends (Call87), and the witnesses (Witness87).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L17b.Image87
import L17b.Code87
import L17b.Paths87
import L17b.MatrixTpl87
import L17b.Matrix87
import L17b.Lanes87
import L17b.Group87
import L17b.Tight87
import L17b.Reject87
import L17b.Call87
import L17b.Witness87
#print axioms L17b.v87JD_valid
#print axioms L17b.k0
#print axioms L17b.r0
#print axioms L17b.k18
#print axioms L17b.r18
#print axioms L17b.k612
#print axioms L17b.r612
#print axioms L17b.k617
#print axioms L17b.r617
#print axioms L17b.k659
#print axioms L17b.r659
#print axioms L17b.k677
#print axioms L17b.r677
#print axioms L17b.k691
#print axioms L17b.r691
#print axioms L17b.k709
#print axioms L17b.r709
#print axioms L17b.k726
#print axioms L17b.r726
#print axioms L17b.k733
#print axioms L17b.r733
#print axioms L17b.k806
#print axioms L17b.r806
#print axioms L17b.k823
#print axioms L17b.r823
#print axioms L17b.k835
#print axioms L17b.r835
#print axioms L17b.k853
#print axioms L17b.r853
#print axioms L17b.k869
#print axioms L17b.r869
#print axioms L17b.k936
#print axioms L17b.r936
#print axioms L17b.k942
#print axioms L17b.r942
#print axioms L17b.k951
#print axioms L17b.r951
#print axioms L17b.k1620
#print axioms L17b.r1620
#print axioms L17b.k2161
#print axioms L17b.r2161
#print axioms L17b.k2242
#print axioms L17b.r2242
#print axioms L17b.k2318
#print axioms L17b.r2318
#print axioms L17b.k2395
#print axioms L17b.r2395
#print axioms L17b.k2473
#print axioms L17b.r2473
#print axioms L17b.k2551
#print axioms L17b.r2551
#print axioms L17b.k2626
#print axioms L17b.r2626
#print axioms L17b.k2690
#print axioms L17b.r2690
#print axioms L17b.gAbi
#print axioms L17b.gSig
#print axioms L17b.gGo
#print axioms L17b.gLen
#print axioms L17b.gVal
#print axioms L17b.gHdr
#print axioms L17b.matrix87_template
#print axioms L17b.plain87_of
#print axioms L17b.matrixProg87_plain
#print axioms L17b.matrix87_exec_eq
#print axioms L17b.grp87_run
#print axioms L17b.groups87_run_list
#print axioms L17b.mhdr87_run
#print axioms L17b.matrix87_groups
#print axioms L17b.cdword_zero
#print axioms L17b.matrixIn87_nonvacuous
#print axioms L17b.acc87_chain
#print axioms L17b.chain87_cg
#print axioms L17b.poly87_eq
#print axioms L17b.prod87_le
#print axioms L17b.prod87_lt
#print axioms L17b.acc87_lanes
#print axioms L17b.twTab87_eq
#print axioms L17b.tw87_facts
#print axioms L17b.rawX87_le
#print axioms L17b.quartet87_le
#print axioms L17b.out24_87
#print axioms L17b.out16_87
#print axioms L17b.out8_87
#print axioms L17b.out0_87
#print axioms L17b.gW87_st4
#print axioms L17b.groups87_mem
#print axioms L17b.inv2_congr
#print axioms L17b.rawX87_mod
#print axioms L17b.groups87_dot
#print axioms L17b.matrixIn87_of
#print axioms L17b.matrixW87_cdT
#print axioms L17b.cdT_bounds
#print axioms L17b.grp87_wrong_cdT
#print axioms L17b.key87_bound_exact
#print axioms L17b.abi87
#print axioms L17b.sig87
#print axioms L17b.wsub87_ne
#print axioms L17b.wsub87_eq
#print axioms L17b.len87
#print axioms L17b.hdr87
#print axioms L17b.call87_of_end
#print axioms L17b.call87_of_rev
#print axioms L17b.verifier_reject87
#print axioms L17b.verifierCallV87_of
#print axioms L17b.keySlots_key87_lt
#print axioms L17b.keySlots_key87_length
#print axioms L17b.keyBound_vkey87
#print axioms L17b.wallet87_isSome
#print axioms L17b.verify87_modelV
#print axioms L17b.vkey87_encode
#print axioms L17b.wire_frontend87_nistV
#print axioms L17b.wire_frontend87_soundV
#print axioms L17b.wire_frontend87_nistM
#print axioms L17b.wire_frontend87_soundM
#print axioms L17b.imm87_0
#print axioms L17b.vcodeW87
#print axioms L17b.frame87_nonvacuous
#print axioms L17b.verifierModel87_nonvacuous
#print axioms L17b.verifierAccept87V_nonvacuous
#print axioms L17b.verifier_reject87_fires
