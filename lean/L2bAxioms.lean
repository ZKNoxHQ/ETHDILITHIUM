/- SPDX-License-Identifier: MIT -/
-- Theorems of L2b (the SHAKE helper as code, its sponge path on inputs of fewer than 136 bytes, not 48).
import MLDSA.KS.Helper.S.Main2

#print axioms MLDSA.KS.Helper.roundOKS_run
#print axioms MLDSA.KS.Helper.roundOKS_all
#print axioms MLDSA.KS.Helper.state_transS
#print axioms MLDSA.KS.Helper.rounds_uptoS
#print axioms MLDSA.KS.Helper.rounds_runS
#print axioms MLDSA.KS.Helper.pStepS_ok
#print axioms MLDSA.KS.Helper.pRunS_ok
#print axioms MLDSA.KS.Helper.sRunS_ok
#print axioms MLDSA.KS.Helper.storeCD_ok
#print axioms MLDSA.KS.Helper.copyR_ok
#print axioms MLDSA.KS.Helper.cellR_ok
#print axioms MLDSA.KS.Helper.revalWs_ok
#print axioms MLDSA.KS.Helper.revalM_ok
#print axioms MLDSA.KS.Helper.frame_same
#print axioms MLDSA.KS.Helper.label_val
#print axioms MLDSA.KS.Helper.r0_entry
#print axioms MLDSA.KS.Helper.cdCtx_ok
#print axioms MLDSA.KS.Helper.σF_ok
#print axioms MLDSA.KS.Helper.memZ_ok
#print axioms MLDSA.KS.Helper.sq_read
#print axioms MLDSA.KS.Helper.out_run
#print axioms MLDSA.KS.Helper.out_ok
#print axioms MLDSA.KS.Helper.short98_ok
#print axioms MLDSA.KS.Helper.shortCheck_all
#print axioms MLDSA.KS.Helper.helper_short
#print axioms MLDSA.KS.Helper.reaches_trans
#print axioms MLDSA.KS.Helper.chainOK_sound
#print axioms MLDSA.KS.Helper.sJds_valid
#print axioms MLDSA.KS.Helper.cdOfL_mod
#print axioms MLDSA.KS.Helper.helper_call_short
#print axioms MLDSA.KS.Helper.shakeH_bytes
#print axioms MLDSA.KS.Helper.xofN_shakeH
#print axioms MLDSA.KS.Helper.helper_shake
#print axioms MLDSA.KS.Helper.HostEnvC.toHostEnv
#print axioms MLDSA.KS.Helper.dfq65x2_verify_nist_code2
#print axioms MLDSA.KS.Helper.dfq65x2_verify_ctx_nist_code2
