/- SPDX-License-Identifier: MIT -/
-- The theorems of W4 (the wire front end with the four-way helper, from its bytecode to FIPS 204). Each must depend on
-- propext, Classical.choice, Quot.sound at most.
import W4.ALoop
import W4.Base
import W4.Closed
import W4.Collect
import W4.CollectRun
import W4.DBlock
import W4.DFast
import W4.DField
import W4.Deploy
import W4.Entry
import W4.Expand
import W4.ExpandKey
import W4.Final
import W4.Front
import W4.Group
import W4.GroupS
import W4.GroupX4
import W4.Head
import W4.Image
import W4.KeyBound
import W4.LaneFast
import W4.LaneField
import W4.LaneGroup
import W4.LaneRd
import W4.LaneRun
import W4.Lanes
import W4.Mid
import W4.Model
import W4.ModelCd
import W4.N.Abs
import W4.N.Code
import W4.N.Exec
import W4.N.Ntt
import W4.N.Ntt0
import W4.P.dCall
import W4.P.dEntry
import W4.P.dFastOk
import W4.P.dFastRej
import W4.P.dFieldAcc
import W4.P.dFieldEnd
import W4.P.dFieldOut
import W4.P.dFieldRej
import W4.P.dFieldWord
import W4.P.dGroupEnd
import W4.P.dGroupOk
import W4.P.dGroupRej
import W4.P.dLast
import W4.P.dNext
import W4.P.dSlow
import W4.P.pDone
import W4.P.pFastOk
import W4.P.pFastRej
import W4.P.pFieldAcc
import W4.P.pFieldEnd
import W4.P.pFieldOut
import W4.P.pFieldRej
import W4.P.pFieldWord
import W4.P.pGroupEnd
import W4.P.pGroupOk
import W4.P.pGroupRej
import W4.P.pOut
import W4.P.pSlow
import W4.P.wAD
import W4.P.wAE
import W4.P.wAF
import W4.P.wAU
import W4.P.wEndV
import W4.P.wEndX
import W4.P.wExp
import W4.P.wF
import W4.P.wFOut
import W4.P.wG1
import W4.P.wG4
import W4.P.wGIn
import W4.P.wGMax
import W4.P.wGNone
import W4.P.wGOut
import W4.P.wGRec
import W4.P.wGSkip
import W4.P.wHdD
import W4.P.wHdF
import W4.P.wL
import W4.P.wLMore
import W4.P.wLNo
import W4.P.wLSkip
import W4.P.wPro44
import W4.P.wPro65
import W4.P.wPro87
import W4.P.wProM44
import W4.P.wProM65
import W4.P.wProM87
import W4.P.wQ1
import W4.P.wQ1Fill
import W4.P.wQ1Out
import W4.P.wS
import W4.P.wSNext
import W4.P.wSRet
import W4.P.wSStop
import W4.P.wT0
import W4.P.wT0In
import W4.P.wT0Out
import W4.P.wT1In
import W4.P.wT1Out
import W4.P.wTbl
import W4.P.wTr
import W4.P.wTrM
import W4.P.wU1
import W4.P.wU1A
import W4.P.wU1T
import W4.P.wU8
import W4.P.wU8Out
import W4.P.wUIn
import W4.P.wVCall
import W4.P.wVFail
import W4.P.wVLen
import W4.P.wVRet
import W4.P.wVer
import W4.Pro
import W4.Segs1
import W4.Segs2
import W4.Segs3
import W4.Segs4
import W4.Segs5
import W4.Segs6
import W4.Segs7
import W4.Segs8
import W4.Spread
import W4.Steps
import W4.Tbl
import W4.Tpl
import W4.Unpack
import W4.Verify
import W4.Whole
import W4.World

#print axioms W4.pNext_le
#print axioms W4.pAt_le
#print axioms W4.pW_length
#print axioms W4.wordAt_b0
#print axioms W4.aLoop
#print axioms W4.W4Code.at
#print axioms W4.W4Code.byte
#print axioms W4.W4Code.lt256
#print axioms W4.run_segC
#print axioms W4.wire4_44_closed
#print axioms W4.wire4_44_sound_closed
#print axioms W4.wire4_44_rejects
#print axioms W4.wire4_65_closed
#print axioms W4.wire4_65_sound_closed
#print axioms W4.wire4_65_rejects
#print axioms W4.wire4_87_closed
#print axioms W4.wire4_87_sound_closed
#print axioms W4.wire4_87_rejects
#print axioms W4.rk_le
#print axioms W4.recMem_out
#print axioms W4.recMem_lt
#print axioms W4.recMem_rec
#print axioms W4.takeMem_out
#print axioms W4.cinv_take
#print axioms W4.w4_take
#print axioms W4.nA_wmul
#print axioms W4.par_div
#print axioms W4.collectLoop
#print axioms W4.oneBlock
#print axioms W4.blockLoop
#print axioms W4.deriveRun
#print axioms W4.fastPath
#print axioms W4.fieldLoop
#print axioms W4.groupLoop
#print axioms W4.wire4_44_nist_deployed
#print axioms W4.wire4_44_sound_deployed
#print axioms W4.wire4_65_nist_deployed
#print axioms W4.wire4_65_sound_deployed
#print axioms W4.wire4_87_nist_deployed
#print axioms W4.wire4_87_sound_deployed
#print axioms W4.wordsMem_cons
#print axioms W4.t0Loop
#print axioms W4.allOnes
#print axioms W4.weave4
#print axioms W4.wAD_mem_eq
#print axioms W4.adMem_out
#print axioms W4.entryD
#print axioms W4.entryF
#print axioms W4.aRun
#print axioms W4.expandRun
#print axioms W4.expandKey4
#print axioms W4.x4Perm_of_helper
#print axioms W4.perm_of_hperm
#print axioms W4.wire4_nist_CV
#print axioms W4.wire4_sound_CV
#print axioms W4.wire4_44_nist
#print axioms W4.wire4_44_sound
#print axioms W4.wire4_65_nist
#print axioms W4.wire4_65_sound
#print axioms W4.wire4_87_nist
#print axioms W4.wire4_87_sound
#print axioms W4.nist4_of_runs
#print axioms W4.accepted_size
#print axioms W4.wallet_sound
#print axioms W4.sound4_of_runs
#print axioms W4.frameG_trans
#print axioms W4.ginv_group
#print axioms W4.fill_val
#print axioms W4.byte_write
#print axioms W4.singleLoop
#print axioms W4.groupSingle
#print axioms W4.groups
#print axioms W4.preMem_out
#print axioms W4.preMem_lt
#print axioms W4.f0_weave
#print axioms W4.z_weave
#print axioms W4.wordAt_move
#print axioms W4.wordAt_zero
#print axioms W4.preMem_st
#print axioms W4.fillLoop
#print axioms W4.groupX4
#print axioms W4.hdrMem_base
#print axioms W4.hdrMem_tpl
#print axioms W4.hdrRun
#print axioms W4.w4JD_valid
#print axioms W4.polyA4_lt
#print axioms W4.decode4_keyBound
#print axioms W4.rdF_restF
#print axioms W4.over7
#print axioms W4.laneFast
#print axioms W4.laneFieldLoop
#print axioms W4.laneGroupLoop
#print axioms W4.wor_comm
#print axioms W4.wand_comm
#print axioms W4.hi_mask_gen
#print axioms W4.hi_mask_eq
#print axioms W4.hi_mask
#print axioms W4.hi_word
#print axioms W4.three_mod
#print axioms W4.rdG_mod
#print axioms W4.cf_mod
#print axioms W4.rdG_restF
#print axioms W4.restF_congr
#print axioms W4.laneAt_frame
#print axioms W4.wordAt_mstore_ne
#print axioms W4.packN_pend_lt
#print axioms W4.words_len
#print axioms W4.lanePost_end
#print axioms W4.lanePost_out
#print axioms W4.laneRun
#print axioms W4.wshl8
#print axioms W4.wshl6
#print axioms W4.frame4_refl
#print axioms W4.frame4_trans
#print axioms W4.recAt_frame
#print axioms W4.stepA_len
#print axioms W4.laneLoop
#print axioms W4.trMem_ok
#print axioms W4.t1Words_ptr
#print axioms W4.midRun
#print axioms MLDSA.Wire4x.map_range_getD
#print axioms MLDSA.Wire4x.candidates_lt
#print axioms MLDSA.Wire4x.mapM_some
#print axioms MLDSA.Wire4x.mapM_range
#print axioms MLDSA.Wire4x.expandA_facts
#print axioms MLDSA.Wire4x.rows_eq
#print axioms MLDSA.Wire4x.transformN_size
#print axioms MLDSA.Wire4x.transformN_lt
#print axioms MLDSA.Wire4x.toList_range
#print axioms MLDSA.Wire4x.prefix_getD_lt
#print axioms MLDSA.Wire4x.counts_rank
#print axioms MLDSA.Wire4x.counts_get
#print axioms MLDSA.Wire4x.decode_encode
#print axioms W4.rk_rank
#print axioms W4.levelOf_inv
#print axioms W4.header_inv
#print axioms W4.withB_tail
#print axioms W4.withB_cons
#print axioms W4.ser_pM
#print axioms W4.polyA4_inv
#print axioms W4.many_polyA4_inv
#print axioms W4.ser_tM
#print axioms W4.t_inv
#print axioms W4.many_t_inv
#print axioms W4.level_kl
#print axioms W4.decode4_cd
#print axioms W4.N.sim_same_mem
#print axioms W4.N.extract_simT
#print axioms W4.N.binStep_sound
#print axioms W4.N.astep_sound
#print axioms W4.N.arun_sound
#print axioms W4.N.nttBlocks_ok
#print axioms W4.N.nttBlocks_safe
#print axioms W4.N.w4Slice_app'
#print axioms W4.N.opsOK_sound
#print axioms W4.N.code_of_slice
#print axioms W4.N.landJD_soundB
#print axioms W4.N.aterm_soundB
#print axioms W4.N.aexec_soundB
#print axioms W4.N.tab_lookup
#print axioms W4.N.nttTurn
#print axioms W4.N.nttLoop
#print axioms W4.N.nttOK_true
#print axioms W4.dCall
#print axioms W4.dEntry
#print axioms W4.dFastOk
#print axioms W4.dFastRej
#print axioms W4.dFieldAcc
#print axioms W4.dFieldEnd
#print axioms W4.dFieldOut
#print axioms W4.dFieldRej
#print axioms W4.dFieldWord
#print axioms W4.dGroupEnd
#print axioms W4.dGroupOk
#print axioms W4.dGroupRej
#print axioms W4.dLast
#print axioms W4.dNext
#print axioms W4.dSlow
#print axioms W4.pDone
#print axioms W4.pFastOk
#print axioms W4.pFastRej
#print axioms W4.pFieldAcc
#print axioms W4.pFieldEnd
#print axioms W4.pFieldOut
#print axioms W4.pFieldRej
#print axioms W4.pFieldWord
#print axioms W4.pGroupEnd
#print axioms W4.pGroupOk
#print axioms W4.pGroupRej
#print axioms W4.pOut
#print axioms W4.pSlow
#print axioms W4.wAD
#print axioms W4.wAE
#print axioms W4.wAF
#print axioms W4.wAU
#print axioms W4.wEndV
#print axioms W4.wEndX
#print axioms W4.wExp
#print axioms W4.wF
#print axioms W4.wFOut
#print axioms W4.wG1
#print axioms W4.wG4
#print axioms W4.wGIn
#print axioms W4.wGMax
#print axioms W4.wGNone
#print axioms W4.wGOut
#print axioms W4.wGRec
#print axioms W4.wGSkip
#print axioms W4.wHdD
#print axioms W4.wHdF
#print axioms W4.wL
#print axioms W4.wLMore
#print axioms W4.wLNo
#print axioms W4.wLSkip
#print axioms W4.wPro44
#print axioms W4.wPro65
#print axioms W4.wPro87
#print axioms W4.wProM44
#print axioms W4.wProM65
#print axioms W4.wProM87
#print axioms W4.wQ1
#print axioms W4.wQ1Fill
#print axioms W4.wQ1Out
#print axioms W4.wS
#print axioms W4.wSNext
#print axioms W4.wSRet
#print axioms W4.wSStop
#print axioms W4.wT0
#print axioms W4.wT0In
#print axioms W4.wT0Out
#print axioms W4.wT1In
#print axioms W4.wT1Out
#print axioms W4.wTbl
#print axioms W4.wTr
#print axioms W4.wTrM
#print axioms W4.wU1
#print axioms W4.wU1A
#print axioms W4.wU1T
#print axioms W4.wU8
#print axioms W4.wU8Out
#print axioms W4.wUIn
#print axioms W4.wVCall
#print axioms W4.wVFail
#print axioms W4.wVLen
#print axioms W4.wVRet
#print axioms W4.wVer
#print axioms W4.v_lt
#print axioms W4.h_lt
#print axioms W4.proMem_w
#print axioms W4.proMem_lt
#print axioms W4.sel_bits
#print axioms W4.proRun
#print axioms W4.k0
#print axioms W4.r0
#print axioms W4.k19
#print axioms W4.r19
#print axioms W4.k35
#print axioms W4.r35
#print axioms W4.k46
#print axioms W4.r46
#print axioms W4.k57
#print axioms W4.r57
#print axioms W4.k68
#print axioms W4.r68
#print axioms W4.k79
#print axioms W4.r79
#print axioms W4.k218
#print axioms W4.r218
#print axioms W4.k223
#print axioms W4.r223
#print axioms W4.k265
#print axioms W4.r265
#print axioms W4.k283
#print axioms W4.r283
#print axioms W4.k305
#print axioms W4.r305
#print axioms W4.k313
#print axioms W4.r313
#print axioms W4.k1043
#print axioms W4.r1043
#print axioms W4.k1048
#print axioms W4.r1048
#print axioms W4.k1090
#print axioms W4.r1090
#print axioms W4.k1108
#print axioms W4.r1108
#print axioms W4.k1122
#print axioms W4.r1122
#print axioms W4.k1140
#print axioms W4.r1140
#print axioms W4.k1166
#print axioms W4.r1166
#print axioms W4.k1176
#print axioms W4.r1176
#print axioms W4.k1465
#print axioms W4.r1465
#print axioms W4.k1470
#print axioms W4.r1470
#print axioms W4.k1478
#print axioms W4.r1478
#print axioms W4.k1483
#print axioms W4.r1483
#print axioms W4.k1486
#print axioms W4.r1486
#print axioms W4.k1491
#print axioms W4.r1491
#print axioms W4.k1499
#print axioms W4.r1499
#print axioms W4.k1513
#print axioms W4.r1513
#print axioms W4.k1517
#print axioms W4.r1517
#print axioms W4.k1520
#print axioms W4.r1520
#print axioms W4.k1532
#print axioms W4.r1532
#print axioms W4.k1550
#print axioms W4.r1550
#print axioms W4.k1566
#print axioms W4.r1566
#print axioms W4.k1593
#print axioms W4.r1593
#print axioms W4.k1598
#print axioms W4.r1598
#print axioms W4.k1661
#print axioms W4.r1661
#print axioms W4.k1666
#print axioms W4.r1666
#print axioms W4.k1703
#print axioms W4.r1703
#print axioms W4.k1710
#print axioms W4.r1710
#print axioms W4.k1712
#print axioms W4.r1712
#print axioms W4.k1719
#print axioms W4.r1719
#print axioms W4.k1725
#print axioms W4.r1725
#print axioms W4.k1855
#print axioms W4.r1855
#print axioms W4.k1979
#print axioms W4.r1979
#print axioms W4.k2223
#print axioms W4.r2223
#print axioms W4.k2467
#print axioms W4.r2467
#print axioms W4.k2711
#print axioms W4.r2711
#print axioms W4.k2844
#print axioms W4.r2844
#print axioms W4.k2872
#print axioms W4.r2872
#print axioms W4.k2881
#print axioms W4.r2881
#print axioms W4.k2885
#print axioms W4.r2885
#print axioms W4.k2892
#print axioms W4.r2892
#print axioms W4.k2916
#print axioms W4.r2916
#print axioms W4.k2923
#print axioms W4.r2923
#print axioms W4.k2966
#print axioms W4.r2966
#print axioms W4.k2972
#print axioms W4.r2972
#print axioms W4.k2983
#print axioms W4.r2983
#print axioms W4.k3089
#print axioms W4.r3089
#print axioms W4.k3092
#print axioms W4.r3092
#print axioms W4.k3100
#print axioms W4.r3100
#print axioms W4.k3106
#print axioms W4.r3106
#print axioms W4.k3112
#print axioms W4.r3112
#print axioms W4.k3131
#print axioms W4.r3131
#print axioms W4.k3140
#print axioms W4.r3140
#print axioms W4.k3162
#print axioms W4.r3162
#print axioms W4.k3168
#print axioms W4.r3168
#print axioms W4.k3191
#print axioms W4.r3191
#print axioms W4.k3206
#print axioms W4.r3206
#print axioms W4.k3342
#print axioms W4.r3342
#print axioms W4.k3350
#print axioms W4.r3350
#print axioms W4.k3363
#print axioms W4.r3363
#print axioms W4.k3521
#print axioms W4.r3521
#print axioms W4.k3681
#print axioms W4.r3681
#print axioms W4.k3845
#print axioms W4.r3845
#print axioms W4.k4012
#print axioms W4.r4012
#print axioms W4.k4179
#print axioms W4.r4179
#print axioms W4.k4346
#print axioms W4.r4346
#print axioms W4.k4513
#print axioms W4.r4513
#print axioms W4.k4730
#print axioms W4.r4730
#print axioms W4.k4755
#print axioms W4.r4755
#print axioms W4.k4772
#print axioms W4.r4772
#print axioms W4.k4809
#print axioms W4.r4809
#print axioms W4.k4812
#print axioms W4.r4812
#print axioms W4.k4819
#print axioms W4.r4819
#print axioms W4.k4828
#print axioms W4.r4828
#print axioms W4.k4968
#print axioms W4.r4968
#print axioms W4.k4971
#print axioms W4.r4971
#print axioms W4.k4979
#print axioms W4.r4979
#print axioms W4.k4985
#print axioms W4.r4985
#print axioms W4.k4991
#print axioms W4.r4991
#print axioms W4.k5010
#print axioms W4.r5010
#print axioms W4.k5019
#print axioms W4.r5019
#print axioms W4.k5039
#print axioms W4.r5039
#print axioms W4.k5045
#print axioms W4.r5045
#print axioms W4.k5067
#print axioms W4.r5067
#print axioms W4.k5082
#print axioms W4.r5082
#print axioms W4.k5218
#print axioms W4.r5218
#print axioms W4.k5226
#print axioms W4.r5226
#print axioms W4.k5239
#print axioms W4.r5239
#print axioms W4.k5430
#print axioms W4.r5430
#print axioms W4.k5627
#print axioms W4.r5627
#print axioms W4.k5825
#print axioms W4.r5825
#print axioms W4.k6026
#print axioms W4.r6026
#print axioms W4.k6227
#print axioms W4.r6227
#print axioms W4.k6429
#print axioms W4.r6429
#print axioms W4.k6631
#print axioms W4.r6631
#print axioms W4.k6850
#print axioms W4.r6850
#print axioms W4.k6856
#print axioms W4.r6856
#print axioms W4.k6870
#print axioms W4.r6870
#print axioms W4.k6877
#print axioms W4.r6877
#print axioms W4.k6896
#print axioms W4.r6896
#print axioms W4.k6950
#print axioms W4.r6950
#print axioms W4.k7007
#print axioms W4.r7007
#print axioms W4.k7067
#print axioms W4.r7067
#print axioms W4.k7081
#print axioms W4.r7081
#print axioms W4.k7136
#print axioms W4.r7136
#print axioms W4.k7193
#print axioms W4.r7193
#print axioms W4.k7253
#print axioms W4.r7253
#print axioms W4.k7286
#print axioms W4.r7286
#print axioms W4.k7294
#print axioms W4.r7294
#print axioms W4.k7314
#print axioms W4.r7314
#print axioms W4.k7354
#print axioms W4.r7354
#print axioms W4.k7377
#print axioms W4.r7377
#print axioms W4.k7386
#print axioms W4.r7386
#print axioms W4.k7401
#print axioms W4.r7401
#print axioms W4.k7506
#print axioms W4.r7506
#print axioms W4.k7614
#print axioms W4.r7614
#print axioms W4.k7721
#print axioms W4.r7721
#print axioms W4.k7772
#print axioms W4.r7772
#print axioms W4.k7778
#print axioms W4.r7778
#print axioms W4.k7785
#print axioms W4.r7785
#print axioms W4.k7877
#print axioms W4.r7877
#print axioms W4.k7888
#print axioms W4.r7888
#print axioms W4.k7897
#print axioms W4.r7897
#print axioms W4.k7923
#print axioms W4.r7923
#print axioms W4.k7986
#print axioms W4.r7986
#print axioms W4.k8026
#print axioms W4.r8026
#print axioms W4.k8028
#print axioms W4.r8028
#print axioms W4.k8038
#print axioms W4.r8038
#print axioms W4.k8169
#print axioms W4.r8169
#print axioms W4.k8413
#print axioms W4.r8413
#print axioms W4.k8657
#print axioms W4.r8657
#print axioms W4.k8901
#print axioms W4.r8901
#print axioms W4.k9147
#print axioms W4.r9147
#print axioms W4.k9393
#print axioms W4.r9393
#print axioms W4.k9640
#print axioms W4.r9640
#print axioms W4.k9888
#print axioms W4.r9888
#print axioms W4.k10136
#print axioms W4.r10136
#print axioms W4.k10384
#print axioms W4.r10384
#print axioms W4.k10632
#print axioms W4.r10632
#print axioms W4.k10878
#print axioms W4.r10878
#print axioms W4.k11126
#print axioms W4.r11126
#print axioms W4.k11374
#print axioms W4.r11374
#print axioms W4.k11622
#print axioms W4.r11622
#print axioms W4.k11870
#print axioms W4.r11870
#print axioms W4.k12003
#print axioms W4.r12003
#print axioms W4.k12233
#print axioms W4.r12233
#print axioms W4.k12473
#print axioms W4.r12473
#print axioms W4.k12713
#print axioms W4.r12713
#print axioms W4.k12953
#print axioms W4.r12953
#print axioms W4.k12969
#print axioms W4.r12969
#print axioms W4.k12982
#print axioms W4.r12982
#print axioms W4.k12993
#print axioms W4.r12993
#print axioms W4.k13012
#print axioms W4.r13012
#print axioms W4.k13053
#print axioms W4.r13053
#print axioms W4.k13068
#print axioms W4.r13068
#print axioms W4.k13148
#print axioms W4.r13148
#print axioms W4.k13162
#print axioms W4.r13162
#print axioms W4.k13164
#print axioms W4.r13164
#print axioms W4.k13173
#print axioms W4.r13173
#print axioms W4.k13179
#print axioms W4.r13179
#print axioms W4.k13223
#print axioms W4.r13223
#print axioms W4.k13229
#print axioms W4.r13229
#print axioms W4.k13276
#print axioms W4.r13276
#print axioms W4.k13278
#print axioms W4.r13278
#print axioms W4.k13282
#print axioms W4.r13282
#print axioms W4.k13289
#print axioms W4.r13289
#print axioms W4.k13292
#print axioms W4.r13292
#print axioms W4.k13301
#print axioms W4.r13301
#print axioms W4.k13307
#print axioms W4.r13307
#print axioms W4.k13321
#print axioms W4.r13321
#print axioms W4.k13326
#print axioms W4.r13326
#print axioms W4.k13358
#print axioms W4.r13358
#print axioms W4.k13369
#print axioms W4.r13369
#print axioms W4.k13394
#print axioms W4.r13394
#print axioms W4.k13412
#print axioms W4.r13412
#print axioms W4.k13420
#print axioms W4.r13420
#print axioms W4.k13429
#print axioms W4.r13429
#print axioms W4.k13440
#print axioms W4.r13440
#print axioms W4.k13449
#print axioms W4.r13449
#print axioms W4.k13456
#print axioms W4.r13456
#print axioms W4.k13524
#print axioms W4.r13524
#print axioms W4.k13536
#print axioms W4.r13536
#print axioms W4.k13542
#print axioms W4.r13542
#print axioms W4.k13548
#print axioms W4.r13548
#print axioms W4.k13617
#print axioms W4.r13617
#print axioms W4.k13643
#print axioms W4.r13643
#print axioms W4.k13655
#print axioms W4.r13655
#print axioms W4.k13741
#print axioms W4.r13741
#print axioms W4.k13983
#print axioms W4.r13983
#print axioms W4.k14000
#print axioms W4.r14000
#print axioms W4.k14015
#print axioms W4.r14015
#print axioms W4.k14025
#print axioms W4.r14025
#print axioms W4.k14053
#print axioms W4.r14053
#print axioms W4.k14060
#print axioms W4.r14060
#print axioms W4.k14067
#print axioms W4.r14067
#print axioms W4.k14094
#print axioms W4.r14094
#print axioms W4.k14101
#print axioms W4.r14101
#print axioms W4.k14120
#print axioms W4.r14120
#print axioms W4.k14127
#print axioms W4.r14127
#print axioms W4.k18497
#print axioms W4.r18497
#print axioms W4.k18775
#print axioms W4.r18775
#print axioms W4.k18894
#print axioms W4.r18894
#print axioms W4.k18931
#print axioms W4.r18931
#print axioms W4.k19253
#print axioms W4.r19253
#print axioms W4.k19653
#print axioms W4.r19653
#print axioms W4.k20070
#print axioms W4.r20070
#print axioms W4.k20488
#print axioms W4.r20488
#print axioms W4.k20906
#print axioms W4.r20906
#print axioms W4.k21324
#print axioms W4.r21324
#print axioms W4.k21742
#print axioms W4.r21742
#print axioms W4.k21900
#print axioms W4.r21900
#print axioms W4.k21945
#print axioms W4.r21945
#print axioms W4.wshl_or
#print axioms W4.spr_or
#print axioms W4.spread_or
#print axioms W4.spread_two
#print axioms W4.spread_bits
#print axioms W4.weave_testBit
#print axioms W4.weave_add
#print axioms W4.times15
#print axioms W4.spread_lt
#print axioms W4.weave_const
#print axioms W4.itP_front
#print axioms W4.blocksF_snoc
#print axioms W4.take_take_app
#print axioms W4.accOf_succ
#print axioms W4.accOf_full
#print axioms W4.accOf_zero
#print axioms W4.step_acc
#print axioms W4.itP_lt
#print axioms W4.st4_read
#print axioms W4.x4Ans_length
#print axioms W4.x4Ans_st
#print axioms W4.x4Ans_lane
#print axioms W4.frame5_trans
#print axioms W4.linv_frame
#print axioms W4.stepLoop
#print axioms W4.wTbl_mem_eq
#print axioms W4.tblList_rd
#print axioms W4.tblList_ok
#print axioms W4.tblList_64
#print axioms W4.tplAt_st
#print axioms W4.tplAt_lt
#print axioms W4.tplAt_out
#print axioms W4.level_cases
#print axioms W4.maskW_big
#print axioms W4.parOK
#print axioms W4.wU1_mem_eq
#print axioms W4.wU8_mem_eq
#print axioms W4.wAE_mem_eq
#print axioms W4.u1Loop
#print axioms W4.u8Loop
#print axioms W4.unpackRun
#print axioms W4.vrun4
#print axioms W4.vend4
#print axioms W4.runs4
#print axioms W4.wholeRun
#print axioms W4.codeK_free
#print axioms W4.w4Code_KW
#print axioms W4.callK_eq
#print axioms W4.x4Helper_w
#print axioms W4.world4_hyps
#print axioms W4.runs4_world
#print axioms W4.x4Helper_world
