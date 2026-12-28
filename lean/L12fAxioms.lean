/- SPDX-License-Identifier: MIT -/
-- 164 theorems of L12f (the generic SHAKE helper f1600_170.hex of ZKNOX_dilithium65): the pinned image and its
-- decoded pieces (Image170, Ops170, Prog170), the permutation core (Tmpl170, Rounds170A-D, Paths170, Trans170, Core170),
-- the memory templates (Mem170, MemS170), the 800-byte path (Raw170), the sponge path (Hand170, Step170, Sponge170),
-- the specification `Helper170Spec` from `HelperCall170` (Main170), the world-level fact in L15's model and the
-- non-vacuity witnesses (World170).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L12f.Image170
import L12f.Ops170
import L12f.Prog170
import L12f.Tmpl170
import L12f.Rounds170A
import L12f.Rounds170B
import L12f.Rounds170C
import L12f.Rounds170D
import L12f.Paths170
import L12f.Trans170
import L12f.Core170
import L12f.Mem170
import L12f.Raw170
import L12f.MemS170
import L12f.Hand170
import L12f.Step170
import L12f.Sponge170
import L12f.Main170
import L12f.World170
set_option autoImplicit false

#print axioms L12f.codeOK_at
#print axioms L12f.codeOK_byte
#print axioms L12f.pStep_ok
#print axioms L12f.pRun_ok
#print axioms L12f.stepCheck170_ok
#print axioms L12f.round170_1_ok
#print axioms L12f.round170_2_ok
#print axioms L12f.round170_3_ok
#print axioms L12f.round170_4_ok
#print axioms L12f.round170_5_ok
#print axioms L12f.round170_6_ok
#print axioms L12f.round170_7_ok
#print axioms L12f.round170_8_ok
#print axioms L12f.round170_9_ok
#print axioms L12f.round170_10_ok
#print axioms L12f.round170_11_ok
#print axioms L12f.round170_12_ok
#print axioms L12f.round170_13_ok
#print axioms L12f.round170_14_ok
#print axioms L12f.round170_15_ok
#print axioms L12f.round170_16_ok
#print axioms L12f.round170_17_ok
#print axioms L12f.round170_18_ok
#print axioms L12f.round170_19_ok
#print axioms L12f.round170_20_ok
#print axioms L12f.round170_21_ok
#print axioms L12f.round170_22_ok
#print axioms L12f.round170_23_ok
#print axioms L12f.entry170_ok
#print axioms L12f.finish170_ok
#print axioms L12f.absorb170_ok
#print axioms L12f.squeeze170_ok
#print axioms L12f.wlen_slotSegs
#print axioms L12f.cellAt_slotSegs
#print axioms L12f.tmplF_blk
#print axioms L12f.wlen_tmplF
#print axioms L12f.cellAt_tmplF
#print axioms L12f.word_trans170
#print axioms L12f.memR_hi
#print axioms L12f.ORD_lt
#print axioms L12f.state_trans170
#print axioms L12f.wlen_takeS
#print axioms L12f.wlen_dropS
#print axioms L12f.wlen_zeroS
#print axioms L12f.zeroS_ok
#print axioms L12f.run_seg170
#print axioms L12f.kzc
#print axioms L12f.rzc
#print axioms L12f.cdBytes_zero
#print axioms L12f.entry_run170
#print axioms L12f.roundOK170_all
#print axioms L12f.rot170_lt
#print axioms L12f.round_run170
#print axioms L12f.rounds_upto170
#print axioms L12f.core170
#print axioms L12f.chunk_cells
#print axioms L12f.chunk_iff
#print axioms L12f.bitM_wordAt
#print axioms L12f.chunkAt_bit
#print axioms L12f.chunkAt_lt
#print axioms L12f.word_of_bits
#print axioms L12f.byte_of_bits
#print axioms L12f.laneW_eq
#print axioms L12f.laneW_iff
#print axioms L12f.laneW_mem
#print axioms L12f.wlen_flatF
#print axioms L12f.flat_iff
#print axioms L12f.wlen_laneW'
#print axioms L12f.wlen_offS
#print axioms L12f.offS_iff
#print axioms L12f.offS_mem
#print axioms L12f.offS_keep
#print axioms L12f.memClean_split
#print axioms L12f.memClean_of
#print axioms L12f.memClean_out
#print axioms L12f.kd0
#print axioms L12f.kc9
#print axioms L12f.kx0
#print axioms L12f.kx1
#print axioms L12f.kb
#print axioms L12f.rd0
#print axioms L12f.rc9
#print axioms L12f.rx0
#print axioms L12f.rx1
#print axioms L12f.wsub_self
#print axioms L12f.cdBytes_enc
#print axioms L12f.raw_body
#print axioms L12f.helper170_raw
#print axioms L12f.chunks_iff
#print axioms L12f.chunkAt_gRev
#print axioms L12f.gRev_lt
#print axioms L12f.memAbsIn_split
#print axioms L12f.memAbsIn_of
#print axioms L12f.wlen_absW
#print axioms L12f.units_iff
#print axioms L12f.absW_iff
#print axioms L12f.memAbsOut_split
#print axioms L12f.memAbsOut_out
#print axioms L12f.wlen_sqW
#print axioms L12f.sqW_iff
#print axioms L12f.sqs_iff
#print axioms L12f.memSqOut_split
#print axioms L12f.memSqOut_out
#print axioms L12f.ksp0
#print axioms L12f.klh
#print axioms L12f.klp1
#print axioms L12f.klp2
#print axioms L12f.kct
#print axioms L12f.kcn
#print axioms L12f.kpop
#print axioms L12f.kbytes
#print axioms L12f.rsp0
#print axioms L12f.rlh
#print axioms L12f.rlp1
#print axioms L12f.rlp2
#print axioms L12f.rct
#print axioms L12f.rcn
#print axioms L12f.rpop
#print axioms L12f.wsub800
#print axioms L12f.jd170
#print axioms L12f.to_sponge
#print axioms L12f.loop_head
#print axioms L12f.loop_full
#print axioms L12f.loop_last
#print axioms L12f.cont_pre
#print axioms L12f.cont_next
#print axioms L12f.cont_squeeze
#print axioms L12f.absA_buf
#print axioms L12f.absA_off
#print axioms L12f.absA_lo
#print axioms L12f.keccakF_congr
#print axioms L12f.absorb_step
#print axioms L12f.top2
#print axioms L12f.kret
#print axioms L12f.squeeze_run
#print axioms L12f.pad170
#print axioms L12f.wordAt_zero170
#print axioms L12f.wsub_eq
#print axioms L12f.wadd136
#print axioms L12f.lanes_keep
#print axioms L12f.off_keep
#print axioms L12f.rm_wm
#print axioms L12f.cdBytes_full
#print axioms L12f.chainS_lt
#print axioms L12f.loop170
#print axioms L12f.helper170_shake
#print axioms L12f.img170_length
#print axioms L12f.img170Byte_lt
#print axioms L12f.img170_getD
#print axioms L12f.walk_congr
#print axioms L12f.jds170_walk
#print axioms L12f.jds170_lt
#print axioms L12f.img170_isJD
#print axioms L12f.helper170_spec
#print axioms L12f.retOf_spec'
#print axioms L12f.retOf_bytes'
#print axioms L12f.callI_bytes'
#print axioms L12f.callI_of_reach4'
#print axioms L12f.helperCall170_world
#print axioms L12f.helper170_world
#print axioms L12f.w170_code
#print axioms L12f.helperCall170_nonvacuous
#print axioms L12f.helper170Spec_nonvacuous
#print axioms L12f.helper170_witness
