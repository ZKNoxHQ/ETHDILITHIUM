/- SPDX-License-Identifier: MIT -/
-- Theorems of L15: a world-level EVM model (accounts, CREATE persistence, message calls running installed code,
-- EXTCODE* from the world) and the headline theorems of DFQ65X2, DFQ65G2/G3, DFQ44X2, DFQ87X2 in it
-- (`dfq*_world`, `dfq*_world_ctx`), with their joint non-vacuity witnesses (`dfq*_world_nonvacuous`,
-- `dfq*_world_nonvacuous_closed`). Each must depend on propext, Classical.choice, Quot.sound at most.
import L15.Sem
import L15.World
import L15.Calls
import L15.Deploy
import L15.Common
import L15.H44
import L15.H87
import L15.Start
import L15.NoExt
import L15.H65
import L15.HG2
import L15.G2
import L15.G3
import L15.Wit
import L15.WitG
import L15.Wit65
import L15.Wit44
import L15.Wit87
import L15.WitClosed
set_option autoImplicit false
#print axioms L15.decodeByte_other
#print axioms L15.ctl_congr
#print axioms L15.step2_congr
#print axioms L15.rdNext_congr
#print axioms L15.step3_congr
#print axioms L15.step4_congr
#print axioms L15.step5_congr
#print axioms L15.reach5_end_unique
#print axioms L15.reach5_ret_unique
#print axioms L15.reach5_of_reach3
#print axioms L15.reach5_of_reach4'
#print axioms L15.step4_b
#print axioms L15.runN4_b
#print axioms L15.reach4_ret_bytes
#print axioms L15.ext_none
#print axioms L15.extOps_other
#print axioms L15.step_ne_ret
#print axioms L15.step_returned
#print axioms L15.step_running
#print axioms L15.run_failed'
#print axioms L15.run_returned'
#print axioms L15.getD_drop_cons
#print axioms L15.drop_succ_of
#print axioms L15.dec_reach3
#print axioms L15.exec_reach3
#print axioms L15.grun_none
#print axioms L15.withCall_frame
#print axioms L15.grun_sim
#print axioms L15.callG_callI
#print axioms L15.wtop_sim
#print axioms L15.wret_ideal
#print axioms L15.ideal_wret
#print axioms L15.createOK_mk
#print axioms L15.codeKept_refl
#print axioms L15.codeFn_eq
#print axioms L15.frame_runsCode
#print axioms L15.frame_frameOf
#print axioms L15.frame_extCode
#print axioms L15.frame_extSize
#print axioms L15.frame_cdz
#print axioms L15.retOf_spec
#print axioms L15.retOf_bytes
#print axioms L15.callI_bytes
#print axioms L15.frame_byte
#print axioms L15.callI_of_reach3
#print axioms L15.callI_of_reach4
#print axioms L15.callI_of_exec
#print axioms L15.patchH_small
#print axioms L15.patchH_other
#print axioms L15.topH_hhuge
#print axioms L15.callModelD_world
#print axioms L15.topH_calls_small
#print axioms L15.ctl_ok
#print axioms L15.gstep_ok
#print axioms L15.grun_ok
#print axioms L15.made_create
#print axioms L15.createW_fresh
#print axioms L15.deployed_made
#print axioms L15.map_toNat_ofNat
#print axioms L15.install_self
#print axioms L15.install_one
#print axioms L15.install_other
#print axioms L15.kept_code
#print axioms L15.hashW_kept
#print axioms L15.ne_nil_of_codes
#print axioms L15.helperImg_ne
#print axioms L15.abi3_frame
#print axioms L15.abi4_frame
#print axioms L15.world_iff
#print axioms L15.rtBytes44_bytes
#print axioms L15.imgLit44_bytes
#print axioms L15.rtOut44_bytes
#print axioms L15.world44
#print axioms L15.keyReg44_frame
#print axioms L15.dfq44x2_world
#print axioms L15.dfq44x2_world_ctx
#print axioms L15.rtBytes87_bytes
#print axioms L15.imgLit87_bytes
#print axioms L15.rtOut87_bytes
#print axioms L15.world87
#print axioms L15.keyReg87_frame
#print axioms L15.dfq87x2_world
#print axioms L15.dfq87x2_world_ctx
#print axioms L15.reachable_trans
#print axioms L15.reachable_one
#print axioms L15.walk_reachable
#print axioms L15.isJD_start
#print axioms L15.opLen_one
#print axioms L15.ext_pc
#print axioms L15.ctl_pc
#print axioms L15.step2_pc
#print axioms L15.ext_some_mem
#print axioms L15.extOps_short
#print axioms L15.step3_pc
#print axioms L15.step4_pc
#print axioms L15.step5_pc
#print axioms L15.nextPc_start
#print axioms L15.runN5_eq_runN4
#print axioms L15.reach4_of_reach5
#print axioms L15.opLen_pos
#print axioms L15.reachable_le
#print axioms L15.reachable_cases
#print axioms L15.wcheck_sound
#print axioms L15.start_transfer
#print axioms L15.noExt_of_check
#print axioms L15.patches65_in
#print axioms L15.patchAt65_out
#print axioms L15.rt65_check
#print axioms L15.rt65_noExt
#print axioms L15.imgLit65_bytes
#print axioms L15.rtOut65_bytes
#print axioms L15.rtOut65_length
#print axioms L15.world65
#print axioms L15.world_iff4
#print axioms L15.keyReg_frame
#print axioms L15.dfq65x2_world
#print axioms L15.dfq65x2_world_ctx
#print axioms L15.markedHuge_len
#print axioms L15.patchG_unmarked
#print axioms L15.patchG_other
#print axioms L15.patchG_small
#print axioms L15.topHG_hhuge
#print axioms L15.callModelG_world
#print axioms L15.keyRegG_frame
#print axioms L15.world_iff4Q
#print axioms L15.worldG
#print axioms L15.rtG2_check
#print axioms L15.rtG2_noExt
#print axioms L15.rtG2_exec
#print axioms L15.rtG2_marked
#print axioms L15.worldG2
#print axioms L15.dfq65g2_world
#print axioms L15.dfq65g2_world_ctx
#print axioms L15.rtG3_check
#print axioms L15.rtG3_noExt
#print axioms L15.rtG3_exec
#print axioms L15.rtG3_marked
#print axioms L15.worldG3
#print axioms L15.dfq65g3_world
#print axioms L15.dfq65g3_world_ctx
#print axioms L15.XF_img
#print axioms L15.XF_hI
#print axioms L15.helperBytes
#print axioms L15.grun_ret_unique
#print axioms L15.createF
#print axioms L15.ctxF
#print axioms L15.keptF
#print axioms L15.codesOf_wOfO
#print axioms L15.deployedF
#print axioms L15.createXF
#print axioms L15.cdOfL_cdList
#print axioms L15.cdList_length
#print axioms L15.topG_cdsize
#print axioms L15.codes_wK
#print axioms L15.rtO_bytes
#print axioms L15.witG
#print axioms L15.codeOf_initL
#print axioms L15.initG2_zero
#print axioms L15.initG3_zero
#print axioms L15.hypsG
#print axioms L15.dfq65g2_world_nonvacuous
#print axioms L15.dfq65g3_world_nonvacuous
#print axioms L15.helperImg_bytes
#print axioms L15.H0_lt
#print axioms L15.dfq65x2_world_nonvacuous
#print axioms L15.H0_lt44
#print axioms L15.dfq44x2_world_nonvacuous
#print axioms L15.H0_lt87
#print axioms L15.dfq87x2_world_nonvacuous
#print axioms L15.dfq65x2_world_nonvacuous_closed
#print axioms L15.dfq65g2_world_nonvacuous_closed
#print axioms L15.dfq65g3_world_nonvacuous_closed
#print axioms L15.dfq44x2_world_nonvacuous_closed
#print axioms L15.dfq87x2_world_nonvacuous_closed
