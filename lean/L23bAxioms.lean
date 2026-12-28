/- SPDX-License-Identifier: MIT -/
-- L23b (HegotaDevnet a5d1ca3 bytecode): DFQ65G3 deployed with a tag after its init code (Deploy), DELEGATECALL
-- (Evm7, World7), the EIP-1167 proxy (Proxy), the headline dfq65g3_proxy_correct(_ctx) and its closed witness
-- (Wit), metadata independence of the generic ML-DSA-65 verifier and of the wire front end (Meta, Meta65,
-- MetaWire), no DELEGATECALL in DFQ65G3 (NoDel). Each must depend on propext, Classical.choice, Quot.sound at most.
import L23b.Wit
import L23b.MetaWire
import L23b.NoDel

#print axioms L23b.codeOf_tagged
#print axioms L23b.codeBytes_initT
#print axioms L23b.T.run_ret
#print axioms L23b.T.run_rev
#print axioms L23b.deployT_returns
#print axioms L23b.deployT_exists
#print axioms L23b.dfq65g3T_correct_deployed
#print axioms L23b.dfq65g3T_correct_deployed_ctx
#print axioms L23b.isJD_congr
#print axioms L23b.reach7_halted_unique
#print axioms L23b.reach7_of_reach5
#print axioms L23b.codeFn_proxyU
#print axioms L23b.proxy_jd
#print axioms L23b.proxy_pre
#print axioms L23b.proxy_ret
#print axioms L23b.proxy_rev
#print axioms L23b.grun_ret_unique
#print axioms L23b.outG_ret
#print axioms L23b.outG_some
#print axioms L23b.dsim
#print axioms L23b.delegate_iff
#print axioms L23b.frameD_inpL
#print axioms L23b.topG_proxy
#print axioms L23b.proxy_wret
#print axioms L23b.proxy_wout
#print axioms L23b.dframe_facts
#print axioms L23b.worldT
#print axioms L23b.dfq65g3_proxy_correct
#print axioms L23b.dfq65g3_proxy_correct_ctx
#print axioms L23b.deployedP
#print axioms L23b.keptP
#print axioms L23b.keyRegP
#print axioms L23b.hypsP
#print axioms L23b.dfq65g3_proxy_nonvacuous_closed
#print axioms L23b.rtG3_checkF4
#print axioms L23b.rtG3_noDelegate
#print axioms L23b.step2_withCode
#print axioms L23b.ext_withCode
#print axioms L23b.step3_withCode
#print axioms L23b.step4_withCode
#print axioms L23b.step4_invalid
#print axioms L23b.inW_step4
#print axioms L23b.runN4_withCode
#print axioms L23b.reach4_withCode
#print axioms L23b.runN5w_withCode
#print axioms L23b.reach5w_withCode
#print axioms L23b.start_below
#print axioms L23b.sealed_of_check
#print axioms L23b.jdIn_of_isJD
#print axioms L23b.scanR_sound
#print axioms L23b.check65
#print axioms L23b.seal65
#print axioms L23b.vcode65_patch
#print axioms L23b.frame65_meta
#print axioms L23b.verifierModel65S_of_meta
#print axioms L23b.verifierCallV65_meta
#print axioms L23b.dev65_no5b
#print axioms L23b.scan65
#print axioms L23b.vcode65M_dev
#print axioms L23b.frame65M_nonvacuous
#print axioms L23b.checkW
#print axioms L23b.scanW
#print axioms L23b.sealW
#print axioms L23b.wireCode_patch
#print axioms L23b.wireCode_meta
#print axioms L23b.wire_frontend65_nist_meta
#print axioms L23b.wire_frontend65_sound_meta
#print axioms L23b.devW_no5b
#print axioms L23b.wireCodeM_dev
