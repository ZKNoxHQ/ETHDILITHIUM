/- SPDX-License-Identifier: MIT -/
-- 114 theorems of L12 (generic ML-DSA-65 verifier ZKNOX_dilithium65): bytecode image and jump table
-- (Image65), segment runs (Code65, Paths65), reject paths of verify(bytes,bytes32,bytes) and VerifierCallB from
-- the bytecode on rejected inputs (Reject65, Call65), non-vacuity witnesses (Witness65), the matrix kernel =
-- Verity image template and its group runs (Matrix65). Each must depend on propext, Classical.choice, Quot.sound at most.
import L12.Image65
import L12.Base65
import L12.Code65
import L12.Paths65
import L12.Reject65
import L12.Call65
import L12.Witness65
import L12.MatrixData65
import L12.Matrix65

#print axioms L12.v65JD_valid
#print axioms L12.VCode65.at
#print axioms L12.VCode65.byte
#print axioms L12.VCode65.lt256
#print axioms L12.run_segV
#print axioms L12.k0
#print axioms L12.r0
#print axioms L12.k18
#print axioms L12.r18
#print axioms L12.k609
#print axioms L12.r609
#print axioms L12.k614
#print axioms L12.r614
#print axioms L12.k656
#print axioms L12.r656
#print axioms L12.k674
#print axioms L12.r674
#print axioms L12.k688
#print axioms L12.r688
#print axioms L12.k706
#print axioms L12.r706
#print axioms L12.k723
#print axioms L12.r723
#print axioms L12.k730
#print axioms L12.r730
#print axioms L12.k803
#print axioms L12.r803
#print axioms L12.k820
#print axioms L12.r820
#print axioms L12.k832
#print axioms L12.r832
#print axioms L12.k850
#print axioms L12.r850
#print axioms L12.k866
#print axioms L12.r866
#print axioms L12.k933
#print axioms L12.r933
#print axioms L12.k939
#print axioms L12.r939
#print axioms L12.k947
#print axioms L12.r947
#print axioms L12.k1334
#print axioms L12.r1334
#print axioms L12.k1648
#print axioms L12.r1648
#print axioms L12.k1726
#print axioms L12.r1726
#print axioms L12.k1801
#print axioms L12.r1801
#print axioms L12.k1879
#print axioms L12.r1879
#print axioms L12.k1950
#print axioms L12.r1950
#print axioms L12.gAbi
#print axioms L12.gSig
#print axioms L12.gGo
#print axioms L12.gLen
#print axioms L12.gVal
#print axioms L12.gHdr
#print axioms L12.getD_app_r
#print axioms L12.getD_app_l
#print axioms L12.cdOfL_toNat
#print axioms L12.cdword_mid
#print axioms L12.bytes_lt
#print axioms L12.cd_mid
#print axioms L12.vi_eq
#print axioms L12.vi_length
#print axioms L12.vi_sel
#print axioms L12.vi_c4
#print axioms L12.vi_c68
#print axioms L12.vi_c100
#print axioms L12.vi_cS
#print axioms L12.vi_blob
#print axioms L12.wslt_lt
#print axioms L12.abi65
#print axioms L12.wor_eq_zero
#print axioms L12.wxor_eq_zero
#print axioms L12.ret_word
#print axioms L12.sig65
#print axioms L12.wsub_ne
#print axioms L12.wsub_eq
#print axioms L12.len65
#print axioms L12.vi_word
#print axioms L12.hdr65
#print axioms L12.vi_short
#print axioms L12.call_of_end
#print axioms L12.call_of_rev
#print axioms L12.verifier_reject
#print axioms L12.verifierCallB_of
#print axioms L12.wire_frontend65_nistG
#print axioms L12.wire_frontend65_soundG
#print axioms L12.imm0
#print axioms L12.vcodeW
#print axioms L12.frame65_nonvacuous
#print axioms L12.verifierModel65_nonvacuous
#print axioms L12.verifierAccept65_nonvacuous
#print axioms L12.verifier_reject_fires
#print axioms L12.matrix65_template
#print axioms L12.matrixProg_plain
#print axioms L12.matrix65_exec
#print axioms L12.matrix65_exec_eq
#print axioms L12.grp_run
#print axioms L12.bv_mod
#print axioms L12.bv_add
#print axioms L12.bv_mul
#print axioms L12.bv_and
#print axioms L12.bv_sub
#print axioms L12.acc_dot
#print axioms L12.bv_inj
#print axioms L12.acc_lt
#print axioms L12.acc_low192
#print axioms L12.groups_run_list
#print axioms L12.mhdr_run
#print axioms L12.matrix65_groups
