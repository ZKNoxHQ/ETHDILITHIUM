/- SPDX-License-Identifier: MIT
   L16c: the axioms of every theorem of L16c (key contract of DFS44G3 inline form, inverse kernel s_inv).
   Every one must depend on propext, Classical.choice and Quot.sound at most. -/
import L16c.Abs
import L16c.AbsC
import L16c.AbsH
import L16c.AbsP
import L16c.AbsR
import L16c.Arith
import L16c.Extract
import L16c.InvCheck
import L16c.InvE
import L16c.InvFrame
import L16c.InvRun
import L16c.InvT
import L16c.S16a
import L16c.Slab
import L16c.SlabAcvp
import L16c.SlabCheck
import L16c.SlabDef
import L16c.SlabExec
import L16c.SlabExecK
import L16c.SlabK
import L16c.SlabKey
import L16c.SlabT
import L16c.SpecE
import L16c.SymE
import L16c.Witness

#print axioms L16c.get_add
#print axioms L16c.get_sub
#print axioms L16c.cy_get
#print axioms L16c.lsum_add
#print axioms L16c.lsum_sub
#print axioms L16c.dig_add
#print axioms L16c.dig_sub
#print axioms L16c.lam_add
#print axioms L16c.lam_sub
#print axioms L16c.wadd_lt
#print axioms L16c.wsub_lt
#print axioms L16c.wadd_eqW
#print axioms L16c.wsub_eqW
#print axioms L16c.rel_add
#print axioms L16c.rel_sub
#print axioms L16c.rel_addc
#print axioms L16c.dg_word
#print axioms L16c.dg_lift
#print axioms L16c.rel_lift
#print axioms L16c.dg_bias
#print axioms L16c.rel_bias
#print axioms L16c.phL_get
#print axioms L16c.phaseOK_get
#print axioms L16c.rel_phase
#print axioms L16c.mulOK_of
#print axioms L16c.lsum_mul
#print axioms L16c.nmul_dvd_right
#print axioms L16c.nmul_comm
#print axioms L16c.nmul_add_right
#print axioms L16c.nmul_sub_left
#print axioms L16c.lemA
#print axioms L16c.lemB
#print axioms L16c.wv_ok
#print axioms L16c.c_lsum
#print axioms L16c.pbd
#print axioms L16c.nmul_bd
#print axioms L16c.cL_get
#print axioms L16c.bL_get
#print axioms L16c.wmap_get
#print axioms L16c.wL_get
#print axioms L16c.bh_get
#print axioms L16c.rel_prod
#print axioms L16c.lane_rot
#print axioms L16c.wmulmod_eq
#print axioms L16c.rot_cong
#print axioms L16c.Zc_eq
#print axioms L16c.rotL_get
#print axioms L16c.mvLo_get
#print axioms L16c.mvHi_get
#print axioms L16c.srcL_lt
#print axioms L16c.lane_rot'
#print axioms L16c.dg_red4
#print axioms L16c.dvd_sub_mod
#print axioms L16c.rel_rot
#print axioms L16c.BB_eq
#print axioms L16c.NP_eq
#print axioms L16c.Wd_eq
#print axioms L16c.dg0
#print axioms L16c.dg1
#print axioms L16c.dg2
#print axioms L16c.dg3
#print axioms L16c.dg_add
#print axioms L16c.dg_sub
#print axioms L16c.dg_red
#print axioms L16c.phase_core
#print axioms L16c.and_split56
#print axioms L16c.and_hi23
#print axioms L16c.and_lo23
#print axioms L16c.HIGH_eq
#print axioms L16c.LOU_eq
#print axioms L16c.and_splitL
#print axioms L16c.and_lo23L
#print axioms L16c.and_hi23L
#print axioms L16c.HIGH_eqL
#print axioms L16c.LOU_eqL
#print axioms L16c.lane_split'
#print axioms L16c.mulq_and_v
#print axioms L16c.mulq_and
#print axioms L16c.hi_lane'
#print axioms L16c.andH
#print axioms L16c.hUe_t
#print axioms L16c.dg_lt
#print axioms L16c.wand_eq
#print axioms L16c.wmul_eq
#print axioms L16c.phase_word
#print axioms L16c.and_hi7
#print axioms L16c.and_hi7L
#print axioms L16c.and_127
#print axioms L16c.rv11_eq
#print axioms L16c.rvFM_eq
#print axioms L16c.and_mul_pow
#print axioms L16c.mul88
#print axioms L16c.fr
#print axioms L16c.lane7
#print axioms L16c.fields
#print axioms L16c.digits_lt
#print axioms L16c.extWord_digits
#print axioms L16c.lane_dg
#print axioms L16c.extractLane_eq
#print axioms L16c.extWord_lanes
#print axioms L16c.inv_ok
#print axioms L16c.invB_eq
#print axioms L16c.invD_ok
#print axioms L16c.invD_len
#print axioms L16c.invD_eq
#print axioms L16c.inv_reach
#print axioms L16c.binE_eval
#print axioms L16c.invInE_eval
#print axioms L16c.invYE_eval
#print axioms L16c.invNE_eval
#print axioms L16c.extE_eval
#print axioms L16c.grpE_subst
#print axioms L16c.stoE_subst
#print axioms L16c.resEx_eval
#print axioms L16c.stoEqB_sound
#print axioms L16c.invEnv_C
#print axioms L16c.invEnv_res
#print axioms L16c.invEnv_M
#print axioms L16c.invEnv_ret
#print axioms L16c.invEnv_e0
#print axioms L16c.inv_run
#print axioms L16c.cls_spec
#print axioms L16c.resSt_eval
#print axioms L16c.run_cls
#print axioms L16c.run_pre
#print axioms L16c.run_end
#print axioms L16c.run_slab
#print axioms L16c.lastVal_cases
#print axioms L16c.lastVal_eq
#print axioms L16c.lastVal_none
#print axioms L16c.phaseU_lt
#print axioms L16c.slabOut_lt
#print axioms L16c.read_cls
#print axioms L16c.read_after
#print axioms L16c.slab_returns
#print axioms L16c.acvp_pre
#print axioms L16c.acvp_c0
#print axioms L16c.acvp_c1
#print axioms L16c.acvp_c2
#print axioms L16c.acvp_c3
#print axioms L16c.acvp_c4
#print axioms L16c.acvp_c5
#print axioms L16c.acvp_c6
#print axioms L16c.acvp_c7
#print axioms L16c.acvp_end
#print axioms L16c.asmD_append
#print axioms L16c.acvp_code
#print axioms L16c.acvp_len
#print axioms L16c.pre_ok
#print axioms L16c.cls0_ok
#print axioms L16c.cls1_ok
#print axioms L16c.cls2_ok
#print axioms L16c.cls3_ok
#print axioms L16c.cls4_ok
#print axioms L16c.cls5_ok
#print axioms L16c.cls6_ok
#print axioms L16c.cls7_ok
#print axioms L16c.cls_ok
#print axioms L16c.slabProg_eq
#print axioms L16c.run_pfx
#print axioms L16c.slab_words
#print axioms L16c.pfx_ok
#print axioms L16c.inst_ok
#print axioms L16c.slab_exec
#print axioms L16c.acvpTab_lt
#print axioms L16c.acvpC_lt
#print axioms L16c.acvp_exec
#print axioms L16c.consts_ok0
#print axioms L16c.consts_ok1
#print axioms L16c.consts_ok2
#print axioms L16c.consts_ok3
#print axioms L16c.consts_ok4
#print axioms L16c.consts_ok5
#print axioms L16c.consts_ok6
#print axioms L16c.consts_ok7
#print axioms L16c.consts_ok'
#print axioms L16c.acvp_const
#print axioms L16c.slabIn_congr
#print axioms L16c.slabOut_congr
#print axioms L16c.acvp_returns
#print axioms L16c.binop_1
#print axioms L16c.binop_2
#print axioms L16c.binop_3
#print axioms L16c.binop_16
#print axioms L16c.binop_17
#print axioms L16c.binop_18
#print axioms L16c.binop_1b
#print axioms L16c.binop_1c
#print axioms L16c.binop_comm
#print axioms L16c.eqC_sound
#print axioms L16c.listEqC_sound
#print axioms L16c.W_eq
#print axioms L16c.phase_gen
#print axioms L16c.phaseE_eval
#print axioms L16c.add256_eq
#print axioms L16c.sub256_eq
#print axioms L16c.mulmod_eq
#print axioms L16c.addE_eval
#print axioms L16c.subE_eval
#print axioms L16c.mmE_eval
#print axioms L16c.kE_eval
#print axioms L16c.zdft8E_eval
#print axioms L16c.liftedE_eval
#print axioms L16c.slabInE_eval
#print axioms L16c.slabOutE_eval
#print axioms L16c.wordAt_mstore_far
#print axioms L16c.wordAt_mstoreAll_far
#print axioms L16c.farB_sound
#print axioms L16c.stoV_cons
#print axioms L16c.mstoreAll_snoc
#print axioms L16c.getElem?_map'
#print axioms L16c.swapG_map
#print axioms L16c.step_bin
#print axioms L16c.sstep_sound
#print axioms L16c.symRun_sound
#print axioms L16c.mulOK_witness
#print axioms L16c.z_get
#print axioms L16c.relR_witness
#print axioms L16c.rel_witness
#print axioms L16c.invCode_witness
