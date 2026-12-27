/- SPDX-License-Identifier: MIT -/
-- Theorems of L14a: DFQ44X2 (ML-DSA-44) end to end without the one-block condition, from the deployment:
-- `dfq44x2_correct_full`, `dfq44x2_correct_ctx`, the selector forms `dfq44x2_correct_sel`/`_ctx_sel` (the ABI
-- rejection paths), and their closed joint non-vacuity witnesses (ACVP ML-DSA-44 key). Each must depend on
-- propext, Classical.choice, Quot.sound at most.
import L14a.Headline
import L14a.Reject
import L14a.Sound
import L14a.Witness
#print axioms L14a.deployed_full44
#print axioms L14a.dfq44x2_correct_full
#print axioms L14a.dfq44x2_returns_verdict
#print axioms L14a.dfq44x2_correct_ctx
#print axioms L14a.dfq44x2_returns_verdict_ctx
#print axioms L14a.head_run44
#print axioms L14a.verify3_dec44
#print axioms L14a.entry_run3_44
#print axioms L14a.verify3_length44
#print axioms L14a.verify3_key44
#print axioms L14a.verify4_dec44
#print axioms L14a.entry_run4_44
#print axioms L14a.verify4_length44
#print axioms L14a.verify4_key44
#print axioms L14a.verify4_ctx44
#print axioms L14a.not_ok_of_end
#print axioms L14a.abi3_of_ok44
#print axioms L14a.abi4_of_ok44
#print axioms L14a.verify3_cd_iff44
#print axioms L14a.verify3_sel_iff44
#print axioms L14a.verify4_cd_iff44
#print axioms L14a.verify4_sel_iff44
#print axioms L14a.dfq44x2_correct_sel
#print axioms L14a.dfq44x2_correct_ctx_sel
#print axioms L14a.dfq44x2_correct_full_nonvacuous
#print axioms L14a.dfq44x2_correct_full_nonvacuous_closed
#print axioms L14a.dfq44x2_correct_full_fires
#print axioms L14a.cdB44_zero
#print axioms L14a.abi4_44
#print axioms L14a.dfq44x2_correct_ctx_nonvacuous
#print axioms L14a.dfq44x2_correct_ctx_nonvacuous_closed
#print axioms L14a.dfq44x2_correct_ctx_fires
#print axioms L14a.deployed_full44_nonvacuous
#print axioms L14a.dfq44x2_correct_sel_nonvacuous_closed
#print axioms L14a.dfq44x2_correct_ctx_sel_nonvacuous_closed
#print axioms L14a.dfq44x2_correct_sel_fires
