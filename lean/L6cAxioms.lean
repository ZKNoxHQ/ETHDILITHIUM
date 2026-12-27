/- SPDX-License-Identifier: MIT -/
-- Theorems of L6c: the derived polynomials of A on the wire bytecode (derive: SHAKE128 through the helper,
-- rejection sampling, unpack23 of the remaining words) and the generated pieces of derive (L6c/DP).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L6c.Acc
import L6c.Bits
import L6c.Block
import L6c.DCode
import L6c.DPaths
import L6c.DTurn
import L6c.DerS44
import L6c.DerS65
import L6c.DerS87
import L6c.Expand44D
import L6c.Expand65D
import L6c.Expand87D
import L6c.Fast
import L6c.Field
import L6c.Final44
import L6c.Final65
import L6c.Final87
import L6c.Group
import L6c.Inv
import L6c.Link
import L6c.Mixed
import L6c.Model
import L6c.Rev
import L6c.Run44
import L6c.Run44Base
import L6c.Run65
import L6c.Run87
import L6c.Ser
import L6c.Tpl
import L6c.TplMem
import L6c.Unpack
import L6c.Words
import L6c.DP.dCall
import L6c.DP.dEntry
import L6c.DP.dFastOk
import L6c.DP.dFastRej
import L6c.DP.dFieldAcc
import L6c.DP.dFieldEnd
import L6c.DP.dFieldExit
import L6c.DP.dFieldRej
import L6c.DP.dFieldWord
import L6c.DP.dGroupOk
import L6c.DP.dGroupOkEnd
import L6c.DP.dGroupRej
import L6c.DP.dLastBlock
import L6c.DP.dNextBlock
import L6c.DP.dPostFast
import L6c.DP.dPostSlow
import L6c.DP.wADerive
import L6c.DP.wAUnpack
import L6c.DP.wDerS44
import L6c.DP.wDerS65
import L6c.DP.wDerS87
import L6c.DP.wU1
import L6c.DP.wU1Exit
import L6c.DP.wU8Exit

#print axioms L6c.packN_append
#print axioms L6c.packN_lt
#print axioms L6c.packN_take_drop
#print axioms L6c.pend_length
#print axioms L6c.word_join
#print axioms L6c.acc_join
#print axioms L6c.acc_snoc
#print axioms L6c.or_shift
#print axioms L6c.group3
#print axioms L6c.mask24_split
#print axioms L6c.land_low
#print axioms L6c.and_mask24
#print axioms L6c.cf_lt
#print axioms L6c.and_low
#print axioms L6c.dig_and
#print axioms L6c.dig_zero
#print axioms L6c.m24_dig
#print axioms L6c.c1fff_dig
#print axioms L6c.over_dig
#print axioms L6c.dig_add8
#print axioms L6c.and_bit23
#print axioms L6c.zip_map8
#print axioms L6c.over_iff
#print axioms L6c.m24_lt
#print axioms L6c.m1d_eq
#print axioms L6c.m2d_split
#print axioms L6c.m3d_split
#print axioms L6c.sw1'_eq
#print axioms L6c.s24_a1
#print axioms L6c.s24_a2
#print axioms L6c.s24_a3
#print axioms L6c.s24_a4
#print axioms L6c.s24_a5
#print axioms L6c.s24_a6
#print axioms L6c.s24_a7
#print axioms L6c.s24_a8
#print axioms L6c.s24_a9
#print axioms L6c.s24_a10
#print axioms L6c.s24_a11
#print axioms L6c.swar24_eq
#print axioms L6c.postB_of_post
#print axioms L6c.words_frame2
#print axioms L6c.room
#print axioms L6c.wdec
#print axioms L6c.take_mono
#print axioms L6c.postB_trans
#print axioms L6c.oneBlock
#print axioms L6c.blockLoop
#print axioms L6c.entry_state
#print axioms L6c.deriveRun
#print axioms MLDSA.KS.Wire.k1596
#print axioms MLDSA.KS.Wire.r1596
#print axioms MLDSA.KS.Wire.k2715
#print axioms MLDSA.KS.Wire.r2715
#print axioms MLDSA.KS.Wire.k2743
#print axioms MLDSA.KS.Wire.r2743
#print axioms MLDSA.KS.Wire.k2752
#print axioms MLDSA.KS.Wire.r2752
#print axioms MLDSA.KS.Wire.k2756
#print axioms MLDSA.KS.Wire.r2756
#print axioms MLDSA.KS.Wire.k2763
#print axioms MLDSA.KS.Wire.r2763
#print axioms MLDSA.KS.Wire.k2787
#print axioms MLDSA.KS.Wire.r2787
#print axioms MLDSA.KS.Wire.k2794
#print axioms MLDSA.KS.Wire.r2794
#print axioms MLDSA.KS.Wire.k2837
#print axioms MLDSA.KS.Wire.r2837
#print axioms MLDSA.KS.Wire.k2843
#print axioms MLDSA.KS.Wire.r2843
#print axioms MLDSA.KS.Wire.k2854
#print axioms MLDSA.KS.Wire.r2854
#print axioms MLDSA.KS.Wire.k2960
#print axioms MLDSA.KS.Wire.r2960
#print axioms MLDSA.KS.Wire.k2963
#print axioms MLDSA.KS.Wire.r2963
#print axioms MLDSA.KS.Wire.k2971
#print axioms MLDSA.KS.Wire.r2971
#print axioms MLDSA.KS.Wire.k2977
#print axioms MLDSA.KS.Wire.r2977
#print axioms MLDSA.KS.Wire.k2983
#print axioms MLDSA.KS.Wire.r2983
#print axioms MLDSA.KS.Wire.k3002
#print axioms MLDSA.KS.Wire.r3002
#print axioms MLDSA.KS.Wire.k3011
#print axioms MLDSA.KS.Wire.r3011
#print axioms MLDSA.KS.Wire.k3033
#print axioms MLDSA.KS.Wire.r3033
#print axioms MLDSA.KS.Wire.k3039
#print axioms MLDSA.KS.Wire.r3039
#print axioms MLDSA.KS.Wire.k3062
#print axioms MLDSA.KS.Wire.r3062
#print axioms MLDSA.KS.Wire.k3077
#print axioms MLDSA.KS.Wire.r3077
#print axioms MLDSA.KS.Wire.k3213
#print axioms MLDSA.KS.Wire.r3213
#print axioms MLDSA.KS.Wire.k3221
#print axioms MLDSA.KS.Wire.r3221
#print axioms MLDSA.KS.Wire.k3234
#print axioms MLDSA.KS.Wire.r3234
#print axioms MLDSA.KS.Wire.k3401
#print axioms MLDSA.KS.Wire.r3401
#print axioms MLDSA.KS.Wire.k3571
#print axioms MLDSA.KS.Wire.r3571
#print axioms MLDSA.KS.Wire.k3741
#print axioms MLDSA.KS.Wire.r3741
#print axioms MLDSA.KS.Wire.k3935
#print axioms MLDSA.KS.Wire.r3935
#print axioms MLDSA.KS.Wire.k4105
#print axioms MLDSA.KS.Wire.r4105
#print axioms MLDSA.KS.Wire.k4303
#print axioms MLDSA.KS.Wire.r4303
#print axioms MLDSA.KS.Wire.k4601
#print axioms MLDSA.KS.Wire.r4601
#print axioms MLDSA.KS.Wire.k5614
#print axioms MLDSA.KS.Wire.r5614
#print axioms MLDSA.KS.Wire.k5625
#print axioms MLDSA.KS.Wire.r5625
#print axioms MLDSA.KS.Wire.k5677
#print axioms MLDSA.KS.Wire.r5677
#print axioms MLDSA.KS.Wire.k5688
#print axioms MLDSA.KS.Wire.r5688
#print axioms L6c.lane4_eq
#print axioms L6c.lane4_lt
#print axioms L6c.wordsMem_out
#print axioms L6c.wordsMem_lt
#print axioms L6c.wordsMem_at
#print axioms L6c.accOf_length
#print axioms L6c.grp_lt
#print axioms L6c.grpsL_lt
#print axioms L6c.grpsL_getD
#print axioms L6c.derivedRun
#print axioms MLDSA.KS.Wire.wDerS44'
#print axioms MLDSA.KS.Wire.wDerS65'
#print axioms MLDSA.KS.Wire.wDerS87'
#print axioms L6c.big_inj
#print axioms L6c.header44
#print axioms L6c.flat2'
#print axioms L6c.partA_gen
#print axioms L6c.readMem_polys
#print axioms L6c.decode44D
#print axioms L6c.ser44D
#print axioms L6c.ser44D_length
#print axioms L6c.expandKey44_derived
#print axioms L6c.header65
#print axioms L6c.decode65D
#print axioms L6c.ser65D
#print axioms L6c.ser65D_length
#print axioms L6c.expandKey65_derived
#print axioms L6c.header87
#print axioms L6c.decode87D
#print axioms L6c.ser87D
#print axioms L6c.ser87D_length
#print axioms L6c.expandKey87_derived
#print axioms L6c.grp_at
#print axioms L6c.swar24_fold'
#print axioms L6c.over1
#print axioms L6c.groupsF_length
#print axioms L6c.groupsF_filter_all
#print axioms L6c.words_store0
#print axioms L6c.fastMem_out
#print axioms L6c.fastMem_lt
#print axioms L6c.fastMem_words
#print axioms L6c.or7
#print axioms L6c.fastPath
#print axioms L6c.m24_field
#print axioms L6c.wadd_small
#print axioms L6c.post_refl
#print axioms L6c.post_trans
#print axioms L6c.field_val
#print axioms L6c.fieldLoop
#print axioms L6c.decode44_inv
#print axioms L6c.expandKey44_model
#print axioms L6c.decode65_inv
#print axioms L6c.expandKey65_model
#print axioms L6c.decode87_inv
#print axioms L6c.expandKey87_model
#print axioms L6c.restF_eq
#print axioms L6c.restF_length
#print axioms L6c.swar24_fold
#print axioms L6c.grp_mem
#print axioms L6c.over_test
#print axioms L6c.filter_all
#print axioms L6c.chunk_join
#print axioms L6c.pend_join
#print axioms L6c.word_join'
#print axioms L6c.words_take256
#print axioms L6c.groupLoop
#print axioms L6c.cdBytes_drop
#print axioms L6c.cdBytes_take
#print axioms L6c.take_inv
#print axioms L6c.polyA_inv
#print axioms L6c.many_polyA_inv
#print axioms L6c.permute_size
#print axioms L6c.fnA_perm
#print axioms L6c.byteAt_toNat
#print axioms L6c.cand_range'
#print axioms L6c.restF_range
#print axioms L6c.groupsF_range
#print axioms L6c.tri_cf
#print axioms L6c.bytesOf_cands
#print axioms L6c.cands_append
#print axioms L6c.cands_blocks
#print axioms L6c.inject_size
#print axioms L6c.absorb_size
#print axioms L6c.padded_size
#print axioms L6c.shake_cands
#print axioms L6c.shake_take
#print axioms L6c.nextP_ge
#print axioms L6c.ptrAt_mono
#print axioms L6c.ptrAt_ge
#print axioms L6c.wordsAt_frame
#print axioms L6c.polyWords_length
#print axioms L6c.dWords_length
#print axioms L6c.polyW_length
#print axioms L6c.polyWords_lt
#print axioms L6c.or_step1
#print axioms L6c.or_step2
#print axioms L6c.mixed_loop
#print axioms L6c.cdBytes_cons
#print axioms L6c.accAt_eq
#print axioms L6c.derived_cd
#print axioms L6c.poly23_cd
#print axioms L6c.nextP_len
#print axioms L6c.polyA_cd
#print axioms L6c.ptrAt_succ
#print axioms L6c.cdBytes_walk
#print axioms L6c.many_polyA
#print axioms L6c.ser_polyM
#print axioms L6c.bOf_lt
#print axioms L6c.bOf_and
#print axioms L6c.bOf_or
#print axioms L6c.bOf_succ
#print axioms L6c.bOf_zero
#print axioms L6c.bOf_wshr
#print axioms L6c.mod_hi
#print axioms L6c.bOf_wshl
#print axioms L6c.bOf_wshl'
#print axioms L6c.bOf_wshr'
#print axioms L6c.bOf_wordN
#print axioms L6c.bOf_ext
#print axioms L6c.and255
#print axioms L6c.bOf_mask
#print axioms L6c.m8a
#print axioms L6c.m8b
#print axioms L6c.m16a
#print axioms L6c.m16b
#print axioms L6c.m32a
#print axioms L6c.m32b
#print axioms L6c.m32c
#print axioms L6c.m32d
#print axioms L6c.m64
#print axioms L6c.ite01
#print axioms L6c.bOf_sw8
#print axioms L6c.bOf_sw16
#print axioms L6c.bOf_sw32
#print axioms L6c.bOf_sw32lo
#print axioms L6c.rev_idx
#print axioms L6c.bOf_rev
#print axioms L6c.bOf_revlo
#print axioms L6c.bOf_cdword
#print axioms L6c.bOf_le64
#print axioms L6c.lt_of_bytes
#print axioms L6c.sw_lt
#print axioms L6c.wshr_le
#print axioms L6c.wand_le
#print axioms L6c.m64_lt
#print axioms L6c.lane_rev
#print axioms L6c.polysBytes_lt
#print axioms L6c.map_toNat_lt
#print axioms L6c.range_toNat_lt
#print axioms L6c.readMem_congr
#print axioms L6c.xor_ne
#print axioms L6c.mask44_lt
#print axioms L6c.mask_bit44
#print axioms L6c.getD_append_left
#print axioms L6c.run44D
#print axioms L6c.tplMemRaw_eq
#print axioms L6c.expandHead_len
#print axioms L6c.mask_bit
#print axioms L6c.cdword_split
#print axioms L6c.big_cdBytes
#print axioms L6c.mask_bitG
#print axioms L6c.mask65_lt
#print axioms L6c.mask65_word
#print axioms L6c.run65D
#print axioms L6c.mask87_lt
#print axioms L6c.mask87_word
#print axioms L6c.run87D
#print axioms L6c.flatMap_lenU
#print axioms L6c.flatMap_wbytes_length
#print axioms L6c.ser_explicit
#print axioms L6c.cdBytes_chunkN
#print axioms L6c.fields23_length
#print axioms L6c.fields23_getD
#print axioms L6c.dPoly_length
#print axioms L6c.ser_words
#print axioms L6c.ser_derived
#print axioms L6c.wbytes_getD
#print axioms L6c.flat32_getD
#print axioms L6c.readMem_wordsAt
#print axioms L6c.tplLanes_lt
#print axioms L6c.inject_eq
#print axioms L6c.injAll_size
#print axioms L6c.byteL_injAll
#print axioms L6c.fnA_zero
#print axioms L6c.byteL_zero
#print axioms L6c.byteL_lt
#print axioms L6c.byteL_lane4
#print axioms L6c.byteL_top
#print axioms L6c.padded_lanes
#print axioms L6c.blocksF_congr
#print axioms L6c.cdBytes_getD
#print axioms L6c.tpl_lane
#print axioms L6c.tpl_stAt
#print axioms L6c.tplMem_lt
#print axioms L6c.tplMem_out
#print axioms L6c.wU1_mem_eq
#print axioms L6c.grpsL_succ
#print axioms L6c.grpsL_zero
#print axioms L6c.grpsL_add
#print axioms L6c.grpsL_length
#print axioms L6c.u1Loop
#print axioms L6c.grpsL_range
#print axioms L6c.wneg224
#print axioms L6c.u8Loop
#print axioms L6c.unpackRun
#print axioms L6c.words_nil
#print axioms L6c.chunk_append
#print axioms L6c.chunk_length
#print axioms L6c.packN_chunk_lt
#print axioms L6c.words_frame
#print axioms L6c.words_append_same
#print axioms L6c.words_store
#print axioms L6c.pend_eq
#print axioms L6c.pend_snoc_lt
#print axioms L6c.pend_snoc_full
#print axioms L6c.chunk_snoc_full
#print axioms L6c.pend_lt
#print axioms MLDSA.KS.Wire.dCall
#print axioms MLDSA.KS.Wire.dEntry
#print axioms MLDSA.KS.Wire.dFastOk_mem_raw
#print axioms MLDSA.KS.Wire.dFastOk
#print axioms MLDSA.KS.Wire.dFastRej_mem_raw
#print axioms MLDSA.KS.Wire.dFastRej
#print axioms MLDSA.KS.Wire.dFieldAcc
#print axioms MLDSA.KS.Wire.dFieldEnd
#print axioms MLDSA.KS.Wire.dFieldExit
#print axioms MLDSA.KS.Wire.dFieldRej
#print axioms MLDSA.KS.Wire.dFieldWord
#print axioms MLDSA.KS.Wire.dGroupOk_mem_raw
#print axioms MLDSA.KS.Wire.dGroupOk
#print axioms MLDSA.KS.Wire.dGroupOkEnd_mem_raw
#print axioms MLDSA.KS.Wire.dGroupOkEnd
#print axioms MLDSA.KS.Wire.dGroupRej
#print axioms MLDSA.KS.Wire.dLastBlock
#print axioms MLDSA.KS.Wire.dNextBlock
#print axioms MLDSA.KS.Wire.dPostFast
#print axioms MLDSA.KS.Wire.dPostSlow
#print axioms MLDSA.KS.Wire.wADerive
#print axioms MLDSA.KS.Wire.wAUnpack
#print axioms MLDSA.KS.Wire.wDerS44
#print axioms MLDSA.KS.Wire.wDerS65
#print axioms MLDSA.KS.Wire.wDerS87
#print axioms MLDSA.KS.Wire.wU1_mem_raw
#print axioms MLDSA.KS.Wire.wU1
#print axioms MLDSA.KS.Wire.wU1Exit
#print axioms MLDSA.KS.Wire.wU8Exit
