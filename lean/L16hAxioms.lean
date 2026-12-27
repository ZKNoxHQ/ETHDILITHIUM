/- SPDX-License-Identifier: MIT -/
-- Theorems of L16h: L16d's TailSpec of DFS44G3 / DFS44G3C proved from L16g's tail_run (challenge slots = SampleInBall,
-- responses = fieldN / goodN, the key contract's call (KeyCall, discharged by the deployed key contracts), the four
-- rows = nobleRow, µ and the final comparison), the headlines with TailSpec discharged, and the non-vacuity witnesses.
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L16h.Slots
import L16h.Rec
import L16h.Load
import L16h.Resp
import L16h.Chal
import L16h.KeyCall
import L16h.HostMem
import L16h.Frame
import L16h.Rows
import L16h.TailOf
import L16h.Main
import L16h.Headline
import L16h.Witness
#print axioms L16h.sidx_lt
#print axioms L16h.sidx_inj
#print axioms L16h.negrep_lt
#print axioms L16h.slot_addr
#print axioms L16h.negrep_sign
#print axioms L16h.step_rep
#print axioms L16h.dst_eq
#print axioms L16h.insertN_mod2
#print axioms L16h.chIt_rep
#print axioms L16h.bt_testBit
#print axioms L16h.fc_bit
#print axioms L16h.k3_bit
#print axioms L16h.sidx_byte
#print axioms L16h.t252
#print axioms L16h.t3
#print axioms L16h.bt_recW
#print axioms L16h.j32
#print axioms L16h.slot_word
#print axioms L16h.ldW_xword
#print axioms L16h.zfM_field
#print axioms L16h.liftF_field
#print axioms L16h.inR_good
#print axioms L16h.guard_good
#print axioms L16h.chMem_eq
#print axioms L16h.chStep_low
#print axioms L16h.chIt_low
#print axioms L16h.chStep_hi
#print axioms L16h.chIt_hi
#print axioms L16h.chStep_lt
#print axioms L16h.chIt_lt
#print axioms L16h.bS_lt
#print axioms L16h.K0_sgn
#print axioms L16h.Dof_lt
#print axioms L16h.chMem_hi
#print axioms L16h.chMem_lt
#print axioms L16h.init_rep
#print axioms L16h.chal_words
#print axioms L16h.fwdE_b
#print axioms L16h.xword_b
#print axioms L16h.slabOut_c
#print axioms L16h.slabConst_c
#print axioms L16h.fromNtt_c
#print axioms L16h.ecall_bytes
#print axioms L16h.codeAt_pre
#print axioms L16h.keyCall_of
#print axioms L16h.keyCall_inline
#print axioms L16h.keyCall_compact
#print axioms L16h.keyCall_acvp
#print axioms L16h.keyCall_acvpC
#print axioms L16d.H.h98_dd
#print axioms L16h.wadd32
#print axioms L16h.hm_zero
#print axioms L16h.hm_z
#print axioms L16h.hm_B
#print axioms L16h.hm_mu
#print axioms L16h.hm_ct
#print axioms L16h.hm_ok
#print axioms L16h.hm_fail
#print axioms L16h.hm_root
#print axioms L16h.ctIn_eq
#print axioms L16h.muIn_eq
#print axioms L16h.wordAt_shift
#print axioms L16h.word_of_rm
#print axioms L16h.reply_eq
#print axioms L16h.phaseU_lt
#print axioms L16h.zdft8_mod
#print axioms L16h.zdft8_congr
#print axioms L16h.fwdT2_congr
#print axioms L16h.fwdE_congr
#print axioms L16h.slabOut_congr
#print axioms L16h.fwdE_ids
#print axioms L16h.fwdVal_out
#print axioms L16h.invMem_hi
#print axioms L16h.rowW_succ
#print axioms L16h.rowW_hi
#print axioms L16h.rowW_zs
#print axioms L16h.rowW_mid
#print axioms L16h.rowW_rows
#print axioms L16h.rowW_lt
#print axioms L16h.rowB_lt
#print axioms L16h.kMem_lo
#print axioms L16h.kOut_lo
#print axioms L16h.finG_lo
#print axioms L16h.finMem_lo
#print axioms L16h.getD_flat4
#print axioms L16h.finIn_eq
#print axioms L16h.word_shift_congr
#print axioms L16h.word_eq_bytes
#print axioms L16h.xword_congr
#print axioms L16h.flat4
#print axioms L16h.map_rowB
#print axioms L16h.tailSpec_of
#print axioms L16h.dfs44g3_correct_T
#print axioms L16h.dfs44g3c_correct_T
#print axioms L16h.keyOut_spec
#print axioms L16h.keyOut_bytes
#print axioms L16h.keyCall_nonvacuous
#print axioms L16h.tailEnv_nonvacuous
#print axioms L16h.tailEnv_fires
