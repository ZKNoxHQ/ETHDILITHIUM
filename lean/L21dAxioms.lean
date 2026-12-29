/- SPDX-License-Identifier: MIT -/
import L21d.Mem
import L21d.Loop
import L21d.Code
import L21d.PTd
import L21d.PFw
import L21d.PMv
import L21d.PIv
import L21d.PWp
import L21d.Td
import L21d.Fw
import L21d.Mv
import L21d.Iv
import L21d.Kernels
import L21d.KSpec
-- Theorems of L21d: the solc kernel routines of dilithiumCore2DotPacked in the pinned ZKNOX_ethdilithium runtime
-- (_tablesDot, nttFwMontPackedDotTb, _matvecRowDotMem, nttInvPhaseTailTb) from entry to return with frames, and
-- L21c's kernel interface (with two added hypotheses) from them and the arithmetic obligation ArithOK.
-- Each must depend on propext, Classical.choice, Quot.sound at most.
set_option autoImplicit false

#print axioms L21d.wadd_s
#print axioms L21d.mstore_out
#print axioms L21d.mstore_out_w
#print axioms L21d.mstore_out_w'
#print axioms L21d.wordAt_ext
#print axioms L21d.wordAt_ext_w
#print axioms L21d.wordAt_ext_w'
#print axioms L21d.WOut_of
#print axioms L21d.run_refl
#print axioms L21d.run_iter
#print axioms L21d.wadd_c
#print axioms L21d.wsub_c
#print axioms L21d.wadd_wsub
#print axioms L21d.wsub_ne
#print axioms L21d.lt_if
#print axioms L21d.nlt_if
#print axioms L21d.tdRun_m2_fr
#print axioms L21d.tdRun_m3_fr
#print axioms L21d.tdRun_m4_fr
#print axioms L21d.tdRun_m5_fr
#print axioms L21d.tdRun_m6_fr
#print axioms L21d.tdRun_m7_fr
#print axioms L21d.tdRun_m8_fr
#print axioms L21d.tdRun_m9_fr
#print axioms L21d.tdRun_m10_fr
#print axioms L21d.tdRun_m11_fr
#print axioms L21d.tdRun_m12_fr
#print axioms L21d.tdRun_m13_fr
#print axioms L21d.tdRun_m14_fr
#print axioms L21d.tdRun_m15_fr
#print axioms L21d.tdRun_m16_fr
#print axioms L21d.tdRun_m17_fr
#print axioms L21d.tdRun_m18_fr
#print axioms L21d.tdRun_mem_fr
#print axioms L21d.tdRun_rd64
#print axioms L21d.tdRun
#print axioms L21d.hbRun
#print axioms L21d.fwEntry_m1_fr
#print axioms L21d.fwEntry_mem_fr
#print axioms L21d.fwEntry
#print axioms L21d.fw1Next_m11_fr
#print axioms L21d.fw1Next_m12_fr
#print axioms L21d.fw1Next_mem_fr
#print axioms L21d.fw1Next
#print axioms L21d.fw1Last_m11_fr
#print axioms L21d.fw1Last_m12_fr
#print axioms L21d.fw1Last_m13_fr
#print axioms L21d.fw1Last_mem_fr
#print axioms L21d.fw1Last
#print axioms L21d.fw2Head
#print axioms L21d.fw2Body_m16_fr
#print axioms L21d.fw2Body_m19_fr
#print axioms L21d.fw2Body_m22_fr
#print axioms L21d.fw2Body_m23_fr
#print axioms L21d.fw2Body_m24_fr
#print axioms L21d.fw2Body_m28_fr
#print axioms L21d.fw2Body_m30_fr
#print axioms L21d.fw2Body_m34_fr
#print axioms L21d.fw2Body_m35_fr
#print axioms L21d.fw2Body_m36_fr
#print axioms L21d.fw2Body_mem_fr
#print axioms L21d.fw2Body
#print axioms L21d.fw2Exit
#print axioms L21d.mvEntry
#print axioms L21d.mvHead
#print axioms L21d.mvBody_m20_fr
#print axioms L21d.mvBody_m21_fr
#print axioms L21d.mvBody_m40_fr
#print axioms L21d.mvBody_m41_fr
#print axioms L21d.mvBody_mem_fr
#print axioms L21d.mvBody
#print axioms L21d.mvExit
#print axioms L21d.ivEntry
#print axioms L21d.ivStub
#print axioms L21d.iv0
#print axioms L21d.iv1Next_m12_fr
#print axioms L21d.iv1Next_m14_fr
#print axioms L21d.iv1Next_m15_fr
#print axioms L21d.iv1Next_mem_fr
#print axioms L21d.iv1Next
#print axioms L21d.iv1Last_m12_fr
#print axioms L21d.iv1Last_m14_fr
#print axioms L21d.iv1Last_m15_fr
#print axioms L21d.iv1Last_m16_fr
#print axioms L21d.iv1Last_mem_fr
#print axioms L21d.iv1Last
#print axioms L21d.iv2Next_m2_fr
#print axioms L21d.iv2Next_m7_fr
#print axioms L21d.iv2Next_m8_fr
#print axioms L21d.iv2Next_mem_fr
#print axioms L21d.iv2Next
#print axioms L21d.iv2Last_m2_fr
#print axioms L21d.iv2Last_m7_fr
#print axioms L21d.iv2Last_m8_fr
#print axioms L21d.iv2Last_mem_fr
#print axioms L21d.iv2Last
#print axioms L21d.wpEntry
#print axioms L21d.round_tab
#print axioms L21d.td_run
#print axioms L21d.td_fp
#print axioms L21d.td_fr
#print axioms L21d.fw1_step
#print axioms L21d.fw2_step
#print axioms L21d.fw_run
#print axioms L21d.fw1M_fr
#print axioms L21d.fw2M_fr
#print axioms L21d.fwOut_fr
#print axioms L21d.mv_step
#print axioms L21d.mv_loop
#print axioms L21d.mvMem_fr
#print axioms L21d.mv_run
#print axioms L21d.wadd_neg256
#print axioms L21d.iv1_step
#print axioms L21d.iv2_step
#print axioms L21d.iv_run
#print axioms L21d.iv1M_fr
#print axioms L21d.iv2M_fr
#print axioms L21d.ivOut_fr
#print axioms L21d.kernelSpecsWith
#print axioms L21d.kernelSpecs
#print axioms L21d.tabR_witness
#print axioms L21d.mvExtra_witness
#print axioms L21d.kernelSpecs_envOf
