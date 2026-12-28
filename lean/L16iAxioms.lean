/- SPDX-License-Identifier: MIT -/
-- Theorems of L16i: the SHAKE helper of DFS44G3 / DFS44G3C at 1135 (L4e's helper relocated by +5, with its raw
-- permutation route at 861), the helper's answers from the deployed runtime (CallModelM), the host with
-- HelperCallM, the verify theorems without hH / hno, the refill branch of the challenge stage as RefillSpec
-- (every number of blocks, divergence) and the headlines without hc. Each must depend on propext,
-- Classical.choice, Quot.sound at most.
import L16i.Headline
set_option autoImplicit false
#print axioms MLDSA.KS.Helper.GS.helper_shake_all
#print axioms MLDSA.KS.Helper.GS.helper_raw
#print axioms MLDSA.KS.Helper.GS.hcode_raw
#print axioms L16i.mark_eq
#print axioms L16i.muIn_eq
#print axioms L16i.ctIn_eq
#print axioms L16i.ct_read
#print axioms L16i.cdc_sig
#print axioms L16i.ct_eq
#print axioms L16i.mu_runM
#print axioms L16i.host_runM
#print axioms L16i.dfs44g3_verifyM
#print axioms L16i.hS_mark
#print axioms L16i.helperCallM_of
#print axioms L16i.hOf_hS
#print axioms L16i.xof44_hS
#print axioms L16i.noRefill_of_hc
#print axioms L16i.dfs44g3_verify_nistM
#print axioms L16i.dfs44g3_verify_iffM
#print axioms L16i.dfs44g3_verify_iff_L7M
#print axioms L16i.core_congrT
#print axioms L16i.sample_some44
#print axioms L16i.sample_tape_first
#print axioms L16i.core_first
#print axioms L16i.first_some
#print axioms L16i.host_pre
#print axioms L16i.refillSpec_of_noRefill
#print axioms L16i.refillSpec_sat
#print axioms L16i.dfs44g3_verify_nM
#print axioms L16i.verify3_divM
#print axioms L16i.xofN44_hS
#print axioms L16i.dfs44g3_verify_verdict_fullM
#print axioms L16i.dfs44g3_verify_iff_fullM
#print axioms L16i.dfs44g3_verify_iff_L7_fullM
#print axioms L16i.HelperCallM.of_call
#print axioms L16i.HostEnvM.of_S
#print axioms L16i.helperCallM_sat
#print axioms L16i.shake_dispatch
#print axioms L16i.shake_run
#print axioms L16i.raw_dispatch
#print axioms L16i.raw_run
#print axioms L16i.RtS.r_helper
#print axioms L16i.RtS.hk_of_rt
#print axioms L16i.RtS.call_shake
#print axioms L16i.RtC.r_helper
#print axioms L16i.RtC.hk_of_rt
#print axioms L16i.RtC.call_shake
#print axioms L16i.CallModelM.of_G
#print axioms L16i.call_shakeS_M
#print axioms L16i.call_shakeC_M
#print axioms L16i.dfs44g3_correct_code
#print axioms L16i.dfs44g3c_correct_code
#print axioms L16i.CallModelR.of_G
#print axioms L16i.permEnvS
#print axioms L16i.permEnvC
#print axioms L16i.dfs44g3_correct_full
#print axioms L16i.dfs44g3c_correct_full
