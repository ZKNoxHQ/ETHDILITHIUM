/- SPDX-License-Identifier: MIT -/
-- Theorems of L17a: the generic ML-DSA-44 verifier ZKNOX_dilithium (tests/generic): runtime image, code and
-- reject paths, VerifierCallV .l44 and the wire front ends 44 from the verifier model, witnesses, the matrix kernel
-- (template, decode, 64 groups, lanes, Noble two-layer state, inverse part, digits) and its exact key bound.
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L17a.Image44
import L17a.Code44
import L17a.Paths44
import L17a.Base44
import L17a.Reject44
import L17a.Call44
import L17a.Witness44
import L17a.MatrixData44
import L17a.MatrixTpl44
import L17a.Matrix44
import L17a.GroupGen
import L17a.Lanes44
import L17a.Group44
import L17a.Inv44
import L17a.KeyBound44
#print axioms L17a.v44JD_valid
#print axioms L17a.k0
#print axioms L17a.r0
#print axioms L17a.k18
#print axioms L17a.r18
#print axioms L17a.k609
#print axioms L17a.r609
#print axioms L17a.k614
#print axioms L17a.r614
#print axioms L17a.k656
#print axioms L17a.r656
#print axioms L17a.k674
#print axioms L17a.r674
#print axioms L17a.k688
#print axioms L17a.r688
#print axioms L17a.k706
#print axioms L17a.r706
#print axioms L17a.k723
#print axioms L17a.r723
#print axioms L17a.k730
#print axioms L17a.r730
#print axioms L17a.k803
#print axioms L17a.r803
#print axioms L17a.k820
#print axioms L17a.r820
#print axioms L17a.k832
#print axioms L17a.r832
#print axioms L17a.k850
#print axioms L17a.r850
#print axioms L17a.k866
#print axioms L17a.r866
#print axioms L17a.k933
#print axioms L17a.r933
#print axioms L17a.k939
#print axioms L17a.r939
#print axioms L17a.k947
#print axioms L17a.r947
#print axioms L17a.k1174
#print axioms L17a.r1174
#print axioms L17a.k1360
#print axioms L17a.r1360
#print axioms L17a.k1438
#print axioms L17a.r1438
#print axioms L17a.k1516
#print axioms L17a.r1516
#print axioms L17a.k1534
#print axioms L17a.r1534
#print axioms L17a.gAbi
#print axioms L17a.gSig
#print axioms L17a.gGo
#print axioms L17a.gLen
#print axioms L17a.gVal
#print axioms L17a.gHdr
#print axioms L17a.VCode44.at
#print axioms L17a.VCode44.byte
#print axioms L17a.VCode44.lt256
#print axioms L17a.run_segV44
#print axioms L17a.abi44
#print axioms L17a.sig44
#print axioms L17a.wsub_ne44
#print axioms L17a.wsub_eq44
#print axioms L17a.len44
#print axioms L17a.hdr44
#print axioms L17a.call_of_end44
#print axioms L17a.call_of_rev44
#print axioms L17a.verifier_reject44
#print axioms L17a.verifierCallV44_of
#print axioms L17a.keySlots_key44_lt
#print axioms L17a.keySlots_key44_length
#print axioms L17a.keyBound_vkey44
#print axioms L17a.wallet_isSome44
#print axioms L17a.verify44_modelV
#print axioms L17a.vkey44_encode
#print axioms L17a.wire_frontend44_nistV
#print axioms L17a.wire_frontend44_soundV
#print axioms L17a.wire_frontend44_nistG
#print axioms L17a.wire_frontend44_soundG
#print axioms L17a.imm0_44
#print axioms L17a.vcodeW44
#print axioms L17a.frame44_nonvacuous
#print axioms L17a.verifierModel44_nonvacuous
#print axioms L17a.verifierAccept44V_nonvacuous
#print axioms L17a.verifier_reject44_fires
#print axioms L17a.matrix44_template
#print axioms L17a.plain_of'
#print axioms L17a.matrixProg_plain
#print axioms L17a.matrix44_decode
#print axioms L17a.grp_run
#print axioms L17a.groups_run_list
#print axioms L17a.mhdr_run
#print axioms L17a.matrix44_groups
#print axioms L17a.twTab_eq
#print axioms L17a.mhdr_eq
#print axioms L17a.out24G
#print axioms L17a.out16G
#print axioms L17a.out8G
#print axioms L17a.ring3
#print axioms L17a.out0G
#print axioms L17a.prod44_le
#print axioms L17a.prod44_lt
#print axioms L17a.matrixIn44_nonvacuous
#print axioms L17a.chain_cg44
#print axioms L17a.poly_eq44
#print axioms L17a.acc_lanes44
#print axioms L17a.rawX44_le
#print axioms L17a.quartet_le44
#print axioms L17a.gW_st4_44
#print axioms L17a.groups44_mem
#print axioms L17a.groups44_noble
#print axioms L17a.dotEvm44
#print axioms L17a.rawX44_dot
#print axioms L17a.transformE_rawX44
#print axioms L17a.mtail44_ks
#print axioms L17a.mtail44_run
#print axioms L17a.matrix44_mphase
#print axioms L17a.matrix44_digit
#print axioms L17a.t1_lane_exact
#print axioms L17a.inv2_congr44
#print axioms L17a.rawX44_mod
#print axioms L17a.rawX44_dotX
#print axioms L17a.groups44_dot
#print axioms L17a.matrixIn44_of
#print axioms L17a.w24_exact
#print axioms L17a.matrixW44_cdT
#print axioms L17a.cdT_bounds
#print axioms L17a.w24_wrong_cdT
#print axioms L17a.key44_bound_exact
#print axioms L17a.keyBound44_sufficient
